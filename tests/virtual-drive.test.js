import { test } from 'node:test';
import assert from 'node:assert/strict';
import { VirtualDrive, FaultKind } from '../src/drive/virtual-drive.js';
import { makeConfig } from '../src/drive/config.js';
import { State, Cmd, Mode, STATE_MASK } from '../src/drive/cia402.js';

const DT = 0.01;
function run(drive, seconds) { for (let i = 0; i < Math.round(seconds / DT); i++) drive.step(DT); }
function boot(drive) { drive.step(DT); }
function enable(drive) {
  for (const cw of [Cmd.SHUTDOWN, Cmd.SWITCH_ON, Cmd.ENABLE_OPERATION]) { drive.setControl({ controlWord: cw }); drive.step(DT); }
}
const traction = () => new VirtualDrive(makeConfig('traction'), { nodeId: 1 });
const steering = () => new VirtualDrive(makeConfig('steering'), { nodeId: 2 });

test('liga em "não pronto" e passa para "ligação bloqueada"', () => {
  const d = traction();
  assert.equal(d.state, State.NOT_READY);
  boot(d);
  assert.equal(d.state, State.SWITCH_ON_DISABLED);
  assert.equal(d.outputs.statusWord, 0x0250);
});

test('partida: status 0231, 0233, 0237 (+ target reached) como na tabela', () => {
  const d = traction(); boot(d);
  d.setControl({ controlWord: 0x0006 }); d.step(DT);
  assert.equal(d.outputs.statusWord, 0x0231);
  d.setControl({ controlWord: 0x0007 }); d.step(DT);
  assert.equal(d.outputs.statusWord, 0x0233);
  d.setControl({ controlWord: 0x000f }); d.step(DT);
  assert.equal(d.outputs.statusWord & STATE_MASK, 0x0237 & STATE_MASK);
  assert.equal(d.outputs.statusWord, 0x0637); // 0x0237 + bit 10 (alvo atingido, parado)
});

test('tração: rampa de aceleração e velocidade real chega ao alvo', () => {
  const d = traction(); boot(d); enable(d);
  d.setControl({ modeOfOperation: Mode.PROFILE_VELOCITY, targetVelocity: 1000 });
  run(d, 0.2); // 1500 rpm/s * 0.2 s = 300 rpm
  assert.ok(Math.abs(d.outputs.velocityActual - 300) <= 2, `vel=${d.outputs.velocityActual}`);
  assert.equal(d.snapshot().targetReached, false);
  run(d, 1);
  assert.equal(d.outputs.velocityActual, 1000);
  assert.equal(d.snapshot().targetReached, true);
});

test('tração: desacelera em rampa ao zerar e a posição acumula', () => {
  const d = traction(); boot(d); enable(d);
  d.setControl({ targetVelocity: 600 }); run(d, 1);
  const p1 = d.outputs.positionActual;
  assert.ok(p1 > 0);
  d.setControl({ targetVelocity: 0 }); run(d, 0.2);
  assert.ok(d.outputs.velocityActual > 0 && d.outputs.velocityActual < 600);
  run(d, 1);
  assert.equal(d.outputs.velocityActual, 0);
  assert.ok(d.outputs.positionActual > p1);
});

test('tração: velocidade negativa e limite de velocidade máxima', () => {
  const d = traction(); boot(d); enable(d);
  d.setControl({ targetVelocity: -999999 }); run(d, 5);
  assert.equal(d.outputs.velocityActual, -d.config.maxVelocity);
});

test('sem habilitar, comando de velocidade não move o eixo', () => {
  const d = traction(); boot(d);
  d.setControl({ targetVelocity: 1000 }); run(d, 1);
  assert.equal(d.outputs.velocityActual, 0);
  assert.equal(d.outputs.positionActual, 0);
});

test('direção: gira até a posição desejada sem ultrapassar e marca alvo atingido', () => {
  const d = steering(); boot(d); enable(d);
  d.setControl({ targetPosition: 20000 });
  let maxPos = 0;
  for (let i = 0; i < 2000; i++) { d.step(DT); maxPos = Math.max(maxPos, d.position); }
  assert.ok(maxPos <= 20000 + 1e-6, `passou do alvo: ${maxPos}`);
  assert.equal(d.outputs.positionActual, 20000);
  assert.equal(d.outputs.velocityActual, 0);
  assert.equal(d.snapshot().targetReached, true);
});

test('direção: posição negativa e limite de curso', () => {
  const d = steering(); boot(d); enable(d);
  d.setControl({ targetPosition: -10000 }); run(d, 20);
  assert.equal(d.outputs.positionActual, -10000);
  d.setControl({ targetPosition: 900000 }); run(d, 60);
  assert.equal(d.outputs.positionActual, d.config.positionMax);
});

test('direção: respeita a velocidade do perfil', () => {
  const d = steering(); boot(d); enable(d);
  d.setControl({ targetPosition: 50000 });
  let vmax = 0;
  for (let i = 0; i < 1500; i++) { d.step(DT); vmax = Math.max(vmax, d.velocity); }
  assert.ok(vmax <= d.config.profileVelocity + 1e-6);
  assert.ok(vmax > d.config.profileVelocity * 0.9);
});

