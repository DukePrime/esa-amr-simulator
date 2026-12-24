# ESA — Cronologia do projeto

Regra: toda etapa executada entra aqui, com data, o que foi feito, a evidência e o status de validação. Horários em Brasília (UTC-03:00). **Validado** = confirmado pelo usuário ou por teste registrado. **Em revisão** = produzido, ainda sem validação. Atualizar a cada etapa (ver `CLAUDE.md`).

| Data e hora | Etapa | Resultado e evidência | Status |
|---|---|---|---|
| 24/12/2026 13:04 | Início: leitura do RoadMap v1.1 e plano em 3 passos | plano proposto (inventário, análise do controle, SRS e MVP); usuário escolheu começar por "Inventário e SRS" | Validado |
| 24/12/2026 13:11 | Pasta `D:\! Selettra IA\ESA` definida como link oficial do projeto | pasta aberta com acesso de leitura e escrita; só havia a pasta `RoadMap` | Validado |
| 24/12/2026 13:14 | Repositório privado criado pelo usuário e anexado | `DukePrime/esa-amr-simulator`; branch `setup/contexto-inicial` com README, CLAUDE.md e RoadMap | Validado (criação); branch sem PR |
| 24/12/2026 13:20 | Inventário inicial a partir do AutoTIA | projeto SL250905 localizado (PDF, GLB, TIA, manual); `docs/01-inventario.md` | Em revisão |
| 24/12/2026 13:32 | Análise do PDF elétrico (126 páginas) e do GLB (70 MB) | MD1500, CPU 1515SP PC2 F, PGV Pepperl+Fuchs, sensor Götting; GLB sem hierarquia | Em revisão |
| 24/12/2026 13:35 | Análise do `AMR.zap20` | arquivo é projeto TIA arquivado; ilegível fora do TIA | Em revisão |
| 24/12/2026 13:36 | Ligação Claude ↔ TIA Portal (servidor local `tia-portal`) | projeto `AMR` aberto e lido em somente leitura | Validado (usuário: "comunicação foi estabelecida", 13:50) |
| 24/12/2026 13:37 | Leitura do projeto TIA: blocos, UDTs e tags | 13 tabelas de tags; 59 entradas padrão; tags seguem o identificador EPLAN | Em revisão |
| 24/12/2026 13:38 | Origem do projeto corrigida | projeto aberto carrega alterações de simulação; blocos alterados listados | Em revisão |
| 24/12/2026 13:50 | Leitura de `FB - Navigation` e `sys - Navigation - Mode` | modos ANS+, linha, linha+ANS e transição; `docs/02-navegacao-modos.md` | Em revisão |
| 24/12/2026 13:55 | **Decisão: persona do MVP = engenheiro de automação** | usuário programa no TIA e vê o resultado no simulador; `docs/00-objetivos-revisados.md` | Validado |
| 24/12/2026 13:59 | **Decisões: aluno usa TIA e PLCSIM próprios; modelo deriva do SL250905; AMR completo** | registradas em `docs/00-objetivos-revisados.md` | Validado |
| 24/12/2026 14:13 | **Decisões: autorização sobre o SL250905 (declarada pelo usuário); aluno aprende a configurar o CAN** | PLCSIM V20 Upd2 e PLCSIM Advanced V7.0 Upd1 instalados (captura de tela) | Validado (declaração do usuário) |
| 24/12/2026 14:19 | Esclarecimento: AGV funcionou fisicamente, nunca foi simulado; sem bancada física | teste de CAN no PLCSIM não exige bancada; usuário autorizou criar o projeto de teste | Validado |
| 24/12/2026 14:25 | Teste CM CAN no PLCSIM: **bloqueado** | TIA tem o projeto `AMR` aberto; criar outro exige fechá-lo; busca de catálogo deu timeout | Pendente (decisão do usuário) |
| 24/12/2026 14:30 | Teste CM CAN: projeto `Teste_CM_CAN` criado; CPU 1515SP PC2 F (6ES7 677-2SBx2-0xB0 V20.8) + CM CAN (6ES7 137-6EA00-0BA0 V1.2) inseridos; compilação de hardware: **1 erro** ("modo de operação ainda não determinado") e 4 avisos | TIA Openness (MCP tia-portal); módulo só encaixa no slot de rack 1002 ("2"), não nos slots 2–32 do PC; projeto `AMR` fechado e intocado | Em revisão (erro de modo do CM CAN a tratar; PLCSIM ainda não executado) |
| 24/12/2026 14:48 | Teste CM CAN: modo de operação definido como **CANopen Manager** (opções: CANopen Manager / CANopen Slave / CAN transparent); erro de modo some; nova compilação de hardware: 2 erros — "definição dos dados de processo CAN necessária" e "definição do nó CAN necessária" | passo feito na tela do TIA (usuário autorizou controle de tela); `Teste_CM_CAN` salvo | Em revisão (falta definir ao menos 1 nó CANopen + PDOs; PLCSIM ainda não executado) |
| 24/12/2026 15:25 | Recebidos 3 EDS MOONS (SingleAxis, DulAxes, MBDV20), 3 desenhos 2D e 3 GLBs de drives; EDS copiados para `04_Automacao\CAN\EDS_MOONS`; análise em `docs/03-drives-moons-eds.md` | arquivos enviados pelo usuário; correspondência EDS×modelo (53SAC/520AC) não confirmada | Em revisão |
| 24/12/2026 15:29 | Teste CM CAN: nó `Node_1` (ID 2) criado no CANopen Manager e EDS `SingleAxis V1.1` importado ("concluído com avisos": `FileVersion=3.0` inválido na linha 10 do EDS; versão do arquivo ficou 0.0); erro "definição do nó CAN" some; resta 1 erro: "definição dos dados de processo CAN" | passos feitos na tela do TIA com autorização do usuário; projeto salvo | Em revisão |
| 24/12/2026 15:32 | Teste CM CAN: criado OD de transmissão 0x2000 (2 subíndices Unsigned 08) e PDO de transmissão PDO-001 (COB-ID 0x202 = RPDO1 do nó 2) com os 2 bytes; **compilação de hardware sem erros** (5 avisos, entre eles "COB ID não atribuído a um PDO de recepção válido") | passos na tela do TIA com autorização do usuário; PDO mínimo de **teste de viabilidade**, não é o mapeamento do AMR real; projeto salvo | Em revisão (compilar software e rodar no PLCSIM pendentes) |
| 24/12/2026 15:39 | Teste CM CAN: tela "Load preview" (carga no PLCSIM) bloqueou a carga: módulo simulado `6ES7 SIM-015SW-APLC` / firmware S40.17 incompatível com o configurado (`6ES7 672-5SC11-0YA0` / V20.8), simulado sem failsafe. Adicionado `-KF002` (1515SP PC2 F V30.1, a versão do AMR) com CM CAN no slot 1002 para repetir o teste. Nó, EDS e PDO ainda não configurados nele | captura de tela do usuário; AddDevice/PlugDeviceItem no `Teste_CM_CAN` (projeto descartável); projeto salvo | Em revisão |
| 24/12/2026 20:24 | **Respostas do usuário às 5 perguntas:** licença já existe; drives estão no projeto elétrico; AMR segue fio embutido no piso; plano B do CAN sem decisão; sem data para a primeira versão | `docs/00-objetivos-revisados.md` (fim) | Validado (declaração do usuário) |
| 24/12/2026 20:40 | **Mapa dos 8 drives MOONS lido no PDF elétrico:** TL1/TL3 tração, TL2/TL4 direção, TL5 a TL8 elevação; 3 redes CANopen; Götting na rede 1 | `docs/03-drives-moons-eds.md` (rótulo "Tração" em MA4 a MA6 na p.48 contradiz o modelo; adotado elevação) | Em revisão |

## Estado em 24/12/2026

Fase 1 (Descoberta) em andamento. Entregue em revisão: inventário, análise de navegação, objetivos revisados. Próximas etapas: teste do CM CAN no PLCSIM, matriz de rastreabilidade semente, extração da fatia 1 (tração e direção).
