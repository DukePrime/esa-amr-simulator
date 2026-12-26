// Desenhos 2D (vista de cima) do módulo de tração e direção. DESENHO SIMPLIFICADO:
// não é o modelo 3D real do AMR nem do drive MOONS.

import { AMR_TOPO, MODULO_TOPO } from './amr-topo.js';

// vista superior transparente, gerada do CAD (scripts/gera-vista-superior.mjs)
const amrTopo = typeof Image === 'undefined' ? null : Object.assign(new Image(), { src: AMR_TOPO.src });

const moduloTopo = typeof Image === 'undefined' ? null : Object.assign(new Image(), { src: MODULO_TOPO.src });

const COLORS = { bg: '#0e141b', grid: '#1d2836', body: '#243146', line: '#8fa1b5', wheel: '#33455f', tread: '#52688a', blue: '#4da3ff', green: '#3ddc84', red: '#ff5c5c', amber: '#f5b942' };
const stateColor = (s) => (s === 'OPERATION_ENABLED' ? COLORS.green : s === 'FAULT' ? COLORS.red : s === 'QUICK_STOP_ACTIVE' ? COLORS.amber : COLORS.line);

function badge(ctx, x, y, text, color) {
  ctx.font = '12px "Segoe UI",sans-serif';
  const w = ctx.measureText(text).width + 14;
  ctx.fillStyle = '#0b1118'; ctx.strokeStyle = color; ctx.lineWidth = 1.5;
  ctx.beginPath(); ctx.roundRect(x, y, w, 24, 6); ctx.fill(); ctx.stroke();
  ctx.fillStyle = color; ctx.textBaseline = 'middle'; ctx.fillText(text, x + 7, y + 12);
  ctx.textBaseline = 'alphabetic';
}

/** Roda ampliada: gira com o drive de direção e "rola" com o drive de tração. */
export function drawWheel(ctx, { angleDeg, rollRad, speedMps, wheelDiameterM, tractionState, steeringState, tractionRpm, names }) {
  const { width: W, height: H } = ctx.canvas;
  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = COLORS.bg; ctx.fillRect(0, 0, W, H);
  const cx = W / 2, cy = H / 2 - 18;
  const lado = 262, pxPerM = lado / MODULO_TOPO.ladoM; // módulo do CAD visto de cima
  const len = wheelDiameterM * pxPerM, wid = 0.058 * pxPerM;

  // referência fixa do veículo (frente = para cima)
  ctx.strokeStyle = COLORS.line; ctx.setLineDash([6, 5]); ctx.lineWidth = 1;
  ctx.beginPath(); ctx.moveTo(cx, cy + lado / 2 + 6); ctx.lineTo(cx, 20); ctx.stroke(); ctx.setLineDash([]);
  ctx.fillStyle = COLORS.line; ctx.font = '11px "Segoe UI",sans-serif'; ctx.textAlign = 'center';
  ctx.fillText('frente do veículo', cx, 14); ctx.textAlign = 'left';

  // arco do ângulo
  const a = (angleDeg * Math.PI) / 180;
  if (Math.abs(a) > 0.01) {
    ctx.strokeStyle = COLORS.blue; ctx.lineWidth = 2;
    ctx.beginPath(); ctx.arc(cx, cy, lado * 0.43, -Math.PI / 2, -Math.PI / 2 - a, a > 0); ctx.stroke();
  }

  // roda
  ctx.save(); ctx.translate(cx, cy); ctx.rotate(-a);
  if (moduloTopo && moduloTopo.complete && moduloTopo.naturalWidth) ctx.drawImage(moduloTopo, -lado / 2, -lado / 2, lado, lado);
  ctx.fillStyle = 'rgba(51,69,95,0.55)'; ctx.strokeStyle = stateColor(tractionState); ctx.lineWidth = 2.5;
  ctx.beginPath(); ctx.roundRect(-wid / 2, -len / 2, wid, len, 8); ctx.fill(); ctx.stroke();
  ctx.save(); ctx.beginPath(); ctx.roundRect(-wid / 2, -len / 2, wid, len, 8); ctx.clip();
  const gap = 14, off = (((rollRad * (len / 2)) % gap) + gap) % gap; // sentido de rolagem para frente = para cima
  ctx.strokeStyle = COLORS.tread; ctx.lineWidth = 3;
  for (let y = len / 2 + gap; y > -len / 2 - gap; y -= gap) { const yy = y - off; ctx.beginPath(); ctx.moveTo(-wid / 2, yy); ctx.lineTo(wid / 2, yy); ctx.stroke(); }
  ctx.restore();
  // seta de deslocamento
  const arrow = Math.max(-1, Math.min(1, speedMps / 1.5)) * 70;
  if (Math.abs(arrow) > 2) {
    ctx.strokeStyle = COLORS.green; ctx.fillStyle = COLORS.green; ctx.lineWidth = 4;
    ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(0, -arrow); ctx.stroke();
    const d = arrow > 0 ? 1 : -1;
    ctx.beginPath(); ctx.moveTo(-9, -arrow + 12 * d); ctx.lineTo(9, -arrow + 12 * d); ctx.lineTo(0, -arrow - 4 * d); ctx.closePath(); ctx.fill();
  }
  ctx.restore();

  // eixo de giro
  ctx.fillStyle = '#0b1118'; ctx.strokeStyle = stateColor(steeringState); ctx.lineWidth = 2.5;
  ctx.beginPath(); ctx.arc(cx, cy, 8, 0, 7); ctx.fill(); ctx.stroke();

  badge(ctx, 10, H - 64, `Direção (${names.steering}): ${angleDeg.toFixed(1)}°`, stateColor(steeringState));
  badge(ctx, 10, H - 34, `Tração (${names.traction}): ${tractionRpm} rpm · ${speedMps.toFixed(2)} m/s`, stateColor(tractionState));
}

