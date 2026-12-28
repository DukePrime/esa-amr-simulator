// Gera dist/drive-virtual.html: um único arquivo que abre com duplo clique (sem servidor, sem Node).
// Junta src/drive/*.js e ui/app.js em um script só, removendo import/export.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const read = (p) => readFileSync(join(root, p), 'utf8');

const order = ['src/drive/cia402.js', 'src/drive/config.js', 'src/drive/virtual-drive.js', 'src/drive/pdo.js', 'src/amr/amr.js', 'src/bridge/amr-map.js', 'src/bridge/plc-link.js', 'src/bridge/painel.js', 'ui/amr-topo.js', 'ui/vehicle-view.js', 'ui/modelo-glb.js', 'ui/view3d.js', 'ui/app.js'];
const code = order
  .map((f) => read(f)
    .replace(/^import[\s\S]*?from\s+['"][^'"]+['"];?[ \t]*$/gm, '')
    .replace(/^export\s+/gm, '')
    .trim())
  .join('\n\n');

let html = read('ui/index.html');
html = html.replace('<link rel="stylesheet" href="style.css">', `<style>\n${read('ui/style.css')}</style>`);
html = html.replace('<script src="../vendor/three.min.js"></script>', () => `<script>\n${read('vendor/three.min.js')}\n</script>`);
html = html.replace('<script type="module" src="app.js"></script>', () => `<script>\n(() => {\n${code}\n})();\n</script>`);

mkdirSync(join(root, 'dist'), { recursive: true });
writeFileSync(join(root, 'dist/drive-virtual.html'), html);
console.log('dist/drive-virtual.html gerado');
