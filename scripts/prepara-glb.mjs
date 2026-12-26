// Gera o modelo 3D leve (ui/modelo/amr-leve.glb) a partir do GLB real do AMR (CAD exportado, ~70 MB).
// Uso: node scripts/prepara-glb.mjs "<caminho do GLB real>" [saida.glb]
// Requer (fora do package.json do projeto): npm i --no-save @gltf-transform/core meshoptimizer
// O que faz: remove parafusos/arruelas, adesivos e o pedestal do carregador; separa os conjuntos que giram
// com a direção (abaixo da placa-base de cada módulo) e o rotor da roda; simplifica as malhas; grava sem normais
// (a vista usa sombreamento chapado). É uma HIPÓTESE de agrupamento: o CAD é plano, sem grupos de roda/direção.
import { NodeIO } from '@gltf-transform/core';
import { MeshoptSimplifier } from 'meshoptimizer';

const [, , entrada, saida = 'ui/modelo/amr-leve.glb'] = process.argv;
if (!entrada) { console.error('Uso: node scripts/prepara-glb.mjs "<GLB real>" [saida.glb]'); process.exit(1); }
const RAZAO = Number(process.env.RAZAO || 0.08);
const ERRO = Number(process.env.ERRO || 0.05);
const MODULO_X = 735; // centro da placa-base P015455 de cada módulo (mm, no CAD)
const mul = (a, b) => { const o = new Array(16).fill(0); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++) o[c * 4 + r] += a[k * 4 + r] * b[c * 4 + k]; return o; };

await MeshoptSimplifier.ready;
const doc = await new NodeIO().read(entrada);
const root = doc.getRoot();
const cena = root.listScenes()[0];

function bboxMundo(n) {
  const m = n.getWorldMatrix(); const lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
  for (const p of n.getMesh().listPrimitives()) {
    const a = p.getAttribute('POSITION'); const mn = a.getMin([]), mx = a.getMax([]);
    for (let i = 0; i < 8; i++) {
      const v = [i & 1 ? mx[0] : mn[0], i & 2 ? mx[1] : mn[1], i & 4 ? mx[2] : mn[2]];
      for (let d = 0; d < 3; d++) { const w = m[d] * v[0] + m[4 + d] * v[1] + m[8 + d] * v[2] + m[12 + d]; lo[d] = Math.min(lo[d], w); hi[d] = Math.max(hi[d], w); }
    }
  }
  return { lo, hi, diag: Math.hypot(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]) };
}

const FORA = /PARAF|ARRUELA|PORCA|PRISIONEIRO|REBITE|PINO_GUIA|^SEXT|CHUMBADOR|PEDESTAL|CARREGADOR|TOMADA|PLUG_|^Terminal|^P0096|^P01600|^P01602|^P0161(27|28|29|30|31)|^P016(218|219|220)|Adesivo|^\d{5}_-_|PLACA_DE_DADOS|CABO_|CONECTOR|Cópia_de/i;
const nos = root.listNodes().filter((n) => n.getMesh());
let removidos = 0;
const mantidos = [];
for (const n of nos) {
  const b = bboxMundo(n);
  if (FORA.test(n.getName()) || b.diag < 25 || b.hi[1] > 1300) { n.dispose(); removidos++; continue; }
  mantidos.push({ n, b });
}
console.log('malhas mantidas', mantidos.length, 'removidas', removidos);

// ---- grupos de direção: tudo abaixo da placa-base (y < 281 mm) dentro de 260 mm do centro de cada módulo
const grupos = { Frente: [], Tras: [] };
for (const { n, b } of mantidos) {
  const cx = (b.lo[0] + b.hi[0]) / 2, cz = (b.lo[2] + b.hi[2]) / 2, cy = (b.lo[1] + b.hi[1]) / 2;
  if (Math.abs(cz) < 260 && cy < 273 && b.hi[1] <= 281 && !/RODIZIO|BASE_TRAÇÃO_DIREÇÃO/.test(n.getName())) {
    if (Math.abs(cx - MODULO_X) < 260) grupos.Frente.push(n);
    else if (Math.abs(cx + MODULO_X) < 260) grupos.Tras.push(n);
  }
}
console.log('direção frente', grupos.Frente.length, 'trás', grupos.Tras.length);

