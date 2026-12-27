// Lista a caixa (bbox, mm, referencial do glb) de pecas por nome. Uso: node posicoes_glb.js <arquivo.glb> <regex> [saida.json]
// So le o glb; derivado do CAD, nao vai ao git (a saida em dados/ traz so coordenadas das pecas de energia).
const fs = require("fs");
const [,, inp, rx, out] = process.argv;
const b = fs.readFileSync(inp), jl = b.readUInt32LE(12), j = JSON.parse(b.slice(20, 20 + jl).toString());
const mul = (a, c) => { const r = new Array(16).fill(0); for (let i = 0; i < 4; i++) for (let k = 0; k < 4; k++) for (let m = 0; m < 4; m++) r[k * 4 + i] += a[m * 4 + i] * c[k * 4 + m]; return r; };
function loc(n) {
  if (n.matrix) return n.matrix;
  const t = n.translation || [0, 0, 0], [x, y, z, w] = n.rotation || [0, 0, 0, 1], s = n.scale || [1, 1, 1];
  return [(1 - 2 * (y * y + z * z)) * s[0], 2 * (x * y + z * w) * s[0], 2 * (x * z - y * w) * s[0], 0,
    2 * (x * y - z * w) * s[1], (1 - 2 * (x * x + z * z)) * s[1], 2 * (y * z + x * w) * s[1], 0,
    2 * (x * z + y * w) * s[2], 2 * (y * z - x * w) * s[2], (1 - 2 * (x * x + y * y)) * s[2], 0, t[0], t[1], t[2], 1];
}
const box = new Array(j.nodes.length).fill(null);
function tr(m, p) { return [m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12], m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13], m[2] * p[0] + m[6] * p[1] + m[10] * p[2] + m[14]]; }
function ext(i, bb, p) { if (!bb[i]) bb[i] = { mn: [...p], mx: [...p] }; for (let a = 0; a < 3; a++) { bb[i].mn[a] = Math.min(bb[i].mn[a], p[a]); bb[i].mx[a] = Math.max(bb[i].mx[a], p[a]); } }
function walk(i, pm) {
  const n = j.nodes[i], m = mul(pm, loc(n)); let bb = null;
  if (n.mesh !== undefined) for (const pr of j.meshes[n.mesh].primitives) {
    const a = j.accessors[pr.attributes.POSITION]; if (!a.min) continue;
    for (const x of [a.min[0], a.max[0]]) for (const y of [a.min[1], a.max[1]]) for (const z of [a.min[2], a.max[2]]) { const p = tr(m, [x, y, z]); if (!bb) bb = { mn: [...p], mx: [...p] }; for (let k = 0; k < 3; k++) { bb.mn[k] = Math.min(bb.mn[k], p[k]); bb.mx[k] = Math.max(bb.mx[k], p[k]); } }
  }
  for (const c of n.children || []) { const cb = walk(c, m); if (cb) { if (!bb) bb = { mn: [...cb.mn], mx: [...cb.mx] }; for (let k = 0; k < 3; k++) { bb.mn[k] = Math.min(bb.mn[k], cb.mn[k]); bb.mx[k] = Math.max(bb.mx[k], cb.mx[k]); } } }
  box[i] = bb; return bb;
}
const I = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
for (const r of j.scenes[j.scene || 0].nodes) walk(r, I);
const re = new RegExp(rx, "i"), res = [];
j.nodes.forEach((n, i) => { if (re.test(n.name || "") && box[i]) { const { mn, mx } = box[i]; res.push({ no: i, nome: n.name, centro: mn.map((v, k) => Math.round((v + mx[k]) / 2)), tamanho: mn.map((v, k) => Math.round(mx[k] - v)) }); } });
if (out) fs.writeFileSync(out, JSON.stringify(res, null, 1)); else res.forEach(r => console.log(r.nome, "| c=" + r.centro, "| t=" + r.tamanho));
