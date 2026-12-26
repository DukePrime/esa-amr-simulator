// Tela simples do drive virtual (etapa 1). Só mostra estados e envia comandos manuais.
import { FaultKind } from '../src/drive/virtual-drive.js';
import { CONFIG_FIELDS } from '../src/drive/config.js';
import { Amr, FIELDS_AMR } from '../src/amr/amr.js';
import { drawWheel, drawFloor } from './vehicle-view.js';
import { createModuleView, createChassisView } from './view3d.js';
import { lerGlb, baixarModeloLeve } from './modelo-glb.js';
import { Cmd, Mode, MODE_LABEL_PT } from '../src/drive/cia402.js';
import { cobId, encodeRpdo, buildTpdos } from '../src/drive/pdo.js';
import { PlcLink } from '../src/bridge/plc-link.js';
import { describeDrive, statusGeral, FUNCAO_TL, LIMITES, limitar } from '../src/bridge/painel.js';

const $ = (id) => document.getElementById(id);
const hex = (n, w = 4) => '0x' + (n >>> 0).toString(16).toUpperCase().padStart(w, '0');
const hexBytes = (a) => a.map((b) => b.toString(16).toUpperCase().padStart(2, '0')).join(' ');

const DT = 0.01;
const HISTORY_S = 12;
let amr; // AMR: dois módulos (TL1/TL2 e TL3/TL4)
let selectedKey = 'TL1';
let drive; // drive selecionado na tela
let trail = [];
let view3 = null; // vistas 3D (null se o navegador não tiver WebGL)
const appStateColor = (st) => (st === 'OPERATION_ENABLED' ? '#3ddc84' : st === 'FAULT' ? '#ff5c5c' : st === 'QUICK_STOP_ACTIVE' ? '#f5b942' : '#8fa1b5');
let lastTrail = 0;
let speed = 1;
let paused = false;
let history = [];
let lastSample = 0;
let lastLogCount = -1;
let autoTimer = null;
let tlsDoPlc = null; // último estado dos drives lido do PLC (null = sem PLC)
let zoomPiso = 100; // px por metro no piso 2D
let mexendoNoPainel = new Set(); // controles do painel sendo arrastados ou com comando a caminho
let ultimo3d = 0, custo3d = 0, ultimoAvisoCusto = 0; // ritmo do desenho 3D
const link = new PlcLink();

// Relógio que não é freado quando a aba fica em segundo plano: um Web Worker manda os "tiques".
// Sem isso o navegador reduz os setInterval da página a ~1 por segundo e a ponte acharia que a página caiu.
function ticker(ms, fn) {
  try {
    const url = URL.createObjectURL(new Blob([`setInterval(() => postMessage(0), ${ms});`], { type: 'text/javascript' }));
    const w = new Worker(url);
    w.onmessage = () => fn();
    return;
  } catch (e) { /* sem Worker (ex.: política do navegador): cai no setInterval comum */ }
  setInterval(fn, ms);
}

// Os ícones de modo e os botões − / + seguem o estado (valor e bloqueio) dos campos que eles comandam.
function espelharAtalhos() {
  for (const b of document.querySelectorAll('button[data-q]')) b.disabled = $(b.dataset.q).disabled;
  for (const b of document.querySelectorAll('button[data-modo]')) {
    const ativo = b.dataset.modo === $('steerMode').value;
    b.disabled = $('steerMode').disabled; b.classList.toggle('ativo', ativo); b.setAttribute('aria-pressed', ativo);
  }
}

// Com a página ligada ao PLC, quem manda nos drives é o PLC: os atalhos locais seriam sobrescritos a cada troca.
function travarAtalhos(travado) {
  const independente = $('steerMode').value === 'independent';
  for (const id of ['qv', 'qa', 'steerMode', 'centerWheel', 'stopWheel', 'autostart', 'startBoth']) if ($(id)) $(id).disabled = travado;
  for (const id of ['qv2', 'qa2']) $(id).disabled = travado || !independente;
  $('travaAviso').hidden = !travado;
  espelharAtalhos();
}

