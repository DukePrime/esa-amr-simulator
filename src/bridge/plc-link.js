// Ligação página ↔ ponte PLCSIM Advanced (etapa 3, parte 2).
// A página manda o statusword do drive e recebe o controlword do PLC, por HTTP em localhost.
//
// MAPA DE BYTES (decisão de projeto, a confirmar com o projeto TIA real):
//   PLC → drive   %QB1 = byte MENOS significativo do controlword (6040), %QB2 = byte MAIS significativo.
//                 Ex.: 0x000F → QB1=0F, QB2=00.  Ex.: 0x0080 (fault reset) → QB1=80, QB2=00.
//   drive → PLC   %IB1 = byte MENOS significativo do statusword (6041), %IB2 = byte MAIS significativo.
//                 Ex.: 0x0237 → IB1=37, IB2=02.  Ex.: 0x0637 → IB1=37, IB2=06.
// É a ordem do CANopen (LSB primeiro), a mesma de pdo.js. No TIA leia %IW1/%QW1 só se o CM CAN
// já entregar a palavra nessa ordem; na dúvida compare byte a byte.
// "Sem resposta": quando o drive virtual está sem resposta, ou a página/ponte para de falar, o PLC
// recebe statusword 0x0000 (valor que não existe na máquina de estados CiA 402).

import { DRIVES, Q_TOTAL, packInputs, parseOutputs, applyOutputs, packEncoders } from './amr-map.js';

export const BRIDGE_URL = 'http://127.0.0.1:8402';
export const NO_RESPONSE_STATUS = 0x0000;

export const statusToBytes = (sw) => [sw & 0xff, (sw >> 8) & 0xff];
export const bytesToControl = (qb1, qb2) => ((qb2 & 0xff) << 8) | (qb1 & 0xff);

export class PlcLink {
  /**
   * @param {{url?:string, fetchFn?:Function, timeoutMs?:number}} opts
   */
  constructor({ url = BRIDGE_URL, fetchFn = (...a) => globalThis.fetch(...a), timeoutMs = 1500 } = {}) {
    this.url = url;
    this.fetchFn = fetchFn;
    this.timeoutMs = timeoutMs;
    this.enabled = false;
    this.id = Math.random().toString(36).slice(2, 10); // identifica esta página para a ponte (página única)
    this.busy = false;
    this.state = { connected: false, error: '', cw: null, qb: null, sw: null, ib: null, plcState: '', instance: '', exchanges: 0 };
  }

  enable() { this.enabled = true; this.state.error = ''; }

  /** "Usar esta página": na próxima troca, assume a ponte mesmo com outra página conectada (a outra é desconectada e NÃO reconecta sozinha). */
  takeOver() { this.takeNext = true; this.enable(); }

  disable() {
    this.enabled = false;
    this.state = { ...this.state, connected: false };
  }

