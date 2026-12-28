// Painel de operação do simulador (IHM do SIMULADOR, não do AMR real): textos em português simples e limites seguros.
// Os comandos vão pela ponte para a DB_Drives_Real do PLC de teste (AMR_Test); o PLC continua no comando.

export const LIMITES = Object.freeze({ rpmMax: 2130, anguloMax: 90, vxMax: 0.5, vyMax: 0.35, aMax: 25 }); // faixas seguras do simulador
export const FUNCAO_TL = Object.freeze({ 1: 'TL1 · tração dianteira', 2: 'TL2 · direção dianteira', 3: 'TL3 · tração traseira', 4: 'TL4 · direção traseira' });

export const limitar = (v, lo, hi) => Math.min(hi, Math.max(lo, Number.isFinite(+v) ? +v : 0));

const ERROS = {
  1: ['Tempo esgotado ao ligar', 'clique em Reconhecer falha e depois em Ligar'],
  2: ['Drive em falha', 'clique em Reconhecer falha e depois em Ligar'],
  3: ['Sem resposta do drive', 'confira se a página está conectada e o drive "na rede", depois Reconhecer falha e Ligar'],
  4: ['O drive saiu de operação', 'clique em Reconhecer falha e depois em Ligar'],
  5: ['Ponte sem vida (a ponte parou)', 'confirme a ponte rodando e a página conectada, depois Reconhecer falha e Ligar'],
  6: ['Fim de curso da direção (passou de 90°)', 'clique em Reconhecer falha e depois em Ligar; a direção volta sozinha para 90°'],
};

/** Status geral do AMR para a vista 3D. Com PLC: pelos drives lidos na DB; sem PLC (tls nulo): pelos drives virtuais. */
export function statusGeral(tls, estadosDrives = []) {
  if (tls) {
    const falha = tls.find((t) => t.estado === 90);
    if (falha) return { texto: `Falha (erro ${falha.erro}${falha.erro === 6 ? ': fim de curso' : ''})`, nivel: 'bad' };
    if (tls.every((t) => t.estado === 40)) return { texto: 'Operacional', nivel: 'ok' };
    if (tls.some((t) => t.estado >= 10 && t.estado <= 30)) return { texto: 'Ligando…', nivel: 'warn' };
    return { texto: 'Parado', nivel: 'warn' };
  }
  if (estadosDrives.includes('FAULT')) return { texto: 'Falha', nivel: 'bad' };
  if (estadosDrives.length && estadosDrives.every((e) => e === 'OPERATION_ENABLED')) return { texto: 'Operacional', nivel: 'ok' };
  return { texto: 'Parado', nivel: 'warn' };
}

/** Estado e erro do programa do PLC (DB_Drives_Real) em português simples, com o que fazer. */
export function describeDrive(estado, erro) {
  if (estado === 90) {
    const [t, a] = ERROS[erro] || [`Erro ${erro}`, 'clique em Reconhecer falha e depois em Ligar'];
    return { texto: `Bloqueado por erro ${erro}: ${t}`, acao: `Para sair: ${a}.`, nivel: 'bad' };
  }
  if (estado === 40) return { texto: 'Em operação', acao: 'Pronto para receber velocidade e ângulo.', nivel: 'ok' };
  if (estado === 10 || estado === 20 || estado === 30) return { texto: 'Ligando…', acao: 'Aguarde alguns segundos.', nivel: 'warn' };
  if (estado === 0) return { texto: 'Parado (ligação bloqueada)', acao: 'Para sair: clique em Ligar.', nivel: 'warn' };
  return { texto: `Estado ${estado} desconhecido`, acao: 'Clique em Reconhecer falha e depois em Ligar.', nivel: 'bad' };
}
