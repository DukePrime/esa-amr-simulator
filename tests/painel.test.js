import test from 'node:test';
import assert from 'node:assert/strict';
import { describeDrive, statusGeral, limitar, LIMITES, FUNCAO_TL } from '../src/bridge/painel.js';
import { PlcLink } from '../src/bridge/plc-link.js';

test('textos do painel: parado manda ligar; erro manda reconhecer; operação é ok', () => {
  assert.match(describeDrive(0, 0).acao, /Ligar/);
  assert.equal(describeDrive(0, 0).nivel, 'warn');
  assert.equal(describeDrive(40, 0).nivel, 'ok');
  for (const e of [1, 2, 3, 4, 5]) { const d = describeDrive(90, e); assert.equal(d.nivel, 'bad'); assert.match(d.acao, /Reconhecer falha/); assert.match(d.texto, new RegExp(`erro ${e}`)); }
  assert.equal(describeDrive(20, 0).texto, 'Ligando…');
  assert.equal(describeDrive(77, 0).nivel, 'bad');
});

test('limites seguros e funções dos TL', () => {
  assert.equal(limitar(9999, -LIMITES.rpmMax, LIMITES.rpmMax), 2130);
  assert.equal(limitar(-999, -LIMITES.anguloMax, LIMITES.anguloMax), -90);
  assert.equal(limitar('abc', -5, 5), 0);
  assert.match(FUNCAO_TL[2], /direção dianteira/); assert.match(FUNCAO_TL[3], /tração traseira/);
});

test('comando e painelStatus: só com a página conectada; manda id e ação; 409 vira aviso', async () => {
  const sent = []; let status = 200;
  const link = new PlcLink({ fetchFn: async (u, o) => { sent.push([u, o]); return { ok: status === 200, status, json: async () => (status === 200 ? { ok: true, msg: 'feito', tl: [] } : { error: 'x' }) }; } });
  assert.equal((await link.comando('ligar')).ok, false); // desligada
  assert.equal(await link.painelStatus(), null);
  link.enable();
  const r = await link.comando('angulo', { frente: 30, tras: -30 });
  assert.equal(r.ok, true);
  assert.ok(sent[0][0].endsWith('/cmd'));
  const b = JSON.parse(sent[0][1].body); assert.equal(b.acao, 'angulo'); assert.equal(b.id, link.id); assert.equal(b.frente, 30);
  assert.deepEqual(await link.painelStatus(), { ok: true, msg: 'feito', tl: [] });
  status = 409;
  assert.match((await link.comando('ligar')).msg, /Outra página/);
});

test('erro 6: fim de curso da direção em português', () => {
  const d = describeDrive(90, 6);
  assert.match(d.texto, /Fim de curso/);
  assert.match(d.acao, /Reconhecer falha/);
});

test('status geral da vista 3D', () => {
  const t = (...e) => e.map((estado) => ({ estado, erro: estado === 90 ? 6 : 0 }));
  assert.equal(statusGeral(t(40, 40, 40, 40)).texto, 'Operacional');
  assert.match(statusGeral(t(40, 90, 40, 40)).texto, /fim de curso/);
  assert.equal(statusGeral(t(0, 0, 0, 0)).texto, 'Parado');
  assert.equal(statusGeral(null, ['OPERATION_ENABLED', 'FAULT']).texto, 'Falha');
});
