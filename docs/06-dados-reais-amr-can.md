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

## 5. Pendente (P) — precisa de print do TIA, o Openness não expõe

1. Baud rate do módulo .71 (o .70 é 1000 kbit/s, ver 4g).
2. Node ID de TL5–TL8 (-KF001.71), do Götting BG20, dos encoders BS1–BS6 e da bateria (M1–M4 do -KF001.70 já lidos: 2, 3, 4, 5).
3. COB-IDs/mapeamento dos PDOs (RPDO/TPDO) de cada nó, e o EDS usado.
4. Heartbeat/Node guarding e tempos de ciclo.
5. Confirmar se 1024 é bits (128 bytes) ou bytes.
6. Modo de operação (6060) usado em cada drive (lógica nos blocos FB14/FB5).
