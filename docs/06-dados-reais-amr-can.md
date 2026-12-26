# Dados reais do AMR — rede CAN (leitura da cópia do projeto TIA)

Origem: projeto TIA `AMR` (V20), lido **somente leitura** em uma **cópia** (`04_Automacao\Projetos_TIA\AMR_copia_leitura`, 25/12/2026 20:37–20:39). Nada foi compilado, salvo ou colocado online. Leitura feita por Openness (tags, tipos, exportação AML do `-KF001`).

Legenda: **C** = confirmado no projeto (com a fonte), **H** = hipótese, **P** = pendente (o Openness não expõe; precisa de print do TIA).

> **Correção de fonte (26/12/2026):** os prints das seções 4b–4h foram enviados pelo usuário e, pelo título da janela, vieram do projeto **original** `AMR` (visualização apenas), não da cópia `AMR_copia_leitura`. Os valores valem para o projeto AMR real; a cópia é idêntica na origem (tamanho e arquivos conferidos), mas a leitura por tela na cópia ainda não foi feita.

## 1. Módulos CM CAN (-KF001 = CPU 1515SP PC, `-100KE1.1`)

| Módulo | Itens | Endereço base (bytes) | Tamanho informado | Status | Fonte |
|---|---|---|---|---|---|
| -KF001.70 | CANopen Manager, M1–M4, ENC1, ENC2, ANT1 (desabilitado) | %IB/%QB **1999** | 1024 (unidade crua do Openness; **H**: bits = 128 bytes, igual ao teste) | C (endereço), H (unidade) | GetDeviceItemIoAddresses; AML |
| -KF001.71 | CANopen Manager, M1–M4, ENC1–ENC4 | %IB/%QB **2999** | 1024 | C / H | idem |
| -KF001.72 | "CAN transparent" (bateria) | %IB **3999** (1024) / %QB 3999 (128) | — | C | idem; tags `...-KF001.72.CAN transparent...` |

Byte de gerenciamento do Manager: `PowertrainInControlByte %IB1999`, `PowertrainOutControlByte %QB1999` (módulo .70); `LiftInControlByte %IB2999`, `LiftOutControlByte %QB2999` (.71). **C** (tabela `CAN/CanOpen - Inputs/Outputs`).

## 2. Mapa de bytes real dos drives (tabelas `CAN/CanOpen - Inputs/Outputs`)

| Drive | Módulo (H) | Saídas (PLC→drive), 16 B | Entradas (drive→PLC), 12 B |
|---|---|---|---|
| TL1 | .70 / M1 | %Q2000.0 | %I2000.0 |
| TL2 | .70 / M2 | %Q2016.0 | %I2012.0 |
| TL3 | .70 / M3 | %Q2032.0 | %I2024.0 |
| TL4 | .70 / M4 | %Q2048.0 | %I2036.0 |
| TL5 | .71 | %Q3000.0 | %I3000.0 |
| TL6 | .71 | %Q3016.0 | %I3012.0 |
| TL7 | .71 | %Q3032.0 | %I3024.0 |
| TL8 | .71 | %Q3048.0 | %I3036.0 |
| BG20 (Götting) | .70 | %QW2064 | %I2056.0 (UDT `udtGotting - Inputs`) |
| BS1, BS4 | .70 | — | %ID2048, %ID2052 (UDInt) |
| BS2, BS3, BS5, BS6 | .71 | — | %ID3048, %ID3052, %ID3056, %ID3060 |

A associação TLn ↔ Mx é **H** (pela ordem dos endereços); o projeto não a declara nos nomes.

## 3. Estrutura de dados por drive (UDT `udtMoonsBLDV` / `udtDriverCIA402`) — **C**

Saídas (16 bytes): `ControlWord` Word (+0), `TargetVelocity` DInt (+2), `ModesOfOperation` SInt (+6), `Reserved` SInt (+7), `ProfileAcceleration` UDInt (+8), `ProfileDeceleration` UDInt (+12).

Entradas (12 bytes): `StatusWord` Word (+0), `VelocityActualValue` DInt (+2), `ErrorCode` Word (+6), `Current` Int (+8), `Temperature` UInt (+10).

(Offsets calculados somando os tamanhos dos membros; 16 e 12 bytes batem com os passos de endereço da seção 2.)

## 4. Diferenças em relação à nossa proposta (`docs/04-mapa-bytes-cm-can-4-drives.md`)

- O AMR real usa **16 B de saída e 12 B de entrada por drive**, com ControlWord + TargetVelocity + Modo + aceleração/desaceleração; **não há** 607A/6064 (posição) no mapa. O mesmo tipo vale para TL1–TL8, inclusive a direção (TL2/TL4). **H**: a direção também é comandada em velocidade (o byte de modo pode dizer o contrário; a conferir no bloco de direção).
- Proposta anterior: 6 B por drive de cada lado, a partir de %QB1. Sugestão: adotar o **mesmo mapa do AMR real** no teste (bases 2000, 2016…), em vez do nosso.
- Há **byte de gerenciamento** do Manager no endereço base (1999), não no 0.

