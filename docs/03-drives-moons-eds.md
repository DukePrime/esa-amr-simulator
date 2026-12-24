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

## Hipóteses (a confirmar)
- O AMR usa MBDV-53SAC (x6) e MBDV-520AC (x2) (BOM do projeto elétrico). **Qual EDS vale para cada modelo não está confirmado**: o `SingleAxis` é o candidato natural para ambos; o arquivo `MBDV20` pode ser o do 520AC (nome sugere linha de 20 A). Confirmar com o fabricante ou lendo a identidade (0x1018) do drive real / do bloco `sys - MoonsBLDV` (FB14).
- O arquivo `DulAxes` e o `MBDV-58SAC` não constam da BOM do SL250905; não usar no modelo sem evidência.

## Implicações para o ESA
- O simulador de nó CANopen pode ser derivado do EDS (objetos CiA 402, PDOs padrão), mas o mapeamento real de PDO usado pelo AMR vem do projeto TIA (FB14/FB5), não do padrão do EDS.
