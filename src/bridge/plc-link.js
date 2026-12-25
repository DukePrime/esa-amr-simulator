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

export const BRIDGE_URL = 'http://127.0.0.1:8402';
export const NO_RESPONSE_STATUS = 0x0000;

export const statusToBytes = (sw) => [sw & 0xff, (sw >> 8) & 0xff];
export const bytesToControl = (qb1, qb2) => ((qb2 & 0xff) << 8) | (qb1 & 0xff);

export class PlcLink {
  /**
   * @param {{url?:string, fetchFn?:Function, timeoutMs?:number}} opts
   */
  constructor({ url = BRIDGE_URL, fetchFn = (...a) => globalThis.fetch(...a), timeoutMs = 400 } = {}) {
    this.url = url;
    this.fetchFn = fetchFn;
    this.timeoutMs = timeoutMs;
    this.enabled = false;
    this.busy = false;
    this.state = { connected: false, error: '', cw: null, qb: null, sw: null, ib: null, plcState: '', instance: '', exchanges: 0 };
  }

  enable() { this.enabled = true; this.state.error = ''; }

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
}