## 4b. Print do TIA (cópia do AMR) — CANopen Manager do -KF001.70, nó M1 (25/12/2026, enviado pelo usuário)

![M1 no -KF001.70](img/16-tia-amr-kf001-70-m1-node.png)

Lido no print (**C**, fonte: print do usuário): nós do -KF001.70 = M1, M2, M3, M4, ENC1, ENC2, ANT1 (disabled). M1: EDS fabricante "Shanghai AMP & Moons' Automation", produto "MDB CANopen Drive", revisão 0.0, ordem 0, versão do arquivo 0.0; **Node ID 2**; "Node is mandatory in the network" desmarcado; "No NMT / Layer 2 slave" desmarcado; **"Loose configuration" marcado**.

**PDOs do `.71` (Manager, leitura em 26/12/2026, visão geral):** o Manager **recebe** 0x182 e 0x282 (M1), 0x183 e 0x283 (M2), 0x184 e 0x284 (M3), 0x185 e 0x285 (M4), todos ativos (o 0x18n é síncrono cíclico a cada 1 SYNC; o 0x28n é por evento) e **0x186, 0x187, 0x188, 0x189 (ENC1..ENC4)**, síncronos cíclicos a cada 1 SYNC. O Manager **transmite** 0x202 (síncrono cíclico) e 0x302 e 0x402 (síncronos acíclicos) para M1; o mesmo padrão 0x20n/0x30n/0x40n para M2, M3 e M4. Mesmo padrão dos drives do `.70` (seção 4i/4k).

**Encoder ENC1 (Node ID 6):** TPDO1 = COB-ID **0x186**, ativo, síncrono cíclico (a cada 1 SYNC), conteúdo **6004.00 Position Value (Unsigned32)**; TPDO2 (0x286) inativo; recebido pelo Manager (PDO-020). Objetos disponíveis no EDS: 1001.00 Error Register, 6004.00 Position Value, 6502.00 Number of Distinguishable Revolutions (U16), 6503.00 Alarms (U16). ENC2–ENC4: COB-IDs 0x187–0x189 no Manager; o mapeamento interno de ENC2–ENC4 **não** foi aberto (presumir igual ao ENC1 seria hipótese).

Observações: (1) o Node ID real de M1 é **2**; os IDs 1–4 do nosso mapa eram provisórios e **não** servem como valor do AMR. (2) A relação M1–M4 ↔ TL1–TL4 continua **H** (ordem dos endereços); não aparece no print. (3) Baud rate (aba General do CANopen Manager), Node ID de M2–M4 e PDOs do M1 ainda pendentes.

## 4c. Print do TIA — Heartbeat do M1 (-KF001.70), 26/12/2026

![Heartbeat do M1](img/17-tia-amr-kf001-70-m1-heartbeat.png)

Lido no print (**C**, fonte: print do usuário): M1 envia heartbeat a cada **100 ms** ("Transmit interval"); receptor **Manager, Node ID 1**, tempo de monitoração **250 ms**. Logo o gerenciador (módulo CM CAN) é o nó 1, e M1 é o nó 2. Para o drive virtual: emitir heartbeat a 100 ms é **H** de comportamento a simular (didático), ainda não implementado.

## 4d. Print do TIA — nó M2 (-KF001.70), 26/12/2026

![M2 no -KF001.70](img/18-tia-amr-kf001-70-m2-node.png)

Lido no print (**C**, fonte: print do usuário): M2 usa o mesmo EDS "MDB CANopen Drive" (Moons); **Node ID 3**; "mandatory", "No NMT / Layer 2 slave" e "Disable this node temporarily" desmarcados; "Loose configuration" marcado. Até aqui: Manager = 1, M1 = 2, M2 = 3 (M3 e M4 pendentes; sequência 4 e 5 é **H**).

## 4e. Print do TIA — nó M3 (-KF001.70), 26/12/2026

![M3 no -KF001.70](img/19-tia-amr-kf001-70-m3-node.png)

Lido no print (**C**, fonte: print do usuário): M3 usa o mesmo EDS (Moons "MDB CANopen Drive"); **Node ID 4**; "mandatory" e "No NMT / Layer 2 slave" desmarcados; "Loose configuration" marcado. Até aqui: Manager = 1, M1 = 2, M2 = 3, M3 = 4 (M4 pendente; 5 é **H**).

## 4f. Print do TIA — nó M4 (-KF001.70), 26/12/2026

![M4 no -KF001.70](img/20-tia-amr-kf001-70-m4-node.png)

Lido no print (**C**, fonte: print do usuário): M4 usa o mesmo EDS (Moons "MDB CANopen Drive"); **Node ID 5**; "mandatory" e "No NMT / Layer 2 slave" desmarcados; "Loose configuration" marcado.

