// Parâmetros dos drives virtuais.
//
// ATENÇÃO: TODOS os números abaixo são ESTIMADOS (decisão de projeto provisória).
// Nenhum veio do manual da MOONS nem do projeto TIA do AMR real. Quando tivermos os
// parâmetros reais (rampas 6083/6084/6085, velocidades 6081/607F, relação de
// transmissão, limites de curso), é só trocar os valores aqui ou na tela.
//
// Unidades do modelo:
//   velocidade  = rpm do eixo do motor
//   posição     = contagens (counts) do encoder; countsPerRev = contagens por volta
//   aceleração  = rpm por segundo

import { Mode } from './cia402.js';

export const ESTIMATED_NOTE =
  'Valores ESTIMADOS (não vêm do manual MOONS nem do AMR real). Trocar quando houver parâmetros reais.';

/** Campos editáveis na tela, com rótulo e unidade. */
export const CONFIG_FIELDS = Object.freeze([
  { key: 'maxVelocity', label: 'Velocidade máxima', unit: 'rpm', help: 'Teto de velocidade. Pedidos acima disso são cortados.' },
  { key: 'accel', label: 'Aceleração', unit: 'rpm/s', help: 'Quanto a velocidade sobe por segundo ao acelerar. Menor = rampa mais lenta.' },
  { key: 'decel', label: 'Desaceleração', unit: 'rpm/s', help: 'Quanto a velocidade cai por segundo ao frear em operação.' },
  { key: 'quickStopDecel', label: 'Parada rápida / falha', unit: 'rpm/s', help: 'Rampa de freio da parada rápida (0002) e da falha. Costuma ser mais forte que a normal.' },
  { key: 'coastDecel', label: 'Parada por inércia (sem habilitar)', unit: 'rpm/s', help: 'Quando o drive não está habilitado, o eixo para por inércia, bem devagar.' },
  { key: 'profileVelocity', label: 'Velocidade do perfil (modo posição)', unit: 'rpm', help: 'No modo posição, a velocidade de cruzeiro entre sair e chegar ao alvo.' },
  { key: 'countsPerRev', label: 'Contagens por volta', unit: 'cnt', help: 'Quantas contagens do encoder valem uma volta do motor. Liga rpm a contagens.' },
  { key: 'positionMin', label: 'Limite de posição mínimo', unit: 'cnt', help: 'Menor posição aceita. Na direção representa o fim de curso.' },
  { key: 'positionMax', label: 'Limite de posição máximo', unit: 'cnt', help: 'Maior posição aceita. Na direção representa o fim de curso.' },
]);

const common = {
  estimated: true,
  accel: 1000,
  decel: 1000,
  quickStopDecel: 5000,
  coastDecel: 200,
  countsPerRev: 10000,
  velocityTolerance: 2, // rpm para "alvo atingido"
  positionWindow: 10, // contagens para "alvo atingido"
  positionStartMode: 'immediate', // 'immediate' | 'newSetpoint' (bit 4, como no CiA 402 real)
};

export const PRESETS = Object.freeze({
  traction: Object.freeze({
    ...common,
    id: 'traction',
    label: 'Tração (TL1 / TL3)',
    defaultMode: Mode.PROFILE_VELOCITY,
    maxVelocity: 3000,
    profileVelocity: 1000,
    accel: 1500,
    decel: 1500,
    positionMin: -2147483648,
    positionMax: 2147483647,
  }),
  steering: Object.freeze({
    ...common,
    id: 'steering',
    label: 'Direção (TL2 / TL4)',
    defaultMode: Mode.PROFILE_POSITION,
    maxVelocity: 3000,
    profileVelocity: 200,
    accel: 400,
    decel: 400,
    positionMin: -350000, // ±90° da roda com 3888,9 cnt/° (calculado)
    positionMax: 350000,
  }),
});

export function makeConfig(presetId = 'traction', overrides = {}) {
  const base = PRESETS[presetId];
  if (!base) throw new Error(`Preset desconhecido: ${presetId}`);
  return { ...base, ...overrides };
}
