import test from 'node:test';
import assert from 'node:assert/strict';
import { packOutputs, parseOutputs, packInputs, applyOutputs, Q_TOTAL, IN_BYTES, encoderRaw, encoderAngle, packEncoders } from '../src/bridge/amr-map.js';
import { PlcLink } from '../src/bridge/plc-link.js';
import { Amr } from '../src/amr/amr.js';

const drivesOf = (amr) => Object.values(amr.drives);

test('saída: 16 B por drive, little-endian, modo copiado no byte Reserved', () => {
  const b = packOutputs({ controlWord: 0x000f, targetVelocityPps: -1000, mode: 3, profileAccel: 5000, profileDecel: 6000 });
  assert.equal(b.length, 16);
  assert.deepEqual(b.slice(0, 2), [0x0f, 0x00]);
  assert.deepEqual(b.slice(2, 6), [0x18, 0xfc, 0xff, 0xff]); // -1000
  assert.equal(b[6], 3); assert.equal(b[7], 3);
  const q = [...new Array(16).fill(0), ...b, ...new Array(32).fill(0)]; // drive 2 (TL2)
  const p = parseOutputs(q, 1);
  assert.deepEqual([p.controlWord, p.targetVelocityPps, p.mode, p.modeCopy, p.profileAccel, p.profileDecel], [0x0f, -1000, 3, 3, 5000, 6000]);
});

test('entrada: 12 B; sem resposta = tudo zero; velocidade em pulsos/s', () => {
  const amr = new Amr(); const d = amr.drives.TL1;
  d.velocity = 600; // rpm; countsPerRev 10000 => 100000 pulsos/s
  const b = packInputs(d);
  assert.equal(b.length, IN_BYTES);
  assert.equal(b[0] | (b[1] << 8), d.statusWord);
  assert.equal((b[2] | (b[3] << 8) | (b[4] << 16) | (b[5] << 24)) | 0, 100000);
  d.faults.no_response = true;
  assert.deepEqual(packInputs(d), new Array(12).fill(0));
});

test('aplicar: pulsos/s viram rpm e a partida 0006/0007/000F leva a 0237', () => {
  const amr = new Amr(); const d = amr.drives.TL3; d.step(0.01);
  for (const cw of [0x06, 0x07, 0x0f]) { applyOutputs(d, { controlWord: cw, targetVelocityPps: 50000, mode: 3, profileAccel: 0, profileDecel: 0 }); d.step(0.01); }
  assert.equal(d.statusWord & 0x6f, 0x27);
  assert.equal(d.targetVelocity, 300); // 50000*60/10000
});

test('exchangeAll: manda 48 B de entrada e aplica 64 B de saída nos 4 drives', async () => {
  const amr = new Amr(); const ds = drivesOf(amr);
  const q = new Array(Q_TOTAL).fill(0);
  const sent = [];
  ds.forEach((_, i) => q.splice(i * 16, 16, ...packOutputs({ controlWord: 0x06, targetVelocityPps: 1000 * (i + 1), mode: 3 })));
  const link = new PlcLink({ fetchFn: async (u, o) => { sent.push([u, JSON.parse(o.body)]); return { ok: true, json: async () => ({ q, plc: 'Run', instance: 'AMR_Test' }) }; } });
  link.enable();
  assert.equal(await link.exchangeAll(ds), true);
  assert.ok(sent[0][0].endsWith('/io4')); assert.equal(sent[0][1].i.length, 48);
  ds.forEach((d, i) => { assert.equal(d.controlWord, 0x06); assert.equal(d.targetVelocity, (1000 * (i + 1) * 60) / 10000); });
  assert.equal(link.state.connected, true);
});

test('exchangeAll: resposta curta da ponte vira erro sem lançar', async () => {
  const ds = drivesOf(new Amr());
  const link = new PlcLink({ fetchFn: async () => ({ ok: true, json: async () => ({ q: [1, 2] }) }) });
  link.enable();
  assert.equal(await link.exchangeAll(ds), false);
  assert.match(link.state.error, /64 bytes/);
});

test('exchangeAll: aceita o vetor embrulhado {value,Count} do PowerShell 5.1', async () => {
  const ds = drivesOf(new Amr());
  const q = new Array(64).fill(0);
  const link = new PlcLink({ fetchFn: async () => ({ ok: true, json: async () => ({ q: { value: q, Count: 64 }, plc: 'Run' }) }) });
  link.enable();
  assert.equal(await link.exchangeAll(ds), true);
});

test('exchangeAll: manda o id da página e mostra o aviso quando a ponte responde 409', async () => {
  const ds = drivesOf(new Amr()); let body;
  const link = new PlcLink({ fetchFn: async (u, o) => { body = JSON.parse(o.body); return { ok: false, status: 409, json: async () => ({}) }; } });
  link.enable();
  assert.equal(await link.exchangeAll(ds), false);
  assert.ok(body.id && body.id.length >= 6);
  assert.match(link.state.error, /outra página/);
});

test('encoder simulado: centro 32768, 1440 graus em 65536, ida e volta, limites', () => {
  assert.equal(encoderRaw(0), 32768);
  assert.equal(encoderRaw(90), 32768 + 4096);
  assert.equal(encoderRaw(-90), 32768 - 4096);
  assert.ok(Math.abs(encoderAngle(encoderRaw(37.5)) - 37.5) < 0.03);
  assert.equal(encoderRaw(5000), 65535); assert.equal(encoderRaw(-5000), 0);
  const b = packEncoders(90, -90);
  assert.deepEqual(b, [0x00, 0x90, 0, 0, 0x00, 0x70, 0, 0]); // 36864 = 0x9000, 28672 = 0x7000
});

test('exchangeAll com encoders: manda 56 B (48 dos drives + 8 dos encoders); sem ângulos, 48 B', async () => {
  const amr = new Amr(); const ds = drivesOf(amr);
  const sent = [];
  const link = new PlcLink({ fetchFn: async (u, o) => { sent.push(JSON.parse(o.body)); return { ok: true, json: async () => ({ q: new Array(Q_TOTAL).fill(0) }) }; } });
  link.enable();
  await link.exchangeAll(ds, [30, -30]);
  assert.equal(sent[0].i.length, 56);
  assert.deepEqual(sent[0].i.slice(48, 52), [0x00, 0x8b, 0, 0].map((v, k) => (k === 1 ? ((32768 + Math.round((30 * 65536) / 1440)) >> 8) & 0xff : v)).map((v, k) => (k === 0 ? (32768 + Math.round((30 * 65536) / 1440)) & 0xff : v)));
  await link.exchangeAll(ds);
  assert.equal(sent[1].i.length, 48);
});

test('"Usar esta página": manda take uma vez; quem estava conectada e leva 409 se desconecta e não reconecta', async () => {
  const amr = new Amr(); const ds = drivesOf(amr);
  const bodies = []; let status = 200;
  const link = new PlcLink({ fetchFn: async (u, o) => { bodies.push(JSON.parse(o.body)); return { ok: status === 200, status, json: async () => ({ q: new Array(Q_TOTAL).fill(0) }) }; } });
  link.takeOver();
  await link.exchangeAll(ds);
  await link.exchangeAll(ds);
  assert.equal(bodies[0].take, true); assert.equal(bodies[1].take, undefined);
  status = 409;
  assert.equal(await link.exchangeAll(ds), false);
  assert.equal(link.enabled, false);
  assert.match(link.state.error, /assumiu/);
  const n = bodies.length; await link.exchangeAll(ds); assert.equal(bodies.length, n); // desligada: não tenta de novo
});