**Resumo dos Node IDs do -KF001.70 (C, prints 4b–4f):** Manager = 1, M1 = 2, M2 = 3, M3 = 4, M4 = 5. Os quatro nós usam o mesmo EDS. Ainda **H** (não confirmado): M1–M4 = TL1–TL4.

## 4g. Print do TIA — CANopen Manager > General do -KF001.70, 26/12/2026

![Manager General](img/21-tia-amr-kf001-70-manager-general.png)

Lido no print (**C**, fonte: print do usuário): Node ID **1**; taxa de transmissão **1000 kbit/s**; nome "ET200SP CM CAN Manager"; max. SDO timeout **2000 ms**; max. BootUp timeout **30 s**; Startup checks (Device type ID, Manufacturer ID, Product code, Version number) todos desmarcados. Vale para o -KF001.70; o .71 não foi lido (**H**: igual).

## 4h. Print do TIA — M1 > Transmit PDO definition (lista), 26/12/2026

![TPDOs do M1](img/22-tia-amr-kf001-70-m1-tpdo-list.png)

Lido no print (**C**, fonte: print do usuário): o M1 (Node ID 2) tem 4 PDOs de transmissão (drive → PLC): PDO-001 COB-ID **182**, PDO-002 **282**, PDO-003 **382**, PDO-004 **482** (hex). Isso confere com o padrão 0x180/0x280/0x380/0x480 + Node ID 2 (**H**: são os TPDO1–4 do EDS; o que cada um carrega ainda não aparece no print, só a visão geral dirá). Os RPDOs (PLC → drive) ainda não foram lidos.

## 4i. PDOs do M1 e M2 (-KF001.70) — leitura na CÓPIA, 26/12/2026 21:07–21:10

Fonte: telas do TIA na janela da cópia (`Projetos_TIA\AMR_copia_leitura\AMR`, título conferido), só visualização (Openness: `IsModified = false`). Prints: `docs/img/23` a `30`.

**M1 (Node ID 2), Transmit PDOs (drive → PLC)** — C

| PDO | COB-ID | Ativo | Transmissão | Objetos mapeados | Bytes |
|---|---|---|---|---|---|
| TPDO1 | 0x182 | sim | síncrono cíclico, a cada 1 SYNC | 6041 statusword (U16), 606C velocidade calculada (I32) | 6 |
| TPDO2 | 0x282 | sim | evento (app-specific), event timer 0, inhibit 200 × 100 µs (= 20 ms) | 603F código de erro (U16), 6078 corrente (I16), 2019.01 temperatura do drive (U16) | 6 |
| TPDO3 | 0x382 | não | síncrono cíclico, 1 SYNC | — | — |
| TPDO4 | 0x482 | não | síncrono cíclico, 1 SYNC | — | — |

**M1 (Node ID 2), Receive PDOs (PLC → drive)** — C

| PDO | COB-ID | Ativo | Transmissão | Objetos mapeados | Bytes |
|---|---|---|---|---|---|
| RPDO1 | 0x202 | sim | síncrono cíclico, a cada 1 SYNC | 6040 controlword (U16), 60FF velocidade alvo (I32) | 6 |
| RPDO2 | 0x302 | sim | síncrono acíclico (próximo SYNC ao mudar o valor) | 6060 modo de operação (I8) e um segundo 6060 (preenchimento, I8) | 2 |
| RPDO3 | 0x402 | sim | síncrono acíclico | 6083 aceleração de perfil (U32), 6084 desaceleração de perfil (U32) | 8 |
| RPDO4 | 0x502 | não | evento (fabricante) | — | — |

Total: 16 bytes de saída e 12 de entrada, exatamente o que a UDT `udtMoonsBLDV` mostra (seção 3). **Isso confirma o layout por drive.**

**M2 (Node ID 3):** visão geral dos TPDOs e RPDOs com o mesmo padrão: 0x183 (síncrono, 1 SYNC) e 0x283 (evento, inhibit 200) ativos; 0x203, 0x303, 0x403 ativos; 0x383, 0x483, 0x503 inativos. **M3 e M4:** conteúdo dos PDOs não aberto (mesmo EDS; **H**: iguais).

**Endereços do módulo:** entradas e saídas de 1999 a 2126 = **128 bytes** (print 30). Fecha a dúvida da seção 5, item 5: 1024 é em bits.

**Ainda não visto:** SYNC (COB-ID e período do CM CAN), ENC1/ENC2 (encoders) e M3/M4 em detalhe. O -KF001.71 não foi aberto.

## 4j. Como o PLC real usa os drives (leitura dos blocos na cópia, Openness, 26/12/2026)

