# ESA — Inventário (Fase 1, passo 1)

Data: 24/12/2026 · Status: **rascunho para validação** · Origem: listagem de pastas do computador do usuário e leitura do Manual de Operação Rev25 e das notas de simulação PLCSIM. O PDF elétrico e o GLB foram **analisados em 24/12/2026** (seções 8 e 9). O arquivo `AMR.ap20` recebido é só o manifesto XML do projeto (151 KB), **sem blocos, tags nem hardware**; o projeto TIA completo ainda não foi aberto.

> Regra do projeto: o que está marcado como *hipótese* ou *a confirmar* não pode virar requisito. Arquivos do cliente não entram neste repositório.

## 1. Candidato a AMR de referência

Projeto interno **SL250905 — AGVs Logísticos Ônibus (MBB / Dürr)**, na pasta `D:\! Selettra IA\AutoTIA\Projetos Selettra\Mercedes\SL250905 - AGV_Logístico_Onibus`. É o único projeto completo (elétrica + 3D + TIA + manual) encontrado até agora. **Hipótese de trabalho:** o usuário enviou o PDF, o `.ap20` e o GLB deste projeto, mas ainda não confirmou expressamente que ele é o AMR de referência do ESA.

## 2. Arquivos encontrados (caminhos relativos à pasta acima)

| Área | Arquivo | Formato | Tamanho | Aberto? |
|---|---|---|---|---|
| Elétrica | `2 - Projeto Elétrico/E250905.AGV.001 … MBB_R1V3.pdf` | PDF | 7,8 MB | não |
| Mecânica / 3D | `3 - Projeto Mecânico/SL250905 - AGVs Logísticos Ônibus MBB - Durr.glb` | **GLB (glTF binário)** | 70 MB | não |
| CLP | `4 - Software/CLP/SL250905 - AGV_Log_Onibus2.0_V20/…ap20` | TIA Portal V20 | 100 arquivos | não |
| CLP (cópia p/ simulação) | `…AGV_Log_Onibus2.0_V20_2/…ap20` | TIA Portal V20 | 137 arquivos | não |
| CLP | `…_V20_2.backup`, `ET200SPCM_CANConfig_Selettra_2026-12-24.scl`, manual CM CAN (PDF e TXT) | misto | — | só as notas |
| CLP | `Simulacao_PLCSIM_Alteracoes_2026-12-24.md` | MD | 5,8 KB | **sim** |
| IHM | `4 - Software/IHM/` (Alarmes, Arquivos, Imagens PT/EN, telas demarcadas, `descricoes_telas_IHM_EN.md`) | PNG/XML/MD | ~133 imagens | só listado |
| Documentação | `1 - Documentos Gerados/Manual de Operacao/` (Rev25 em MD, DOCX e HTML; v1.0 PT; rascunhos Rev03–24) | MD/DOCX/HTML | 0,6 a 23 MB | **sim (MD Rev25)** |
| Outras pastas | `4 - Software/Inversor-Drive`, `Rede`, `Scanner`, `Tabela de Interlocks`, `1 - Documentos Gerados/AFD` | — | **nenhum arquivo visível** | — |

## 3. Respostas às 10 pendências da seção 20 do RoadMap

