// Leitor mínimo de GLB para o modelo leve do AMR (ui/modelo/amr-leve.glb, gerado por scripts/prepara-glb.mjs).
// Só entende o que esse arquivo contém: nós (matriz ou TRS), malhas com POSITION + índices e cor base do material.
// Não é um GLTFLoader completo. Usa a variável global THREE (vendor/three.min.js).

const TIPOS_GLB = { 5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array };
const NCOMP_GLB = { SCALAR: 1, VEC3: 3 };

/** Converte o ArrayBuffer de um GLB em um THREE.Group (unidades do CAD: mm). */
export function lerGlb(buffer) {
  const dv = new DataView(buffer);
  if (dv.getUint32(0, true) !== 0x46546c67) throw new Error('arquivo não é um GLB');
  let off = 12, json = null, bin = null;
  while (off < buffer.byteLength) {
    const len = dv.getUint32(off, true), tipo = dv.getUint32(off + 4, true);
    const dados = buffer.slice(off + 8, off + 8 + len);
    if (tipo === 0x4e4f534a) json = JSON.parse(new TextDecoder().decode(dados));
    else if (tipo === 0x004e4942) bin = dados;
    off += 8 + len;
  }
  if (!json || !bin) throw new Error('GLB sem JSON ou sem dados');
  const acessor = (i) => {
    const a = json.accessors[i], bv = json.bufferViews[a.bufferView];
    const T = TIPOS_GLB[a.componentType], n = a.count * NCOMP_GLB[a.type];
    return new T(bin.slice((bv.byteOffset || 0) + (a.byteOffset || 0), (bv.byteOffset || 0) + (a.byteOffset || 0) + n * T.BYTES_PER_ELEMENT));
  };
  const materiais = (json.materials || []).map((m) => {
    const p = m.pbrMetallicRoughness || {}, c = p.baseColorFactor || [0.7, 0.7, 0.75, 1];
    return new THREE.MeshStandardMaterial({
      color: new THREE.Color(c[0], c[1], c[2]), metalness: Math.min(p.metallicFactor ?? 0.3, 0.5), roughness: Math.max(p.roughnessFactor ?? 0.6, 0.35),
      flatShading: true, side: THREE.DoubleSide, transparent: c[3] < 1, opacity: c[3],
    });
  });
  const padrao = new THREE.MeshStandardMaterial({ color: 0x9aa7b5, roughness: 0.6, metalness: 0.3, flatShading: true, side: THREE.DoubleSide });
  const malhas = json.meshes.map((m) => m.primitives.map((p) => {
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(acessor(p.attributes.POSITION), 3));
    if (p.indices !== undefined) g.setIndex(new THREE.BufferAttribute(acessor(p.indices), 1));
    return { g, m: p.material !== undefined ? materiais[p.material] : padrao };
  }));
  const construir = (i) => {
    const nd = json.nodes[i], o = new THREE.Object3D();
    o.name = nd.name || '';
    if (nd.matrix) new THREE.Matrix4().fromArray(nd.matrix).decompose(o.position, o.quaternion, o.scale);
    else {
      if (nd.translation) o.position.fromArray(nd.translation);
      if (nd.rotation) o.quaternion.fromArray(nd.rotation);
      if (nd.scale) o.scale.fromArray(nd.scale);
    }
    if (nd.mesh !== undefined) for (const { g, m } of malhas[nd.mesh]) o.add(new THREE.Mesh(g, m));
    for (const c of nd.children || []) o.add(construir(c));
    return o;
  };
  const grupo = new THREE.Group();
  for (const i of json.scenes[json.scene || 0].nodes) grupo.add(construir(i));
  return grupo;
}

/** Tenta baixar o modelo leve (servido pela ponte ou pelo servidor local). Devolve ArrayBuffer ou null. */
export async function baixarModeloLeve() {
  for (const url of ['/modelo/amr-leve.glb', 'modelo/amr-leve.glb']) {
    try { const r = await fetch(url); if (r.ok) return await r.arrayBuffer(); } catch { /* tenta a próxima */ }
  }
  return null;
}