Fonte: blocos `sys - CIA402` (FB5), `sys - MoonsBLDV` (FB14), `sys - Steer` (FB108), `sys - Wheel`, `sys - canOpenSlaves` (FB122) e `LSimoveC_UC_MoveCtrl_NP_SteeringControl` (FB141), exportados como texto. Só leitura.

**Modo de operação (C):** `sys - CIA402` grava `ModesOfOperation = 3` (Profile Velocity, constante `PV_MODE`) e repete o mesmo valor no byte "Reserved" (segundo 6060 do RPDO2), para **tração e direção** (a direção usa o mesmo FB, com o pedido `OperateInSpeedMode`). Não há uso dos objetos de posição (607A/6064) nesses blocos.

**Sequência de partida (C), controlword:** `EnableVoltage + QuickStop` (0x0006) → espera ReadyToSwitchOn e VoltageEnabled (com debounce) → `+SwitchOn` (0x0007) → espera SwitchedOn → `+EnableOperation` (0x000F) → espera OperationEnabled. Reset em bit 7 (0x0080). É a mesma sequência que o nosso programa de teste (`Partida_TL1`) já usa.

**Velocidade (C):** o PLC trabalha em RPM; o alvo (60FF) vai em unidades do drive: `alvo = RPM × PulsesPerRevolution / 60` (DInt), e a leitura inversa `RPM = velocidade × 60 / PulsesPerRevolution`. `PulsesPerRevolution`, aceleração e desaceleração vêm de parâmetros (`prm`), **valores não lidos** (P).

**Direção (C para a estrutura, H para o detalhe):** `sys - Steer` converte o setpoint em RPM para o drive (limites de curso por sensor, zera o RPM se atingir o fim) e lê o ângulo de um **encoder separado** (`Encoder.Status.ScaledValue`). A malha de posição está no PLC: a biblioteca SIMOVE (`NP_SteeringControl`) gera o alvo com controlador P/PID por roda (`kP`, `omegaMax`, erro de ângulo). **Conclusão (H):** o PLC fecha a malha de ângulo com o encoder e envia **só velocidade** ao drive de direção. Para o drive virtual de direção isso significa: modelar uma roda de direção que gira com a velocidade comandada e um encoder de ângulo (BS) à parte.

**Supervisão dos nós (C):** `sys - canOpenSlaves` lê o registro 0x211 do módulo CM CAN (RDREC) e checa o estado de cada escravo (Operational etc.); sem nó operacional, o PLC gera falha/parada do grupo. O drive virtual precisa **parecer um nó em Operational** (heartbeat/NMT) e, antes disso, o CM CAN precisa do boot do nó.

**Ligação M1–M4 ↔ TL1–TL4 (confirmada pelo usuário em 26/12/2026, "sim", sem evidência no projeto):** TL1 = M1 (nó 2), TL2 = M2 (nó 3), TL3 = M3 (nó 4), TL4 = M4 (nó 5). Antes disso era hipótese: o projeto não declara essa ligação. O que existe: M1–M4 têm Node IDs 2–5 e o mapa de endereços lista TL1–TL4 em 2000, 2016, 2032, 2048 (ordem crescente, 16 B cada). A associação "primeiro nó = primeiro endereço" é a regra usual do CM CAN, mas **não** foi vista na tela do TIA. Para confirmar: ver a tabela de endereços por nó do CANopen Manager (ou testar com um drive real).

## 5. Pendente (P) — precisa de print do TIA, o Openness não expõe

1. Baud rate do módulo .71 (o .70 é 1000 kbit/s, ver 4g).
2. Node ID de TL5–TL8 (-KF001.71), do Götting BG20, dos encoders BS1–BS6 e da bateria (M1–M4 do -KF001.70 já lidos: 2, 3, 4, 5).
3. PDOs dos nós M3, M4, ENC1/ENC2 e do módulo .71 (M1 e M2 do .70 lidos, ver 4i); período do SYNC.
4. Heartbeat/Node guarding e tempos de ciclo.
5. (Resolvido) 1024 = bits = 128 bytes (1999–2126).
6. (Resolvido, ver 4j) Modo de operação: 3 (Profile Velocity) em tração e direção.
7. Parâmetros `PulsesPerRevolution`, aceleração e desaceleração (`prm`), período do SYNC, PDOs de M3/M4 e do módulo .71.

## 4k. PDOs de M3 e M4 lidos na cópia (26/12/2026, só visualização)

Fonte: `AMR_copia_leitura`, módulo -KF001.70 (CM CAN, firmware V1.2), nós M3 (Node ID 4) e M4 (Node ID 5), páginas de PDOs. **Confirmado:** idênticos a M1/M2 (com COB-ID = base + Node ID).