| # | Pendência | Resposta até agora | Evidência | Estado |
|---|---|---|---|---|
| 1 | Modelo, fabricante e versão do AMR | **MD1500** (placa NR12): 48 VDC, bateria LiFePO4, 40 m/min, 1200 kg, carga 1500 kg, 2026. Projeto E250905.AGV.001 R1V3, série SL250905-001…011. Fabricante/integrador: Selettra. Operador: Mercedes-Benz São Bernardo do Campo | PDF elétrico p.1 e p.4 | **confirmado** (para este AMR) |
| 2 | Versão do TIA e firmware da CPU | TIA Portal **V20** (manifesto `.ap20`: compatibilidade 20.0.0.0). CPU **1515SP PC2 F** (6ES7677-2SB43-0GB1), 8 GB. A 1505SP F da cópia de simulação é o software controller desse Open Controller. **Firmware não encontrado** | BOM p.8; PDF p.84; manifesto `.ap20` | CPU confirmada; firmware aberto |
| 3 | Versões SIMOVE Carrier Control e ANS+ | Biblioteca **LSimoveC** está no programa (4 blocos citados, com 10 avisos de biblioteca). ANS+ executa na CPU e é acessado por interface web. Versões não encontradas | Notas PLCSIM; manual 3.10.1 e 6.4 | parcial |
| 4 | Fabricante e modelo do PGV | **Pepperl+Fuchs PGV100-F200A-B17-V1D**, 2 unidades (BY1 frontal, BY2 traseiro), ligação PROFINET | PDF p.119; BOM | **confirmado** |
| 5 | Dispositivos de indução e frequências | **Sensor multifrequência Götting HG G-19370ZC** (BG20), CAN/CANopen, config. por USB-C. **Frequências e referências não constam no PDF.** (Corrige a hipótese anterior de que não havia indução.) | PDF p.123; BOM | dispositivo confirmado; frequências abertas |
| 6 | Formato do modelo 3D | **GLB** (THREE.GLTFExporter r170), 70 MB. 2.842 nós, 482 malhas, 200 materiais, **sem hierarquia por sistema** (1 raiz, 2.840 filhos). Ver seção 9 | análise do arquivo | **confirmado** |
| 7 | Software dos diagramas | **EPLAN 2025.0.3**, 126 páginas, última alteração 07/08/2026 (formato nativo `.zw9`/projeto EPLAN não recebido; só o PDF) | PDF p.1 | parcial |
| 8 | Interfaces com S7-1500 / PLCSIM | **PLCSIM V20 funcionou** na cópia `_V20_2` (com 2 ressalvas: 4 blocos LSimoveC desligados da biblioteca e módulo CAN com bloco substituto não validado). Existe também um leitor offline do AutoTIA | Notas PLCSIM | parcial |
| 9 | Licença e reuso do código-fonte | Bloco FB1515 da Siemens tem proteção de know-how, sem senha. Direitos sobre o código do cliente **não definidos** | Notas PLCSIM | **aberto (jurídico)** |
| 10 | SO e distribuição do ESA | Computador do usuário é Windows. Decisão de distribuição (desktop ou web) não tomada | — | **aberto (decisão)** |

## 4. Fatos técnicos confirmados no manual (Rev25)

- **CLP:** CPU Open Controller (6ES7677-2SB43-0GB1). Ela executa a aplicação, o **ANS+** e a comunicação com o Fleet Manager (chamado Master Control, MC).
- **I/O (ET 200SP):** F-DI 8x24VDC HF, F-DQ 8x24VDC/0,5A HF, DI 16x24VDC ST, DQ 16x24VDC/0,5A ST e **CM CAN**.
- **IHM:** SIMATIC HMI MTP400 Unified Basic Panel. Telas: inicial, bateria, navegação, ANS, PGV, rota, exclusão, carregador, manual, segurança, elevação, status CAN, sistema, alarmes e histórico.
- **Scanner de segurança e navegação:** SICK microScan3.
- **Rede:** PROFINET; WLAN com SCALANCE WUM763-1 e módulo de licença SCALANCE W700.
- **Modos:** Manual (joystick, seletora física; scanner laser desabilitado) e Automático (missões do MC).
- **Funções do equipamento:** mesa elevatória, carregamento de bateria, parada precisa, referenciamento dos motores, LOTO, hibernação, lista de falhas com glossário (seções 7 e 9).

## 5. Lacunas e riscos

1. Projeto TIA, PDF elétrico e GLB só foram listados. Faltam abrir, contar blocos, tags, páginas e peças.
2. Pastas Inversor-Drive, Rede, Scanner, Tabela de Interlocks e AFD parecem vazias. Sem a lista de interlocks, a máquina de estados terá que ser extraída do código.
3. A cópia de simulação tem blocos alterados (LSimoveC, FB1515 e FB162 substituídos). **Nunca usar a cópia como fonte de verdade nem carregar no AGV.** Usar o projeto original para a extração.
4. O manual de operação é gerado (inclui rascunhos Rev03–24): tratar como documentação do cliente, não como especificação do ESA.
5. Dados de cliente (Mercedes / Dürr): definir com a NEMS o que pode ser reaproveitado no ESA antes de publicar qualquer trecho.

