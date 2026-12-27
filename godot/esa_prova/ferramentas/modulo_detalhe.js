// Gera o detalhe colorido do modulo (ESA_Motor) para a vista "Corpo transparente", como em
// referencia/render-referencia.cjs: componentes conexos classificados por cor + arestas escuras 32 graus.
// Uso: node ferramentas/modulo_detalhe.js amr-leve.glb modulo_detalhe
// Saida: modulo_detalhe.json (manifesto) + modulo_detalhe.bin (Float32). Derivado do CAD: nao vai ao git.
const fs = require("fs");
const [,, inp, outBase] = process.argv;
const b = fs.readFileSync(inp);
const jl = b.readUInt32LE(12);
const j = JSON.parse(b.slice(20, 20 + jl).toString());
const bin = b.slice(20 + jl + 8);
const comp = { 5126: [Float32Array, 4], 5125: [Uint32Array, 4], 5123: [Uint16Array, 2], 5121: [Uint8Array, 1] };
const ncomp = { SCALAR: 1, VEC3: 3 };
function acc(i) {
  const a = j.accessors[i], bv = j.bufferViews[a.bufferView];
  const [T, sz] = comp[a.componentType], n = ncomp[a.type];
  const off = (bv.byteOffset || 0) + (a.byteOffset || 0);
  const stride = bv.byteStride || sz * n;
  if (stride === sz * n) return new T(bin.buffer.slice(bin.byteOffset + off, bin.byteOffset + off + a.count * n * sz));
  const r = new T(a.count * n);
  for (let k = 0; k < a.count; k++) for (let c = 0; c < n; c++) r[k * n + c] = new T(bin.buffer.slice(bin.byteOffset + off + k * stride + c * sz, bin.byteOffset + off + k * stride + (c + 1) * sz))[0];
  return r;
}
const classe = (x, y, z, sx, sy, sz) => {
  if (Math.abs(x) < 70 && z < -70 && y < 170 && Math.max(sx, sy) > 60) return "freio";
  if (Math.max(sx, sz) > 250) return "quadro";
  if (x < -60 && z < -80 && y < 240 && Math.abs(y - 158) < 60) return "direcao";
  if (x < -50 && z > 60 && y > 165) return "encoder";
  if (Math.abs(x) < 30 && y > 198 && y < 228 && z < -70) return "fc";
  if (z > 75 && y < 150 && x > -125 && x < 75) return "tracao";
  if (sy > 85 && Math.max(sx, sz) < 95 && x > 100) return "mola";
  if (y > 215) return "topo";
  return "quadro";
};
const motor = j.nodes.find((n) => n.name === "ESA_Motor");
const floats = [], entradas = [], caixas = {};
function arestas(P, ang) { // P: Float32Array de triangulos soltos
  const cosLim = Math.cos((ang * Math.PI) / 180);
  const ed = new Map(), key = new Map();
  const id = (v) => { const k = v.map((x) => Math.round(x * 1e4)).join(","); let r = key.get(k); if (r === undefined) { r = key.size; key.set(k, r); } return r; };
  const out = [];
  for (let t = 0; t + 8 < P.length; t += 9) {
    const A = [P[t], P[t + 1], P[t + 2]], B = [P[t + 3], P[t + 4], P[t + 5]], C = [P[t + 6], P[t + 7], P[t + 8]];
    const u = [B[0] - A[0], B[1] - A[1], B[2] - A[2]], v = [C[0] - A[0], C[1] - A[1], C[2] - A[2]];
    let nx = u[1] * v[2] - u[2] * v[1], ny = u[2] * v[0] - u[0] * v[2], nz = u[0] * v[1] - u[1] * v[0];
    const l = Math.hypot(nx, ny, nz); if (l < 1e-12) continue; nx /= l; ny /= l; nz /= l;
    const V = [A, B, C], I = V.map(id);
    for (let e = 0; e < 3; e++) {
      const i1 = I[e], i2 = I[(e + 1) % 3]; if (i1 === i2) continue;
      const k = i1 < i2 ? i1 + "_" + i2 : i2 + "_" + i1;
      let r = ed.get(k); if (!r) { r = { p: [V[e], V[(e + 1) % 3]], n: [] }; ed.set(k, r); } r.n.push([nx, ny, nz]);
    }
  }
  for (const r of ed.values()) {
    let m = r.n.length === 1;
    if (r.n.length >= 2) { const a = r.n[0], c = r.n[1]; m = a[0] * c[0] + a[1] * c[1] + a[2] * c[2] <= cosLim; }
    if (m) out.push(...r.p[0], ...r.p[1]);
  }
  return out;
}
for (const ci of motor.children) {
  const n = j.nodes[ci];
  const tipo = n.name.replace("ESA_Motor_", ""); // Corpo | Topo | Roda
  const p = j.meshes[n.mesh].primitives[0];
  const P = acc(p.attributes.POSITION), I = acc(p.indices);
  const nv = P.length / 3;
  const key = new Map(), id = [];
  for (let i = 0; i < nv; i++) { const k = [P[i * 3], P[i * 3 + 1], P[i * 3 + 2]].map((v) => Math.round(v * 5)).join(); if (!key.has(k)) key.set(k, i); id[i] = key.get(k); }
  const pa = id.map((_, i) => i);
  const f = (a) => { while (pa[a] !== a) a = pa[a] = pa[pa[a]]; return a; };
  for (let t = 0; t < I.length; t += 3) { const a = f(id[I[t]]); pa[f(id[I[t + 1]])] = a; pa[f(id[I[t + 2]])] = a; }
  const grupos = new Map();
  for (let t = 0; t < I.length; t += 3) {
    const r = f(id[I[t]]); let q = grupos.get(r);
    if (!q) grupos.set(r, q = { t: [], lo: [1e30, 1e30, 1e30], hi: [-1e30, -1e30, -1e30] });
    q.t.push(t);
    for (let k = 0; k < 3; k++) for (let c = 0; c < 3; c++) { const v = P[I[t + k] * 3 + c]; q.lo[c] = Math.min(q.lo[c], v); q.hi[c] = Math.max(q.hi[c], v); }
  }
  const por = {};
  for (const q of grupos.values()) {
    const ct = q.lo.map((v, c) => (v + q.hi[c]) / 2), sz = q.lo.map((v, c) => q.hi[c] - v);
    const cls = tipo === "Roda" ? "roda" : tipo === "Topo" ? "topo" : classe(ct[0], ct[1], ct[2], sz[0], sz[1], sz[2]);
    if (["tracao", "direcao", "encoder", "fc", "roda"].includes(cls) && Math.max(sz[0], sz[1], sz[2]) >= 12 && Math.min(sz[0], sz[1], sz[2]) >= 4) (caixas[cls] || (caixas[cls] = [])).push([...q.lo, ...q.hi]); // volumes de selecao (mm, referencial do no)
    if (cls === "quadro") { // quadro com y>212 vira preto (gabarito)
      for (const t of q.t) { const yy = (P[I[t] * 3 + 1] + P[I[t + 1] * 3 + 1] + P[I[t + 2] * 3 + 1]) / 3; const kk = yy > 212 ? "preto" : "quadro"; (por[kk] || (por[kk] = [])).push(t); }
    } else { const L = por[cls] || (por[cls] = []); for (const t of q.t) L.push(t); }
  }
  for (const cls in por) {
    const tris = new Float32Array(por[cls].length * 9);
    let m = 0;
    for (const t of por[cls]) for (let k = 0; k < 3; k++) for (let c = 0; c < 3; c++) tris[m++] = P[I[t + k] * 3 + c];
    const ar = arestas(tris, 32);
    const e = { mesh: tipo, cls, tri: [floats.length, tris.length] };
    for (const v of tris) floats.push(v);
    e.edge = [floats.length, ar.length];
    for (const v of ar) floats.push(v);
    entradas.push(e);
  }
}
let hub = null;
{ const rn = j.nodes[motor.children.find((c) => j.nodes[c].name === "ESA_Motor_Roda")]; const p = j.meshes[rn.mesh].primitives[0]; const P = acc(p.attributes.POSITION);
  const lo = [1e30, 1e30, 1e30], hi = [-1e30, -1e30, -1e30];
  for (let i = 0; i < P.length; i += 3) for (let c = 0; c < 3; c++) { lo[c] = Math.min(lo[c], P[i + c]); hi[c] = Math.max(hi[c], P[i + c]); }
  const c0 = lo.map((v, c) => (v + hi[c]) / 2); let ro = 1e30;
  for (let i = 0; i < P.length; i += 3) ro = Math.min(ro, Math.hypot(P[i] - c0[0], P[i + 1] - c0[1]));
  hub = { c0, ro, szz: hi[2] - lo[2] }; }
const roda = j.nodes[motor.children.find((c) => j.nodes[c].name === "ESA_Motor_Roda")];
fs.writeFileSync(outBase + ".bin", Buffer.from(new Float32Array(floats).buffer));
fs.writeFileSync(outBase + ".json", JSON.stringify({ entradas, roda_pos: roda.translation || [0, 0, 0], hub, caixas }));
console.log("entradas:", entradas.map((e) => e.mesh + "/" + e.cls + " " + e.tri[1] / 9 + "tri " + e.edge[1] / 6 + "ar").join(" | "), "floats:", floats.length);
