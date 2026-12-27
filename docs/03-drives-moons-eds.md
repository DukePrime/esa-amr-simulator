# Drives MOONS MBDV — arquivos recebidos (24/12/2026)

Origem: arquivos enviados pelo usuário (EDS e desenhos 2D do fabricante MOONS; GLBs de catálogo). Os EDS ficam em `D:\! Selettra IA\ESA\04_Automacao\CAN\EDS_MOONS\` (fora do repositório; são arquivos do fabricante).

## Confirmado (nos arquivos)
| Arquivo | Conteúdo | Dados do EDS |
|---|---|---|
| `CANOPEN_EDS_MBDV_Servo_SingleAxis_V1.1.eds` | EDS de drive de eixo único, CANopen DS301 + DSP402 | Vendor 0x000002D9, ProductName "MDB CANopen Drive", ProductNumber 0x0, criado 14/04/2022 |
| `CANOPEN_EDS_MBDV_Servo_DulAxes_V1.0.eds` | EDS de drive de eixo duplo | idem, 14/04/2022 |
| `CANOPEN_EDS_MBDV20_Servo_V1.0.0.eds` | EDS da linha "MBDV20" | ProductName "MDX+ CANopen Drive", ProductNumber 0xC700004F, 21/05/2025 |
| `MBDV-53SAC.pdf`, `MBDV-520AC.pdf`, `MBDV-58SAC.pdf` | desenhos 2D dimensionais | só dimensões (sem dados elétricos/CAN) |
| `MBDV-53SAC.glb` (2X), `MBDV-520AC.glb`, `MBDV-58SAC.glb` | modelos 3D de catálogo | úteis para o ESA (visual do drive) |

Mapeamento de PDO padrão dos EDS Single/Dual (nó N): RPDO1 0x200+N = controlword(6040); RPDO2 0x300+N = 6040 + target position(607A); RPDO3 0x400+N = 6040 + target velocity(60FF); RPDO4 0x500+N = 60FE:01; TPDO1 0x180+N = statusword(6041); TPDO2 0x280+N = 6064; TPDO3 0x380+N = 606C; TPDO4 0x480+N = 6064 + 606C. Heartbeat produtor padrão 0x3E8 (1000 ms). Baud rates 10 k a 1 M.

## Mapa dos 8 drives (PDF elétrico E250905.AGV.001 R1V3, lido em 24/12/2026)

Fonte: PDF elétrico de 126 páginas (as páginas abaixo são **páginas do PDF**; entre parênteses, a folha do EPLAN). O usuário informou que cada drive está especificado no projeto elétrico; a tabela sai de lá.

| Drive | Modelo | Corrente | Função | Motor/conjunto | Freio | STO (saídas do PLC) | Folha EPLAN | Rede CANopen | Páginas |
|---|---|---|---|---|---|---|---|---|---|
| TL1 | MBDV-53SAC | 40 A | **Tração** (módulo 1) | MA1, TZ08-D15S04-FS, 1500 W | sim (-WG11, contator -QA10) | Q5010.0 / Q5010.1 | #0500/07 | CAN 1 (CM CAN -KF001.70) | 99-100 |
| TL2 | MBDV-520AC | 20 A | **Direção** (módulo 1) | MA1, TZ08-D15S04-FS | não | Q5010.2 / Q5010.3 | #0500/09 | CAN 1 | 101-102 |
| TL3 | MBDV-53SAC | 40 A | **Tração** (módulo 2) | MA2, TZ08-D15S04-FS | sim (-WG21, -QA11) | Q5010.4 / Q5010.5 | #0500/11 | CAN 1 | 72-73, 48 |
| TL4 | MBDV-520AC | 20 A | **Direção** (módulo 2) | MA2, TZ08-D15S04-FS | não | Q5010.6 / Q5010.7 | #0500/13 | CAN 1 | 73 |
| TL5 | MBDV-53SAC | 40 A | **Elevação** | MA3, TZDS-H1-1500-24 | sim (cabo a confirmar) | Q5020.0 / Q5020.1 | #0500/15 | CAN 2 (-KF001.71) | 107-108 |
| TL6 | MBDV-53SAC | 40 A | **Elevação** | MA4, TZDS-H1-1500-24 | sim (cabo a confirmar) | Q5020.2 / Q5020.3 | #0500/17 | CAN 2 | 74 |
| TL7 | MBDV-53SAC | 40 A | **Elevação** | MA5, TZDS-H1-1500-24 | sim (cabo a confirmar) | Q5020.4 / Q5020.5 | #0500/19 | CAN 2 | 75 |
| TL8 | MBDV-53SAC | 40 A | **Elevação** | MA6, TZDS-H1-1500-24 | sim (cabo a confirmar) | Q5020.6 / Q5020.7 | #0500/21 | CAN 2 | 113-114 |

Evidências: BOM (página 9 e lista de peças da p.8: 6 drives de 40 A em TL1, TL3, TL5 a TL8; 2 de 20 A em TL2 e TL4), lista de peças e legendas das folhas de saídas digitais com STO ("DRIVE TRAÇÃO TL1", "DRIVE DIREÇÃO TL2", "DRIVE ELEVAÇÃO TL5" etc.) e listas de cabos (cabo de potência de tração para TL1 e TL3, de direção para TL2 e TL4, de elevação para TL5 a TL8).

Resumo do AMR: **2 módulos de tração e direção** (TL1/TL2 e TL3/TL4, um motor de tração e um de direção por módulo) e **4 motores de elevação** (TL5 a TL8). Cada drive tem **2 canais de STO** ligados a saídas digitais F do PLC (-KF001.20 e .21), o que serve de base para o módulo de segurança didática.

### Pontos de atenção
- **Rótulo inconsistente no PDF:** a lista de cabos (página 48) chama MA4, MA5 e MA6 de "Tração", mas o modelo do motor (TZDS-H1-1500-24, o mesmo do MA3), o cabo (referência 91464, "ELEVAÇÃO") e as legendas de STO dizem **elevação**. Adotado: TL5 a TL8 = elevação. Confirmar com quem desenhou o projeto elétrico.
- **Freio:** a lista de peças tem 6 cabos de freio (referência 90114, -WG11, -WG21, -WG31, -WG36 e mais dois), o mesmo número dos 6 drives de 40 A; os dois drives de direção (20 A) não têm freio. Confirmar a associação de -WG31/-WG36 e dos dois cabos restantes a TL5 a TL8 na matriz de rastreabilidade.
- **Topologia CANopen:** 3 módulos CM CAN (6ES7137-6EA00-0BA0, -KF001.70 a .72) no ET 200SP, cada um com seu barramento. **CAN 1** liga TL1, TL2, TL3, TL4, o sensor Götting BG20 e um encoder TZBOT (BS1); **CAN 2** liga TL5 a TL8 e encoders TZBOT (BS2, BS3, BS5, BS6); **CAN 3** aparece só como cabeçalho da folha 76. Derivações com T M12 (Turck FSM-2FKM57) e resistores de terminação (-RCAN1 a -RCAN3). Cabos daisy-chain MOONS 2111-100 (1 m) e 2111-300 (3 m).
- **Correção (27/12/2026):** a lista de cabos (folha #040) mostra também o encoder **BS4** na CAN 1, o que bate com os nós ENC1 e ENC2 lidos no -KF001.70 (docs/06). O módulo -KF001.72 (CAN 3) leva a bateria -GB1 em modo transparente. O nó ANT1 (desabilitado) no -KF001.70 é provavelmente o sensor Götting BG20 (hipótese).
- **Endereço de nó CAN dos drives:** o PDF mostra as chaves SW1 a SW5 de cada drive, mas **não** lê o valor delas no texto extraído. O ID real de cada nó vem do projeto TIA (hardware, CM CAN), a ler depois.
- **Ligação à pergunta do EDS:** o PDF não diz qual EDS vale para cada modelo; segue como hipótese acima.

## Hipóteses (a confirmar)
- O AMR usa MBDV-53SAC (x6) e MBDV-520AC (x2) (BOM do projeto elétrico). **Qual EDS vale para cada modelo não está confirmado**: o `SingleAxis` é o candidato natural para ambos; o arquivo `MBDV20` pode ser o do 520AC (nome sugere linha de 20 A). Confirmar com o fabricante ou lendo a identidade (0x1018) do drive real / do bloco `sys - MoonsBLDV` (FB14).
- O arquivo `DulAxes` e o `MBDV-58SAC` não constam da BOM do SL250905; não usar no modelo sem evidência.

## Implicações para o ESA
- O simulador de nó CANopen pode ser derivado do EDS (objetos CiA 402, PDOs padrão), mas o mapeamento real de PDO usado pelo AMR vem do projeto TIA (FB14/FB5), não do padrão do EDS.
