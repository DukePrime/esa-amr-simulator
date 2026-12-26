# Matriz de rastreabilidade semente: tração e direção (marco M5)

**Status: Em revisão** (rascunho de 26/12/2026). Fontes: `06-dados-reais-amr-can.md` (seções citadas), `instrucoes/10-modelo-3d-real.md` e um levantamento só de leitura no PC (elétrico E250905.AGV.001 R1V3, cópia `AMR_copia_leitura` e GLB do CAD), guardado em `00_Gestao\Levantamentos\matriz_tracao_direcao.md`. Páginas são as do PDF.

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

## Folhas, cabos e PLC por drive (C, elétrico e cópia)
| Item | TL1 | TL2 | TL3 | TL4 |
|---|---|---|---|---|
| Folha #0500 / página (STO) | 07 / 99 (100) | 09 / 101 (102) | 11 / 103 (104) | 13 / 105 (106) |
| Entrada do disjuntor | I1.7 | I2.0 | I2.1 | I2.2 |
| Cabos motor / freio / encoder / STO | WG10 / WG11 (via QA10) / WG12 / WG13 | WG15 / não tem / WG16 / WG17 | WG20 / WG21 (via QA11) / WG22 / WG23 | WG25 / não tem / WG26 / WG27 |
| STO: saída → retorno | Q5010.0-.1 → I3.2 | Q5010.2-.3 → I3.3 | Q5010.4-.5 → I3.4 | Q5010.6-.7 → I3.5 |
| Conectores | XG102/XG103 | XG102/XG103 | XG200/XG201 | XG200/XG201 |
| Caminho no programa | `Wheels.Front.Train` | `Wheels.Front.Steer` | `Wheels.Rear.Train` | `Wheels.Rear.Steer` |

Rede CAN do -KF001.70 (C, p.72–73): TL1 → TL2 → BS1 → BG20 (Götting) → BS4 → TL3 → TL4, terminação RCAN1, 1 Mbit/s.

## Encoders e fins de curso da direção
| Item | Função | Folha / página | Ligação | Entrada no programa |
|---|---|---|---|---|
| BS1 (TZE-C03808B-12M0016) | encoder absoluto, direção dianteira | #0600/10, p.124 | CAN nó 6, cabo WF15, %ID2048 | `Front.Steer.Encoder.RawPosition` |
| BS4 (idem) | encoder absoluto, direção traseira | #0600/11, p.125 | CAN, cabo WF19, %ID2052; nó 7 é **H** | `Rear.Steer.Encoder.RawPosition` |
| BG1 (SICK IME12-02BPSZC0K) | fim de curso direito dianteiro | #0600/01, p.115 | WG50, XG46 → XG103:11-13, %I3.6 | `Front.Steer.ExtraStroke.Right` |
| BG2 | esquerdo dianteiro | idem | WG51, XG47 → XG103:14-16, %I3.7 | `Front.Steer.ExtraStroke.Left` |
| BG3 | direito traseiro | #0600/02, p.115 | WG52, XG48 → XG201:17-19, %I4.0 | `Rear.Steer.ExtraStroke.Right` |
| BG4 | esquerdo traseiro | idem | WG53, XG49 → XG202:1-3, %I4.1 | `Rear.Steer.ExtraStroke.Left` |

A chegada no programa é **C** (`FC - Read Inputs`, `FC - Hardware Inputs`, `sys - Steer`). A associação BG ↔ borne no PDF é **H** (lida pela posição das colunas; confere com a ordem dos endereços).

## Ligação com o 3D (C, GLB)
| Peça | Frente (x = +735 mm) | Traseira (x = −735 mm) |
|---|---|---|
| Nó da direção | `ESA_Direcao_Frente` | `ESA_Direcao_Tras` |
| Nó da roda | `ESA_Roda_Frente` | `ESA_Roda_Tras` |
| Malha do conjunto | `TZ08-D15S04-FS_1` | `TZ08-D15S04-FS` |

Motores, BG1–BG4 e BS1/BS4 **não existem como malhas separadas**: estão fundidos no TZ08. Para selecionar no 3D será preciso criar pontos-âncora (decisão a tomar). Os nós `ESA_*` foram criados pelos scripts do ESA.

## Divergências no projeto do AMR (para conferir com a Selettra)
1. Cabo WG15 (motor de direção dianteiro): 4×2,5 mm² na folha e 4×1,5 mm² na lista de cabos (p.48–49).
2. Comentários da cópia do PLC: `-TL2:STO.4` e `-TL4:STO.4` dizem "direção traseira"; BG1 e BG3 dizem "traseira", mas o código liga o BG1 à frente. Valem o código e o elétrico.
3. O nó CAN 7 aparece como `BS2` no programa; o elétrico (p.73) liga o encoder traseiro como BS4.

## Falta mapear
- Confirmar na máquina: borne de cada BG e nó CAN do BS4.
- Alarmes do programa original por componente e o exercício de cada um.
- Reduções: o DB (44,57 e 140) diverge da página do fabricante (27,48 e 122,5); conferir na plaqueta (4r).
