import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Amr, AMR_CONFIG } from '../src/amr/amr.js';
import { Cmd } from '../src/drive/cia402.js';
import { FaultKind } from '../src/drive/virtual-drive.js';

const DT = 0.01;
const run = (a, s) => { for (let i = 0; i < Math.round(s / DT); i++) a.step(DT); };
const counts = (deg) => Math.round(deg * AMR_CONFIG.steeringCountsPerDeg);
function enableAll(a) {
  a.step(DT);
  for (const cw of [Cmd.SHUTDOWN, Cmd.SWITCH_ON, Cmd.ENABLE_OPERATION]) {
    for (const d of Object.values(a.drives)) d.setControl({ controlWord: cw });
    a.step(DT);
  }
}
const drive = (a, rpm1, rpm2 = rpm1) => { a.drives.TL1.setControl({ targetVelocity: rpm1 }); a.drives.TL3.setControl({ targetVelocity: rpm2 }); };
const steer = (a, d1, d2 = d1) => { a.drives.TL2.setControl({ targetPosition: counts(d1) }); a.drives.TL4.setControl({ targetPosition: counts(d2) }); };

test('tem 4 drives: TL1/TL3 tração, TL2/TL4 direção', () => {
  const a = new Amr();
  assert.deepEqual(Object.keys(a.drives), ['TL1', 'TL2', 'TL3', 'TL4']);
  assert.equal(a.drives.TL1.config.id, 'traction'); assert.equal(a.drives.TL3.config.id, 'traction');
  assert.equal(a.drives.TL2.config.id, 'steering'); assert.equal(a.drives.TL4.config.id, 'steering');
});

test('sem habilitar os drives o veículo não anda', () => {
  const a = new Amr(); a.step(DT); drive(a, 1000); run(a, 2);
  assert.equal(a.pose.x, 0);
});

test('reta: dois módulos à frente, sem arraste', () => {
  const a = new Amr(); enableAll(a); drive(a, 2700); run(a, 4);
  const v = (2700 / AMR_CONFIG.tractionGearRatio) * Math.PI * AMR_CONFIG.wheelDiameterM / 60;
  assert.ok(Math.abs(a.velocity.vx - v) < 1e-3);
  assert.ok(a.pose.x > 1.5 && Math.abs(a.pose.y) < 1e-9 && Math.abs(a.pose.theta) < 1e-9);
  assert.ok(a.slip < 1e-6);
});

test('ré', () => {
  const a = new Amr(); enableAll(a); drive(a, -600); run(a, 2);
  assert.ok(a.pose.x < 0);
});

test('ângulos paralelos (caranguejo): anda de lado sem girar o corpo', () => {
  const a = new Amr(); enableAll(a); steer(a, 30); run(a, 5); drive(a, 600); run(a, 4);
  assert.ok(Math.abs(a.steerAngleDeg(0) - 30) < 0.1 && Math.abs(a.steerAngleDeg(1) - 30) < 0.1);
  assert.ok(Math.abs(a.pose.theta) < 1e-9);
  const ang = Math.atan2(a.velocity.vy, a.velocity.vx);
  assert.ok(Math.abs(ang - Math.PI / 6) < 1e-3, `ângulo de deslocamento ${ang}`);
  assert.ok(a.slip < 1e-6);
});

test('ângulos opostos: gira à taxa 2·v·sen(δ)/L', () => {
  const a = new Amr(); enableAll(a); steer(a, 30, -30); run(a, 6); drive(a, 600); run(a, 2);
  const v = a.wheelSpeedMps(0);
  const expected = (2 * v * Math.sin(Math.PI / 6)) / AMR_CONFIG.moduleSpacingM;
  assert.ok(Math.abs(a.velocity.omega - expected) < 1e-3);
  assert.ok(Math.abs(a.velocity.vy) < 1e-9);
  assert.ok(a.slip < 1e-6);
});

test('só o módulo 1 esterça: curva de triciclo e módulo 2 reto gera arraste leve', () => {
  const a = new Amr(); enableAll(a); steer(a, 20, 0); run(a, 5); drive(a, 600); run(a, 2);
  assert.ok(a.velocity.omega > 0 && a.pose.y > 0);
});

test('falha em um drive de tração gera arraste e perde velocidade', () => {
  const a = new Amr(); enableAll(a); drive(a, 2700); run(a, 2);
  a.drives.TL3.injectFault(FaultKind.DRIVE_FAULT); run(a, 2);
  assert.ok(a.slip > 0.1, `arraste=${a.slip}`);
  assert.ok(a.wheelSpeedMps(1) === 0 && a.wheelSpeedMps(0) > 0.5);
});

test('falha nos dois drives de tração freia o veículo', () => {
  const a = new Amr(); enableAll(a); drive(a, 600); run(a, 2);
  a.drives.TL1.injectFault(FaultKind.DRIVE_FAULT); a.drives.TL3.injectFault(FaultKind.DRIVE_FAULT); run(a, 2);
  const x = a.pose.x; run(a, 1);
  assert.equal(a.pose.x, x);
});

test('reset zera pose e os quatro drives', () => {
  const a = new Amr(); enableAll(a); drive(a, 600); run(a, 2);
  a.reset();
  assert.equal(a.pose.x, 0);
  for (const d of Object.values(a.drives)) assert.equal(d.outputs.velocityActual, 0);
});
