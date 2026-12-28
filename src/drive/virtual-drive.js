// Drive virtual MOONS (comportamento CiA 402) visto pelo PLC.
//
// Esta classe só tem a LÓGICA do drive: recebe comandos (controlword, modo,
// velocidade ou posição desejada), avança no tempo com step(dt) e devolve
// status, velocidade e posição. Não sabe nada de PLC, PLCSIM, CAN ou tela.
// A ligação com o PLC (etapa 3) usa só setControl(), step() e outputs.

import {
  State, STATE_LABEL_PT, STATUS_BASE, SW_TARGET_REACHED, SW_SETPOINT_ACK,
  Mode, nextState, faultResetEdge,
} from './cia402.js';
import { makeConfig } from './config.js';

export const FaultKind = Object.freeze({
  DRIVE_FAULT: 'drive_fault', // drive entra em falha (estado FAULT, objeto 603F)
  NO_RESPONSE: 'no_response', // drive some da rede (sem TPDO, ignora RPDO)
  WONT_ENABLE: 'wont_enable', // drive não sai de "Ligado" para "Operação habilitada"
});

export const FAULT_LABEL_PT = Object.freeze({
  drive_fault: 'Drive em falha',
  no_response: 'Sem resposta na rede',
  wont_enable: 'Drive não habilita',
});

/** Código de erro DIDÁTICO usado na falha injetada (não é código real da MOONS). */
export const ERROR_CODE_INJECTED = 0xff01;

const sign = (x) => (x > 0 ? 1 : x < 0 ? -1 : 0);
const clamp = (x, lo, hi) => Math.min(hi, Math.max(lo, x));
const toInt32 = (x) => clamp(Math.round(x), -2147483648, 2147483647);

export class VirtualDrive {
  constructor(config = makeConfig('traction'), { nodeId = 1, name = 'Drive' } = {}) {
    this.config = { ...config };
    this.nodeId = nodeId;
    this.name = name;
    this.reset();
  }

  reset() {
    this.time = 0;
    this.state = State.NOT_READY;
    this.controlWord = 0;
    this.modeOfOperation = this.config.defaultMode;
    this.modeDisplay = this.config.defaultMode;
    this.targetVelocity = 0;
    this.targetPosition = 0;
    this.activeTargetPosition = 0;
    this.velocity = 0; // rpm
    this.position = 0; // contagens
    this.errorCode = 0;
    this.setpointAck = false;
    this.faults = { no_response: false, wont_enable: false };
    this._resetPending = false;
    this._newSetpointPending = false;
    this.log = [];
    this._note('Drive ligado (reset).');
  }

  updateConfig(patch) {
    this.config = { ...this.config, ...patch };
  }

  /** Falha, ou condição de aula, injetada pelo instrutor. */
  injectFault(kind) {
    if (kind === FaultKind.DRIVE_FAULT) {
      this.errorCode = ERROR_CODE_INJECTED;
      this._enter(State.FAULT, `Falha injetada (603F = 0x${ERROR_CODE_INJECTED.toString(16).toUpperCase()}).`);
    } else if (kind === FaultKind.NO_RESPONSE || kind === FaultKind.WONT_ENABLE) {
      this.faults[kind] = true;
      this._note(`Condição injetada: ${FAULT_LABEL_PT[kind]}.`);
    } else {
      throw new Error(`Falha desconhecida: ${kind}`);
    }
  }

  /** Remove as condições "sem resposta" e "não habilita". A falha do drive sai com reset (0x0080). */
  clearConditions() {
    this.faults.no_response = false;
    this.faults.wont_enable = false;
    this._note('Condições de rede/habilitação removidas.');
  }

  get online() {
    return !this.faults.no_response;
  }

  /** Comandos vindos do PLC. Parciais são aceitos. Sem resposta na rede = comando perdido. */
  setControl({ controlWord, modeOfOperation, targetVelocity, targetPosition } = {}) {
    if (!this.online) return false;
    if (controlWord !== undefined) {
      const cw = controlWord & 0xffff;
      if (faultResetEdge(this.controlWord, cw)) this._resetPending = true;
      if (((this.controlWord >> 4) & 1) === 0 && ((cw >> 4) & 1) === 1) this._newSetpointPending = true;
      this.controlWord = cw;
    }
    if (modeOfOperation !== undefined) this.modeOfOperation = modeOfOperation | 0;
    if (targetVelocity !== undefined) this.targetVelocity = toInt32(targetVelocity);
    if (targetPosition !== undefined) this.targetPosition = toInt32(targetPosition);
    return true;
  }