| PDO | M3 (ID 4) | M4 (ID 5) |
|---|---|---|
| TPDO1 | 184 ativo, síncrono cíclico (1 SYNC): 6041 + 606C | 185, igual |
| TPDO2 | 284 ativo, específico da aplicação, event timer 0, inibição 200×100 µs: 603F + 6078 + 2019.01 | 285, igual |
| TPDO3/4 | 384/484 inativos | 385/485 inativos |
| RPDO1 | 204 ativo, síncrono cíclico: 6040 + 60FF | 205, igual |
| RPDO2 | 304 ativo, síncrono acíclico: 6060 + 6060 | 305, igual |
| RPDO3 | 404 ativo, síncrono acíclico: 6083 + 6084 | 405, igual |
| RPDO4 | 504 inativo | 505 inativo |

Heartbeat de M3 e M4: 100 ms, Manager monitora 250 ms. Isso fecha a hipótese de que M3/M4 repetem o padrão de M1/M2. Segue não lido: período do SYNC.

## 4l. Parâmetros reais de velocidade e mecânica (leitura em 26/12/2026)

Fonte: exportação em texto da cópia de leitura `AMR_copia_leitura` (`TMP\exportacao_parametros\Parameters.xml`, `udtDriverCIA402 - PRM.xml`), sem abrir o AMR original. São **valores iniciais (offline)** da DB `Parameters`; o valor **atual/online** não foi lido.

| Parâmetro | Valor | Onde | Classe |
|---|---|---|---|
| `PulsesPerRevolution` (Int) | **10000** | `Wheels/{Front,Rear}/{Steer,Train}/Drive/Moons/CIA` e `Lift/Spindles/Default/Drive/Moons/CIA` | Confirmado (offline) |
| `ProfileAcceleration` / `ProfileDeceleration` (UDInt) | **30000000** / **30000000** (unidades do drive) | mesmas instâncias | Confirmado (offline) |
| `drivingWheelDiameter` | **200.0** (unidade não exportada; provável mm = 0,2 m) | `Siemens/undercarriage/pivot` | Confirmado o número; unidade = hipótese |
| `drivingGearRatio` | **44.57** | idem | Confirmado o número; sentido motor:roda = hipótese |
| `steeringGearRatio` | **140.0** | idem | Confirmado (offline) |
| `Lift/Spindles/Default/PositionControl/GearRation` | **24.0** | — | Confirmado (offline) |
| Período do SYNC (CANopen Manager `-KF001.70`) | **10000 µs (10 ms)**, remetente Manager (ID 1), faixa permitida 1000..10000000 µs | print do usuário das propriedades do CM CAN, CANopen Manager > General > SYNC (26/12/2026, `docs/img/tia-kf001-70-sync-10000us.png`); não está no projeto exportado | Confirmado (tela do TIA; valor configurado offline; o campo aparecia selecionado, sem indício de alteração) |

Consequências para o simulador (decisão de projeto): `countsPerRev` = 10000 deixa de ser estimado; `tractionGearRatio` passa de 10 (estimado) para **44,57**; a rampa de 50000 pulsos/s² do programa de teste do CLP **continua estimada** e diverge do AMR (30000000 em unidades do drive: não comparável sem saber a unidade; não alterada). `Calibration.xml` só tem `SpeedCalibration` e `CalibrationACTIVE`, sem valor.

## 4m. Módulo CM CAN `-KF001.71`: rede, nós e encoders (leitura em 26/12/2026)

Fonte: telas do TIA Portal na cópia de leitura `AMR_copia_leitura` (somente visualização, fechada sem salvar; `IsModified = false`): propriedades de `-KF001.71 [CM CAN]` > CANopen Manager e CANopen node. Valores configurados (offline).

