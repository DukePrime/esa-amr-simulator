// Módulo de tração e direção: dois drives virtuais (tração TL1/TL3 e direção TL2/TL4)
// mais a cinemática de uma roda motriz que esterça (modelo de triciclo, vista de cima).
//
// Só lógica, sem tela. Os números de engrenagem, diâmetro da roda e distância entre eixos são
// ESTIMADOS (não vêm do projeto mecânico do AMR real). Trocar em MODULE_CONFIG quando houver
// BOM/desenho 2D com esses dados.

import { VirtualDrive } from '../drive/virtual-drive.js';
import { makeConfig } from '../drive/config.js';

export const MODULE_CONFIG = Object.freeze({
  estimated: true,
  wheelDiameterM: 0.2, // diâmetro da roda motriz
  tractionGearRatio: 10, // volta do motor : volta da roda
  steeringCountsPerDeg: 50000 / 90, // contagens do drive de direção por grau (±50000 cnt = ±90°)
  wheelbaseM: 1.2, // distância do eixo traseiro (passivo) até a roda motriz
  bodyLengthM: 1.4,
  bodyWidthM: 0.8,
});

export const FIELDS_MODULE = Object.freeze([
  { key: 'wheelDiameterM', label: 'Diâmetro da roda', unit: 'm', help: 'Diâmetro da roda de tração. Com a redução, converte rpm do motor em velocidade do veículo.' },
  { key: 'tractionGearRatio', label: 'Redução da tração', unit: ':1', help: 'Voltas do motor para uma volta da roda.' },
  { key: 'steeringCountsPerDeg', label: 'Contagens por grau (direção)', unit: 'cnt/°', help: 'Quantas contagens do drive de direção valem 1° de giro da roda.' },
  { key: 'wheelbaseM', label: 'Distância entre eixos', unit: 'm', help: 'Do eixo traseiro passivo até a roda motriz. Define o raio da curva.' },
]);

export class DriveModule {
  constructor(config = MODULE_CONFIG) {
    this.config = { ...config };
    this.traction = new VirtualDrive(makeConfig('traction'), { nodeId: 1, name: 'TL1' });
    this.steering = new VirtualDrive(makeConfig('steering'), { nodeId: 2, name: 'TL2' });
    this.drives = { traction: this.traction, steering: this.steering };
    this.resetPose();
  }

  updateConfig(patch) {
    this.config = { ...this.config, ...patch };
  }

  resetPose() {
    this.pose = { x: 0, y: 0, theta: 0 }; // metros e radianos; eixo traseiro; theta anti-horário
    this.rollAngle = 0; // rotação acumulada da roda (rad)
  }

  reset() {
    this.traction.reset();
    this.steering.reset();
    this.resetPose();
  }

  /** Ângulo da roda em graus (positivo = para a esquerda), vindo da posição REAL do drive de direção. */
  get steerAngleDeg() {
    return this.steering.outputs.positionActual / this.config.steeringCountsPerDeg;
  }

  /** Velocidade da roda no solo em m/s, vinda da velocidade REAL do drive de tração. */
  get wheelSpeedMps() {
    const c = this.config;
    return (this.traction.outputs.velocityActual / c.tractionGearRatio) * Math.PI * c.wheelDiameterM / 60;
  }

  step(dt) {
    this.traction.step(dt);
    this.steering.step(dt);
    const c = this.config;
    const v = this.wheelSpeedMps;
    const d = (this.steerAngleDeg * Math.PI) / 180;
    this.rollAngle += (v / (c.wheelDiameterM / 2)) * dt;
    this.pose.theta += ((v * Math.sin(d)) / c.wheelbaseM) * dt;
    this.pose.x += v * Math.cos(d) * Math.cos(this.pose.theta) * dt;
    this.pose.y += v * Math.cos(d) * Math.sin(this.pose.theta) * dt;
  }
}
