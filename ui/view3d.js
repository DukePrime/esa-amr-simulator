// Vistas 3D (three.js) do módulo de tração e direção e do chassi. MODELO SIMPLIFICADO feito de
// formas básicas, inspirado no conjunto roda + motor de tração + motor/engrenagem de direção.
// Não é o CAD real do AMR nem do conjunto MOONS. Usa a variável global THREE (vendor/three.min.js).

const C = { floor: 0x0b1017, metal: 0x9aa7b5, dark: 0x1c2128, steel: 0x6d7a89, rubber: 0x3b424b, blue: 0x2f7dff, red: 0xd9452f, cyan: 0x37e6e0, yellow: 0xf2c200, gray: 0x56606b };

const mat = (color, o = {}) => new THREE.MeshStandardMaterial({ color, roughness: 0.55, metalness: 0.4, ...o });
const add = (parent, mesh, x = 0, y = 0, z = 0) => { mesh.position.set(x, y, z); parent.add(mesh); return mesh; };

/** Roda + motor de tração + motor/engrenagem de direção + sensor + fim de curso. */
export function buildModule() {
  const root = new THREE.Group();
  const rig = new THREE.Group(); rig.position.y = 0.1; root.add(rig); // centro da roda a 0,1 m do piso
  const steer = new THREE.Group(); // gira com o drive de direção (TL2)
  rig.add(steer);

  // roda (eixo ao longo de Z; rola em torno de Z)
  const roll = new THREE.Group();
  steer.add(roll);
  const tire = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.1, 0.07, 40).rotateX(Math.PI / 2), mat(C.rubber, { roughness: 0.9, metalness: 0 }));
  roll.add(tire);
  const hub = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.06, 0.075, 28).rotateX(Math.PI / 2), mat(C.metal));
  roll.add(hub);
  for (let i = 0; i < 24; i++) { // frisos da banda de rodagem, para enxergar a rolagem
    const a = (i / 24) * Math.PI * 2;
    const lug = new THREE.Mesh(new THREE.BoxGeometry(0.018, 0.005, 0.074), mat(0x2a2f36, { roughness: 1, metalness: 0 }));
    lug.position.set(Math.cos(a) * 0.1, Math.sin(a) * 0.1, 0); lug.rotation.z = a; roll.add(lug);
  }
  const mark = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.012, 0.078), mat(C.yellow)); // marca amarela no cubo
  mark.position.set(0.035, 0, 0); roll.add(mark);

  // caixa de redução e motor de tração (preto com aletas), ao lado da roda
  add(steer, new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.2, 0.09), mat(C.steel)), 0, 0.12, 0.085);
  const tm = new THREE.Group(); tm.position.set(0, 0.07, 0.3); steer.add(tm);
  tm.add(new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.22, 28).rotateX(Math.PI / 2), mat(C.dark, { roughness: 0.4 })));
  for (let i = 0; i < 9; i++) add(tm, new THREE.Mesh(new THREE.CylinderGeometry(0.056, 0.056, 0.008, 28).rotateX(Math.PI / 2), mat(0x0d0f12)), 0, 0, -0.09 + i * 0.022);
  add(tm, new THREE.Mesh(new THREE.CylinderGeometry(0.052, 0.052, 0.03, 28).rotateX(Math.PI / 2), mat(C.metal)), 0, 0, 0.125);

  // coluna e engrenagem grande de direção (gira junto)
  add(steer, new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.14, 24), mat(C.steel)), 0, 0.27, 0);
  const gear = new THREE.Group(); gear.position.y = 0.335; steer.add(gear);
  gear.add(new THREE.Mesh(new THREE.CylinderGeometry(0.15, 0.15, 0.022, 48), mat(C.metal)));
  gear.add(new THREE.Mesh(new THREE.CylinderGeometry(0.045, 0.045, 0.03, 24), mat(C.steel)));
  for (let i = 0; i < 72; i++) {
    const a = (i / 72) * Math.PI * 2;
    const t = new THREE.Mesh(new THREE.BoxGeometry(0.012, 0.022, 0.009), mat(C.metal));
    t.position.set(Math.cos(a) * 0.153, 0, Math.sin(a) * 0.153); t.rotation.y = -a; gear.add(t);
  }
  for (let i = 0; i < 6; i++) { // furos de alívio
    const a = (i / 6) * Math.PI * 2 + 0.3;
    const h = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.018, 0.024, 16), mat(0x2a3038));
    h.position.set(Math.cos(a) * 0.095, 0, Math.sin(a) * 0.095); gear.add(h);
  }
  const cam = new THREE.Mesh(new THREE.BoxGeometry(0.04, 0.016, 0.02), mat(C.red)); // came do fim de curso
  cam.position.set(0, 0.018, -0.1); gear.add(cam);

  // parte fixa (chassi): placa, motor de direção, pinhão, sensor de ângulo, fins de curso
  const fixed = new THREE.Group(); rig.add(fixed);
  add(fixed, new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.016, 0.34), mat(0x4a5360)), 0, 0.305, 0);
  const sm = new THREE.Group(); sm.position.set(0, 0.34, -0.3); fixed.add(sm);
  sm.add(new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.055, 0.22, 28).rotateX(Math.PI / 2), mat(C.gray, { roughness: 0.4 })));
  add(sm, new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.07, 0.05), mat(C.steel)), 0, 0, 0.13);
  const pinion = new THREE.Group(); pinion.position.set(0, 0.335, -0.185); fixed.add(pinion);
  pinion.add(new THREE.Mesh(new THREE.CylinderGeometry(0.028, 0.028, 0.03, 20), mat(C.metal)));
  for (let i = 0; i < 12; i++) { const a = (i / 12) * Math.PI * 2; const t = new THREE.Mesh(new THREE.BoxGeometry(0.01, 0.03, 0.008), mat(C.metal)); t.position.set(Math.cos(a) * 0.03, 0, Math.sin(a) * 0.03); t.rotation.y = -a; pinion.add(t); }
  const sensorPinion = new THREE.Group(); sensorPinion.position.set(0.178, 0.335, 0); fixed.add(sensorPinion);
  sensorPinion.add(new THREE.Mesh(new THREE.CylinderGeometry(0.016, 0.016, 0.02, 16), mat(C.metal)));
  add(fixed, new THREE.Mesh(new THREE.BoxGeometry(0.04, 0.04, 0.03), mat(C.blue, { emissive: 0x0b2a66 })), 0.2, 0.31, 0.03);
  for (const s of [-1, 1]) add(fixed, new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.025, 0.025), mat(0x8a5a2b)), -0.04, 0.325, s * 0.14);

  return {
    root, rig,
    anchors: { // pontos (em coordenadas do módulo) onde os rótulos apontam
      steerMotor: [0, 0.34, -0.42], gear: [-0.1, 0.35, 0.1], sensor: [0.2, 0.34, 0.03],
      limit: [-0.04, 0.345, 0.14], tractionMotor: [0, 0.07, 0.4], wheel: [0.05, 0.1, -0.035],
    },
    /** angleDeg: direção (esquerda +); rollRad: rolagem acumulada da roda. */
    update(angleDeg, rollRad) {
      const a = (angleDeg * Math.PI) / 180;
      steer.rotation.y = a;
      roll.rotation.z = -rollRad;
      pinion.rotation.y = -a * (0.15 / 0.028) * 0.2;
      sensorPinion.rotation.y = -a * (0.15 / 0.016) * 0.2;
    },
    steer, roll,
  };
}