| Item | Valor | Classe |
|---|---|---|
| Node ID do Manager / taxa | 1 / **1000 kbit/s** (SDO timeout 2000 ms, BootUp timeout 30 s) | Confirmado |
| SYNC (remetente Manager) | **10000 µs (10 ms)**, igual ao do `-KF001.70` (print do usuário) | Confirmado |
| Heartbeat do Manager | transmite a cada 500 ms | Confirmado |
| Endereços de E/S | entrada **2999..3126** e saída **2999..3126** (128 B cada); a tabela de Transmit OD começa em 3000 (`M1.TPDO1` = 3000..3005) | Confirmado |
| M1, M2, M3, M4 | Node IDs **2, 3, 4, 5**; EDS "MDB CANopen Drive" (Shanghai AMP & Moons' Automation); loose configuration; EMCY ativo; heartbeat de **200 ms** (M1) e **100 ms** (M2); Manager monitora 250 ms | Confirmado (M3/M4: só Node ID) |
| ENC1, ENC2, ENC3, ENC4 | Node IDs **6, 7, 8, 9**; fabricante **TZBOT**, produto "TZBOT_Multi" rev. 2.1, EDS versão 1.1; heartbeat 100 ms; Manager monitora 250 ms; loose configuration; EMCY ativo | Confirmado |

Observações: (1) os nós M1–M4 do `.71` repetem os Node IDs 2–5 do `.70`, em outro barramento; a ligação deles aos TL está na seção 4n (DB `Parameters`); (2) o conteúdo dos PDOs de M1–M4 do `.71` não foi aberto, só a visão geral; (3) quem são os encoders (ângulo de direção?) segue **hipótese**: a leitura de `sys - Steer` indica um encoder separado para o ângulo, mas a ligação ENCn ↔ roda não foi vista no projeto.

## 4n. Quem é quem na rede CAN: DB `Parameters` (leitura em 26/12/2026)

Fonte: `Parameters.xml` exportado da cópia `AMR_copia_leitura` (somente leitura), DB global `Parameters`, grupo `CanOpen`, valores iniciais (offline). Liga cada nó CAN a um rótulo elétrico (TLn = drive, BSn = encoder).

| Grupo (`CanOpen/...`) | Nó (Node ID) → rótulo | Obrigatório p/ o grupo |
|---|---|---|
| `Powertrain` | 2 → **TL1**, 3 → **TL2**, 4 → **TL3**, 5 → **TL4**, 6 → **BS1**, 7 → **BS2** | sim (todos) |
| `Lift` | 2 → **TL5**, 3 → **TL6**, 4 → **TL7**, 5 → **TL8**, 6 → **BS2**, 7 → **BS3**, 8 → **BS5**, 9 → **BS6** | sim (todos) |

- **Confirmado (DB):** TL1–TL4 = Node IDs 2–5 do grupo `Powertrain` (reforça a ligação M1–M4 = TL1–TL4); TL5–TL8 e quatro encoders (BS2, BS3, BS5, BS6) no grupo `Lift`; os freios (`BrakerDependent`) valem para TL1–TL8; nenhum nó é `SafetyDependent`.
- **Inferência (a confirmar):** `Powertrain` = módulo `-KF001.70` (4 drives + 2 encoders) e `Lift` = módulo `-KF001.71` (4 drives + 4 encoders), pois os Node IDs e as quantidades coincidem com a tela do TIA (seções 4g e 4m). O `-KF001.71` seria então o **elevador (Lift)**, com 4 fusos FL/FR/RL/RR, e não tração/direção.
- **Encoders (confirmado no DB, grupo `Wheels`):** `Wheels/Front/Steer` e `Wheels/Rear/Steer` têm encoder TZBOT: resolução **12 bits** por volta, **16 voltas** no total, escala **−720 a +720**, preset 0, modo centro. Os dois encoders BS1/BS2 do `Powertrain` são provavelmente os da direção (hipótese: o DB não liga BS1/BS2 à roda).
- **Encoders do Lift (DB):** TZBOT 12 bits, **1200 voltas**, escala −175 a +175, preset 78; curso do fuso 3 a 150; redução do fuso 24.
- **Drives (DB):** corrente nominal **12** nos drives de direção e **40** nos de tração e do fuso (unidade não exportada, provável A); `InvertDirection` = TRUE nos 4 drives de roda (Front/Rear, Steer/Train) e nos encoders de direção; no Lift: FL e RR invertidos, FR e RL não.
- **Mapa das rodas (lido no programa, cópia somente leitura, 26/12/2026):** no bloco `Wheels/FB - Wheels` (Openness `DescribeBlockLogic`, sem salvar nem compilar), os títulos dos alarmes ligam cada TL ao sinal de segurança da roda: **TL1 = Front/Train (tração dianteira), TL2 = Front/Steer (direção dianteira), TL3 = Rear/Train (tração traseira), TL4 = Rear/Steer (direção traseira)** (redes 36–43: "Brake TL1" = `BrakeFront`, "Brake TL3" = `BrakeRear`; "STO Failure Drive TL1…TL4" = `SFT.Front|Rear.FromSafety.FeedbackError.Train|Steering`). Origem: títulos de rede escritos por quem programou. **Não** verificado pelo cabeamento elétrico; o drive virtual já usa essa mesma ordem (módulo 1 = TL1 tração + TL2 direção; módulo 2 = TL3 + TL4), então **não há correção de função por TL**.
- **Decisão de projeto (26/12/2026, calculado, não medido):** a direção do drive virtual passa a usar `steeringCountsPerDeg` = 10000 × 140 ÷ 360 ≈ **3888,9 cnt/°** (±90° = ±350000 cnt) no lugar de 50000 cnt = 90° (hipótese dos testes). Hipóteses: contagem = pulsos do motor, sentido e unidade a confirmar. Efeito: a direção fica mais lenta (200 rpm do motor ≈ 8,6°/s da roda). Desfaz-se voltando `50000 / 90` em `src/amr/amr.js` e ±50000 em `src/drive/config.js`.


## 4o. PDOs de M1 e ENC2 do `-KF001.71` (leitura na cópia, só visualização, 26/12/2026 04:00)

Origem: tela do TIA na cópia `AMR_copia_leitura` (propriedades do `-KF001.71`, Transmit PDO definition); nada alterado, projeto fechado sem salvar (`IsModified` = false).

| Nó | PDO (COB-ID) | Ativo | Transmissão | Conteúdo |
|---|---|---|---|---|
| M1 (Node ID 2) | PDO-001 (0x182) | sim | síncrono cíclico, a cada 1 SYNC | 6041 Statusword (U16) + 606C Velocity value calculated (I32) |
| M1 | PDO-002 (0x282) | sim | por evento, inhibit 200 (×100 µs = 20 ms), timer 0 | 603F Error code (U16) + 6078 Current actual value (I16) + 2019.01 Drive temperature (U16) |
| M1 | PDO-003 (0x382) | **não** | (síncrono, inativo) | 603F + 2019.01 + 6078 (inativo) |
| ENC2 (Node ID 7) | PDO-001 (0x187) | sim | síncrono cíclico, a cada 1 SYNC | 6004 Position Value (U32) |

- **Confirmado:** o M1 do `.71` envia o mesmo conteúdo do M1 do `.70` (seção 4i): statusword + velocidade, e erro + corrente + temperatura por evento. Isso bate com os 12 bytes de entrada por drive do mapa do drive virtual.
- **Ainda não lido:** PDO-004 (0x482) do M1; PDOs de M2–M4 e ENC1/ENC3/ENC4 neste módulo (ENC1 já estava na seção 4m). Hipótese: M2–M4 e ENC3/ENC4 seguem o mesmo padrão; não verificado.
- **Para o drive virtual (decisão de projeto, não implementada):** o encoder envia só a posição (6004, U32, 12 bits por volta); a posição de direção simulada poderia ser entregue nesse formato.

## 4p. Como o PLC real controla o ângulo da direção (leitura na cópia, só leitura, 26/12/2026)

Origem: `Wheels/Steering/sys - Steer` (Openness `DescribeBlockLogic`, sem salvar nem compilar) e `LSimoveC_UC_MoveCtrl_NP_SteeringControl.s7dcl` (exportado antes). Nada foi alterado.

- **Confirmado (sys - Steer):** o drive de direção real roda em **modo velocidade** (`OperateInSpeedMode` ao iniciar) e recebe só **RPM** (`Drive.Request.Values.RPM`); a posição vem do **encoder TZBOT** (`Encoder.Status.ScaledValue` → `angularPosition`, em graus). Há sensores de fim de curso (`ExtraStroke` direito/esquerdo) que zeram o RPM no sentido bloqueado, e um preset do encoder (TON de 5 s) pela IHM.
- **Confirmado (SteeringControl, Siemens LSimoveC):** a malha de ângulo é **proporcional**: velocidade de direção = `kP` × desvio de ângulo, saturada em `omegaMax`, depois suavizada por rampa (`maxAccelerationWheel`). O ângulo pedido passa por rampa de ângulo e escolhe o caminho mais curto (até 180°, respeitando ângulos proibidos). Sem integral e sem derivada.
- **Não lido:** valores de `kP`, `omegaMax` e `maxAccelerationWheel` (vêm de parâmetros em tempo de execução, não dos blocos), e a conversão graus → RPM do motor.
- **Plano (decisão de projeto, não implementado; exige carga do usuário no PLCSIM):** no programa de teste, para TL2 e TL4, (1) manter o drive em modo velocidade 3; (2) simular o encoder de direção (posição em graus integrada pela velocidade, entregue como 6004 em 12 bits/volta, 16 voltas); (3) no PLC, calcular `RPM = kP × (alvo − ângulo)` com limite e rampa; (4) os parâmetros `kP`, `omegaMax` e rampa seriam **estimados** e marcados assim. Mudança no módulo CAN de teste: mais bytes de entrada para os dois encoders (hoje o mapa cobre só os 4 drives).

## 4q. Motor e drive de cada TL no projeto elétrico (confirmação, 26/12/2026)

Origem: PDF `E250905.AGV.001 R1V3`, páginas 99, 101, 103 e 105 do arquivo (folhas 07, 09, 11 e 13 de 22 do bloco de acionamentos) e lista de peças totalizada (p.8 e 9). Leitura só do texto do PDF.

| TL | Função (título da folha) | Drive MOONS | Motor TZBOT | Potência / corrente do motor | Disjuntor | Tag do conjunto | Página |
|---|---|---|---|---|---|---|---|
| TL1 | Acionamento motor **tração dianteiro** | MBDV-53SAC (40 A) | TZ08-D15S04-FS | 1500 W, 48 V / 39 A | FC6 (40 A) | -MA1 | 99 |
| TL2 | Acionamento motor **direção dianteiro** | MBDV-520AC (20 A) | TZ08-D15S04-FS | 400 W, 48 V / 12 A | FC7 (16 A) | -MA1 | 101 |
| TL3 | Acionamento motor **tração traseiro** | MBDV-53SAC (40 A) | TZ08-D15S04-FS | 1500 W, 48 V / 39 A | FC8 (40 A) | -MA2 | 103 |
| TL4 | Acionamento motor **direção traseiro** | MBDV-520AC (20 A) | TZ08-D15S04-FS | 400 W, 48 V / 12 A | FC9 (16 A) | -MA2 | 105 |

- **Confirmado (elétrico):** TL1 = tração dianteira, TL2 = direção dianteira, TL3 = tração traseira, TL4 = direção traseira. Isso **confirma pelo elétrico** o mapa que a seção 4n tirou dos alarmes do programa. A lista de peças (p.8–9) dá os drives: MBDV-53SAC (40 A) em TL1, TL3 e TL5 a TL8; MBDV-520AC (20 A) em TL2 e TL4. As correntes de 12 (direção) e 40 (tração) do DB `Parameters` coincidem com 48 V / 12 A e 39 A do motor.
- **Motor:** o mesmo código **TZ08-D15S04-FS** aparece para tração (1500 W) e para direção (400 W); a lista de peças usa "conjunto" para tração e direção. A diferença está na potência da folha, não no código. As tags -MA1 e -MA2 são os dois **módulos de roda** (dianteiro e traseiro), cada um com um motor de tração e um de direção; os "4 conjuntos" da lista são os 4 motores.
- **Não confirmado:** a unidade da corrente nominal do DB (provável A) e o significado de cada código do motor TZBOT (sem folha de dados).

## 4r. Página do fabricante da roda motriz TZ08-D15S04-FS (leitura em 26/12/2026)

Origem: https://www.nbot.work/agv-26230 (página de produto de terceiro, não é arquivo do projeto; lida por busca na web, sem baixar nada). A página descreve a **roda motriz horizontal TZ08-D15S04-FS** (o mesmo código do projeto elétrico, seção 4q). **Não** traz modelo 3D, arquivo STEP, desenho, dimensões de altura/largura/curso, peso nem ângulo de direção; só 5 imagens e os dados abaixo.

| Dado da página | Valor | Comparação com o projeto |
|---|---|---|
| Diâmetro da roda | 200 mm | **Coincide** com `drivingWheelDiameter` = 200,0 do DB (confirma a unidade mm) |
| Tração: potência / tensão / corrente | 1500 W (S2-60 min) / 48 V / 39 A | Coincide com o elétrico (p.99) |
| Tração: relação de transmissão | **27,48** | **Diverge** de `drivingGearRatio` = 44,57 do DB |
| Tração: torque nominal | 4,77 Nm | sem comparação |
| Direção: potência / tensão | 400 W / 48 V | Coincide com o elétrico (p.101) |
| Direção: corrente nominal | **23 A** | **Diverge** do elétrico (12 A, p.101) e do DB (12) |
| Direção: velocidade nominal | 3000 rpm | sem comparação |
| Direção: pulsos do encoder | 2500 | 2500 × 4 (quadratura) = **10000**, igual a `PulsesPerRevolution` do DB (hipótese; a página não fala em quadratura) |
| Direção: relação de transmissão | **122,5** | **Diverge** de `steeringGearRatio` = 140 do DB |
| Direção: torque nominal | 1,27 Nm | sem comparação |

- **Confirmado (projeto):** os valores do DB (44,57 e 140) e do elétrico (12 A) são os que o PLC e o desenho do AMR usam.
- **Hipótese (a validar):** a página é de um catálogo geral do fabricante e pode descrever outra versão do conjunto, ou a redução do projeto inclui um estágio extra (por exemplo, correia). Não se sabe qual está certa para o AMR.
- **Decisão de projeto:** o simulador **não foi alterado** (continua com 44,57 e 140, do DB). Mudar para 27,48 e 122,5 só com confirmação do usuário. **A conferir:** plaqueta do conjunto de roda no AMR ou consulta ao fornecedor (TZBOT) sobre a redução e a corrente de direção da versão usada.

## 4s. Parâmetros de movimento do veículo (leitura em 26/12/2026)

Origem: `Parameters.xml` exportado da cópia `AMR_copia_leitura`, `Siemens/undercarriage` (valores iniciais offline; o arquivo não traz unidades).

- **Confirmado:** pivôs Front x = +735, Rear x = −735, y = 0; roda 200; reduções 44,57 (tração) e 140 (direção); `maxVelocity` automático 600/350/25 e manual 500/350/25 (x, y, a); aceleração 500/350/25; direção: velocidade 128, aceleração 128, ganho 2,5; rotação de referência dos motores 2600 (tração) e 3870 (direção); ângulos proibidos de ±110° a ±180°.
- **Hipótese:** unidades mm/s, °/s e rpm.
- **Não lido:** lógica do modo manual (`MoveCtrl_XYA_Manual`, `NP_V2W_II`).
