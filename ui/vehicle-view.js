// Desenhos 2D (vista de cima): o AMR vem de uma imagem gerada do CAD reduzido; as rodas são desenhadas por cima.

import { AMR_TOPO } from './amr-topo.js';

// vista superior transparente, gerada do CAD (scripts/gera-vista-superior.mjs)
const amrTopo = typeof Image === 'undefined' ? null : Object.assign(new Image(), { src: AMR_TOPO.src });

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

// AMR visto de cima (imagem do CAD) com as rodas dos dois módulos em movimento. Origem = centro do veículo, frente = +x.
function desenhaAmr(ctx, S, modules, cfg, giro = 0) { // giro: rotação já aplicada ao contexto, para o número do módulo ficar em pé
  const half = cfg.moduleSpacingM / 2;
  if (amrTopo && amrTopo.complete && amrTopo.naturalWidth) {
    const { wM, hM, cxM, cyM } = AMR_TOPO;
    ctx.drawImage(amrTopo, (cxM - wM / 2) * S, (-cyM - hM / 2) * S, wM * S, hM * S);
  } else {
    const L = cfg.bodyLengthM * S, B = cfg.bodyWidthM * S;
    ctx.fillStyle = COLORS.body; ctx.strokeStyle = COLORS.line; ctx.lineWidth = 2;
    ctx.beginPath(); ctx.roundRect(-L / 2, -B / 2, L, B, 8); ctx.fill(); ctx.stroke();
  }
  const comp = cfg.wheelDiameterM * S, larg = 0.075 * S;
  modules.forEach((m, i) => {
    const x = (i === 0 ? half : -half) * S, cor = i === 0 ? COLORS.blue : '#b78bff';
    ctx.save(); ctx.translate(x, 0);
    ctx.strokeStyle = cor; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.arc(0, 0, comp * 0.72, 0, 7); ctx.stroke();
    ctx.rotate(-(m.angleDeg * Math.PI) / 180);
    ctx.fillStyle = cor; ctx.beginPath(); ctx.roundRect(-comp / 2, -larg / 2, comp, larg, larg / 3); ctx.fill();
    ctx.restore();
    ctx.fillStyle = '#e6edf5'; ctx.font = 'bold 12px "Segoe UI",sans-serif'; ctx.save(); ctx.translate(x, 0); ctx.rotate(-giro); // número em pé, acima do aro (no referencial da tela)
    ctx.fillText(String(i + 1), -3, -comp * 0.72 - 5); ctx.restore();
  });
}

/** Vista superior fixa (frente para cima): ângulo e velocidade de cada módulo. */
export function drawTop(ctx, { modules, cfg }) {
  const { width: W, height: H } = ctx.canvas;
  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = COLORS.bg; ctx.fillRect(0, 0, W, H);
  const S = (H - 100) / AMR_TOPO.wM, cy = (H - 100) / 2 + 24; // espaço em cima para o texto e embaixo para os valores
  ctx.fillStyle = COLORS.line; ctx.font = '11px "Segoe UI",sans-serif'; ctx.textAlign = 'center';
  ctx.fillText('↑ frente do veículo', W / 2, 16); ctx.textAlign = 'left';
  ctx.save(); ctx.translate(W / 2, cy); ctx.rotate(-Math.PI / 2);
  desenhaAmr(ctx, S, modules, cfg, -Math.PI / 2);
  // seta de deslocamento de cada roda, no sentido em que ela empurra o veículo
  modules.forEach((m, i) => {
    const v = Math.max(-1, Math.min(1, m.speedMps / 0.5)) * 62;
    if (Math.abs(v) < 3) return;
    ctx.save(); ctx.translate((i === 0 ? 1 : -1) * (cfg.moduleSpacingM / 2) * S, 0); ctx.rotate(-(m.angleDeg * Math.PI) / 180);
    const d = Math.sign(v);
    ctx.strokeStyle = COLORS.green; ctx.fillStyle = COLORS.green; ctx.lineWidth = 3;
    ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(v, 0); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(v - 9 * d, -7); ctx.lineTo(v + 3 * d, 0); ctx.lineTo(v - 9 * d, 7); ctx.closePath(); ctx.fill();
    ctx.restore();
  });
  ctx.restore();
  modules.forEach((m, i) => {
    badge(ctx, 10, H - 64 + i * 30, `Módulo ${i + 1} (${i ? 'traseiro' : 'dianteiro'}): ${m.angleDeg.toFixed(1)}° · ${m.speedMps.toFixed(2)} m/s`, stateColor(m.state));
  });
}

/** Piso: o AMR com dois módulos anda conforme os quatro drives. `pose` é o centro do corpo. */
export function drawFloor(ctx, { pose, modules, cfg, trail, slip, pxPorMetro = 100 }) {
  const { width: W, height: H } = ctx.canvas;
  ctx.clearRect(0, 0, W, H);
  ctx.fillStyle = COLORS.bg; ctx.fillRect(0, 0, W, H);
  const S = pxPorMetro;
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
  desenhaAmr(ctx, S, modules, cfg);
  const frente = (AMR_TOPO.cxM + AMR_TOPO.wM / 2) * S;
  ctx.fillStyle = COLORS.green; ctx.beginPath(); ctx.moveTo(frente + 14, 0); ctx.lineTo(frente + 2, -7); ctx.lineTo(frente + 2, 7); ctx.closePath(); ctx.fill();
  ctx.restore();

  ctx.fillStyle = '#8fa1b5'; ctx.font = '11px "Segoe UI",sans-serif';
  ctx.fillText(`x ${pose.x.toFixed(2)} m · y ${pose.y.toFixed(2)} m · rumo ${((pose.theta * 180) / Math.PI).toFixed(0)}°`, 10, 16);
  if (slip > 0.05) { ctx.fillStyle = COLORS.amber; ctx.fillText(`arraste das rodas: ${slip.toFixed(2)} m/s (as rodas discordam)`, 10, 32); }
}