  /** Avança a simulação `dt` segundos. */
  step(dt) {
    if (!(dt > 0)) return;
    this.time += dt;
    const cfg = this.config;

    // modo de operação: só aceita modos suportados
    if (this.modeOfOperation === Mode.PROFILE_POSITION || this.modeOfOperation === Mode.PROFILE_VELOCITY) {
      this.modeDisplay = this.modeOfOperation;
    }

    // máquina de estados
    const before = this.state;
    const next = nextState(this.state, this.controlWord, {
      faultResetEdge: this._resetPending,
      canEnable: !this.faults.wont_enable,
    });
    if (next !== before) {
      if (before === State.FAULT) this.errorCode = 0;
      this._enter(next);
    }
    this._resetPending = false;

    // modo posição: início do movimento
    const posMode = this.modeDisplay === Mode.PROFILE_POSITION;
    if (this.state === State.OPERATION_ENABLED && posMode) {
      if (cfg.positionStartMode === 'immediate') {
        this.activeTargetPosition = this.targetPosition;
      } else {
        if (this._newSetpointPending) {
          this.activeTargetPosition = this.targetPosition;
          this.setpointAck = true;
        }
        if (((this.controlWord >> 4) & 1) === 0) this.setpointAck = false;
      }
    } else {
      this.setpointAck = false;
    }
    this._newSetpointPending = false;

    // movimento
    switch (this.state) {
      case State.OPERATION_ENABLED:
        if (posMode) this._stepPosition(dt);
        else this._stepVelocity(dt, this.targetVelocity);
        break;
      case State.QUICK_STOP_ACTIVE:
        this._ramp(dt, 0, cfg.quickStopDecel);
        this._integrate(dt);
        if (this.velocity === 0) this._enter(State.SWITCH_ON_DISABLED, 'Parada rápida concluída.');
        break;
      case State.FAULT:
        this._ramp(dt, 0, cfg.quickStopDecel);
        this._integrate(dt);
        break;
      default:
        this._ramp(dt, 0, cfg.coastDecel);
        this._integrate(dt);
    }
  }

  get targetReached() {
    if (this.state !== State.OPERATION_ENABLED) return false;
    const cfg = this.config;
    if (this.modeDisplay === Mode.PROFILE_POSITION) {
      return Math.abs(this.activeTargetPosition - this.position) <= cfg.positionWindow && this.velocity === 0;
    }
    return Math.abs(this.targetVelocity - this.velocity) <= cfg.velocityTolerance;
  }

  get statusWord() {
    let sw = STATUS_BASE[this.state];
    if (this.targetReached) sw |= SW_TARGET_REACHED;
    if (this.setpointAck) sw |= SW_SETPOINT_ACK;
    return sw;
  }

  /** O que o PLC enxerga (TPDOs): status, erro, modo, velocidade e posição reais. */
  get outputs() {
    return {
      online: this.online,
      statusWord: this.statusWord,
      errorCode: this.errorCode,
      modeDisplay: this.modeDisplay,
      velocityActual: toInt32(this.velocity),
      positionActual: toInt32(this.position),
    };
  }

  snapshot() {
    return {
      time: this.time,
      state: this.state,
      stateLabel: STATE_LABEL_PT[this.state],
      controlWord: this.controlWord,
      modeOfOperation: this.modeOfOperation,
      targetVelocity: this.targetVelocity,
      targetPosition: this.targetPosition,
      activeTargetPosition: this.activeTargetPosition,
      targetReached: this.targetReached,
      faults: { ...this.faults },
      ...this.outputs,
    };
  }

  // ---- internos ----

  _stepVelocity(dt, target) {
    const cfg = this.config;
    const t = clamp(target, -cfg.maxVelocity, cfg.maxVelocity);
    const speedingUp = Math.abs(t) > Math.abs(this.velocity) && (sign(t) === sign(this.velocity) || this.velocity === 0);
    this._ramp(dt, t, speedingUp ? cfg.accel : cfg.decel);
    this._integrate(dt);
  }

  _stepPosition(dt) {
    const cfg = this.config;
    const target = clamp(this.activeTargetPosition, cfg.positionMin, cfg.positionMax);
    const cps = cfg.countsPerRev / 60; // contagens/s por rpm
    const dist = target - this.position;
    if (Math.abs(dist) < 0.5 && Math.abs(this.velocity) * cps * dt < 1) {
      this.position = target;
      this.velocity = 0;
      return;
    }
    // velocidade máxima da qual ainda dá para frear antes do alvo
    const decelCps = cfg.decel * cps;
    const vSafe = Math.sqrt(2 * decelCps * Math.abs(dist)) / cps; // rpm
    const desired = sign(dist) * Math.min(cfg.profileVelocity, cfg.maxVelocity, vSafe);
    const speedingUp = Math.abs(desired) > Math.abs(this.velocity) && (sign(desired) === sign(this.velocity) || this.velocity === 0);
    this._ramp(dt, desired, speedingUp ? cfg.accel : cfg.decel);
    const prev = this.position;
    this._integrate(dt);
    // não ultrapassa o alvo
    if (sign(target - prev) !== 0 && sign(target - this.position) !== sign(target - prev)) {
      this.position = target;
      this.velocity = 0;
    }
  }

  _ramp(dt, target, rate) {
    const maxDelta = rate * dt;
    const delta = target - this.velocity;
    this.velocity = Math.abs(delta) <= maxDelta ? target : this.velocity + sign(delta) * maxDelta;
  }

  _integrate(dt) {
    this.position += this.velocity * (this.config.countsPerRev / 60) * dt;
  }

  _enter(state, text) {
    const old = this.state;
    this.state = state;
    this._note(text ?? `${STATE_LABEL_PT[old]} → ${STATE_LABEL_PT[state]}.`);
  }

  _note(text) {
    this.log.push({ t: this.time, text });
    if (this.log.length > 200) this.log.shift();
  }
}
