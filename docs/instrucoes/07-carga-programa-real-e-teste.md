# Instrução 07 — Carga do programa do mapa real no simulador e teste dos 4 drives

Status: **Em revisão** (preparado em 26/12/2026; carga e teste ainda não feitos). Pré-requisito: instrução 06 (CM CAN do `Teste_CM_CAN` com o mapa real, compila sem erros).

## O que foi preparado (por Claude, sem tocar o AMR)

- Programa do CLP no `Teste_CM_CAN` / `Software PLC_2`: `DB_Drives_Real` + `FC_Drives_Real` (partida CiA 402 e velocidade dos 4 drives TL1–TL4 = M1–M4) chamada pelo OB `Main`. Compilação de software: **0 erros, 0 avisos**; projeto salvo. O `FC_Partida_TL1` antigo continua no projeto, mas não é mais chamado.
- Código-fonte: `bridge/plc/Drives_Real.scl` e `Main_real.s7dcl`, gerados por `scripts/gen-plc-scl.mjs` (4 blocos iguais, só mudam os endereços).
- Ponte `bridge/plcsim-ponte-parte3.ps1` (+ `EXECUTAR-parte3.bat`): 48 B de entrada (%IB1–48) e 64 B de saída (%QB1–64).
- Página `dist/drive-virtual.html`: o PLC comanda os 4 drives. Cópias no PC em `D:\! Selettra IA\ESA\04_Automacao\Ponte_PLC_real\`.
- 52 testes automáticos passam (inclui `tests/amr-map.test.js`).

## Mapa (módulo de teste, início 0, byte 0 = Manager)

| Drive | Saída 16 B | Entrada 12 B |
|---|---|---|
| TL1 / M1 | %QB1–16 | %IB1–12 |
| TL2 / M2 | %QB17–32 | %IB13–24 |
| TL3 / M3 | %QB33–48 | %IB25–36 |
| TL4 / M4 | %QB49–64 | %IB37–48 |

Dentro de cada drive: saída = ControlWord U16, TargetVelocity I32 (pulsos/s), Modo I8, cópia do modo I8, Aceleração U32, Desaceleração U32; entrada = StatusWord U16, Velocidade real I32 (pulsos/s), ErrorCode U16, Corrente I16, Temperatura U16 (corrente e temperatura: 0, não simulados).

Estimados (não lidos no AMR): `PulsosPorVolta` = 10000 (no DB e em `countsPerRev` do drive virtual), rampas 50000 pulsos/s², endereços iniciando em 1 e não em 2000.

## Passos do usuário

0. **Antes:** fechar a janela de qualquer ponte antiga (`EXECUTAR-parte1.bat`/`parte2.bat`); duas pontes na porta 8402 não podem rodar juntas e escreveriam nos mesmos bytes.
1. No TIA (`Teste_CM_CAN`), baixar **uma única vez** o `Software PLC_2` na instância `AMR_Test` com **"Hardware and software (only changes)"**: a configuração de hardware do CM CAN (instrução 06, endereços Q 1–64 / I 1–48) também mudou e ainda não foi carregada. CPU de segurança: o download é feito na interface; senha de segurança, se pedida, é sua. Confirmar RUN.
2. Rodar `04_Automacao\Ponte_PLC_real\EXECUTAR-parte3.bat` (se já houver uma ponte aberta, Ctrl+C nela primeiro) e abrir **http://127.0.0.1:8402/** no navegador: a ponte entrega a própria página (mesma origem, evita o bloqueio de "acesso à rede local" do Edge/Chrome para páginas abertas do disco). Clicar em "Conectar ao PLC".
3. No TIA, tabela de observação de `DB_Drives_Real`: para cada drive, `TLn_Iniciar` = 1; esperar `TLn_Estado` = 40; escrever `TLn_VelocidadeRpm` (ex.: 300) e conferir `TLn_VelocidadeRealPps` (300 rpm = 50000 pulsos/s) e a roda girando na página.
4. Testar `TLn_Parar`, "sem resposta" (fechar a página: erro 3) e `TLn_ReconhecerFalha`.

## Resultado do teste de 26/12/2026 e cuidados

- Partida e velocidade dos 4 drives passaram (ver `docs/CRONOLOGIA.md`). Script: `bridge/teste-4-drives.ps1` (modos Verificar, Ligar, Parar, Reiniciar, Zerar; nomes de tag **sem aspas** na API).
- Abra **uma única página** conectada à ponte: duas páginas (duas abas ou navegadores) têm drives virtuais separados e o PLC recebe statusword alternado.
- Para religar depois de uma queda, passe por `Parar` (Estado 0) e então `Iniciar`: o programa mantém Estado 40 mesmo se o drive voltar a 0250. Melhoria pendente.
- Statusword 0250 = partida bloqueada (Switch on disabled); 0231 = pronto para ligar; 0637 = operação habilitada com alvo atingido.

## v2 do programa (preparada em 26/12/2026, ainda não baixada)

- Mudança: em Estado 40, se o statusword deixar de ser operação habilitada (máscara 006F = 0027), vai a **Erro 4 / Estado 90** (comando 0000, velocidade 0). Não religa sozinho: exige `ReconhecerFalha` (cw 0080) e depois uma **nova borda** de `Iniciar` (campo `TLn_IniciarAnt`). Vale também para os erros 1 (tempo) e 3 (sem resposta), que antes se limpavam sozinhos.
- Download: "Hardware and software (only changes)" ou só software; a DB muda (campo novo), então os valores atuais dos comandos voltam ao inicial.
- Depois: fechar a ponte, rodar `EXECUTAR-parte3.bat` (versão com página única) e abrir **uma só** página em http://127.0.0.1:8402/.
- Testes a fazer: Ligar; fechar a página (esperado Erro 3/Estado 90); reabrir, `Reiniciar` e `Ligar`; derrubar o drive virtual (falha injetada na página) e conferir Erro 2 ou 4.

## Resultado dos testes da v2 (26/12/2026)

- Falha de comunicação (ponte fechada, que zera as entradas): os 4 drives foram a Estado 90 com velocidade 0 (TL1 Erro 4, TL2–TL4 Erro 3). Não religam sozinhos.
- Recuperação: `Reiniciar` (ReconhecerFalha, Iniciar 0) leva a Estado 0/Erro 0; depois `Ligar` volta a Estado 40, sw 0637, 300 rpm = 50000 pps.
- Queda de um drive (botão de falha na página, só em TL2): Erro 2, Estado 90, sw 0218, velocidade 0; os outros 3 continuam. `Reiniciar` recupera.
- **Limitação:** se o processo da ponte for encerrado à força (sem zerar), as entradas ficam congeladas e o CLP segue comandando. Melhoria v3: contador de vida da ponte monitorado pelo CLP.
- Nota: com a ponte encerrada normalmente, TL1 apareceu com Erro 4 e os demais com Erro 3 (depende de qual ciclo percebe a mudança primeiro); a causa exata não foi investigada.