function renderLink() {
  travarAtalhos(link.enabled);
  const st = link.state;
  const pill = $('linkPill');
  const on = link.enabled;
  const outra = on && !st.connected && /outra página já/.test(st.error || '');
  pill.textContent = !on ? 'desligada' : st.connected ? `conectada · ${st.instance || 'PLC'} ${st.plcState}` : outra ? 'outra página conectada' : 'sem ponte';
  pill.className = 'pill ' + (!on ? 'warn' : st.connected ? 'ok' : outra ? 'warn' : 'bad');
  $('linkBtn').textContent = on ? 'Desconectar do PLC' : 'Conectar ao PLC';
  const perdida = !on && /assumiu/.test(st.error || '');
  $('takeBtn').hidden = !(outra || perdida);
  const h = (n) => n.toString(16).toUpperCase().padStart(2, '0');
  const k = Object.keys(amr.drives).indexOf(selectedKey);
  const hx = (arr) => arr.map(h).join(' ');
  $('lkQb').textContent = st.connected && st.q && k >= 0 ? `${selectedKey}: ${hx(st.q.slice(k * 16, k * 16 + 16))}` : '—';
  $('lkIb').textContent = st.connected && st.ib && k >= 0 ? `${selectedKey}: ${hx(st.ib.slice(k * 12, k * 12 + 12))}` : '—';
  $('linkMsg').textContent = outra ? 'Outra página (aba ou navegador) já está conectada à ponte. Clique em "Usar esta página" para assumir (a outra é desconectada) ou feche a outra. Só uma página pode comandar os drives virtuais.' : !on && /assumiu/.test(st.error || '') ? 'Outra página assumiu a ponte e esta foi desconectada. Clique em "Usar esta página" para voltar a comandar daqui.' : on && !st.connected && st.error ? `Ponte não alcançada: ${st.error}. Rode bridge\\EXECUTAR-parte3.bat e abra esta página do disco.` : 'Mapa real do AMR no módulo de teste: o PLC comanda os 4 drives (TL1–TL4 = M1–M4): controlword, velocidade em pulsos/s, modo e rampas; corrente e temperatura vão como 0 (não simulados).';
}

function renderPainel(st) {
  const msg = $('pnMsg');
  if (st && msg.textContent.startsWith('Conecte a página')) msg.textContent = 'Conectado. Use os botões e controles acima.';
  const box = $('pnDrives');
  tlsDoPlc = st && st.tl ? st.tl : null;
  if (!st || !st.tl) { statusVazio(box); return; }
  box.textContent = '';
  // os controles mostram o que está pedido no PLC (Ligar e Parar zeram a velocidade)
  const pedido = (n) => st.tl.find((t) => t.tl === n);
  const vc = st.veiculo; // comando do veículo (programa v6), de -1..1 para m/s e graus/s
  for (const [id, valor] of [['mvX', vc && vc.x * LIMITES.vxMax], ['mvY', vc && vc.y * LIMITES.vyMax], ['mvA', vc && vc.a * LIMITES.aMax]]) {
    if (!vc || mexendoNoPainel.has(id)) continue;
    $(id).value = Math.round(valor * 100) / 100;
  }
  for (const [id, valor] of [['pnRpm', pedido(1)?.rpm], ['pnAf', pedido(2)?.alvo], ['pnAt', pedido(4)?.alvo]]) {
    if (valor === undefined || mexendoNoPainel.has(id)) continue;
    $(id).value = Math.round(valor);
  }
  for (const t of st.tl) {
    const d = describeDrive(t.estado, t.erro);
    const div = document.createElement('div'); div.className = 'kv';
    const a = document.createElement('span'); a.textContent = FUNCAO_TL[t.tl];
    const b = document.createElement('b'); b.textContent = d.texto;
    const c = document.createElement('small'); c.textContent = d.acao + (t.angulo !== undefined ? ` Ângulo ${t.angulo}° (pedido ${t.alvo}°).` : ` ${t.rpm} rpm.`);
    div.append(a, b, document.createElement('br'), c); box.append(div);
  }
}
/** Sem PLC conectado o quadro de status continua mostrando os quatro drives. */
function statusVazio(box) {
  box.textContent = '';
  for (const n of [1, 2, 3, 4]) {
    const div = document.createElement('div'); div.className = 'kv';
    const a = document.createElement('span'); a.textContent = FUNCAO_TL[n];
    const b = document.createElement('b'); b.textContent = 'Sem conexão';
    div.append(a, b); box.append(div);
  }
}
async function painelCmd(acao, extra) {
  const r = await link.comando(acao, extra);
  $('pnMsg').textContent = r.msg || (r.ok ? 'Feito.' : 'Não foi possível.');
}
/** Carrega o modelo real (amr-leve.glb) na vista do chassi: automático (ponte/servidor) ou pelo botão. */
function setupModeloReal() {
  const msg = $('v3modeloMsg');
  const aplicar = (buf, origem) => {
    try {
      const grupo = lerGlb(buf);
      const motor = grupo.getObjectByName('ESA_Motor'); // conjunto em detalhe: vai para o quadro do módulo, não para o chassi
      if (motor) { motor.removeFromParent(); view3.module.usarModelo(motor); }
      const ok = view3.chassis.usarModelo(grupo);
      view3.chassis.raioX($('v3raiox').checked);
      msg.textContent = ok ? `carregado (${origem}, ${(buf.byteLength / 1048576).toFixed(1)} MB). Frente = lado da chapa frontal do CAD; marca amarela na roda é só para ver a rolagem.` : `carregado (${origem}), mas sem os grupos de direção/roda esperados.`;
    } catch (e) { msg.textContent = 'não foi possível ler o arquivo: ' + e.message; }
  };
  if (!view3) { msg.textContent = 'indisponível sem WebGL.'; return; }
  baixarModeloLeve().then((buf) => {
    if (buf) aplicar(buf, 'servido pela ponte');
    else msg.textContent = 'não encontrado automaticamente (abra pela ponte com amr-leve.glb na pasta, ou use o botão). Vista com modelo simplificado de caixas.';
  });
  // lembra a escolha entre recargas; o armazenamento pode não existir (arquivo local, modo privado)
  try { $('v3raiox').checked = localStorage.getItem('esa.raiox') === '1'; } catch { /* sem armazenamento */ }
  $('v3raiox').addEventListener('change', (e) => {
    try { localStorage.setItem('esa.raiox', e.target.checked ? '1' : '0'); } catch { /* sem armazenamento */ }
    if (view3) view3.chassis.raioX(e.target.checked);
  });
  $('glbFile').addEventListener('change', (e) => {
    const f = e.target.files[0]; if (!f) return;
    f.arrayBuffer().then((b) => aplicar(b, f.name));
  });
}