## 6. Próximos passos sugeridos

1. Usuário confirma que SL250905 é o AMR de referência (e o PGV, se souber).
2. Abrir o PDF elétrico e extrair lista de componentes, BOM e folhas (responde 4, 5 e 7).
3. Inspecionar o GLB: nós, hierarquia, escala e peso (responde 6 e RNF-05).
4. Exportar do projeto TIA original (somente leitura): blocos, tags, estados e alarmes (responde 2, 3 e 8).
5. Montar a primeira versão da matriz de rastreabilidade (Apêndice A do RoadMap).

## 7. Informações de outros projetos do usuário (relatos, não verificados)

- **Alarmes ANS+:** o projeto SIEMENS tem `alarmes_ANS_revisado.tsv` (~178 linhas; colunas ID, CL, descrição EN/PT, possíveis falhas e sugestão de correção) e uma versão por tópico em `ans-alarmes/final/`. Candidato a base da base de falhas (seção 13 do RoadMap). Também há o manual de sistema ANS+ V2.20 e a descrição do sistema SIMOVE v3.0 (ajudam na pendência 3).
- **Manual de outro AMR (Scania, E231012.AMR.001):** lista a mesma CPU 1515SP PC2 F (6ES7677-2SB43-0GB1). É outro modelo, serve só como comparação.
- **REA 7.1.0:** servidor MCP no PC do usuário, voltado a binários e apps. Não trata GLB nem PDF elétrico; para esses dois usar scripts comuns.

## 8. PDF elétrico — E250905.AGV.001 R1V3 (126 páginas, EPLAN 2025)

Estrutura (índice, p.2): lista de peças (p.6–38), lista de cabos (p.39–51), vistas e painéis (p.52–70), rede PROFINET e 3 redes CANopen (p.71–76), bateria e carregamento (p.77–78), alimentação (p.79–83), PLC safety/entradas/saídas/CAN (p.84–87), comandos e emergência (p.88–91), scanners (p.92), acionamentos (p.93–114), sensores (p.115–118), PGV (p.119), IHM (p.120), Scalance e switch (p.121–122), sensor de frequência (p.123), encoders (p.124–125), pesagem (p.126).

### Componentes confirmados na lista de peças totalizada (p.6–10)

| Sistema | Componente | Fabricante / modelo | Tag |
|---|---|---|---|
| Controle | Open Controller CPU 1515SP PC2 F, 8 GB | Siemens 6ES7677-2SB43-0GB1 | KF001 |
| Controle | F-DI 8x24V HF; F-DQ 8x24V/2A (x2); DI 16x24V (x4); DQ 16x24V/0,5A; AI 8xU; **CM CAN gateway (x3)** | Siemens ET 200SP | KF001.10 a .72 |
| Tração e direção | Conjunto motor tração 1500 W/48 V e direção 400 W/48 V (x4 conjuntos) | TZBOT (TZ08-D15S04-FS) | MA1, MA2 |
| Elevação | Conjunto motor elevação 1500 W/48 V (x4) | TZBOT (TZDS-H1-1500-24) | MA3 a MA6 |
| Drives | Servo drive 24–60 Vcc 40 A (x6) e 20 A (x2), CANopen | MOONS MBDV-53SAC e MBDV-520AC | TL1 a TL8 |
| Encoders | Encoder absoluto CANopen (x12) | TZBOT | BS1 a BS6 |
| Navegação | Cabeça óptica PGV (frontal e traseira) | Pepperl+Fuchs PGV100-F200A-B17-V1D | BY1, BY2 |
| Navegação | Sensor multifrequência CAN/CANopen | Götting | BG20 |
| Segurança | Scanner laser de segurança (x2) | SICK microScan3 MICS3-CBAZ90PZ1P01 | FQ1, FQ2 |
| Segurança | Emergência FN1/FN2 (2 canais), seletora de bypass SF6 | Siemens 3SU1 | FN1, FN2, SF6 |
| Sensores | Indutivos M12 2 mm (x4), 4 mm (x5), M18 8 mm (x8); fim de curso | SICK IME12/IME18; Schneider XCJ128 | BG1 a BG18 |
| Pesagem | 4 células de carga 2000 kg + amplificador | Líder Balanças MCC-2000KG; Phoenix MCR-SGA-4/6-DC | BG21 a BG24, TB2 |
| Energia | Bateria LiFePO4 48 V 105 Ah; seccionadora 125 A; fonte DC/DC 72→24 V; disjuntor eletrônico 24 V/40 A | Selettra/Selenergy; Siemens 3LD2804; Phoenix QUINT; Siemens 6EP4437 | GB1, QB1, TB1, FC5 |
| Operação | IHM MTP400 Unified Basic | Siemens 6AV2123-3DB32-0AW0 | PH1 |
| Comunicação | Scalance WUM763-1 + CLP W700, 2 antenas ANT795-6MN, switch M12 8 portas | Siemens; Murrelektronik | XF3 a XF5, XF1 |
| Sinalização | Perfis LED RGB (x6), buzzer | Total Light; Siemens 3SU1 | PF1 a PF6, PJ1 |