test('modo posição com novo setpoint (bit 4): só anda depois da borda', () => {
  const d = new VirtualDrive(makeConfig('steering', { positionStartMode: 'newSetpoint' }));
  boot(d); enable(d);
  d.setControl({ targetPosition: 5000 }); run(d, 2);
  assert.equal(d.outputs.positionActual, 0);
  d.setControl({ controlWord: Cmd.NEW_SETPOINT }); d.step(DT);
  assert.ok(d.outputs.statusWord & 0x1000, 'bit 12 (setpoint ack)');
  d.setControl({ controlWord: Cmd.ENABLE_OPERATION }); run(d, 20);
  assert.equal(d.outputs.positionActual, 5000);
  assert.equal(d.outputs.statusWord & 0x1000, 0);
});

test('parada rápida freia e termina em "ligação bloqueada"', () => {
  const d = traction(); boot(d); enable(d);
  d.setControl({ targetVelocity: 1000 }); run(d, 1);
  d.setControl({ controlWord: Cmd.QUICK_STOP }); d.step(DT);
  assert.equal(d.state, State.QUICK_STOP_ACTIVE);
  run(d, 1);
  assert.equal(d.state, State.SWITCH_ON_DISABLED);
  assert.equal(d.outputs.velocityActual, 0);
});

test('falha do drive: status de falha, erro 603F, eixo freia, reset 0x0080 recupera', () => {
  const d = traction(); boot(d); enable(d);
  d.setControl({ targetVelocity: 1000 }); run(d, 1);
  d.injectFault(FaultKind.DRIVE_FAULT);
  assert.equal(d.state, State.FAULT);
  assert.equal(d.outputs.statusWord & 0x004f, 0x0008);
  assert.ok(d.outputs.errorCode !== 0);
  run(d, 1);
  assert.equal(d.outputs.velocityActual, 0);
  d.setControl({ controlWord: Cmd.SHUTDOWN }); d.step(DT);
  assert.equal(d.state, State.FAULT, 'sem reset a falha permanece');
  d.setControl({ controlWord: Cmd.FAULT_RESET }); d.step(DT);
  assert.equal(d.state, State.SWITCH_ON_DISABLED);
  assert.equal(d.outputs.statusWord, 0x0250);
  assert.equal(d.outputs.errorCode, 0);
});

test('reset de falha mantido em 0x0080 não repete (precisa de borda)', () => {
  const d = traction(); boot(d);
  d.setControl({ controlWord: Cmd.FAULT_RESET }); d.step(DT); // já mantido
  d.injectFault(FaultKind.DRIVE_FAULT);
  d.step(DT); d.step(DT);
  assert.equal(d.state, State.FAULT);
});

test('drive que não habilita: para em "Ligado"', () => {
  const d = traction(); boot(d);
  d.injectFault(FaultKind.WONT_ENABLE);
  enable(d);
  assert.equal(d.state, State.SWITCHED_ON);
  d.setControl({ targetVelocity: 500 }); run(d, 1);
  assert.equal(d.outputs.velocityActual, 0);
  d.clearConditions(); d.step(DT);
  assert.equal(d.state, State.OPERATION_ENABLED);
});

test('sem resposta na rede: ignora comandos e marca offline', () => {
  const d = traction(); boot(d); enable(d);
  d.setControl({ targetVelocity: 500 }); run(d, 1);
  d.injectFault(FaultKind.NO_RESPONSE);
  assert.equal(d.outputs.online, false);
  assert.equal(d.setControl({ targetVelocity: 0 }), false);
  run(d, 1);
  assert.equal(d.outputs.velocityActual, 500, 'comando perdido: eixo segue o último alvo');
  d.clearConditions();
  assert.equal(d.setControl({ targetVelocity: 0 }), true);
});

test('rampas configuráveis mudam o comportamento', () => {
  const d = new VirtualDrive(makeConfig('traction', { accel: 100 })); boot(d); enable(d);
  d.setControl({ targetVelocity: 1000 }); run(d, 1);
  assert.ok(Math.abs(d.outputs.velocityActual - 100) <= 1);
  d.updateConfig({ accel: 5000 }); run(d, 0.2);
  assert.ok(d.outputs.velocityActual > 900);
});

test('sem energia (não habilitado) o eixo para por inércia, mais lento que a parada rápida', () => {
  const d = traction(); boot(d); enable(d);
  d.setControl({ targetVelocity: 1000 }); run(d, 1);
  d.setControl({ controlWord: Cmd.DISABLE_VOLTAGE }); run(d, 0.5);
  const v = d.outputs.velocityActual;
  assert.ok(v > 0 && v < 1000, `v=${v}`);
});

test('reset do drive volta ao início', () => {
  const d = traction(); boot(d); enable(d);
  d.setControl({ targetVelocity: 500 }); run(d, 1);
  d.reset();
  assert.equal(d.state, State.NOT_READY);
  assert.equal(d.outputs.positionActual, 0);
});