function setupPainel() {
  $('pnLigar').addEventListener('click', () => painelCmd('ligar'));
  $('pnParar').addEventListener('click', () => painelCmd('parar'));
  $('pnReconhecer').addEventListener('click', () => painelCmd('reconhecer'));
  $('pnFimCurso').addEventListener('click', () => painelCmd('testarFimDeCurso'));
  statusVazio($('pnDrives'));
  // mantém o campo dentro de min/max, com no máximo 2 casas (campo vazio vira 0)
  const ajustar = (id) => { const c = $(id); c.value = Math.round(limitar(c.value || 0, Number(c.min), Number(c.max)) * 100) / 100; };
  const mover = () => ({ x: Number($('mvX').value), y: Number($('mvY').value), a: Number($('mvA').value) });
  for (const id of ['mvX', 'mvY', 'mvA']) {
    $(id).addEventListener('input', () => mexendoNoPainel.add(id));
    $(id).addEventListener('change', async () => { ajustar(id); try { await painelCmd('mover', mover()); } finally { mexendoNoPainel.delete(id); } });
  }
  $('mvZero').addEventListener('click', () => { for (const id of ['mvX', 'mvY', 'mvA']) $(id).value = 0; painelCmd('mover', mover()); });
  // botões − e +: somam o passo do campo; cliques seguidos viram um único comando
  const espera = {};
  for (const b of document.querySelectorAll('button[data-alvo]')) {
    b.addEventListener('click', () => {
      const id = b.dataset.alvo, campo = $(id);
      campo.value = Number(campo.value) + Number(b.dataset.dir) * Number(campo.dataset.passo);
      ajustar(id);
      mexendoNoPainel.add(id);
      clearTimeout(espera[id]);
      espera[id] = setTimeout(() => campo.dispatchEvent(new Event('change')), 350);
    });
  }
  const enviar = async (id, acao, extra) => { try { await painelCmd(acao, extra); } finally { mexendoNoPainel.delete(id); } };
  $('pnRpm').addEventListener('input', () => mexendoNoPainel.add('pnRpm'));
  $('pnRpm').addEventListener('change', () => ajustar('pnRpm') || enviar('pnRpm', 'velocidade', { rpm: limitar($('pnRpm').value, -LIMITES.rpmMax, LIMITES.rpmMax) }));
  for (const id of ['pnAf', 'pnAt']) {
    $(id).addEventListener('input', () => mexendoNoPainel.add(id));
    $(id).addEventListener('change', () => ajustar(id) || enviar(id, 'angulo', { frente: limitar($('pnAf').value, -LIMITES.anguloMax, LIMITES.anguloMax), tras: limitar($('pnAt').value, -LIMITES.anguloMax, LIMITES.anguloMax) }));
  }
  let busy = false;
  setInterval(async () => {
    if (busy || !link.enabled || !link.state.connected) { if (!link.enabled || !link.state.connected) renderPainel(null); return; }
    busy = true;
    try { renderPainel(await link.painelStatus()); } finally { busy = false; }
  }, 600);
}