**Pontos importantes:** os STO dos drives TL1 a TL4 saem dos módulos F-DQ (p.84); a bateria é monitorada por contator e disjuntor eletrônico, mas **BMS não aparece na lista** (a confirmar nas p.77–78); a lista de cabos (p.39–51) e as 3 redes CANopen dão o mapa de endereçamento a extrair no passo seguinte.

## 9. Modelo 3D — GLB

- Gerado pelo THREE.GLTFExporter r170 (já convertido, provavelmente a partir do CAD). Orientação declarada: Y para cima, frente em X.
- **Unidade provável: mm.** Caixa envolvente: **2.576 × 2.313 × 1.906** (X, Y, Z). A altura de 2,3 m parece alta para o AGV e deve ser conferida (talvez inclua mesa elevatória, antena ou nós fora de lugar). **A verificar contra o CAD.**
- **Sem hierarquia por sistema:** 1 nó raiz com 2.840 filhos planos (profundidade 2), 2.841 nós com malha e matriz. A árvore de sistemas do RoadMap (seção 22.2) terá de ser **construída por regras de nome e pela BOM**, não lida do arquivo.
- Cerca de 352 nomes-base distintos; a maioria é elemento de fixação (arruelas M6/M4/M16, parafusos Allen). Peças fabricadas seguem `P0xxxxx-DESCRIÇÃO` (ex.: `P015453-BASE_REGULAGEM_PGV`).
- **Componentes de catálogo com nome utilizável** (ligam 3D e elétrica): `PEPPERL_PGV100-F200A-B17-V1D`, `IHM_SIEMENS_MTP400_6AV2123-3DB32-0AW0`, `TZ08-D15S04-FS`, `TZDS-H1-1500-24-abEncoder`, `IME18-08BPSZC0K_SICK`, `SUPORTE_SICK_MICROSCAN`, `RODIZIO_GMPX_83_OPHPE`. Não há tags elétricas (-BY1, -KF001) nos nomes; o vínculo exige tabela de-para.
- Texturas: 3 imagens, 200 materiais. Sem animações.
- **Implicação para o MVP:** fazer redução (LOD) e agrupamento de fixadores antes de usar em Unity ou web.

## 10. Respostas atualizadas

Pendências **1, 4 e 6 confirmadas**; **2, 5, 7 parciais** (faltam firmware, frequências de indução e arquivo EPLAN); **3, 8, 9, 10 como antes**. Surgiu uma nova: **há dois controladores de navegação na arquitetura (ANS+ na CPU e sensor Götting por CANopen)**: confirmar no projeto TIA como o gerenciador de modos escolhe entre eles.

## 11. Arquivo `AMR.zap20` (recebido em 24/12/2026, 106 MB)