function orbitable(canvas, state) {
  let drag = null;
  canvas.style.touchAction = 'none';
  canvas.addEventListener('pointerdown', (e) => { drag = { x: e.clientX, y: e.clientY }; canvas.setPointerCapture(e.pointerId); });
  canvas.addEventListener('pointerup', () => { drag = null; });
  canvas.addEventListener('pointermove', (e) => {
    if (!drag) return;
    state.az -= (e.clientX - drag.x) * 0.008;
    state.el = Math.max(state.elMin ?? 0.08, Math.min(1.5, state.el + (e.clientY - drag.y) * 0.006));
    drag = { x: e.clientX, y: e.clientY };
  });
  canvas.addEventListener('wheel', (e) => { e.preventDefault(); state.dist = Math.max(state.min, Math.min(state.max, state.dist * (1 + Math.sign(e.deltaY) * 0.1))); }, { passive: false });
}

function makeViewer(canvas, overlay, orbit) {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: false, preserveDrawingBuffer: true });
  renderer.setClearColor(0x0e141b);
  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(40, 1, 0.05, 200);
  scene.add(new THREE.AmbientLight(0xffffff, 0.75));
  const sun = new THREE.DirectionalLight(0xffffff, 0.9); sun.position.set(2, 4, 3); scene.add(sun);
  orbitable(overlay, orbit);
  const resize = () => {
    const w = canvas.clientWidth, h = canvas.clientHeight;
    const escala = devicePixelRatio; // os rótulos do overlay usam a mesma escala
    if (canvas.width !== Math.floor(w * escala) || canvas.height !== Math.floor(h * escala)) {
      renderer.setPixelRatio(escala); renderer.setSize(w, h, false);
      camera.aspect = w / h; camera.updateProjectionMatrix();
      overlay.width = canvas.width; overlay.height = canvas.height;
    }
  };
  const place = (target) => {
    camera.position.set(
      target.x + orbit.dist * Math.cos(orbit.el) * Math.sin(orbit.az),
      target.y + orbit.dist * Math.sin(orbit.el),
      target.z + orbit.dist * Math.cos(orbit.el) * Math.cos(orbit.az));
    camera.lookAt(target);
  };
  return { renderer, scene, camera, resize, place };
}

