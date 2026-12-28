// Mapa de bytes do CM CAN do projeto de teste, no formato REAL do AMR (4 drives, TL1–TL4 = M1–M4).
//
// ORIGEM (docs/06-dados-reais-amr-can.md e docs/instrucoes/06): por drive, 16 B de saída (PLC → drive) e
// 12 B de entrada (drive → PLC), lidos no projeto TIA do AMR; M3/M4 confirmados iguais a M1/M2.
// DECISÃO DE PROJETO: no módulo de teste os dados começam no byte 1 (byte 0 = byte do Manager),
// não em 2000 como no AMR real. Todos os inteiros em ordem CANopen (byte menos significativo primeiro).
//
//   Saída (%QB) +0 ControlWord U16 | +2 TargetVelocity I32 (pulsos/s) | +6 ModesOfOperation I8
//               +7 Reserved I8 (cópia do modo, como no PLC do AMR) | +8 ProfileAcceleration U32 | +12 ProfileDeceleration U32
//   Entrada (%IB) +0 StatusWord U16 | +2 VelocityActualValue I32 (pulsos/s) | +6 ErrorCode U16 | +8 Current I16 | +10 Temperature U16
//
// Velocidade em pulsos/s (o PLC do AMR converte rpm → pulsos/s com PulsesPerRevolution, valor NÃO lido);
// aqui a conversão usa config.countsPerRev do drive virtual (ESTIMADO, 10000).
// Corrente e temperatura: o drive virtual ainda não simula; vão como 0 (dado não simulado).
//
// ENCODERS DE DIREÇÃO SIMULADOS (v4, 26/12/2026; DECISÃO DE PROJETO, só simulador, fora do mapa real dos drives):
//   %IB49..52 = encoder da direção dianteira (TL2), %IB53..56 = encoder da direção traseira (TL4), cada um 6004 Position Value U32 (CANopen, LSB primeiro).
//   Real (DB Parameters): TZBOT 12 bits por volta x 16 voltas = 65536 valores para a escala de -720 a +720; aqui o centro (0 graus) = 32768 e
//   raw = 32768 + graus x 65536 / 1440. O sentido invertido (InvertDirection) e o preset do AMR real NÃO são simulados. Ângulo = graus da roda.

export const DRIVES = 4;
export const OUT_BYTES = 16;
export const IN_BYTES = 12;
export const FIRST_BYTE = 1; // byte 0 = Manager
export const Q_TOTAL = DRIVES * OUT_BYTES; // 64
export const I_TOTAL = DRIVES * IN_BYTES; // 48
export const ENC_BYTES = 8; // 2 encoders x 4 B, a partir de %IB49
export const I_EXT_TOTAL = I_TOTAL + ENC_BYTES; // 56
export const ENC_CENTER = 32768;
export const ENC_RANGE_DEG = 1440; // escala -720..+720 (DB Parameters) em 65536 valores

export const qOffset = (i) => i * OUT_BYTES; // posição dentro do vetor de 64 B lidos a partir de %QB1
export const iOffset = (i) => i * IN_BYTES;

const u16 = (b, o) => (b[o] & 0xff) | ((b[o + 1] & 0xff) << 8);
const i32 = (b, o) => ((b[o] & 0xff) | ((b[o + 1] & 0xff) << 8) | ((b[o + 2] & 0xff) << 16) | ((b[o + 3] & 0xff) << 24)) | 0;
const u32 = (b, o) => i32(b, o) >>> 0;
const put16 = (b, o, v) => { b[o] = v & 0xff; b[o + 1] = (v >> 8) & 0xff; };
const put32 = (b, o, v) => { b[o] = v & 0xff; b[o + 1] = (v >> 8) & 0xff; b[o + 2] = (v >> 16) & 0xff; b[o + 3] = (v >> 24) & 0xff; };

/** Lê os 16 B de saída do PLC para o drive i (q = vetor de 64 B a partir de %QB1). */
export function parseOutputs(q, i) {
  const o = qOffset(i);
  const s8 = (v) => (v << 24) >> 24;
  return {
    controlWord: u16(q, o), targetVelocityPps: i32(q, o + 2), mode: s8(q[o + 6] & 0xff), modeCopy: s8(q[o + 7] & 0xff),
    profileAccel: u32(q, o + 8), profileDecel: u32(q, o + 12),
  };
}

/** Monta os 16 B de saída (usado em testes e simulações do lado do PLC). */
export function packOutputs({ controlWord = 0, targetVelocityPps = 0, mode = 0, profileAccel = 0, profileDecel = 0 } = {}) {
  const b = new Array(OUT_BYTES).fill(0);
  put16(b, 0, controlWord); put32(b, 2, targetVelocityPps); b[6] = mode & 0xff; b[7] = mode & 0xff;
  put32(b, 8, profileAccel); put32(b, 12, profileDecel);
  return b;
}

/** Monta os 12 B de entrada do drive virtual (sem resposta = tudo 0, statusword 0000). */
export function packInputs(drive) {
  const b = new Array(IN_BYTES).fill(0);
  const out = drive.outputs;
  if (!out.online) return b;
  const cpr = drive.config.countsPerRev;
  put16(b, 0, out.statusWord);
  put32(b, 2, Math.round((out.velocityActual * cpr) / 60));
  put16(b, 6, out.errorCode);
  return b;
}

/** Aplica ao drive virtual o que o PLC mandou. Perdido se o drive está sem resposta. */
export function applyOutputs(drive, p) {
  const cpr = drive.config.countsPerRev;
  const rpm = (p.targetVelocityPps * 60) / cpr;
  if (p.profileAccel > 0) drive.config.accel = (p.profileAccel * 60) / cpr;
  if (p.profileDecel > 0) drive.config.decel = (p.profileDecel * 60) / cpr;
  return drive.setControl({ controlWord: p.controlWord, modeOfOperation: p.mode, targetVelocity: rpm });
}

/** Valor bruto (6004, U32) do encoder simulado para um ângulo de roda em graus (limitado à escala). */
export function encoderRaw(angleDeg) {
  const v = Math.round(ENC_CENTER + (angleDeg * 65536) / ENC_RANGE_DEG);
  return Math.max(0, Math.min(65535, v));
}

/** Ângulo em graus a partir do valor bruto do encoder. */
export const encoderAngle = (raw) => ((raw - ENC_CENTER) * ENC_RANGE_DEG) / 65536;

/** 8 B dos encoders simulados: [direção dianteira (TL2), direção traseira (TL4)], graus da roda. */
export function packEncoders(frontDeg, rearDeg) {
  const b = new Array(ENC_BYTES).fill(0);
  put32(b, 0, encoderRaw(frontDeg)); put32(b, 4, encoderRaw(rearDeg));
  return b;
}