function moduleIndex() { return amr.modules.findIndex((m) => m.traction === drive || m.steering === drive); }

function selectDrive(key) {
  selectedKey = key;
  drive = amr.drives[key];
  $('preset').value = key;
  $('nodeId').value = drive.nodeId;
  history = [];
  lastSample = drive.time;
  const cfg = drive.config;
  $('tv').max = cfg.maxVelocity; $('tv').min = -cfg.maxVelocity;
  $('tp').min = Math.max(cfg.positionMin, -1e6); $('tp').max = Math.min(cfg.positionMax, 1e6);
  syncControls(true);
  buildConfigFields();
  lastLogCount = -1;
}

function resetAll() {
  amr.reset();
  trail = [];
  selectDrive(selectedKey);
}

// Mantém os controles da esquerda iguais ao drive selecionado (os atalhos do módulo também escrevem nele).
function syncControls(force = false) {
  const setIf = (id, v) => { if (force || document.activeElement !== $(id)) $(id).value = v; };
  setIf('cw', drive.controlWord.toString(16).toUpperCase().padStart(4, '0'));
  setIf('mode', String(drive.modeOfOperation));
  setIf('tv', drive.targetVelocity);
  setIf('tp', drive.targetPosition);
}

function sendControl() {
  drive.setControl({
    controlWord: parseInt($('cw').value || '0', 16) & 0xffff,
    modeOfOperation: Number($('mode').value),
    targetVelocity: Number($('tv').value),
    targetPosition: Number($('tp').value),
  });
}

function setCw(value, d = drive) {
  d.setControl({ controlWord: value });
  if (d === drive) syncControls(true);
}

function buildConfigFields() {
  const box = $('cfgFields');
  box.textContent = '';
  for (const f of CONFIG_FIELDS) {
    const row = document.createElement('div');
    row.className = 'f';
    const lab = document.createElement('span');
    lab.textContent = `${f.label} (${f.unit})`;
    if (f.help) lab.append(makeHelp(f.help));
    const inp = document.createElement('input');
    inp.type = 'number';
    inp.value = drive.config[f.key];
    inp.addEventListener('change', () => drive.updateConfig({ [f.key]: Number(inp.value) }));
    row.append(lab, inp);
    box.append(row);
  }
  const sep = document.createElement('p');
  sep.className = 'hint'; sep.textContent = 'AMR (veículo), também estimados:';
  box.append(sep);
  for (const f of FIELDS_AMR) {
    const row = document.createElement('div');
    row.className = 'f';
    const lab = document.createElement('span');
    lab.textContent = `${f.label} (${f.unit})`;
    lab.append(makeHelp(f.help));
    const inp = document.createElement('input');
    inp.type = 'number'; inp.step = 'any'; inp.value = amr.config[f.key];
    inp.addEventListener('change', () => amr.updateConfig({ [f.key]: Number(inp.value) }));
    row.append(lab, inp);
    box.append(row);
  }
}

function makeHelp(text) {
  const h = document.createElement('span');
  h.className = 'help'; h.tabIndex = 0; h.setAttribute('role', 'button');
  h.setAttribute('aria-label', 'Ajuda: ' + text); h.dataset.tip = text; h.textContent = '?';
  return h;
}

