import { test } from 'node:test';
import assert from 'node:assert/strict';
import { State, Cmd, STATUS_BASE, STATE_MASK, decodeCommand, nextState } from '../src/drive/cia402.js';

test('decodeCommand reconhece os comandos típicos', () => {
  assert.equal(decodeCommand(0x0006), 'SHUTDOWN');
  assert.equal(decodeCommand(0x0007), 'SWITCH_ON');
  assert.equal(decodeCommand(0x000f), 'ENABLE_OPERATION');
  assert.equal(decodeCommand(0x0002), 'QUICK_STOP');
  assert.equal(decodeCommand(0x0000), 'DISABLE_VOLTAGE');
  assert.equal(decodeCommand(0x001f), 'ENABLE_OPERATION'); // bit 4 não muda o comando
});

test('valores de status da partida (tabela combinada com o Nagabe)', () => {
  assert.equal(STATUS_BASE.READY_TO_SWITCH_ON, 0x0231);
  assert.equal(STATUS_BASE.SWITCHED_ON, 0x0233);
  assert.equal(STATUS_BASE.OPERATION_ENABLED, 0x0237);
  assert.equal(STATUS_BASE.SWITCH_ON_DISABLED, 0x0250); // resposta ao reset de falha
});

test('máscara do estado ignora remote e target reached', () => {
  assert.equal(0x0637 & STATE_MASK, 0x0037 & STATE_MASK);
  assert.equal(0x0237 & STATE_MASK, 0x0027);
});

test('sequência normal de partida', () => {
  let s = State.SWITCH_ON_DISABLED;
  s = nextState(s, Cmd.SHUTDOWN); assert.equal(s, State.READY_TO_SWITCH_ON);
  s = nextState(s, Cmd.SWITCH_ON); assert.equal(s, State.SWITCHED_ON);
  s = nextState(s, Cmd.ENABLE_OPERATION); assert.equal(s, State.OPERATION_ENABLED);
});

test('não pula etapas: 0x000F direto de "pronto" não habilita', () => {
  assert.equal(nextState(State.READY_TO_SWITCH_ON, Cmd.ENABLE_OPERATION), State.READY_TO_SWITCH_ON);
  assert.equal(nextState(State.SWITCH_ON_DISABLED, Cmd.SWITCH_ON), State.SWITCH_ON_DISABLED);
});

test('disable voltage derruba qualquer estado para ligação bloqueada', () => {
  for (const s of [State.READY_TO_SWITCH_ON, State.SWITCHED_ON, State.OPERATION_ENABLED]) {
    assert.equal(nextState(s, Cmd.DISABLE_VOLTAGE), State.SWITCH_ON_DISABLED);
  }
});

test('parada rápida', () => {
  assert.equal(nextState(State.OPERATION_ENABLED, Cmd.QUICK_STOP), State.QUICK_STOP_ACTIVE);
  assert.equal(nextState(State.SWITCHED_ON, Cmd.QUICK_STOP), State.SWITCH_ON_DISABLED);
});

test('falha só sai com borda de subida do reset', () => {
  assert.equal(nextState(State.FAULT, Cmd.SHUTDOWN), State.FAULT);
  assert.equal(nextState(State.FAULT, Cmd.FAULT_RESET, { faultResetEdge: false }), State.FAULT);
  assert.equal(nextState(State.FAULT, Cmd.FAULT_RESET, { faultResetEdge: true }), State.SWITCH_ON_DISABLED);
});

test('drive que não habilita fica em "Ligado"', () => {
  assert.equal(nextState(State.SWITCHED_ON, Cmd.ENABLE_OPERATION, { canEnable: false }), State.SWITCHED_ON);
});
