// Gera ui/amr-topo.js: vista superior TRANSPARENTE do AMR (para o piso 2D), a partir de ui/modelo/amr-leve.glb.
// Uso: node scripts/gera-vista-superior.mjs   (precisa do Playwright com Chromium)
// Os conjuntos de direção ficam de fora: o piso desenha as rodas em movimento por cima.
import { readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const { chromium } = createRequire(import.meta.url)('playwright');

const semExport = (f) => readFileSync(f, 'utf8').replace(/^import[^\n]*\n/gm, '').replace(/^export\s+/gm, '');
const glb = readFileSync('ui/modelo/amr-leve.glb').toString('base64');
const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await browser.newPage();
await page.setContent('<canvas id="c"></canvas>');
await page.addScriptTag({ content: readFileSync('vendor/three.min.js', 'utf8') });
await page.addScriptTag({ content: semExport('ui/modelo-glb.js') });
const r = await page.evaluate((b64) => {
  const bin = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0)).buffer;
  const grupo = lerGlb(bin); grupo.scale.setScalar(0.001);
  for (const n of ['ESA_Direcao_Frente', 'ESA_Direcao_Tras', 'ESA_Motor']) grupo.getObjectByName(n)?.removeFromParent();
  const fora = [];
  grupo.traverse((o) => { if (o.isMesh) fora.push(o); });
  const fundo = new THREE.MeshBasicMaterial({ color: 0x5fa8d8, transparent: true, opacity: 0.025, depthWrite: false, side: THREE.DoubleSide });
  const linha = new THREE.LineBasicMaterial({ color: 0x9fd8ff, transparent: true, opacity: 0.4, depthWrite: false });
  for (const m of fora) { m.material = fundo; m.add(new THREE.LineSegments(new THREE.EdgesGeometry(m.geometry, 40), linha)); }
  const scene = new THREE.Scene(); scene.add(grupo); grupo.updateMatrixWorld(true);
  const bb = new THREE.Box3().setFromObject(grupo), tam = bb.getSize(new THREE.Vector3()), c = bb.getCenter(new THREE.Vector3());
  const PX = 420, w = Math.ceil(tam.x * PX), h = Math.ceil(tam.z * PX);
  // olhando de cima: direita da imagem = frente (+X), topo = lado esquerdo do veículo (-Z)
  const cam = new THREE.OrthographicCamera(-w / PX / 2, w / PX / 2, h / PX / 2, -h / PX / 2, 0.01, 20);
  cam.position.set(c.x, bb.max.y + 2, c.z); cam.up.set(0, 0, -1); cam.lookAt(c.x, 0, c.z);
  const gl = new THREE.WebGLRenderer({ canvas: document.getElementById('c'), alpha: true, antialias: true, preserveDrawingBuffer: true });
  gl.setSize(w, h, false); gl.render(scene, cam);
  return { src: gl.domElement.toDataURL('image/webp', 0.85), wM: tam.x, hM: tam.z, cxM: c.x, cyM: -c.z };
}, glb);
// Módulo de direção dianteiro (a parte que gira), visto de cima e centrado no eixo de giro, para o quadro da roda.
const m = await page.evaluate((b64) => {
  const grupo = lerGlb(Uint8Array.from(atob(b64), (c) => c.charCodeAt(0)).buffer); grupo.scale.setScalar(0.001);
  grupo.updateMatrixWorld(true);
  const dir = grupo.getObjectByName('ESA_Direcao_Frente'), roda = grupo.getObjectByName('ESA_Roda_Frente');
  const eixo = dir.getWorldPosition(new THREE.Vector3());
  const daRoda = new Set(); roda.traverse((o) => daRoda.add(o));
  const malhas = []; dir.traverse((o) => { if (o.isMesh) malhas.push(o); });
  const base = { transparent: true, depthWrite: false, depthTest: false, side: THREE.DoubleSide };
  for (const o of malhas) {
    const r = daRoda.has(o);
    o.material = new THREE.MeshBasicMaterial({ ...base, color: r ? 0xff8a1f : 0x5fa8d8, opacity: r ? 0.12 : 0.03 });
    o.add(new THREE.LineSegments(new THREE.EdgesGeometry(o.geometry, 30), new THREE.LineBasicMaterial({ ...base, color: r ? 0xffb066 : 0x9fd8ff, opacity: r ? 0.8 : 0.45 })));
  }
  const scene = new THREE.Scene(); scene.attach(dir);
  const bb = new THREE.Box3().setFromObject(dir);
  const raio = Math.max(...[bb.min.x - eixo.x, bb.max.x - eixo.x, bb.min.z - eixo.z, bb.max.z - eixo.z].map(Math.abs));
  const px = 620, cam = new THREE.OrthographicCamera(-raio, raio, raio, -raio, 0.01, 20);
  // frente do veículo (+X) para CIMA na imagem
  cam.position.set(eixo.x, bb.max.y + 2, eixo.z); cam.up.set(1, 0, 0); cam.lookAt(eixo.x, 0, eixo.z);
  const gl = new THREE.WebGLRenderer({ canvas: document.createElement('canvas'), alpha: true, antialias: true, preserveDrawingBuffer: true });
  gl.setSize(px, px, false); gl.render(scene, cam);
  return { src: gl.domElement.toDataURL('image/webp', 0.85), ladoM: 2 * raio };
}, glb);
await browser.close();
const n = (v) => Number(v.toFixed(3));
writeFileSync('ui/amr-topo.js', `// GERADO por scripts/gera-vista-superior.mjs a partir do CAD reduzido (ui/modelo/amr-leve.glb). Não editar.
export const AMR_TOPO = { wM: ${n(r.wM)}, hM: ${n(r.hM)}, cxM: ${n(r.cxM)}, cyM: ${n(r.cyM)}, src: '${r.src}' };
export const MODULO_TOPO = { ladoM: ${n(m.ladoM)}, src: '${m.src}' };
`);
console.log('módulo', n(m.ladoM), m.src.length);
console.log('ui/amr-topo.js', n(r.wM), n(r.hM), n(r.cxM), n(r.cyM), r.src.length);
