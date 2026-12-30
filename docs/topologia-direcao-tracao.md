# Topologia e diagrama de blocos: direção e tração do AMR

Status: **Em revisão** (30/12/2026). Desenhos feitos a partir do projeto TIA `AMR` (cópia somente leitura) e do projeto elétrico E250905.AGV.001 R1V3, usando só dados já registrados em `docs/03`, `docs/06` e `docs/07`. Nenhum projeto TIA foi aberto, compilado ou alterado para fazer este desenho. É material didático: não certifica PL/SIL nem valida função de segurança. Tudo é dado do AMR real (documentação); nada aqui é simulado.

## 1. Topologia (rede e conjunto mecânico)

![Topologia do conjunto de direção e tração](img/topologia-direcao-tracao.svg)

Arquivo: `docs/img/topologia-direcao-tracao.svg` (editável em qualquer editor SVG).

### Fatos usados (confirmados) e fonte

| Fato | Fonte |
|---|---|
| 2 módulos de roda (-MA1 dianteiro, -MA2 traseiro), cada um com 1 motor de tração e 1 de direção; TL1 tração dianteira, TL2 direção dianteira, TL3 tração traseira, TL4 direção traseira | PDF elétrico p.99–105; `docs/06` seções 4n e 4q |
| Drives: MBDV-53SAC 40 A (TL1, TL3) e MBDV-520AC 20 A (TL2, TL4); motor TZ08-D15S04-FS, 1500 W (tração) e 400 W (direção), 48 V | `docs/06` 4q |
| CM CAN -KF001.70 (Powertrain): Manager nó 1, 1000 kbit/s, SYNC 10 ms, E/S 1999..2126 (128 B) | `docs/06` 4g, 4l e seção 1 |
| Nós CAN: TL1 = 2, TL2 = 3, TL3 = 4, TL4 = 5, encoder BS1 = 6 | `docs/06` 4b–4f e 4n (DB `Parameters`) |
| Ordem física no cabo CAN 1: TL1 → TL2 → BS1 → BG20 (Götting) → BS4 → TL3 → TL4, terminação RCAN1 | `docs/07` (PDF p.72–73) |
| Cabos: motor WG10/WG15/WG20/WG25, encoder dos drives WG12/WG16/WG22/WG26, freio WG11 (via -QA10) e WG21 (via -QA11), encoders de direção WF15 e WF19 | `docs/07` |
| STO por drive: Q5010.0…Q5010.7 com retorno I3.2…I3.5; disjuntores FC6…FC9 (I1.7, I2.0, I2.1, I2.2) | `docs/07` |
| Encoders de direção TZBOT 12 bits × 16 voltas, escala −720..+720; fins de curso BG1..BG4 em %I3.6, %I3.7, %I4.0, %I4.1 | `docs/06` 4n; `docs/07` |
| Redução de direção 140, redução de tração 44,57, roda Ø 200 (número; unidade = hipótese) | `docs/06` 4l (valores offline do DB) |

### Hipóteses e não identificado (marcados no desenho)

- Nó CAN do encoder traseiro (BS4 no elétrico, BS2 no programa): nó 7 é **hipótese**.
- Associação de cada BG a um borne e a uma roda: lida pela posição das colunas e pela ordem dos endereços (**H**); o código e o elétrico valem.
- Nó do sensor Götting BG20 e o valor ao vivo (online) dos parâmetros: **não lidos**.
- Divergências do PDF para conferir com a Selettra (cabo WG15, rótulo BS4 × BS2, comentários "traseira"): `docs/07`.

## 2. Diagrama de blocos do programa TIA

![Diagrama de blocos do programa de tração e direção](img/diagrama-blocos-tia-direcao-tracao.svg)

Arquivo: `docs/img/diagrama-blocos-tia-direcao-tracao.svg`.

Leitura rápida, por roda: o **MoveCtrl** (biblioteca Siemens SIMOVE, N-Pivot) entrega ângulo e velocidade desejados; **FB - Wheels** reúne as rodas; **sys - Train** envia RPM ao drive de tração e **sys - Steer** envia RPM ao drive de direção (modo velocidade) fechando a malha de ângulo com o encoder TZBOT; ambos passam por **sys - MoonsBLDV** e **sys - CIA402** (modo 3, partida 0x06 → 0x07 → 0x0F), que escrevem 16 B de saída por TL em %Q2000/2016/2032/2048 e leem 12 B em %I2000/2012/2024/2036, via CM CAN na CAN 1.

| Ponto | Classe | Fonte |
|---|---|---|
| Estrutura de pastas e nomes dos blocos (Wheels, Steering, Train, Drivers, CanOpen, Navigation, LSimoveC, SFT) | Confirmado | `blocos_hierarquia.json` da cópia |
| sys - Steer: modo velocidade, ângulo pelo encoder, fim de curso zera RPM, preset 5 s | Confirmado | `docs/06` 4p |
| NP_SteeringControl: malha P, rampa, sem I nem D | Confirmado | `docs/06` 4p |
| sys - CIA402/MoonsBLDV: modo 3, partida, alvo = RPM × 10000 ÷ 60, aceleração 30000000 | Confirmado | `docs/06` 4j e 4l |
| Mapeamento TL ↔ Front/Rear e Train/Steer | Confirmado | alarmes de FB - Wheels e elétrico (`docs/06` 4n, 4q) |
| Quem chama quem entre FB - Wheels, sys - Wheel, sys - Train e sys - Steer (setas tracejadas) | **Hipótese** | pelos nomes e pastas; não lido o código |
| kP, omegaMax, rampa de direção | Não identificado | parâmetros de execução |

## 3. Como foi feito e como atualizar

Os dois SVG são texto (sem imagem do TIA, sem código nem XML Siemens). Para corrigir uma caixa ou seta, edite o SVG ou peça a regeneração; ao confirmar uma hipótese (por exemplo o nó do BS4 ou a chamada entre blocos), troque a cor da caixa de laranja tracejado para azul e atualize esta tabela.
