// Acrescenta ao modelo leve (ui/modelo/amr-leve.glb) o conjunto de tração e direção em detalhe,
// lido de motor.glb (CAD do TZ08-D15S04-FS, pasta 09_Simulacao_3D/Modelos_3D do projeto).
// Uso: node scripts/prepara-motor.mjs "<motor.glb>" [modelo-leve.glb]
// Requer: npm i --no-save @gltf-transform/core. Rodar de novo depois de gerar o modelo com prepara-glb.mjs.
// O nó ESA_Motor fica em mm, com o eixo de direção em X=0/Z=0 e o piso em Y=0.
// As CORES são ilustrativas (o CAD tem um material só): roda amarela como nas fotos do fornecedor,
// engrenagens e flange do topo escuros.
import { NodeIO } from '@gltf-transform/core';

const [, , entrada, destino = 'ui/modelo/amr-leve.glb'] = process.argv;
if (!entrada) { console.error('Uso: node scripts/prepara-motor.mjs "<motor.glb>" [modelo-leve.glb]'); process.exit(1); }

const io = new NodeIO();
const fonte = await io.read(entrada);
const no = fonte.getRoot().listNodes().find((n) => n.getMesh() && n.getName().startsWith('TZ08'));
if (!no) throw new Error('motor.glb sem a malha TZ08');
const M = no.getWorldMatrix();
const prim = no.getMesh().listPrimitives()[0];
const L = prim.getAttribute('POSITION').getArray(), I = prim.getIndices().getArray(), cnt = prim.getAttribute('POSITION').getCount();

const EIXO = [21.7, 18.6], RAIO_RODA = 101, Z_RODA = [-25.5, 37]; // coordenadas locais do TZ08 (mm)
const DIRECAO_X = 735, PISO_Y = 3.5; // eixo de direção e ponto mais baixo da roda no CAD (mm)
const P = new Float32Array(L.length);
for (let i = 0; i < cnt; i++) {
  for (let d = 0; d < 3; d++) P[3 * i + d] = M[d] * L[3 * i] + M[4 + d] * L[3 * i + 1] + M[8 + d] * L[3 * i + 2] + M[12 + d];
  P[3 * i] -= DIRECAO_X; P[3 * i + 1] -= PISO_Y;
}

// faces do CAD = componentes conexos da malha
const pai = new Int32Array(cnt).map((_, i) => i);
const achar = (a) => { while (pai[a] !== a) { pai[a] = pai[pai[a]]; a = pai[a]; } return a; };
for (let t = 0; t < I.length; t += 3) { const a = achar(I[t]); pai[achar(I[t + 1])] = a; pai[achar(I[t + 2])] = a; }
const faces = new Map();
for (let t = 0; t < I.length; t += 3) {
  const r = achar(I[t]);
  let f = faces.get(r);
  if (!f) faces.set(r, f = { tris: [], rEixo: 0, rDir: 1e9, z: [1e9, -1e9], y: [1e9, -1e9] });
  f.tris.push(t);
  for (let k = 0; k < 3; k++) {
    const v = I[t + k];
    f.rEixo = Math.max(f.rEixo, Math.hypot(L[3 * v] - EIXO[0], L[3 * v + 1] - EIXO[1]));
    f.z = [Math.min(f.z[0], L[3 * v + 2]), Math.max(f.z[1], L[3 * v + 2])];
    f.rDir = Math.min(f.rDir, Math.hypot(P[3 * v], P[3 * v + 2]));
    f.y = [Math.min(f.y[0], P[3 * v + 1]), Math.max(f.y[1], P[3 * v + 1])];
  }
}
const grupos = { roda: [], topo: [], corpo: [] };
let fora = 0;
for (const f of faces.values()) {
  if (f.rDir > 200) { fora += f.tris.length; continue; } // anel de envelope de giro desenhado no CAD, não é peça
  if (f.rEixo <= RAIO_RODA && f.z[0] >= Z_RODA[0] && f.z[1] <= Z_RODA[1]) grupos.roda.push(...f.tris);
  else if (f.y[0] > 240) grupos.topo.push(...f.tris);
  else grupos.corpo.push(...f.tris);
}

const doc = await io.read(destino);
const raiz = doc.getRoot(), buffer = raiz.listBuffers()[0];
for (const n of raiz.listNodes()) if (n.getName().startsWith('ESA_Motor')) { // permite rodar de novo
  const m = n.getMesh();
  if (m) { for (const p of m.listPrimitives()) { p.getAttribute('POSITION').dispose(); p.getIndices().dispose(); p.getMaterial()?.dispose(); p.dispose(); } m.dispose(); }
  n.dispose();
}
const PIVO = [0.48, 100, 0]; // centro da roda no referencial do nó
function malha(nome, tris, cor, pivo = [0, 0, 0]) {
  const mapa = new Map(), pos = [], ind = new Uint32Array(tris.length * 3);
  let n = 0;
  for (const t of tris) for (let k = 0; k < 3; k++) {
    const v = I[t + k];
    const p = [P[3 * v] - pivo[0], P[3 * v + 1] - pivo[1], P[3 * v + 2] - pivo[2]];
    const chave = p.map((c) => Math.round(c * 20)).join();
    let j = mapa.get(chave);
    if (j === undefined) { j = mapa.size; mapa.set(chave, j); pos.push(...p); }
    ind[n++] = j;
  }
  const acc = (tipo, dados) => doc.createAccessor().setType(tipo).setArray(dados).setBuffer(buffer);
  const material = doc.createMaterial(nome).setBaseColorFactor([...cor, 1]).setMetallicFactor(0.3).setRoughnessFactor(0.55);
  const p = doc.createPrimitive().setMaterial(material)
    .setAttribute('POSITION', acc('VEC3', new Float32Array(pos)))
    .setIndices(acc('SCALAR', mapa.size < 65536 ? new Uint16Array(ind) : ind));
  return doc.createNode(nome).setMesh(doc.createMesh(nome).addPrimitive(p)).setTranslation(pivo);
}
const motor = doc.createNode('ESA_Motor');
motor.addChild(malha('ESA_Motor_Corpo', grupos.corpo, [0.5, 0.55, 0.62]));
motor.addChild(malha('ESA_Motor_Topo', grupos.topo, [0.16, 0.18, 0.21]));
motor.addChild(malha('ESA_Motor_Roda', grupos.roda, [0.85, 0.55, 0.0], PIVO));
raiz.listScenes()[0].addChild(motor);
await io.write(destino, doc);
console.log('triângulos: corpo', grupos.corpo.length, 'topo', grupos.topo.length, 'roda', grupos.roda.length, 'removidos', fora);
