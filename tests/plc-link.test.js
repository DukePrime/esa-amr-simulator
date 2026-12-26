import test from 'node:test';
import assert from 'node:assert/strict';
import { PlcLink, statusToBytes, bytesToControl, NO_RESPONSE_STATUS } from '../src/bridge/plc-link.js';
import { VirtualDrive } from '../src/drive/virtual-drive.js';
import { makeConfig } from '../src/drive/config.js';

const mk = () => new VirtualDrive(makeConfig('traction'));

// Ponte falsa: guarda o que a página enviou e devolve o QB definido pelo teste.
function fakeBridge() {
  const b = { qb: [0, 0], received: [], fail: false };
  b.fetchFn = async (url, opts) => {
    if (b.fail) throw new Error('recusou conexão');
    b.received.push(JSON.parse(opts.body));
    return { ok: true, status: 200, json: async () => ({ qb: b.qb, plc: 'Run', instance: 'AMR_Test' }) };
  };
  return b;
}

test('ordem dos bytes: LSB primeiro', () => {
  assert.deepEqual(statusToBytes(0x0237), [0x37, 0x02]);
  assert.deepEqual(statusToBytes(0x0637), [0x37, 0x06]);
  assert.equal(bytesToControl(0x0f, 0x00), 0x000f);
  assert.equal(bytesToControl(0x80, 0x00), 0x0080);
  assert.equal(bytesToControl(0x00, 0x01), 0x0100);
});

test('sequência 0006, 0007, 000F do PLC leva o drive a 0231, 0233, 0237', async () => {
  const br = fakeBridge(); const d = mk(); const link = new PlcLink({ fetchFn: br.fetchFn });
  link.enable(); d.step(0.01); // liga e passa para ligação bloqueada
  const seen = [];
  for (const cw of [0x06, 0x07, 0x0f]) {
    br.qb = [cw, 0];
    await link.exchange(d);
    d.step(0.01);
    await link.exchange(d); // o próximo envio leva o status novo
    seen.push(br.received.at(-1).sw & 0x6f);
  }
  assert.deepEqual(seen, [0x0231 & 0x6f, 0x0233 & 0x6f, 0x0237 & 0x6f]);
  assert.equal(d.controlWord, 0x0f);
  assert.equal(link.state.connected, true);
});

test('drive sem resposta envia sw nulo e ignora comandos', async () => {
  const br = fakeBridge(); const d = mk(); const link = new PlcLink({ fetchFn: br.fetchFn });
  link.enable(); d.injectFault('no_response');
  br.qb = [0x0f, 0];
  await link.exchange(d);
  assert.equal(br.received[0].sw, null);
  assert.equal(d.controlWord, 0);
  assert.equal(NO_RESPONSE_STATUS, 0);
});

test('ponte fora do ar: marca desconectado e não lança erro', async () => {
  const br = fakeBridge(); const d = mk(); const link = new PlcLink({ fetchFn: br.fetchFn });
  link.enable(); br.fail = true;
  assert.equal(await link.exchange(d), false);
  assert.equal(link.state.connected, false);
  assert.match(link.state.error, /recusou/);
});

test('desligado não envia nada', async () => {
  const br = fakeBridge(); const link = new PlcLink({ fetchFn: br.fetchFn });
  await link.exchange(mk());
  assert.equal(br.received.length, 0);
});