const label = (ctx, x, y, text, color, side) => {
  ctx.font = `${12 * devicePixelRatio}px "Segoe UI",sans-serif`;
  const w = ctx.measureText(text).width + 14 * devicePixelRatio, h = 22 * devicePixelRatio;
  const bx = side === 'left' ? x : x - w;
  ctx.fillStyle = '#0b1118cc'; ctx.strokeStyle = color; ctx.lineWidth = 1.5 * devicePixelRatio;
  ctx.beginPath(); ctx.roundRect(bx, y - h / 2, w, h, 5 * devicePixelRatio); ctx.fill(); ctx.stroke();
  ctx.fillStyle = '#e6edf5'; ctx.textBaseline = 'middle'; ctx.fillText(text, bx + 7 * devicePixelRatio, y);
  return { edgeX: side === 'left' ? bx + w : bx, y };
};

/** Escolhe lado e altura das legendas pela posição das peças na tela, sem as linhas se cruzarem.
 *  itens: [{ ax, ay, w }] (ponto na peça e largura da caixa). Devolve cópias com side e y. */
export function posicionarLegendas(itens, W, H, margem) {
  const porX = [...itens].sort((a, b) => a.ax - b.ax);
  const meio = Math.ceil(porX.length / 2);
  const out = [];
  for (const [side, lista] of [['left', porX.slice(0, meio)], ['right', porX.slice(meio)]]) {
    lista.sort((a, b) => a.ay - b.ay);
    const col = lista.map((it, i) => ({ ...it, side, y: H * (lista.length > 1 ? 0.1 + (0.8 * i) / (lista.length - 1) : 0.5) }));
    const x = (l) => (side === 'left' ? margem + l.w : W - margem - l.w);
    const giro = (px, py, qx, qy, rx, ry) => (qx - px) * (ry - py) - (qy - py) * (rx - px);
    const cruzam = (a, b) => giro(x(a), a.y, a.ax, a.ay, x(b), b.y) * giro(x(a), a.y, a.ax, a.ay, b.ax, b.ay) < 0
      && giro(x(b), b.y, b.ax, b.ay, x(a), a.y) * giro(x(b), b.y, b.ax, b.ay, a.ax, a.ay) < 0;
    for (let volta = 0, mudou = true; mudou && volta < 20; volta++) { // troca as alturas de cada par que se cruza
      mudou = false;
      for (let i = 0; i < col.length; i++) for (let j = i + 1; j < col.length; j++) {
        if (cruzam(col[i], col[j])) { [col[i].y, col[j].y] = [col[j].y, col[i].y]; mudou = true; }
      }
    }
    out.push(...col);
  }
  return out;
}