// Ícones de ajuda: elementos com data-help ganham um "?" com explicação.
function setupHelp() {
  for (const el of document.querySelectorAll('[data-help]')) {
    const icon = makeHelp(el.dataset.help);
    if (el.tagName === 'LABEL') {
      const wrap = document.createElement('span');
      const first = el.firstChild;
      if (first && first.nodeType === 3) { first.replaceWith(wrap); wrap.append(first, icon); }
      else el.prepend(wrap, icon);
    } else if (el.tagName === 'SPAN' && el.parentElement.classList.contains('kv')) el.append(icon);
    else el.append(icon);
  }
  const tip = $('tip');
  let current = null;
  const show = (icon) => {
    current = icon; tip.textContent = icon.dataset.tip; tip.hidden = false;
    const r = icon.getBoundingClientRect(), w = tip.offsetWidth, h = tip.offsetHeight;
    let x = Math.min(Math.max(8, r.left + r.width / 2 - w / 2), window.innerWidth - w - 8);
    let y = r.bottom + 8; if (y + h > window.innerHeight - 8) y = r.top - h - 8;
    tip.style.left = x + 'px'; tip.style.top = y + 'px';
  };
  const hide = () => { current = null; tip.hidden = true; };
  document.addEventListener('mouseover', (e) => { const i = e.target.closest?.('.help[data-tip]'); if (i) show(i); else if (current) hide(); });
  document.addEventListener('focusin', (e) => { const i = e.target.closest?.('.help[data-tip]'); if (i) show(i); });
  document.addEventListener('focusout', hide);
  document.addEventListener('click', (e) => {
    const i = e.target.closest?.('.help[data-tip]');
    if (i) { e.preventDefault(); e.stopPropagation(); show(i); } else hide();
  }, true);
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') hide(); });
}

