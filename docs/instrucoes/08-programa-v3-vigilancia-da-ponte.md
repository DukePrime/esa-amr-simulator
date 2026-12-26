# 08 — Programa v3: vigilância da ponte (contador de vida)

Status: **Validado por teste registrado** (26/12/2026, 02:46): ponte encerrada à força → os 4 drives em Estado 90, Erro 5, velocidade 0 em até 1 s; recuperação por Reiniciar + Ligar.

## Por que
No teste da v2, ao encerrar o processo da ponte à força, o CLP não percebeu (as entradas %IB congelam) e os drives seguiram a 300 rpm. Só a página parada era detectada (a ponte zera as entradas).

## O que muda
- **Ponte** (`bridge/plcsim-ponte-parte3.ps1`): a cada ciclo (~100 ms) escreve um contador de 1 a 255 no byte **%IB63**. Os bytes dos drives (%IB1..48 e %QB1..64) não mudam.
- **CLP** (`DB_Drives_Real` / `FC_Drives_Real`): lê %IB63; se o valor não mudar por **1 s**, `Ponte_Ok` = FALSE. Drive em operação vai a **Erro 5 / Estado 90** (controlword 0000, velocidade 0); a partida fica bloqueada e o `ReconhecerFalha` só limpa com a ponte viva. Não religa sozinho (reconhecer + nova borda de Iniciar).
- **Página:** quando a ponte recusa por já haver outra página, o selo mostra "outra página conectada" (antes: "sem ponte").
- **Decisão de projeto:** o contador é recurso **só do simulador** (confirmado: o mapa real por drive é 16 B de saída / 12 B de entrada; o contador fica fora desses bytes, no byte 63 do módulo de teste, que tem 512 bits de entrada). Não existe no AMR real e não deve ser copiado para ele.
- Os erros do TL1 (4) e dos demais (3) vistos na v2 têm **hipótese** (não confirmada): a ponte zera os 48 bytes um a um e um ciclo do CLP pode ler o TL1 com statusword parcial (diferente de 0000 e de 0637, logo Erro 4) enquanto os outros ainda estão inteiros ou já zerados (Erro 3). Não afeta a segurança do comportamento: todos vão a Estado 90 com velocidade 0.

## Passos
1. Fechar a ponte atual (Ctrl+C) e rodar `EXECUTAR-parte3.bat` novo.
2. No TIA (`Teste_CM_CAN`) o programa v3 é importado e compilado pelo Claude; o **download é seu**: "Hardware and software (only changes)" ou só software. Os valores atuais dos comandos do DB voltam ao inicial.
3. Abrir **uma só** página em http://127.0.0.1:8402/ e conectar.

## Testes previstos
Ligar os 4 a 300 rpm; encerrar o processo da ponte à força (esperado: Erro 5, Estado 90, velocidade 0 em ~1 s); reabrir a ponte, Reiniciar e Ligar; confirmar que partida/velocidade/falha de um drive seguem como na v2.

## Resultado do teste (26/12/2026)
- Contador subiu ~9 por segundo (143 → 170 em 3 s); `Ponte_Ok` = TRUE.
- Ponte morta à força com os 4 a 300 rpm: em ≤1 s Estado 90, Erro 5, cw 0000, 0 pps; contador parado em 199; com a ponte nova no ar continuaram em Erro 5 (não religam sozinhos).
- Reiniciar (ReconhecerFalha + Iniciar 0) → Estado 0/Erro 0; Ligar 300 rpm → Estado 40, sw 0637, 50000 pps.
- Pendente: o Erro 4 do TL1 contra Erro 3 dos demais na v2 segue como hipótese (escrita byte a byte das entradas); com a v3, uma ponte morta dá Erro 5 em todos.