/** Vista de perto do módulo, com rótulos como no desenho de referência. */
export function createModuleView(canvas, overlay) {
  const orbit = { az: 2.45, el: 0.33, dist: 1.6, min: 0.7, max: 3.5 };
  const v = makeViewer(canvas, overlay, orbit);
  const mod = buildModule();
  v.scene.add(mod.root);
  const floor = new THREE.Mesh(new THREE.CircleGeometry(0.75, 48).rotateX(-Math.PI / 2), new THREE.MeshStandardMaterial({ color: 0x232c38, roughness: 1 }));
  floor.position.y = -0.002; v.scene.add(floor);
  const ctx = overlay.getContext('2d');
  const tmp = new THREE.Vector3(), eixoY = new THREE.Vector3(0, 1, 0);
  // [ponto, texto, drive que dá a cor]; o lado e a altura de cada legenda saem da posição da peça na tela. BG, BS e MA seguem a legenda do conjunto real.
  const slotsSimples = [
    ['gear', () => 'Engrenagem de direção', 'neutral'], ['steerMotor', () => 'Motor de direção', 'steering'],
    ['wheel', () => 'Roda de tração', 'neutral'], ['limit', () => 'BG: fins de curso direito e esquerdo', 'neutral'],
    ['sensor', () => 'BS: encoder de direção', 'neutral'], ['tractionMotor', () => 'MA: motor de tração', 'traction'],
  ];
  const slotsReais = [
    ['bgE', () => 'BG: fim de curso esquerdo', 'neutral'], ['motorDir', () => 'Motor de direção', 'steering'],
    ['wheel', () => 'Roda de tração', 'neutral'], ['bgD', () => 'BG: fim de curso direito', 'neutral'],
    ['gear', () => 'Engrenagem de direção', 'neutral'], ['bs', () => 'BS: encoder de direção', 'neutral'],
    ['ma', () => 'MA: motor de tração, encoder interno', 'traction'],
  ];
  // pontos no referencial do conjunto real, em metros (lidos do CAD motor.glb). Motor de direção: posição marcada pelo usuário.
  // Esquerdo/direito dos fins de curso: definidos pelo usuário (26/12/2026), na vista inicial (câmera do lado dos pinos).
  const pontosReais = { gear: [0.11, 0.265, 0], motorDir: [-0.095, 0.15, -0.125], bs: [-0.095, 0.185, 0.12], wheel: [0.03, 0.012, 0.03], bgE: [0.023, 0.21, -0.087], bgD: [-0.023, 0.21, -0.087], ma: [0, 0.1, 0.2] };
  let real = null; // conjunto real (nó ESA_Motor do modelo leve), quando carregado
  const qz = new THREE.Quaternion(), eixoZ = new THREE.Vector3(0, 0, 1);
  return {
    /** Troca o desenho simplificado pelo conjunto real (nó ESA_Motor, em mm). */
    usarModelo(grupo) {
      if (real) v.scene.remove(real.root);
      grupo.scale.setScalar(0.001);
      v.scene.add(grupo); mod.root.visible = false;
      const luz = new THREE.DirectionalLight(0xffffff, 0.6); luz.position.set(-1, 2, -3); v.scene.add(luz); // ilumina o lado dos fins de curso
      const roda = grupo.getObjectByName('ESA_Motor_Roda');
      if (roda) { const marca = new THREE.Mesh(new THREE.BoxGeometry(45, 14, 64), mat(C.dark)); marca.position.set(72, 0, 0); roda.add(marca); }
      real = { root: grupo, roda, q0: roda && roda.quaternion.clone() };
      Object.assign(orbit, { az: 3.0, el: 0.14, dist: 1.0, min: 0.45, max: 3 });
    },
    render({ angleDeg, rollRad, colors, names }) {
      v.resize();
      mod.update(angleDeg, rollRad);
      if (real) {
        real.root.rotation.y = (angleDeg * Math.PI) / 180;
        if (real.roda) real.roda.quaternion.copy(real.q0).multiply(qz.setFromAxisAngle(eixoZ, -rollRad));
        real.root.updateMatrixWorld();
      }
      v.place(new THREE.Vector3(0, real ? 0.14 : 0.2, 0));
      v.renderer.render(v.scene, v.camera);
      const W = overlay.width, H = overlay.height;
      ctx.clearRect(0, 0, W, H);
      const dpr = devicePixelRatio, margem = 10 * dpr;
      ctx.font = `${12 * dpr}px "Segoe UI",sans-serif`; // mesma fonte de label(), para medir a largura
      const itens = (real ? slotsReais : slotsSimples).map(([key, textFn, who]) => {
        const text = textFn(names);
        if (real) tmp.set(...pontosReais[key]).applyAxisAngle(eixoY, real.root.rotation.y); else mod.rig.localToWorld(tmp.set(...mod.anchors[key]));
        const p = tmp.project(v.camera);
        const acionado = (key === 'bgE' && angleDeg > 90.5) || (key === 'bgD' && angleDeg < -90.5); // fim de curso acionado
        return { text: acionado ? text + ' (acionado)' : text, color: acionado ? '#ff5c5c' : who === 'neutral' ? '#7fdcff' : colors[who], ax: ((p.x + 1) / 2) * W, ay: ((1 - p.y) / 2) * H, w: ctx.measureText(acionado ? text + ' (acionado)' : text).width + 14 * dpr };
      });
      for (const l of posicionarLegendas(itens, W, H, margem)) {
        const borda = label(ctx, l.side === 'left' ? margem : W - margem, l.y, l.text, l.color, l.side);
        ctx.strokeStyle = l.color; ctx.lineWidth = 1.5 * dpr;
        ctx.beginPath(); ctx.moveTo(borda.edgeX, borda.y); ctx.lineTo(l.ax, l.ay); ctx.stroke();
        ctx.fillStyle = l.color; ctx.beginPath(); ctx.arc(l.ax, l.ay, 3.5 * dpr, 0, 7); ctx.fill();
      }
    },
  };
}

