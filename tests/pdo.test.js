import { test } from 'node:test';
import assert from 'node:assert/strict';
import { cobId, encodeRpdo, decodeRpdo, buildTpdos, applyRpdo } from '../src/drive/pdo.js';
import { VirtualDrive } from '../src/drive/virtual-drive.js';
import { makeConfig } from '../src/drive/config.js';

test('COB-ID padrão do nó 2 (como no teste do CM CAN: RPDO1 = 0x202)', () => {
  assert.equal(cobId('RPDO1', 2), 0x202);
  assert.equal(cobId('TPDO1', 2), 0x182);
  assert.equal(cobId('RPDO3', 4), 0x404);
});

test('byte menos significativo primeiro', () => {
  assert.deepEqual(encodeRpdo('RPDO1', { controlWord: 0x000f }), [0x0f, 0x00]);
  assert.deepEqual(encodeRpdo('RPDO3', { controlWord: 0x000f, targetVelocity: 1000 }), [0x0f, 0x00, 0xe8, 0x03, 0x00, 0x00]);
  assert.deepEqual(encodeRpdo('RPDO2', { controlWord: 0x001f, targetPosition: -1 }), [0x1f, 0x00, 0xff, 0xff, 0xff, 0xff]);
});

test('ida e volta dos RPDOs', () => {
  const v = { controlWord: 0x0006, targetPosition: -123456 };
  assert.deepEqual(decodeRpdo('RPDO2', encodeRpdo('RPDO2', v)), v);
});

test('TPDOs saem do estado do drive e somem se o drive está offline', () => {
  const d = new VirtualDrive(makeConfig('traction'));
  d.step(0.01);
  const t = buildTpdos(d.outputs);
  assert.deepEqual(t.TPDO1, [0x50, 0x02]); // 0x0250
  assert.equal(t.TPDO4.length, 8);
  d.injectFault('no_response');
  assert.equal(buildTpdos(d.outputs), null);
});

test('aplicar RPDO comanda o drive', () => {
  const d = new VirtualDrive(makeConfig('traction'));
  d.step(0.01);
  applyRpdo(d, 'RPDO1', [0x06, 0x00]); d.step(0.01);
  assert.equal(d.outputs.statusWord, 0x0231);
});
