// Constantes e máquina de estados CiA 402 (DSP402) de um drive CANopen.
// ORIGEM: valores típicos do padrão CiA 402. NÃO foram lidos do manual da MOONS.
// Status: EM REVISÃO até conferir com o manual ou com um drive real.

/** Estados da máquina de estados CiA 402. */
export const State = Object.freeze({
  NOT_READY: 'NOT_READY',
  SWITCH_ON_DISABLED: 'SWITCH_ON_DISABLED',
  READY_TO_SWITCH_ON: 'READY_TO_SWITCH_ON',
  SWITCHED_ON: 'SWITCHED_ON',
  OPERATION_ENABLED: 'OPERATION_ENABLED',
  QUICK_STOP_ACTIVE: 'QUICK_STOP_ACTIVE',
  FAULT: 'FAULT',
});

/** Nomes em português para a tela e para os logs. */
export const STATE_LABEL_PT = Object.freeze({
  NOT_READY: 'Não pronto para ligar',
  SWITCH_ON_DISABLED: 'Ligação bloqueada',
  READY_TO_SWITCH_ON: 'Pronto para ligar',
  SWITCHED_ON: 'Ligado',
  OPERATION_ENABLED: 'Operação habilitada',
  QUICK_STOP_ACTIVE: 'Parada rápida ativa',
  FAULT: 'Falha',
});

/** Comandos típicos da controlword (objeto 6040). */
export const Cmd = Object.freeze({
  DISABLE_VOLTAGE: 0x0000,
  SHUTDOWN: 0x0006,
  SWITCH_ON: 0x0007,
  QUICK_STOP: 0x0002,
  ENABLE_OPERATION: 0x000f,
  FAULT_RESET: 0x0080,
  NEW_SETPOINT: 0x001f, // enable operation + bit 4 (novo setpoint, modo posição)
});

/** Valores base da statusword (objeto 6041), sem os bits dinâmicos. */
export const STATUS_BASE = Object.freeze({
  NOT_READY: 0x0200,
  SWITCH_ON_DISABLED: 0x0250,
  READY_TO_SWITCH_ON: 0x0231,
  SWITCHED_ON: 0x0233,
  OPERATION_ENABLED: 0x0237,
  QUICK_STOP_ACTIVE: 0x0217,
  FAULT: 0x0218,
});

/** Bits dinâmicos da statusword. */
export const SW_TARGET_REACHED = 0x0400; // bit 10
export const SW_SETPOINT_ACK = 0x1000; // bit 12 (modo posição)

/** Máscara para comparar só o estado (ignora remote, target reached etc.). */
export const STATE_MASK = 0x006f;

/** Modos de operação (objeto 6060/6061). */
export const Mode = Object.freeze({
  PROFILE_POSITION: 1,
  PROFILE_VELOCITY: 3,
});

export const MODE_LABEL_PT = Object.freeze({
  1: 'Posição (perfil)',
  3: 'Velocidade (perfil)',
});

const bit = (word, n) => (word >> n) & 1;

/**
 * Decodifica a controlword em um comando da máquina de estados.
 * Máscaras do padrão: bit0 liga, bit1 habilita tensão, bit2 parada rápida (0 = ativa),
 * bit3 habilita operação, bit7 reset de falha.
 */
export function decodeCommand(cw) {
  const w = cw & 0xffff;
  if ((w & 0x02) === 0) return 'DISABLE_VOLTAGE';
  if ((w & 0x06) === 0x02) return 'QUICK_STOP';
  if ((w & 0x0f) === 0x06) return 'SHUTDOWN';
  if ((w & 0x0f) === 0x07) return 'SWITCH_ON';
  if ((w & 0x0f) === 0x0f) return 'ENABLE_OPERATION';
  return 'NONE';
}

/**
 * Próximo estado dado o estado atual e a controlword.
 * `faultResetEdge` = bit 7 subiu agora (reset só vale na borda de subida).
 * `canEnable` = falso simula "drive que não habilita".
 */
export function nextState(state, cw, { faultResetEdge = false, canEnable = true } = {}) {
  if (state === State.FAULT) {
    return faultResetEdge ? State.SWITCH_ON_DISABLED : State.FAULT;
  }
  if (state === State.NOT_READY) return State.SWITCH_ON_DISABLED;

  const cmd = decodeCommand(cw);
  if (cmd === 'DISABLE_VOLTAGE') return State.SWITCH_ON_DISABLED;

  switch (state) {
    case State.SWITCH_ON_DISABLED:
      return cmd === 'SHUTDOWN' ? State.READY_TO_SWITCH_ON : state;
    case State.READY_TO_SWITCH_ON:
      if (cmd === 'SWITCH_ON') return State.SWITCHED_ON;
      if (cmd === 'QUICK_STOP') return State.SWITCH_ON_DISABLED;
      return state;
    case State.SWITCHED_ON:
      if (cmd === 'SHUTDOWN') return State.READY_TO_SWITCH_ON;
      if (cmd === 'ENABLE_OPERATION') return canEnable ? State.OPERATION_ENABLED : state;
      if (cmd === 'QUICK_STOP') return State.SWITCH_ON_DISABLED;
      return state;
    case State.OPERATION_ENABLED:
      if (cmd === 'SHUTDOWN') return State.READY_TO_SWITCH_ON;
      if (cmd === 'SWITCH_ON') return State.SWITCHED_ON;
      if (cmd === 'QUICK_STOP') return State.QUICK_STOP_ACTIVE;
      return state;
    case State.QUICK_STOP_ACTIVE:
      // sai para "ligação bloqueada" quando o eixo para (tratado no drive);
      // enable operation (0x0F) reabilita, como permite a norma (opcional).
      if (cmd === 'ENABLE_OPERATION') return State.OPERATION_ENABLED;
      return state;
    default:
      return state;
  }
}

export const faultResetEdge = (prevCw, cw) => bit(prevCw, 7) === 0 && bit(cw, 7) === 1;
