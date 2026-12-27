// Extrai a imagem webp (base64) de ui/amr-topo.js para um arquivo.
// Uso: node ferramentas/extrai_topo.js ../../ui/amr-topo.js amr_topo.webp
const fs = require("fs");
const src = fs.readFileSync(process.argv[2], "utf8");
const m = src.match(/base64,([A-Za-z0-9+\/=]+)/);
if (!m) { console.error("base64 não encontrado"); process.exit(1); }
fs.writeFileSync(process.argv[3], Buffer.from(m[1], "base64"));
console.log("ok", process.argv[3]);
