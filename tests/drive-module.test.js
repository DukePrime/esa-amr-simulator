import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DriveModule, MODULE_CONFIG } from '../src/amr/drive-module.js';
import { Cmd } from '../src/drive/cia402.js';
import { FaultKind } from '../src/drive/virtual-drive.js';

const DT = 0.01;
const run = (m, s) => { for (let i = 0; i < Math.round(s / DT); i++) m.step(DT); };
function enableBoth(m) {
  m.step(DT);
  for (const cw of [Cmd.SHUTDOWN, Cmd.SWITCH_ON, Cmd.ENABLE_OPERATION]) {
    m.traction.setControl({ controlWord: cw }); m.steering.setControl({ controlWord: cw }); m.step(DT);
  }
}
const angleCounts = (deg) => Math.round(deg * MODULE_CONFIG.steeringCountsPerDeg);

test('sem habilitar os drives o veículo não anda', () => {
  const m = new DriveModule(); m.step(DT);
  m.traction.setControl({ targetVelocity: 1000 }); run(m, 2);
  assert.equal(m.pose.x, 0);
});

test('reta: velocidade da roda vem do rpm real e o veículo anda em x', () => {
  const m = new DriveModule(); enableBoth(m);
  m.traction.setControl({ targetVelocity: 600 }); run(m, 3);
  const expected = (600 / 10) * Math.PI * 0.2 / 60;
  assert.ok(Math.abs(m.wheelSpeedMps - expected) < 1e-3);
  assert.ok(m.pose.x > 1.5);
  assert.ok(Math.abs(m.pose.y) < 1e-9 && Math.abs(m.pose.theta) < 1e-9);
});

test('velocidade negativa anda para trás', () => {
  const m = new DriveModule(); enableBoth(m);
  m.traction.setControl({ targetVelocity: -600 }); run(m, 2);
  assert.ok(m.pose.x < 0);
});

test('a roda esterça até o ângulo pedido (drive de direção)', () => {
  const m = new DriveModule(); enableBoth(m);
  m.steering.setControl({ targetPosition: angleCounts(30) }); run(m, 5);
  assert.ok(Math.abs(m.steerAngleDeg - 30) < 0.1, `ângulo=${m.steerAngleDeg}`);
});

test('curva: com a roda esterçada o veículo gira à taxa v·sen(δ)/L', () => {
  const m = new DriveModule(); enableBoth(m);
  m.steering.setControl({ targetPosition: angleCounts(30) }); run(m, 5);
  m.traction.setControl({ targetVelocity: 600 }); run(m, 2);
  const th0 = m.pose.theta; run(m, 1);
  const rate = m.pose.theta - th0;
  const expected = (m.wheelSpeedMps * Math.sin((30 * Math.PI) / 180)) / MODULE_CONFIG.wheelbaseM;
  assert.ok(Math.abs(rate - expected) < 1e-3);
  assert.ok(m.pose.y > 0, 'esquerda = y positivo');
});

test('esterçar parado não move o veículo', () => {
  const m = new DriveModule(); enableBoth(m);
  m.steering.setControl({ targetPosition: angleCounts(45) }); run(m, 5);
  assert.equal(m.pose.x, 0); assert.equal(m.pose.theta, 0);
});

test('falha no drive de tração freia o veículo', () => {
  const m = new DriveModule(); enableBoth(m);
  m.traction.setControl({ targetVelocity: 1000 }); run(m, 2);
  m.traction.injectFault(FaultKind.DRIVE_FAULT); run(m, 2);
  const x = m.pose.x; run(m, 1);
  assert.equal(m.pose.x, x);
});

test('reset zera pose e drives', () => {
  const m = new DriveModule(); enableBoth(m);
  m.traction.setControl({ targetVelocity: 600 }); run(m, 2);
  m.reset();
  assert.equal(m.pose.x, 0); assert.equal(m.traction.outputs.velocityActual, 0);
});
