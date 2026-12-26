# Matriz de rastreabilidade semente: tração e direção (marco M5)

**Status: Em revisão** (rascunho de 26/12/2026). Reúne o que já está registrado; nada foi lido de novo nos arquivos do AMR. Fontes: `06-dados-reais-amr-can.md` (seções citadas) e `instrucoes/10-modelo-3d-real.md`.

Classes: **C** confirmado em arquivo do projeto, **U** informado pelo usuário, **H** hipótese, **D** decisão de projeto do ESA, **—** a mapear.

| Item | TL1 | TL2 | TL3 | TL4 |
|---|---|---|---|---|
| Função (C, 4q) | tração dianteira | direção dianteira | tração traseira | direção traseira |
| Drive MOONS (C, 4q) | MBDV-53SAC, 40 A | MBDV-520AC, 20 A | MBDV-53SAC, 40 A | MBDV-520AC, 20 A |
| Motor TZBOT TZ08-D15S04-FS (C, 4q) | 1500 W | 400 W | 1500 W | 400 W |
| Disjuntor (C, 4q) | FC6 | FC7 | FC8 | FC9 |
| Tag do conjunto / página do PDF (C, 4q) | -MA1 / 99 | -MA1 / 101 | -MA2 / 103 | -MA2 / 105 |
| Node ID CANopen (C, 4n) | 2 | 3 | 4 | 5 |
| Nó no CM CAN -KF001.70 (U, 4j) | M1 | M2 | M3 | M4 |
| Saídas PLC→drive, 16 B (C, seção 2) | %Q2000.0 | %Q2016.0 | %Q2032.0 | %Q2048.0 |
| Entradas drive→PLC, 12 B (C, seção 2) | %I2000.0 | %I2012.0 | %I2024.0 | %I2036.0 |
| Objetos trocados (C, 4i e 4k) | 6040, 60FF, 6060, 6083, 6084 / 6041, 606C, 603F, 6078, 2019.01 | idem | idem | idem |
| Redução no DB `Parameters` (C, 4l) | 44,57 | 140 | 44,57 | 140 |
| Blocos no projeto original (C, 4j) | `sys - CIA402`, `sys - MoonsBLDV`, `sys - Wheel` | os de TL1 e `sys - Steer`, `NP_SteeringControl` | como TL1 | como TL2 |
| Sinais de segurança citados nos alarmes (C, 4n) | freio e STO, Front/Train | STO, Front/Steer | freio e STO, Rear/Train | STO, Rear/Steer |
| Simulação no ESA (D) | `DB_Drives_Real`, TL1 | TL2, com ângulo simulado e erro 6 acima de ±90° | TL3 | TL4, como TL2 |

## Ligação com o 3D
O CAD tem dois módulos em x = ±735 mm, cada um com um conjunto TZ08 e uma placa-base `P015455`. Ele não separa roda e direção, então TL1/TL2 (frente) e TL3/TL4 (traseira) apontam para o mesmo conjunto de cada ponta. A vista didática do módulo separa as peças (D).

## Falta mapear
- Encoders de direção (BS): qual nó e endereço pertence a cada roda (H, 4n).
- Fins de curso (BG): folha elétrica, borne e sinal no PLC.
- Bornes e cabos dos drives e motores.
- Nomes dos nós do GLB para seleção no 3D.
- Reduções: o DB (44,57 e 140) diverge da página do fabricante (27,48 e 122,5); conferir na plaqueta (4r).