- É um **projeto TIA arquivado** (ZIP com 248 entradas): `AMR.ap20`, `System/PEData.plf` (209 MB, binário proprietário), `XRef/XRef.db` (SQLite com referências cruzadas, codificado em binário), logs de conversão, textos e arquivos de HMI.
- **Não é legível fora do TIA Portal.** Blocos, tags e hardware só saem por abertura no TIA (Openness) ou pelo leitor offline do AutoTIA. Sem isso, o arquivo não responde às pendências 2, 3 e 8.
- **Sinais de que pode não ser o projeto do SL250905:** os logs citam um caminho de trabalho "Eixos Scania\Alarmes", uma CPU 1516-3 PN e um software controller **CPU 1505SP (6ES7672-5SC12-0YA0 V30.0)**, além do bloco FB1515 `ET200SPCM_CANConfig_1515_PC` (que as notas do SL250905 também citam). O histórico mostra conversões V17 → V18 → V19 → V20. **Identidade a confirmar:** pode ser o projeto-base reaproveitado, ou outro AMR (o coordenador citou o manual E231012.AMR.001, da Scania).
- Nenhuma informação do conteúdo do `zap20` foi usada nas seções anteriores.

## 12. Projeto TIA aberto no TIA Portal (leitura em 24/12/2026)

Caminho informado pelo usuário: `D:\! Selettra IA\AMR_IO\software\AMR`. Acesso **somente leitura** (lista de dispositivos, árvore de hardware e árvore de blocos). Nada foi alterado, compilado ou salvo. Lido: os primeiros 20.000 de 52.062 caracteres da árvore de blocos; o restante (VDA5050, IHM e demais) **ainda não foi lido**.

### Identidade do projeto

- Dispositivos: **-KF001** (CPU 1515SP PC, tipo ET200SP_OC), **SCALANCE XB008** e **hmi**. O software do PLC chama-se **-100KE1.1**.
- Hardware de -KF001: módulos **.10, .20, .21, .30 a .33, .40, .50 e .70 a .72**, idênticos aos da lista de peças do PDF (F-DI, 2 F-DQ, 4 DI, DQ, AI e 3 CM CAN). **Isso confirma que o projeto TIA corresponde ao hardware do SL250905.**
- **Origem (corrigida em 24/12/2026):** o usuário informou que o projeto aberto foi **renomeado para `AMR`**; não está claro se é o original `SL250905 - AGV_Log_Onibus2.0_V20` ou a cópia `_V20_2`. Em qualquer caso ele **carrega as alterações de simulação** descritas em `Simulacao_PLCSIM_Alteracoes_2026-12-24.md`: o FB162 `ET200SPCM_CANConfig_1515_PC` aparece como bloco SCL próprio (o FB1515 protegido da Siemens não está na pasta `CanOpen/Resources/Siemens`) e os blocos foram recompilados em 24/12/2026 (07:21 a 07:28 UTC). **Tratar o projeto inteiro como "simulado": não tomar os blocos abaixo como comportamento real do AGV.**
- **Blocos que podem ter sido alterados para simulação** (segundo as notas; conferência de conteúdo pendente):

| Bloco | Alteração descrita | Efeito sobre a leitura |
|---|---|---|
| FB162 `ET200SPCM_CANConfig_1515_PC` | substituído por bloco próprio da Selettra, **não validado** | não representa a configuração CAN real |
| FB45 `FB - CanBus`, network 4 | chamada `CANConfig` removida e **não recolocada** | falta lógica de configuração CAN |
| FB16 `sys - CanManager - BootingController` | chamada recolocada ao bloco próprio | idem |
| FC5, FC32, FB86, FB143 (LSimoveC) | conexão com a biblioteca desfeita para simular | código igual, sem atualização da biblioteca |
| FB157 `FB_TesteCicloAGV` | 17 avisos corrigidos com variáveis estáticas; interface mudou | não é lógica de produção |
| Módulos -KF001.70 e .71 | *Generate PLC tags* desmarcado (tags geradas apagadas) | as tags CAN geradas pelo hardware não existem; as do projeto (`CAN/CanOpen`) sim |