/** Piso: o AMR com dois módulos anda conforme os quatro drives. `pose` é o centro do corpo. */
export function drawFloor(ctx, { pose, modules, cfg, trail, slip, pxPorMetro = 100 }) {
  const { width: W, height: H } = ctx.canvas;
  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = COLORS.bg; ctx.fillRect(0, 0, W, H);
  const S = pxPorMetro;
  const half = cfg.moduleSpacingM / 2;
  const cxw = pose.x, cyw = pose.y;
  const X = (x) => W / 2 + (x - cxw) * S, Y = (y) => H / 2 - (y - cyw) * S;

  ctx.strokeStyle = COLORS.grid; ctx.lineWidth = 1; ctx.font = '10px "Segoe UI",sans-serif'; ctx.fillStyle = '#51627a';
  for (let gx = Math.floor(cxw - W / 2 / S); gx <= Math.ceil(cxw + W / 2 / S); gx++) { ctx.beginPath(); ctx.moveTo(X(gx), 0); ctx.lineTo(X(gx), H); ctx.stroke(); if (gx % 2 === 0) ctx.fillText(gx + ' m', X(gx) + 2, H - 4); }
  for (let gy = Math.floor(cyw - H / 2 / S); gy <= Math.ceil(cyw + H / 2 / S); gy++) { ctx.beginPath(); ctx.moveTo(0, Y(gy)); ctx.lineTo(W, Y(gy)); ctx.stroke(); }

  if (trail.length > 1) {
    ctx.strokeStyle = '#3b5f8f'; ctx.lineWidth = 2; ctx.beginPath();
    trail.forEach((p, i) => (i ? ctx.lineTo(X(p.x), Y(p.y)) : ctx.moveTo(X(p.x), Y(p.y))));
    ctx.stroke();
  }

  ctx.save(); ctx.translate(X(cxw), Y(cyw)); ctx.rotate(-pose.theta);
  if (amrTopo && amrTopo.complete && amrTopo.naturalWidth) {
    const { wM, hM, cxM, cyM } = AMR_TOPO;
    ctx.drawImage(amrTopo, (cxM - wM / 2) * S, (-cyM - hM / 2) * S, wM * S, hM * S);
  } else {
    const L = cfg.bodyLengthM * S, B = cfg.bodyWidthM * S;
    ctx.fillStyle = COLORS.body; ctx.strokeStyle = COLORS.line; ctx.lineWidth = 2;
    ctx.beginPath(); ctx.roundRect(-L / 2, -B / 2, L, B, 8); ctx.fill(); ctx.stroke();
  }
  // rodas em movimento por cima do desenho: posição e ângulo vêm dos drives de direção
  const comp = cfg.wheelDiameterM * S, larg = 0.075 * S;
  modules.forEach((m, i) => {
    const x = (i === 0 ? half : -half) * S, cor = i === 0 ? COLORS.blue : '#b78bff';
    ctx.save(); ctx.translate(x, 0);
    ctx.strokeStyle = cor; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.arc(0, 0, comp * 0.72, 0, 7); ctx.stroke();
    ctx.rotate(-(m.angleDeg * Math.PI) / 180);
    ctx.fillStyle = cor; ctx.beginPath(); ctx.roundRect(-comp / 2, -larg / 2, comp, larg, larg / 3); ctx.fill();
    ctx.restore();
    ctx.fillStyle = '#e6edf5'; ctx.font = 'bold 12px "Segoe UI",sans-serif'; ctx.fillText(String(i + 1), x - 3, -comp * 0.72 - 5);
  });
  const frente = (AMR_TOPO.cxM + AMR_TOPO.wM / 2) * S;
  ctx.fillStyle = COLORS.green; ctx.beginPath(); ctx.moveTo(frente + 14, 0); ctx.lineTo(frente + 2, -7); ctx.lineTo(frente + 2, 7); ctx.closePath(); ctx.fill();
  ctx.restore();

  ctx.fillStyle = '#8fa1b5'; ctx.font = '11px "Segoe UI",sans-serif';
  ctx.fillText(`x ${pose.x.toFixed(2)} m · y ${pose.y.toFixed(2)} m · rumo ${((pose.theta * 180) / Math.PI).toFixed(0)}°`, 10, 16);
  if (slip > 0.05) { ctx.fillStyle = COLORS.amber; ctx.fillText(`arraste das rodas: ${slip.toFixed(2)} m/s (as rodas discordam)`, 10, 32); }
}
