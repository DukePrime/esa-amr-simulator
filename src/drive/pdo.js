// Camada de ligação "PLC ↔ drive": codifica e decodifica os PDOs CANopen padrão do EDS da MOONS.
// É só bytes. Não abre rede nem fala com o PLCSIM; a etapa 3 usa estas funções.
//
// Mapeamento padrão (EDS SingleAxis V1.1, nó N). CANopen envia o byte MENOS significativo primeiro.
//   RPDO1 0x200+N  6040 (controlword, U16)                       2 bytes
//   RPDO2 0x300+N  6040 + 607A (posição desejada, I32)           6 bytes
//   RPDO3 0x400+N  6040 + 60FF (velocidade desejada, I32)        6 bytes
//   TPDO1 0x180+N  6041 (statusword, U16)                        2 bytes
//   TPDO2 0x280+N  6064 (posição real, I32)                      4 bytes
//   TPDO3 0x380+N  606C (velocidade real, I32)                   4 bytes
//   TPDO4 0x480+N  6064 + 606C                                   8 bytes
// O mapeamento REAL usado pelo AMR vem do projeto TIA e pode ser diferente.

export const COB_BASE = Object.freeze({
  RPDO1: 0x200, RPDO2: 0x300, RPDO3: 0x400,
  TPDO1: 0x180, TPDO2: 0x280, TPDO3: 0x380, TPDO4: 0x480,
});

export const cobId = (pdo, nodeId) => COB_BASE[pdo] + nodeId;

function writer(len) {
  const buf = new DataView(new ArrayBuffer(len));
  return buf;
}
const bytes = (dv) => Array.from(new Uint8Array(dv.buffer));

/** Monta os dados de um RPDO (PLC → drive). */
export function encodeRpdo(pdo, { controlWord = 0, targetPosition = 0, targetVelocity = 0 } = {}) {
  if (pdo === 'RPDO1') { const d = writer(2); d.setUint16(0, controlWord, true); return bytes(d); }
  if (pdo === 'RPDO2') { const d = writer(6); d.setUint16(0, controlWord, true); d.setInt32(2, targetPosition, true); return bytes(d); }
  if (pdo === 'RPDO3') { const d = writer(6); d.setUint16(0, controlWord, true); d.setInt32(2, targetVelocity, true); return bytes(d); }
  throw new Error(`RPDO desconhecido: ${pdo}`);
}

/** Lê os dados de um RPDO e devolve os campos para VirtualDrive.setControl(). */
export function decodeRpdo(pdo, data) {
  const d = new DataView(Uint8Array.from(data).buffer);
  if (pdo === 'RPDO1') return { controlWord: d.getUint16(0, true) };
  if (pdo === 'RPDO2') return { controlWord: d.getUint16(0, true), targetPosition: d.getInt32(2, true) };
  if (pdo === 'RPDO3') return { controlWord: d.getUint16(0, true), targetVelocity: d.getInt32(2, true) };
  throw new Error(`RPDO desconhecido: ${pdo}`);
}

/**
 * Gera os TPDOs (drive → PLC) a partir de drive.outputs.
 * Sem resposta na rede: devolve null, ou seja, o PLC não recebe nada.
 */
export function buildTpdos(outputs) {
  if (!outputs.online) return null;
  const t1 = writer(2); t1.setUint16(0, outputs.statusWord, true);
  const t2 = writer(4); t2.setInt32(0, outputs.positionActual, true);
  const t3 = writer(4); t3.setInt32(0, outputs.velocityActual, true);
  const t4 = writer(8); t4.setInt32(0, outputs.positionActual, true); t4.setInt32(4, outputs.velocityActual, true);
  return { TPDO1: bytes(t1), TPDO2: bytes(t2), TPDO3: bytes(t3), TPDO4: bytes(t4) };
}

/** Aplica um RPDO recebido ao drive. Devolve falso se o drive não respondeu. */
export function applyRpdo(drive, pdo, data) {
  return drive.setControl(decodeRpdo(pdo, data));
}