const raiz = doc.createNode('ESA_AMR'); cena.addChild(raiz);
for (const { n } of mantidos) if (!grupos.Frente.includes(n) && !grupos.Tras.includes(n)) { const m = n.getWorldMatrix(); raiz.addChild(n); n.setMatrix(m); }
const gDir = {};
for (const [nome, lista] of Object.entries(grupos)) {
  const g = doc.createNode('ESA_Direcao_' + nome); const cx = nome === 'Frente' ? MODULO_X : -MODULO_X;
  g.setTranslation([cx, 0, 0]); raiz.addChild(g); gDir[nome] = g;
  for (const n of lista) { const m = n.getWorldMatrix(); m[12] -= cx; g.addChild(n); n.setMatrix(m); }
}

// ---- separa o rotor da roda do TZ08 (componentes redondos e coaxiais em torno de local (21,18))
function componentes(prim) {
  const P = prim.getAttribute('POSITION').getArray(), I = prim.getIndices().getArray(), cnt = prim.getAttribute('POSITION').getCount();
  const mapa = new Map(), rep = new Int32Array(cnt);
  for (let i = 0; i < cnt; i++) { const k = `${Math.round(P[3 * i] * 100)},${Math.round(P[3 * i + 1] * 100)},${Math.round(P[3 * i + 2] * 100)}`; if (!mapa.has(k)) mapa.set(k, i); rep[i] = mapa.get(k); }
  const pai = new Int32Array(cnt).map((_, i) => i); const achar = (a) => { while (pai[a] !== a) { pai[a] = pai[pai[a]]; a = pai[a]; } return a; };
  for (let t = 0; t < I.length; t += 3) { const a = achar(rep[I[t]]); pai[achar(rep[I[t + 1]])] = a; pai[achar(rep[I[t + 2]])] = a; }
  const cs = new Map();
  for (let t = 0; t < I.length; t += 3) {
    const r = achar(rep[I[t]]); let c = cs.get(r); if (!c) { c = { tris: [], lo: [1e9, 1e9, 1e9], hi: [-1e9, -1e9, -1e9] }; cs.set(r, c); }
    c.tris.push(t); for (let k = 0; k < 3; k++) { const v = I[t + k]; for (let d = 0; d < 3; d++) { c.lo[d] = Math.min(c.lo[d], P[3 * v + d]); c.hi[d] = Math.max(c.hi[d], P[3 * v + d]); } }
  }
  return [...cs.values()];
}
const rotores = {};
for (const [nome, g] of Object.entries(gDir)) {
  const tz = g.listChildren().find((c) => c.getName().startsWith('TZ08'));
  if (!tz) { console.warn('TZ08 não achado em', nome); continue; }
  const prim = tz.getMesh().listPrimitives()[0];
  const cs = componentes(prim);
  const sel = cs.filter((c) => { const sx = c.hi[0] - c.lo[0], sy = c.hi[1] - c.lo[1]; const ex = (c.lo[0] + c.hi[0]) / 2, ey = (c.lo[1] + c.hi[1]) / 2; return Math.abs(sx - sy) < 8 && sx > 60 && Math.hypot(ex - 21, ey - 18.3) < 3.5; });
  console.log(nome, 'rotor: componentes', sel.length, 'de', cs.length, 'triângulos', sel.reduce((s, c) => s + c.tris.length, 0));
  const piv = [21.7, 18.5, 0];
  const P = prim.getAttribute('POSITION').getArray(), I = prim.getIndices().getArray(); const mat = prim.getMaterial();
  const emRotor = new Set(); for (const c of sel) for (const t of c.tris) emRotor.add(t);
  const faz = (pred, deslocar) => {
    const idx = []; for (let t = 0; t < I.length; t += 3) if (pred(t)) idx.push(I[t], I[t + 1], I[t + 2]);
    const novo = new Map(); const pos = []; const ind = new Uint32Array(idx.length);
    idx.forEach((v, i) => { let k = novo.get(v); if (k === undefined) { k = novo.size; novo.set(v, k); pos.push(P[3 * v] - deslocar[0], P[3 * v + 1] - deslocar[1], P[3 * v + 2] - deslocar[2]); } ind[i] = k; });
    const p = doc.createPrimitive().setAttribute('POSITION', doc.createAccessor().setType('VEC3').setArray(new Float32Array(pos))).setIndices(doc.createAccessor().setType('SCALAR').setArray(ind));
    if (mat) p.setMaterial(mat); return doc.createMesh(tz.getName() + '_m').addPrimitive(p);
  };
  const mRotor = faz((t) => emRotor.has(t), piv), mResto = faz((t) => !emRotor.has(t), [0, 0, 0]);
  const M = tz.getMatrix();
  tz.setMesh(mResto);
  const r = doc.createNode('ESA_Roda_' + nome).setMesh(mRotor); g.addChild(r);
  r.setMatrix(mul(M, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, piv[0], piv[1], piv[2], 1]));
  rotores[nome] = { eixoZMundo: M[10] };
}