function init() {
  amr = new Amr();
  drive = amr.drives.TL1;
  for (const [key, d] of Object.entries(amr.drives)) {
    const o = document.createElement('option'); o.value = key;
    o.textContent = `${key} · ${d.config.id === 'traction' ? 'Tração' : 'Direção'} (módulo ${amr.modules.findIndex((m) => m.traction === d || m.steering === d) + 1})`;
    $('preset').append(o);
  }
  for (const [v, label] of Object.entries(MODE_LABEL_PT)) {
    const o = document.createElement('option'); o.value = v; o.textContent = `${v} · ${label}`; $('mode').append(o);
  }
  const cmds = [
    [Cmd.SHUTDOWN, 'Pronto para ligar', 'Shutdown: sai de Ligação bloqueada para Pronto para ligar. Primeiro passo da partida.'],
    [Cmd.SWITCH_ON, 'Ligar', 'Switch on: de Pronto para Ligado. Potência ligada, eixo ainda sem obedecer.'],
    [Cmd.ENABLE_OPERATION, 'Habilitar operação', 'Enable operation: de Ligado para Operação habilitada. Só agora o eixo obedece velocidade e posição.'],
    [Cmd.QUICK_STOP, 'Parada rápida', 'Freia o eixo com a rampa de parada rápida e termina em Ligação bloqueada.'],
    [Cmd.DISABLE_VOLTAGE, 'Cortar tensão', 'Disable voltage: corta a tensão e o eixo para por inércia, devagar.'],
    [Cmd.FAULT_RESET, 'Reset de falha', 'Só funciona na borda de subida do bit 7 e com o drive em falha. Depois refaça a partida.'],
  ];
  for (const [v, label, help] of cmds) {
    const b = document.createElement('button');
    const c = document.createElement('code'); c.textContent = v.toString(16).toUpperCase().padStart(4, '0');
    b.append(c, label, makeHelp(help));
    b.addEventListener('click', () => setCw(v));
    $('cmds').append(b);
  }
  const bitsBox = $('bits');
  for (let i = 15; i >= 0; i--) {
    const d = document.createElement('div'); d.className = 'bit'; d.id = 'bit' + i; d.textContent = 'b' + i; bitsBox.append(d);
  }

  $('preset').addEventListener('change', () => selectDrive($('preset').value));
  $('nodeId').addEventListener('change', () => { drive.nodeId = Number($('nodeId').value) || 1; });
  $('speed').addEventListener('change', () => { speed = Number($('speed').value); });
  $('reset').addEventListener('click', resetAll);
  $('sendCw').addEventListener('click', () => sendControl());
  $('cw').addEventListener('keydown', (e) => { if (e.key === 'Enter') sendControl(); });
  for (const id of ['mode', 'tv', 'tp']) $(id).addEventListener('input', () => sendControl());
  $('autostart').addEventListener('click', () => {
    clearTimeout(autoTimer);
    const seq = [Cmd.SHUTDOWN, Cmd.SWITCH_ON, Cmd.ENABLE_OPERATION];
    const next = () => { if (seq.length) { setCw(seq.shift()); autoTimer = setTimeout(next, 400 / speed); } };
    next();
  });
  const toggle = (id, kind) => $(id).addEventListener('click', () => { drive.injectFault(kind); });
  toggle('fDrive', FaultKind.DRIVE_FAULT);
  toggle('fNoResp', FaultKind.NO_RESPONSE);
  toggle('fNoEn', FaultKind.WONT_ENABLE);
  $('fClear').addEventListener('click', () => drive.clearConditions());

  const applyQuick = () => {
    const mode = $('steerMode').value, deg = amr.config.steeringCountsPerDeg;
    const v1 = Number($('qv').value), a1 = Number($('qa').value);
    if (mode !== 'independent') { $('qv2').value = v1; $('qa2').value = mode === 'parallel' ? a1 : -a1; }
    for (const [i, vId, aId] of [[0, 'qv', 'qa'], [1, 'qv2', 'qa2']]) {
      const m = amr.modules[i];
      m.traction.setControl({ modeOfOperation: 3, targetVelocity: Number($(vId).value) });
      m.steering.setControl({ modeOfOperation: 1, targetPosition: Math.round(Number($(aId).value) * deg) });
    }
  };
  const ajustarAtalho = (c) => { c.value = Math.round(Math.max(Number(c.min), Math.min(Number(c.max), Number(c.value) || 0))); };
  for (const id of ['qv', 'qa', 'qv2', 'qa2']) $(id).addEventListener('change', () => { ajustarAtalho($(id)); applyQuick(); });
  for (const b of document.querySelectorAll('button[data-q]')) {
    b.addEventListener('click', () => {
      const c = $(b.dataset.q);
      c.value = Number(c.value) + Number(b.dataset.dir) * Number(c.dataset.passo);
      ajustarAtalho(c); applyQuick();
    });
  }
  for (const b of document.querySelectorAll('button[data-modo]')) {
    b.addEventListener('click', () => { $('steerMode').value = b.dataset.modo; $('steerMode').dispatchEvent(new Event('change')); });
  }
  espelharAtalhos();
  $('steerMode').addEventListener('change', () => {
    const ind = $('steerMode').value === 'independent';
    $('qv2').disabled = !ind; $('qa2').disabled = !ind;
    espelharAtalhos();
    applyQuick();
  });
  $('centerWheel').addEventListener('click', () => { for (const id of ['qa', 'qa2']) $(id).value = 0; applyQuick(); });
  $('stopWheel').addEventListener('click', () => { for (const id of ['qv', 'qv2']) $(id).value = 0; applyQuick(); });
  $('zoomMais').addEventListener('click', () => { zoomPiso = Math.min(280, zoomPiso * 1.25); });
  $('zoomMenos').addEventListener('click', () => { zoomPiso = Math.max(35, zoomPiso / 1.25); });
  $('resetPose').addEventListener('click', () => { amr.resetPose(); trail = []; });
  $('startBoth').addEventListener('click', () => {
    clearTimeout(autoTimer);
    const seq = [Cmd.SHUTDOWN, Cmd.SWITCH_ON, Cmd.ENABLE_OPERATION];
    const next = () => { if (seq.length) { const v = seq.shift(); for (const d of Object.values(amr.drives)) setCw(v, d); autoTimer = setTimeout(next, 400 / speed); } };
    next();
  });

  try {
    if (typeof THREE === 'undefined') throw new Error('three.js não carregou');
    view3 = { chassis: createChassisView($('g3c'), $('g3co')), module: createModuleView($('g3m'), $('g3mo')) };
  } catch (e) {
    $('v3msg').textContent = 'Vista 3D indisponível neste navegador (WebGL): ' + e.message + '. As vistas 2D continuam funcionando.';
  }

  setupModeloReal();
  setupHelp();
  setupPainel();
  selectDrive('TL1');
  // A simulação anda pelo relógio real; o desenho pede um quadro por vez ao navegador. Antes, cada tique de
  // 20 ms desenhava tudo e, com o modelo 3D real, os tiques se acumulavam na fila (tela e PLC atrasados).
  let ultimoTique = performance.now(), sobra = 0, quadroPedido = false;
  ticker(20, () => {
    const agora = performance.now(), dt = Math.min(0.25, (agora - ultimoTique) / 1000);
    ultimoTique = agora;
    if (!paused) { sobra += dt * speed; const passos = Math.floor(sobra / DT); if (passos) { sobra -= passos * DT; advance(passos * DT); } }
    if (!quadroPedido) { quadroPedido = true; requestAnimationFrame(() => { quadroPedido = false; render(); }); }
  });
  $('takeBtn').addEventListener('click', () => { link.takeOver(); renderLink(); });
  $('linkBtn').addEventListener('click', () => { if (link.enabled) link.disable(); else link.enable(); renderLink(); });
  ticker(50, async () => { await link.exchangeAll(Object.values(amr.drives), [amr.steerAngleDeg(0), amr.steerAngleDeg(1)]); if (link.enabled) syncControls(false); renderLink(); });
  render();
}

