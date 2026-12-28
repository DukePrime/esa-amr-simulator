// Gera os prints do tutorial a partir de dist/drive-virtual.html (precisa do Playwright instalado).
// Uso: node scripts/capture-screenshots.cjs
const { chromium } = require('playwright');
const path = require('node:path');

const root = path.join(__dirname, '..');
const out = (n) => path.join(root, 'docs/img', n);

(async () => {
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const page = await browser.newPage({ viewport: { width: 1280, height: 1000 }, deviceScaleFactor: 2 });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
  await page.goto('file://' + path.join(root, 'dist/drive-virtual.html'));
  await page.evaluate(() => window.esa.pause());

  const shot = async (name) => { await page.screenshot({ path: out(name), fullPage: true }); };
  const sel = async (id, v) => page.evaluate(([i, val]) => { const e = document.getElementById(i); e.value = val; e.dispatchEvent(new Event('change')); e.dispatchEvent(new Event('input')); }, [id, v]);
  const cw = (v) => page.evaluate((x) => { window.esa.setCw(x); window.esa.advance(0.1); }, v);
  const setv = (id, v) => page.evaluate(([i, val]) => { const e = document.getElementById(i); e.value = val; e.dispatchEvent(new Event('input')); }, [id, v]);
  const adv = (s) => page.evaluate((x) => window.esa.advance(x), s);

  // 1. tela inicial (tração)
  await adv(0.1);
  await shot('01-tela-inicial.png');

  // 2. partida e rampa de velocidade (tração)
  await adv(4);
  await cw(0x0006); await cw(0x0007); await cw(0x000f);
  await setv('tv', 1500);
  await adv(0.6);
  await shot('02-tracao-rampa.png');

  // 3. falha do drive em movimento
  await adv(1.5);
  await page.evaluate(() => window.esa.drive.injectFault('drive_fault'));
  await adv(0.6);
  await shot('03-falha-drive.png');

  // 4. sem resposta na rede
  await cw(0x0080); await cw(0x0000); await cw(0x0006); await cw(0x0007); await cw(0x000f);
  await adv(1);
  await page.evaluate(() => window.esa.drive.injectFault('no_response'));
  await adv(0.5);
  await shot('04-sem-resposta.png');

  // 5. direção (posição)
  await sel('preset', 'TL2');
  await adv(0.1);
  await cw(0x0006); await cw(0x0007); await cw(0x000f);
  await setv('tp', 20000);
  await adv(1.6);
  await shot('05-direcao-posicao.png');

  // 6. AMR com dois módulos: ângulos opostos (curva fechada), com o 3D
  const startAll = () => page.evaluate(() => { const a = window.esa.amr; window.esa.advance(0.1); for (const cw of [6, 7, 15]) { for (const d of Object.values(a.drives)) d.setControl({ controlWord: cw }); window.esa.advance(0.1); } });
  const mode = (m) => sel('steerMode', m);
  await page.evaluate(() => window.esa.amr.reset());
  await page.evaluate(() => window.esa.selectDrive('TL1'));
  await mode('opposite');
  await startAll();
  await page.evaluate(() => { window.esa.setSlider('qa', 25); });
  await adv(4);
  await page.evaluate(() => { window.esa.setSlider('qv', 600); });
  await adv(5);
  await page.locator('#vehicle').screenshot({ path: out('06-amr-dois-modulos-oposto.png') });
  await page.locator('#view3d').screenshot({ path: out('07-vista-3d.png') });

  // 7. paralelo (caranguejo)
  await page.evaluate(() => { window.esa.amr.resetPose(); });
  await mode('parallel');
  await page.evaluate(() => { window.esa.setSlider('qa', 35); });
  await adv(6);
  await page.locator('#vehicle').screenshot({ path: out('08-amr-caranguejo.png') });

  // 8. um drive de tração em falha: arraste
  await page.evaluate(() => { window.esa.amr.resetPose(); });
  await page.evaluate(() => { window.esa.setSlider('qa', 0); });
  await adv(3);
  await page.evaluate(() => window.esa.amr.drives.TL3.injectFault('drive_fault'));
  await adv(2);
  await page.locator('#vehicle').screenshot({ path: out('09-arraste-falha-tl3.png') });

  await browser.close();
  if (errors.length) { console.error('Erros na página:', errors); process.exit(1); }
  console.log('prints gerados em docs/img/');
})();