- A comparação com a outra versão (original ou cópia) fica para depois, **quando houver os dois projetos abertos ou exportados**.
- O número de série de safety do simulador foi aceito também no original (nota do usuário): antes de qualquer carga no AGV, conferir.
- Resolve a pendência 2 (CPU): **1515SP PC** no TIA, 1515SP PC2 F na lista de peças. Firmware ainda não lido.

### Arquitetura de software encontrada (árvore de blocos)

| Área | Blocos principais (número) | Observação |
|---|---|---|
| Aplicação | OB1 `Main`, FB66 `FB - Main` + DB17 `DB - Main`, FC4 `Status` | LAD, SCL |
| Segurança (F) | FB1000 `FB - SFT - Main`, `SFT - PLS` (scanner), `SFT - Wheels`, `SFT - Lift`, `SFT - Emergency` (FB75), `SFT - Generals` (FB58), `SFT - SafetyTAG` (FB142), FB40 DoubleQAContactors | blocos F_LAD e F_DB |
| **LSimoveC (Carrier Control)** | `10_Sys`, `15_Nav` (RFID, Ident, Track ANS, Move), `20_Vehicle` (Gen, Com MC PLC V3), `30_UC` (Cmd, Release, Gen OpMode, MoveCtrl **N-Pivot**), `11_VDA5050`, `99_GeneralInternalFunctions` | confirma uso **parcial/amplo** do LSimoveC; N-Pivot confirmado |
| ANS+ | `FB - ANS - Host/Vehicle/Diag/Alarms`, `sys - Ans - Order/Route/IdentPoint/Booting/Localization`, `ANS_MT_Exchange` (DB66), `ANS - Vehicle - Task` (OB31) | interface PLC ↔ ANS+ |
| Master Control | `sys - Mc`, `Mc - ToMC`, `Mc - FromMC`, `Alarms to MC` | |
| Navegação própria | `FB - Navigation` (FB30) e 18 `sys - Navigation - …` (Mode, MUX, Mission, PGV, CheckLine, Anticollision, Crab, Straight, Stepper, etc.) | **é aqui que mora o gerenciador de modos** (seleciona ANS+, linha e PGV) |
| PGV | `FB - PGV` (FB44), `sys - PGV - Camera`, `DataEvaluation`, `MedianFilter` | |
| Rodas e tração | `FB - Wheels`, `sys - Wheel`, `Odometry`, `Interlocks`, `Steer`, `Train`, `EncoderPreset`; drivers `sys - MoonsBLDV` (FB14), `sys - CIA402` (FB5), `sys - EncoderTZBOT` (FC40) | |
| Elevação | `FB - Lift`, `sys - Lift`, `Spindle`, `PositionControl`, `JogControl` | |
| Energia | `FB - Battery` (FB31), **`sys - Selettra BMS`** (FB55) e `BMS - Conversion` (FB20), `FB - Breakers`, `FB - Contactors`, `FB - Charger`, `FB - Hibernation` | **corrige o PDF: o BMS existe no software** (marca Selettra) |
| Pesagem | `FB- LoadCell`, `sys - LoadCell` | 4 células |
| Comunicação | `FB - CanOpen`, `sys - CanDiags`, `CanManager` (Status/Booting), `sys - ProfinetDiag`, VDA5050, Telemetry, AGmoVe v3, AgvSmart, JoyApp | |
| Diagnóstico | `Alarms`, `Alarms - NEW`, `FB - Alarms` (FB159), `sys - Alarms`, Logger AGV | base para a seção 13 do RoadMap |

### Respostas atualizadas às pendências

- **3 (SIMOVE):** o LSimoveC está presente em grande parte (Nav, Vehicle, UC, MoveCtrl N-Pivot, VDA5050), não só parcialmente. Versão exata ainda não lida.
- **8 (interfaces):** o projeto tem OPC UA habilitado em DBs (`DBAccessibleFromOPCUA`) e servidor web ativo. Sem teste de conexão ainda.
- **5 (indução):** não há bloco com nome "indução" na parte lida; o sensor Götting entra pelo CANopen (`CanOpen`/`canOpenSlaves`). **A conferir** na parte não lida da árvore e nas tags.