function advance(seconds) {
  const n = Math.max(1, Math.round(seconds / DT));
  for (let i = 0; i < n; i++) {
    amr.step(DT);
    if (amr.modules[0].traction.time < lastTrail) { lastTrail = 0; trail = []; } // drives reiniciados
    if (amr.modules[0].traction.time - lastTrail >= 0.05) { lastTrail = amr.modules[0].traction.time; trail.push({ x: amr.pose.x, y: amr.pose.y }); if (trail.length > 800) trail.shift(); }
    if (drive.time - lastSample >= 0.05) {
      lastSample = drive.time;
      history.push({ t: drive.time, v: drive.velocity, tv: Math.max(-drive.config.maxVelocity, Math.min(drive.config.maxVelocity, drive.targetVelocity)), p: drive.position, tp: drive.activeTargetPosition, vm: drive.modeDisplay });
    }
  }
  while (history.length && drive.time - history[0].t > HISTORY_S) history.shift();
}

function renderVehicle() {
  const idx = Math.max(0, moduleIndex()), mod = amr.modules[idx];
  const tr = mod.traction, st = mod.steering;
  const names = { traction: tr.name, steering: st.name };
  const angle = amr.steerAngleDeg(idx), speedM = amr.wheelSpeedMps(idx);
  drawWheel($('cWheel').getContext('2d'), {
    angleDeg: angle, rollRad: mod.rollAngle, speedMps: speedM, wheelDiameterM: amr.config.wheelDiameterM,
    tractionState: tr.state, steeringState: st.state, tractionRpm: tr.outputs.velocityActual, names,
  });
  const mods = amr.modules.map((m, i) => ({ angleDeg: amr.steerAngleDeg(i), rollRad: m.rollAngle }));
  drawFloor($('cFloor').getContext('2d'), { pose: amr.pose, modules: mods, cfg: amr.config, trail, slip: amr.slip, pxPorMetro: zoomPiso });
  const geral = statusGeral(tlsDoPlc, amr.modules.flatMap((m) => [m.traction.state, m.steering.state]));
  $('v3status').textContent = geral.texto;
  $('v3status').className = geral.nivel;
  $('v3valores').textContent = [0, 1].map((i) => `${i ? 'Traseiro ' : 'Dianteiro'}  ${amr.wheelSpeedMps(i).toFixed(2).replace('.', ',')} m/s  ${mods[i].angleDeg.toFixed(1).replace('.', ',')}°`).join('\n');
  const agora = performance.now(), quadro = $('view3d').getBoundingClientRect();
  // o 3D é o desenho caro: só quando está na tela e, no máximo, ~30 vezes por segundo (menos se cada quadro custar caro)
  if (view3 && quadro.bottom > 0 && quadro.top < window.innerHeight && agora - ultimo3d >= Math.max(33, custo3d * 2)) {
    ultimo3d = agora;
    try {
      view3.chassis.render({ pose: amr.pose, modules: mods, cfg: amr.config, trail });
      view3.module.render({ angleDeg: angle, rollRad: mod.rollAngle, names, colors: { traction: appStateColor(tr.state), steering: appStateColor(st.state) } });
      custo3d = custo3d * 0.8 + (performance.now() - agora) * 0.2;
      if (agora - ultimoAvisoCusto > 1000) { ultimoAvisoCusto = agora; $('v3custo').textContent = `Desenho 3D: ${custo3d.toFixed(0)} ms por quadro.`; }
    } catch (e) { view3 = null; $('v3msg').textContent = 'Vista 3D desativada por erro: ' + e.message; }
  }
  $('vInfo').textContent = `Módulo 1: ${mods[0].angleDeg.toFixed(1)}° · ${amr.wheelSpeedMps(0).toFixed(2)} m/s\nMódulo 2: ${mods[1].angleDeg.toFixed(1)}° · ${amr.wheelSpeedMps(1).toFixed(2)} m/s\nArraste: ${amr.slip.toFixed(2)} m/s`;
}