// ---- simplifica cada primitiva (soldando por posição) e grava só POSITION + índices
let antes = 0, depois = 0;
for (const mesh of root.listMeshes()) {
  for (const prim of mesh.listPrimitives()) {
    const P = prim.getAttribute('POSITION').getArray(), I = prim.getIndices().getArray(), cnt = prim.getAttribute('POSITION').getCount();
    const mapa = new Map(), rep = new Uint32Array(cnt);
    for (let i = 0; i < cnt; i++) { const k = `${Math.round(P[3 * i] * 50)},${Math.round(P[3 * i + 1] * 50)},${Math.round(P[3 * i + 2] * 50)}`; if (!mapa.has(k)) mapa.set(k, i); rep[i] = mapa.get(k); }
    let ind = new Uint32Array(I.length); let n = 0;
    for (let t = 0; t < I.length; t += 3) { const a = rep[I[t]], b = rep[I[t + 1]], c = rep[I[t + 2]]; if (a !== b && b !== c && a !== c) { ind[n++] = a; ind[n++] = b; ind[n++] = c; } }
    ind = ind.slice(0, n); antes += n / 3;
    const alvo = Math.max(60 * 3, Math.floor(n * RAZAO / 3) * 3);
    if (n > 600 * 3) { const [s] = MeshoptSimplifier.simplify(ind, P, 3, alvo, ERRO, ['Sparse']); ind = s; }
    depois += ind.length / 3;
    const novo = new Map(); const pos = []; const fim = ind.length > 0 ? new Uint32Array(ind.length) : new Uint32Array(0);
    for (let i = 0; i < ind.length; i++) { const v = ind[i]; let k = novo.get(v); if (k === undefined) { k = novo.size; novo.set(v, k); pos.push(P[3 * v], P[3 * v + 1], P[3 * v + 2]); } fim[i] = k; }
    prim.getAttribute('POSITION').setArray(new Float32Array(pos));
    for (const sem of prim.listSemantics()) if (sem !== 'POSITION') prim.setAttribute(sem, null);
    prim.getIndices().setArray(novo.size < 65536 ? new Uint16Array(fim) : fim);
  }
}
for (const t of root.listTextures()) t.dispose();
for (const m of root.listMaterials()) { m.setBaseColorTexture(null); m.setNormalTexture?.(null); m.setEmissiveTexture?.(null); m.setOcclusionTexture?.(null); m.setMetallicRoughnessTexture?.(null); }
for (const n of root.listNodes()) if (!n.getMesh() && n.listChildren().length === 0 && !n.getName().startsWith('ESA_')) n.dispose();
for (const m of root.listMeshes()) if (m.listParents().filter((p) => p.propertyType === 'Node').length === 0) m.dispose();
for (const a of root.listAccessors()) if (a.listParents().filter((p) => p.propertyType !== 'Root').length === 0) a.dispose();
console.log('triângulos', Math.round(antes), '->', Math.round(depois));
await new NodeIO().write(saida, doc);
console.log('gravado', saida, JSON.stringify(rotores));
