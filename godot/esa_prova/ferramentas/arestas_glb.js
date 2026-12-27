// Extrai as ARESTAS das malhas do chassi do glb leve, no mesmo criterio de referencia/render-referencia.cjs:
//   casca (CHAPA_FRONTAL/TRASEIRA, LATERAL_*, PORTA/TAMPA_LATERAL, FECHAMENTO_TRASEIRO): quina > 45 graus
//   pecas grandes (max(x,z) >= 1500 mm, exceto SANFONA|PAINEL|LED|COMPLEMENTO): quina > 75 graus
// Pula ESA_Motor, modulos ESA_Direcao*/ESA_Roda* (solidos) e HC-48V105|TZDS-H1.
// Saida: <out> (pecas grandes) e <out sem .bin>_casca.bin; Float32 [x1,y1,z1,x2,y2,z2,...] em mm do glb.
// Tambem imprime a caixa (bbox) do AMR. Derivado do CAD: nao vai ao git.
// Uso: node ferramentas/arestas_glb.js amr-leve.glb chassi_arestas.bin
const fs = require("fs");
const [,, inp, out] = process.argv;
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
function mat(n) {
  if (n.matrix) return n.matrix;
  const t = n.translation || [0, 0, 0], q = n.rotation || [0, 0, 0, 1], s = n.scale || [1, 1, 1];
  const [x, y, z, w] = q;
  return [
    (1 - 2 * (y * y + z * z)) * s[0], 2 * (x * y + z * w) * s[0], 2 * (x * z - y * w) * s[0], 0,
    2 * (x * y - z * w) * s[1], (1 - 2 * (x * x + z * z)) * s[1], 2 * (y * z + x * w) * s[1], 0,
    2 * (x * z + y * w) * s[2], 2 * (y * z - x * w) * s[2], (1 - 2 * (x * x + y * y)) * s[2], 0,
    t[0], t[1], t[2], 1];
}
const mul = (A, B) => { const r = new Array(16).fill(0); for (let c = 0; c < 4; c++) for (let rr = 0; rr < 4; rr++) for (let k = 0; k < 4; k++) r[c * 4 + rr] += A[k * 4 + rr] * B[c * 4 + k]; return r; };
const apply = (M, v) => [M[0] * v[0] + M[4] * v[1] + M[8] * v[2] + M[12], M[1] * v[0] + M[5] * v[1] + M[9] * v[2] + M[13], M[2] * v[0] + M[6] * v[1] + M[10] * v[2] + M[14]];
const saida = [], casca = [];
const bb = { lo: [1e30, 1e30, 1e30], hi: [-1e30, -1e30, -1e30] };
const CASCA = /CHAPA_FRONTAL|CHAPA_TRASEIRA|LATERAL_FRONTAL|LATERAL_TRASEIRA|LATERAL_CENTRAL|LATERAL_CANTO|PORTA_LATERAL|TAMPA_LATERAL|FECHAMENTO_TRASEIRO/;
function visita(i, M, caminho) {
  const n = j.nodes[i];
  const nome = n.name || "";
  if (nome === "ESA_Motor") return;
  const W = mul(M, mat(n));
  const cam = caminho ? nome + " " + caminho : nome; // so para testes de nome (ordem nao importa)
  if (n.mesh !== undefined) malha(j.meshes[n.mesh], W, cam);
  for (const c of n.children || []) visita(c, W, cam);
}
function malha(mesh, W, cam) {
  for (const p of mesh.primitives) {
    if (p.mode !== undefined && p.mode !== 4) continue;
    const pos = acc(p.attributes.POSITION);
    const idx = p.indices !== undefined ? acc(p.indices) : Uint32Array.from({ length: pos.length / 3 }, (_, k) => k);
    const P = (k) => apply(W, [pos[k * 3], pos[k * 3 + 1], pos[k * 3 + 2]]);
    const lo = [1e30, 1e30, 1e30], hi = [-1e30, -1e30, -1e30];
    for (let k = 0; k < pos.length / 3; k++) { const v = P(k); for (let q = 0; q < 3; q++) { lo[q] = Math.min(lo[q], v[q]); hi[q] = Math.max(hi[q], v[q]); } }
    for (let q = 0; q < 3; q++) { bb.lo[q] = Math.min(bb.lo[q], lo[q]); bb.hi[q] = Math.max(bb.hi[q], hi[q]); }
    const modulo = /ESA_Direcao|ESA_Roda/.test(cam);
    if (modulo || /HC-48V105|TZDS-H1/.test(cam)) continue;
    const ehCasca = CASCA.test(cam);
    const grande = Math.max(hi[0] - lo[0], hi[2] - lo[2]) >= 1500 && !/SANFONA|PAINEL|LED|COMPLEMENTO/.test(cam);
    if (!ehCasca && !grande) continue;
    const cosLim = Math.cos(((ehCasca ? 45 : 75) * Math.PI) / 180);
    const chave = new Map();
    const id = (v) => { const kk = v.map((x) => Math.round(x * 1e4)).join(","); let r = chave.get(kk); if (r === undefined) { r = chave.size; chave.set(kk, r); } return r; };
    const faces = [];
    for (let t = 0; t + 2 < idx.length; t += 3) {
      const A = P(idx[t]), B = P(idx[t + 1]), C = P(idx[t + 2]);
      const u = [B[0] - A[0], B[1] - A[1], B[2] - A[2]], v = [C[0] - A[0], C[1] - A[1], C[2] - A[2]];
      let nx = u[1] * v[2] - u[2] * v[1], ny = u[2] * v[0] - u[0] * v[2], nz = u[0] * v[1] - u[1] * v[0];
      const l = Math.hypot(nx, ny, nz); if (l < 1e-12) continue; nx /= l; ny /= l; nz /= l;
      faces.push({ n: [nx, ny, nz], v: [[A, id(A)], [B, id(B)], [C, id(C)]] });
    }
    const ed = new Map();
    for (const f of faces) for (let e = 0; e < 3; e++) {
      const [P1, i1] = f.v[e], [P2, i2] = f.v[(e + 1) % 3];
      if (i1 === i2) continue;
      const k = i1 < i2 ? i1 + "_" + i2 : i2 + "_" + i1;
      let r = ed.get(k); if (!r) { r = { p: [P1, P2], n: [] }; ed.set(k, r); } r.n.push(f.n);
    }
    for (const r of ed.values()) {
      let marca = r.n.length === 1;
      if (r.n.length >= 2) { const a = r.n[0], c = r.n[1]; marca = a[0] * c[0] + a[1] * c[1] + a[2] * c[2] <= cosLim; }
      if (marca) (ehCasca ? casca : saida).push(...r.p[0], ...r.p[1]);
    }
  }
}
for (const s of j.scenes[0].nodes) visita(s, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], "");
fs.writeFileSync(out, Buffer.from(new Float32Array(saida).buffer));
fs.writeFileSync(out.replace(/\.bin$/, "_casca.bin"), Buffer.from(new Float32Array(casca).buffer));
console.log("pecas grandes:", saida.length / 6, "casca:", casca.length / 6, "bbox(mm):", JSON.stringify(bb));