/** Chassi transparente (estilo "raio-X") andando no piso. */
export function createChassisView(canvas, overlay) {
  const orbit = { az: 0.9, el: 0.5, dist: 2.7, min: 1.2, max: 9 };
  const v = makeViewer(canvas, overlay, orbit);
  const grid = new THREE.GridHelper(40, 40, 0x2a3646, 0x1b2430); v.scene.add(grid);
  const vehicle = new THREE.Group(); v.scene.add(vehicle); // origem = centro do corpo; frente = +X
  let cfgKey = '';
  let mods = [];
  const body = new THREE.Group(); vehicle.add(body);
  let real = null; // modelo real (CAD leve), quando carregado
  const line = (w, h, d, x, y, z, color = C.cyan) => {
    const g = new THREE.BoxGeometry(w, h, d);
    const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 0.07, depthWrite: false }));
    const e = new THREE.LineSegments(new THREE.EdgesGeometry(g), new THREE.LineBasicMaterial({ color }));
    const gr = new THREE.Group(); gr.add(m, e); gr.position.set(x, y, z); body.add(gr); return gr;
  };
  const rebuild = (cfg) => {
    body.clear(); mods = [];
    const half = cfg.moduleSpacingM / 2;
    line(cfg.bodyLengthM, 0.22, cfg.bodyWidthM, 0, 0.62, 0);
    line(cfg.bodyLengthM * 0.55, 0.1, cfg.bodyWidthM * 0.7, 0, 0.62, 0);
    line(0.4, 0.12, 0.3, 0, 0.6, 0, 0x7fdcff);
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) { // varreduras de segurança amarelas nos cantos, como na referência
      const sc = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.1, 0.12), mat(C.yellow)); sc.position.set(sx * (cfg.bodyLengthM / 2 - 0.05), 0.6, sz * (cfg.bodyWidthM / 2 - 0.05)); body.add(sc);
    }
    for (const x of [half, -half]) { const m = buildModule(); m.root.position.set(x, 0, 0); body.add(m.root); mods.push(m); }
  };
  const trailGeo = new THREE.BufferGeometry();
  const MAXP = 800;
  trailGeo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(MAXP * 3), 3));
  const trailLine = new THREE.Line(trailGeo, new THREE.LineBasicMaterial({ color: 0x3b8bff })); trailLine.frustumCulled = false; v.scene.add(trailLine);
  const tmpC = new THREE.Vector3();
  const qz = new THREE.Quaternion(), eixoZ = new THREE.Vector3(0, 0, 1);
  return {
    /** Troca o chassi de caixas pelo modelo real (grupo lido de amr-leve.glb, em mm). Frente = +X do CAD (lado da CHAPA_FRONTAL). */
    usarModelo(grupo) {
      if (real) vehicle.remove(real.root);
      grupo.scale.setScalar(0.001);
      const root = new THREE.Group(); root.add(grupo); vehicle.add(root);
      const pega = (n) => grupo.getObjectByName(n);
      real = { root, dir: [pega('ESA_Direcao_Frente'), pega('ESA_Direcao_Tras')], roda: [pega('ESA_Roda_Frente'), pega('ESA_Roda_Tras')] };
      real.rodaQ0 = real.roda.map((r) => r && r.quaternion.clone());
      body.visible = false; orbit.dist = 4.8; orbit.min = 1.5; orbit.max = 14; orbit.el = 0.35; orbit.elMin = -1.4; // permite olhar por baixo
      const girando = new Set();
      real.dir.forEach((g) => g && g.traverse((o) => girando.add(o)));
      real.corpo = [];
      grupo.traverse((o) => { if (o.isMesh && !girando.has(o)) { o.material = o.material.clone(); real.corpo.push({ m: o.material, op: o.material.opacity, tr: o.material.transparent }); } });
      real.destaque = [];
      real.dir.forEach((g, i) => g && g.traverse((o) => { // cores de destaque (não são do CAD) só na vista transparente
        if (!o.isMesh) return;
        o.material = o.material.clone();
        real.destaque.push({ m: o.material, cor: o.material.color.getHex(), alvo: o.parent === real.roda[i] ? 0xff8a1f : C.blue });
      }));
      real.roda.forEach((r) => { // marca amarela (não existe no CAD) para enxergar a rolagem da roda lisa
        if (!r) return;
        const marca = new THREE.Mesh(new THREE.BoxGeometry(45, 14, 64), mat(C.yellow)); marca.position.set(80, 0, 5.7); r.add(marca);
      });
      return real.dir.every(Boolean) && real.roda.every(Boolean);
    },
    /** Deixa o corpo do modelo real quase transparente para ver rodas e direção. */
    raioX(ligado) {
      if (!real) return;
      for (const d of real.destaque) d.m.color.setHex(ligado ? d.alvo : d.cor);
      for (const c of real.corpo) { c.m.transparent = ligado || c.tr; c.m.opacity = ligado ? 0.02 : c.op; c.m.depthWrite = !ligado; c.m.needsUpdate = true; }
    },
    render({ pose, modules, cfg, trail }) {
      const key = [cfg.moduleSpacingM, cfg.bodyLengthM, cfg.bodyWidthM].join();
      if (key !== cfgKey) { cfgKey = key; rebuild(cfg); }
      v.resize();
      const cx = pose.x, cy = pose.y; // centro do corpo (mundo da simulação)
      vehicle.position.set(cx, 0, -cy); vehicle.rotation.y = pose.theta;
      mods.forEach((m, i) => m.update(modules[i].angleDeg, modules[i].rollRad));
      if (real) {
        real.dir.forEach((g, i) => { if (g) g.rotation.y = (modules[i].angleDeg * Math.PI) / 180; });
        real.roda.forEach((r, i) => { if (r) { r.quaternion.copy(real.rodaQ0[i]).multiply(qz.setFromAxisAngle(eixoZ, -modules[i].rollRad)); } });
      }
      grid.position.set(Math.round(cx), 0, Math.round(-cy));
      const n = Math.min(trail.length, MAXP); const arr = trailGeo.attributes.position.array;
      for (let i = 0; i < n; i++) { const p = trail[trail.length - n + i]; arr[i * 3] = p.x; arr[i * 3 + 1] = 0.005; arr[i * 3 + 2] = -p.y; }
      trailGeo.setDrawRange(0, n); trailGeo.attributes.position.needsUpdate = true;
      v.place(tmpC.set(cx, 0.3, -cy));
      v.renderer.render(v.scene, v.camera);
    },
  };
}
