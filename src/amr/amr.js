// AMR com dois módulos de tração e direção: módulo 1 = TL1 (tração) + TL2 (direção),
// módulo 2 = TL3 (tração) + TL4 (direção). Cada drive é um VirtualDrive.
//
// Só lógica, sem tela. A POSIÇÃO dos módulos no chassi (módulo 1 na frente, módulo 2 atrás,
// no eixo longitudinal), o diâmetro da roda, a redução, a relação da direção e a distância entre
// módulos são SUPOSIÇÕES/ESTIMATIVAS (o PDF elétrico diz quais drives formam cada módulo, mas não a
// geometria). Trocar em AMR_CONFIG quando houver o desenho mecânico.
//
// Cinemática: cada roda motriz impõe uma velocidade (módulo, direção) ao ponto onde está.
// O corpo rígido tem 3 graus de liberdade (vx, vy, ω); com 2 rodas há 4 equações, então usamos
// o melhor ajuste (mínimos quadrados). O que sobra é o "arraste": as rodas brigando entre si.

import { VirtualDrive } from '../drive/virtual-drive.js';
import { makeConfig } from '../drive/config.js';

export const AMR_CONFIG = Object.freeze({
  estimated: true, // geometria do veículo e direção ainda estimadas; tração (diâmetro e redução) vem do AMR real (valor inicial offline)
  wheelDiameterM: 0.2, // AMR real: drivingWheelDiameter = 200.0 (provável mm; unidade não exportada)
  tractionGearRatio: 44.57, // volta do motor : volta da roda; AMR real: drivingGearRatio = 44.57 (Parameters, valor inicial offline; sentido motor:roda assumido)
  steeringCountsPerDeg: (10000 * 140) / 360, // ≈3888,9 cnt/°: CALCULADO (não medido) = pulsos/volta 10000 × redução de direção 140 (steeringGearRatio) ÷ 360; contagem = pulsos do motor (hipótese)
  moduleSpacingM: 1.47, // distância entre os centros dos dois módulos: lida do CAD (placas-base a x = ±735 mm), a confirmar na máquina
  bodyLengthM: 1.4,
  bodyWidthM: 0.8,
  // IDs de nó CANopen PROVISÓRIOS (o real vem do projeto TIA/CM CAN)
  nodeIds: { TL1: 1, TL2: 2, TL3: 3, TL4: 4 },
});

export const FIELDS_AMR = Object.freeze([
  { key: 'wheelDiameterM', label: 'Diâmetro da roda', unit: 'm', help: 'Diâmetro da roda de tração. Com a redução, converte rpm do motor em velocidade do veículo.' },
  { key: 'tractionGearRatio', label: 'Redução da tração', unit: ':1', help: 'Voltas do motor para uma volta da roda.' },
  { key: 'steeringCountsPerDeg', label: 'Contagens por grau (direção)', unit: 'cnt/°', help: 'Quantas contagens do drive de direção valem 1° de giro da roda.' },
  { key: 'moduleSpacingM', label: 'Distância entre módulos', unit: 'm', help: 'Distância entre os dois módulos de tração e direção. Define o raio das curvas.' },
]);

/** Um módulo: drive de tração + drive de direção + roda. */
export class WheelModule {
  constructor(index, tractionName, steeringName, nodeIds) {
    this.index = index; // 1 ou 2
    this.traction = new VirtualDrive(makeConfig('traction'), { nodeId: nodeIds[tractionName], name: tractionName });
    this.steering = new VirtualDrive(makeConfig('steering'), { nodeId: nodeIds[steeringName], name: steeringName });
    this.rollAngle = 0;
  }
  reset() { this.traction.reset(); this.steering.reset(); this.rollAngle = 0; }
  steerAngleDeg(cfg) { return this.steering.outputs.positionActual / cfg.steeringCountsPerDeg; }
  wheelSpeedMps(cfg) { return (this.traction.outputs.velocityActual / cfg.tractionGearRatio) * Math.PI * cfg.wheelDiameterM / 60; }
  step(dt, cfg) {
    this.traction.step(dt);
    this.steering.step(dt);
    this.rollAngle += (this.wheelSpeedMps(cfg) / (cfg.wheelDiameterM / 2)) * dt;
  }
}

export class Amr {
  constructor(config = AMR_CONFIG) {
    this.config = { ...config, nodeIds: { ...config.nodeIds } };
    const ids = this.config.nodeIds;
    this.modules = [new WheelModule(1, 'TL1', 'TL2', ids), new WheelModule(2, 'TL3', 'TL4', ids)];
    this.drives = {};
    for (const m of this.modules) { this.drives[m.traction.name] = m.traction; this.drives[m.steering.name] = m.steering; }
    this.resetPose();
  }

  updateConfig(patch) { this.config = { ...this.config, ...patch }; }

  /** Posição de cada módulo no eixo longitudinal do corpo: módulo 1 na frente (+x), módulo 2 atrás. */
  moduleX(i) { const h = this.config.moduleSpacingM / 2; return i === 0 ? h : -h; }

  resetPose() {
    this.pose = { x: 0, y: 0, theta: 0 }; // centro do corpo; metros e radianos; theta anti-horário
    this.velocity = { vx: 0, vy: 0, omega: 0 };
    this.slip = 0;
  }

  reset() {
    for (const m of this.modules) m.reset();
    this.resetPose();
  }

  /** Ângulo da roda do módulo i (0 ou 1) em graus, esquerda positiva. */
  steerAngleDeg(i) { return this.modules[i].steerAngleDeg(this.config); }
  wheelSpeedMps(i) { return this.modules[i].wheelSpeedMps(this.config); }

  step(dt) {
    const c = this.config;
    for (const m of this.modules) m.step(dt, c);

    // velocidade que cada roda quer, no referencial do corpo
    const w = this.modules.map((m, i) => {
      const s = m.wheelSpeedMps(c), d = (m.steerAngleDeg(c) * Math.PI) / 180;
      return { x: this.moduleX(i), ux: s * Math.cos(d), uy: s * Math.sin(d) };
    });
    const [f, r] = w; // f = frente (módulo 1), r = trás (módulo 2); f.x - r.x = distância
    const dx = f.x - r.x;
    const omega = (f.uy - r.uy) / dx;
    const vy = (f.uy - omega * f.x + (r.uy - omega * r.x)) / 2;
    const vx = (f.ux + r.ux) / 2;
    this.slip = Math.abs(f.ux - r.ux) / 2 + Math.abs((f.uy - omega * f.x) - (r.uy - omega * r.x)) / 2;
    this.velocity = { vx, vy, omega };

    const th = this.pose.theta;
    this.pose.x += (vx * Math.cos(th) - vy * Math.sin(th)) * dt;
    this.pose.y += (vx * Math.sin(th) + vy * Math.cos(th)) * dt;
    this.pose.theta += omega * dt;
  }
}
