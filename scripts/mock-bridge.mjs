// Ponte FALSA para testar a página sem PLCSIM (mesmo protocolo de bridge/plcsim-ponte-parte2.ps1).
// Uso: node scripts/mock-bridge.mjs   → escuta em 127.0.0.1:8402.
// Para simular o PLC escrevendo %QB1/%QB2: GET http://127.0.0.1:8402/_qb?b1=6&b2=0
import http from 'node:http';
let q4 = new Array(64).fill(0), i4 = new Array(48).fill(0);
let qb = [0, 0], ib = [0, 0], last = 0;
const srv = http.createServer((req, res) => {
  const origin = req.headers.origin || '';
  res.setHeader('Access-Control-Allow-Origin', origin || '*');
  res.setHeader('Access-Control-Allow-Private-Network', 'true');
  const u = new URL(req.url, 'http://x');
  if (req.method === 'OPTIONS') { res.setHeader('Access-Control-Allow-Headers', 'content-type'); res.end(); return; }
  if (u.pathname === '/_qb') { qb = [Number(u.searchParams.get('b1')) & 255, Number(u.searchParams.get('b2')) & 255]; res.end('ok'); return; }
  if (u.pathname === '/status') { res.end(JSON.stringify({ ok: true, instance: 'MOCK', plc: 'Run', qb, ib })); return; }
  if (u.pathname === '/io' && req.method === 'POST') {
    let body = '';
    req.on('data', (c) => (body += c));
    req.on('end', () => {
      const { sw } = JSON.parse(body);
      ib = sw === null ? [0, 0] : [sw & 255, (sw >> 8) & 255];
      last = Date.now();
      res.setHeader('Content-Type', 'application/json');
      res.end(JSON.stringify({ qb, ib, plc: 'Run', instance: 'MOCK' }));
    });
    return;
  }
  if (u.pathname === '/_q4') { const a = (u.searchParams.get('q') || '').split(',').map(Number); q4 = Array.from({ length: 64 }, (_, k) => a[k] & 255 || 0); res.end('ok'); return; }
  if (u.pathname === '/io4' && req.method === 'POST') {
    let body = '';
    req.on('data', (c) => (body += c));
    req.on('end', () => {
      i4 = JSON.parse(body).i;
      res.setHeader('Content-Type', 'application/json');
      res.end(JSON.stringify({ q: q4, plc: 'Run', instance: 'MOCK' }));
    });
    return;
  }
  res.statusCode = 404; res.end();
});
srv.listen(8402, '127.0.0.1', () => console.log('ponte falsa em http://127.0.0.1:8402'));