  /** Uma troca: envia o status do drive, aplica o controlword recebido. Não lança erro. */
  async exchange(drive) {
    if (!this.enabled || this.busy) return false;
    this.busy = true;
    const out = drive.outputs;
    const sw = out.online ? out.statusWord & 0xffff : null; // null = sem resposta
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), this.timeoutMs);
    try {
      const res = await this.fetchFn(`${this.url}/io`, {
        method: 'POST',
        headers: { 'Content-Type': 'text/plain' }, // evita pré-verificação CORS
        body: JSON.stringify({ sw }),
        signal: ctrl.signal,
      });
      if (!res.ok) throw new Error(`ponte respondeu ${res.status}`);
      const j = await res.json();
      const cw = bytesToControl(j.qb[0], j.qb[1]);
      drive.setControl({ controlWord: cw });
      this.state = {
        connected: true, error: '', cw, qb: j.qb, sw, ib: j.ib ?? (sw === null ? [0, 0] : statusToBytes(sw)),
        plcState: j.plc ?? '', instance: j.instance ?? '', exchanges: this.state.exchanges + 1,
      };
      return true;
    } catch (e) {
      this.state = { ...this.state, connected: false, error: e.name === 'AbortError' ? 'ponte não respondeu a tempo' : String(e.message || e) };
      return false;
    } finally {
      clearTimeout(timer);
      this.busy = false;
    }
  }

  /**
   * Mapa real, 4 drives (TL1–TL4): envia os 12 B de entrada de cada drive e aplica os 16 B de saída
   * que o PLC escreveu. A ponte recebe {i:[48 bytes]} e devolve {q:[64 bytes]} (bytes %QB1..%QB64).
   * Com `encAngles` = [graus dianteira, graus traseira], manda também 8 B dos encoders de direção simulados (%IB49..56, v4); sem ele, só 48 B.
   * Não lança erro.
   */
  async exchangeAll(drives, encAngles = null) {
    if (!this.enabled || this.busy) return false;
    this.busy = true;
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), this.timeoutMs);
    const ib = [];
    try {
      for (let i = 0; i < DRIVES; i++) ib.push(...packInputs(drives[i]));
      if (encAngles) ib.push(...packEncoders(encAngles[0], encAngles[1]));
      const res = await this.fetchFn(`${this.url}/io4`, {
        method: 'POST', headers: { 'Content-Type': 'text/plain' }, body: JSON.stringify({ i: ib, id: this.id, ...(this.takeNext ? { take: true } : {}) }), signal: ctrl.signal,
      });
      if (res.status === 409) {
        if (this.state.connected) { // estava conectada e perdeu a ponte: outra página assumiu; não reconecta sozinha
          this.enabled = false;
          this.state = { ...this.state, connected: false, error: 'outra página assumiu a ponte; esta foi desconectada' };
          return false;
        }
        throw new Error('outra página já está conectada à ponte; use "Usar esta página" ou feche a outra');
      }
      if (!res.ok) throw new Error(`ponte respondeu ${res.status}`);
      this.takeNext = false;
      const j = await res.json();
      if (j.q && !Array.isArray(j.q) && Array.isArray(j.q.value)) j.q = j.q.value; // PowerShell 5.1 pode embrulhar o vetor
      if (!Array.isArray(j.q) || j.q.length < Q_TOTAL) throw new Error('resposta da ponte sem os 64 bytes de saída');
      const parsed = [];
      for (let i = 0; i < DRIVES; i++) { const p = parseOutputs(j.q, i); parsed.push(p); applyOutputs(drives[i], p); }
      this.state = {
        ...this.state, connected: true, error: '', q: j.q, ib, parsed, plcState: j.plc ?? '', instance: j.instance ?? '',
        exchanges: this.state.exchanges + 1,
      };
      return true;
    } catch (e) {
      this.state = { ...this.state, connected: false, error: e.name === 'AbortError' ? 'ponte não respondeu a tempo' : String(e.message || e) };
      return false;
    } finally {
      clearTimeout(timer);
      this.busy = false;
    }
  }

  /** Painel de operação: estado dos 4 drives lido do DB do PLC pela ponte. Não lança erro (devolve null). */
  async painelStatus() {
    if (!this.enabled) return null;
    try {
      const res = await this.fetchFn(`${this.url}/painel`, { method: 'GET' });
      if (!res.ok) return null;
      return await res.json();
    } catch { return null; }
  }

  /** Painel de operação: manda um comando (ligar, parar, reconhecer, velocidade, angulo). Devolve {ok, msg}. */
  async comando(acao, extra = {}) {
    if (!this.enabled) return { ok: false, msg: 'Conecte a página ao PLC primeiro.' };
    try {
      const res = await this.fetchFn(`${this.url}/cmd`, {
        method: 'POST', headers: { 'Content-Type': 'text/plain' }, body: JSON.stringify({ id: this.id, acao, ...extra }),
      });
      if (res.status === 409) return { ok: false, msg: 'Outra página está conectada à ponte.' };
      const j = await res.json();
      return res.ok ? { ok: j.ok !== false, msg: j.msg || '' } : { ok: false, msg: j.error || `ponte respondeu ${res.status}` };
    } catch (e) { return { ok: false, msg: String(e.message || e) }; }
  }
}