function render() {
  syncControls();
  renderVehicle();
  const s = drive.snapshot();
  $('state').className = 'state s-' + s.state;
  $('stateName').textContent = s.stateLabel;
  const on = $('online');
  on.textContent = s.online ? 'na rede' : 'sem resposta';
  on.className = 'pill ' + (s.online ? 'ok' : 'bad');
  $('sw').textContent = hex(s.statusWord);
  $('vel').textContent = `${s.velocityActual} rpm`;
  $('pos').textContent = `${s.positionActual} cnt`;
  $('err').textContent = hex(s.errorCode);
  $('modeD').textContent = `${s.modeDisplay} · ${MODE_LABEL_PT[s.modeDisplay] ?? '?'}`;
  $('reached').textContent = s.targetReached ? 'sim' : 'não';
  for (let i = 0; i < 16; i++) $('bit' + i).classList.toggle('on', ((s.statusWord >> i) & 1) === 1);
  $('tvOut').textContent = `${$('tv').value} rpm`;
  $('tpOut').textContent = `${$('tp').value} cnt`;
  for (const [id, key] of [['fNoResp', 'no_response'], ['fNoEn', 'wont_enable']]) $(id).classList.toggle('on', s.faults[key]);
  $('fDrive').classList.toggle('on', s.state === 'FAULT');

  const n = drive.nodeId;
  const cmdPdo = s.modeOfOperation === Mode.PROFILE_POSITION ? 'RPDO2' : 'RPDO3';
  const rp = encodeRpdo(cmdPdo, { controlWord: s.controlWord, targetPosition: s.targetPosition, targetVelocity: s.targetVelocity });
  $('rpdo').textContent = `${cmdPdo} COB-ID ${hex(cobId(cmdPdo, n), 3)} · ${hexBytes(rp)}`;
  const t = buildTpdos(drive.outputs);
  $('tpdo').textContent = t ? `TPDO1 COB-ID ${hex(cobId('TPDO1', n), 3)} · ${hexBytes(t.TPDO1)}` : 'nada (drive sem resposta na rede)';

  if (drive.log.length !== lastLogCount) {
    lastLogCount = drive.log.length;
    const ol = $('log'); ol.textContent = '';
    for (const e of drive.log.slice(-40).reverse()) {
      const li = document.createElement('li');
      const b = document.createElement('b'); b.textContent = e.text;
      li.append(`${e.t.toFixed(2)} s · `, b);
      ol.append(li);
    }
  }
  drawChart($('cVel'), 'v', 'tv', '#4da3ff');
  drawChart($('cPos'), 'p', 'tp', '#3ddc84');
}

function drawChart(canvas, key, tkey, color) {
  const ctx = canvas.getContext('2d');
  const W = canvas.width, H = canvas.height, pad = 6;
  ctx.clearRect(0, 0, W, H);
  if (history.length < 2) return;
  const vals = history.flatMap((h) => [h[key], h[tkey]]).concat([0]);
  let lo = Math.min(...vals), hi = Math.max(...vals);
  if (hi - lo < 10) { hi += 5; lo -= 5; }
  const t1 = drive.time, t0 = t1 - HISTORY_S;
  const X = (t) => pad + ((t - t0) / HISTORY_S) * (W - 2 * pad);
  const Y = (v) => H - pad - ((v - lo) / (hi - lo)) * (H - 2 * pad);
  ctx.strokeStyle = '#2a3646'; ctx.lineWidth = 1;
  ctx.beginPath(); ctx.moveTo(pad, Y(0)); ctx.lineTo(W - pad, Y(0)); ctx.stroke();
  const line = (k, dash, c) => {
    ctx.beginPath(); ctx.setLineDash(dash); ctx.strokeStyle = c; ctx.lineWidth = 2;
    history.forEach((h, i) => (i ? ctx.lineTo(X(h.t), Y(h[k])) : ctx.moveTo(X(h.t), Y(h[k]))));
    ctx.stroke(); ctx.setLineDash([]);
  };
  line(tkey, [6, 4], '#8fa1b5');
  line(key, [], color);
  ctx.fillStyle = '#8fa1b5'; ctx.font = '11px sans-serif';
  ctx.fillText(String(Math.round(hi)), pad + 2, 12);
  ctx.fillText(String(Math.round(lo)), pad + 2, H - 10);
}

// Ganchos para testes visuais (prints do tutorial): avançar o relógio sem esperar.
window.esa = {
  get drive() { return drive; },
  get amr() { return amr; },
  selectDrive,
  setSlider(id, v) { $(id).value = v; $(id).dispatchEvent(new Event('input')); },
  pause() { paused = true; },
  resume() { paused = false; },
  advance(seconds) { advance(seconds); render(); },
  setCw,
  sendControl,
  get link() { return link; },
};

init();