### Próximos passos de leitura (ainda somente leitura)

1. Ler o restante da árvore e contar blocos por tipo.
2. Exportar tabelas de tags e a lista de alarmes (`Alarms`, `Alarms - NEW`).
3. Ler `FB - Navigation` e `sys - Navigation - Mode/MUX/PGV` para extrair a máquina de estados.
4. Repetir no projeto original `SL250905 - AGV_Log_Onibus2.0_V20` (sem as alterações de simulação).

## 13. Tags do PLC e rastreabilidade (cópia de simulação, leitura)

**Tabelas de tags (13):** `Defaul tag table`, `AgvSmart`, `CAN/CanOpen - Inputs`, `CAN/CanOpen - Outputs`, `IO/Standard - Inputs`, `IO/Standard - Outputs`, `IO/Safety - Inputs`, `IO/Safety - Outputs`, `IO/Standard - Input Analog`, `Profinet/Profinet - Input`, `Profinet/Profinet - Output`, `Simove/LSimoveC_CONST_VDA5050`, `CANBUS/CANBUS - Inputs`.

**Descoberta importante para o ESA:** os nomes das tags seguem o **identificador elétrico do EPLAN** (`-BG15:4`, `-QA14:12`, `-TL1:STO.4`, `-FC6:14`, `-SF3:32`) e o comentário descreve a função em português. Isso significa que **a ligação entre circuito, I/O e tag já existe no projeto** e pode ser extraída por regra, sem cadastro manual. O elo com o 3D é o único que precisa de tabela de-para (os nomes do GLB não usam as tags elétricas).

**`IO/Standard - Inputs`: 59 tags lidas (%I0.0 a %I7.3).** Exemplos (todos com origem na cópia de simulação):

| Tag (EPLAN) | Endereço | Função segundo o comentário |
|---|---|---|
| -SF3:4 / -SF3:32 | %I1.1 / %I1.0 | Seletora de modo: automático / manual |
| -SF1:4 / -SF2:4 | %I0.6 / %I0.7 | Reset de emergência / reset de falha |
| -SF4:4 | %I1.2 | Botão autostart |
| -SF5:14 | %I1.3 | Seletora bypass de freio |
| -TL1:STO.4 … -TL8:STO.4 | %I3.2 … %I6.3 | Feedback de STO dos 8 drives (tração, direção, elevação) |
| -QA10:12 … -QA15:12 | %I3.0 … %I5.7 | Feedback dos relés de freio (tração e elevação) |
| -FC6:14 … -FC14:14 | %I1.7 … %I5.3 | Feedback dos disjuntores dos drives |
| -BG1…-BG4 / -BG11…-BG18 | %I3.6 …/ %I6.4 … | Fins de curso da direção; posição inicial e fim de curso baixo da elevação |
| -BG5…-BG9 | %I4.2 … %I4.6 | Portas laterais fechadas e gaveta do painel |
| -SZ1:x | %I0.0 … %I0.5 | Joystick (esquerda, direita, frente, trás, reservas) |

**Observações de qualidade:**
- Há inconsistências de digitação nos comentários (`FEEDBACL`, `ELVAÇÃO`, `DISJUNTOS`, `QA?`). Devem ser registradas como "texto original" e normalizadas na base do ESA.
- O PDF cita os fins de curso como "BG1 a BG4: indutivo M12 2 mm" e os BG5 a BG9 como M12 4 mm; os comentários das tags confirmam as funções.

### Próximos passos (leitura)

1. Exportar as demais 12 tabelas de tags para arquivo e montar a **matriz de rastreabilidade semente** (tag EPLAN ↔ endereço ↔ comentário ↔ item da BOM ↔ nó do GLB).
2. Ler `FB - Navigation` e `sys - Navigation - Mode/MUX/PGV` para a máquina de estados.
3. Extrair a lista de alarmes (`Alarms`, `Alarms - NEW`) e comparar com o `alarmes_ANS_revisado.tsv` do projeto SIEMENS.
