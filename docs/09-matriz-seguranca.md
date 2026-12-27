# 09 · Matriz de Segurança (rascunho)

**Status geral: Em revisão.** Fontes: tabelas de tags da cópia `AMR_copia_leitura` (só leitura, nada salvo nem compilado) e esquema E250905.AGV.001 R1V3 (fora do git), pág. 84 e 85. Nomes de blocos F são citados só pelo nome; **a lógica F_LAD não foi lida nem copiada**.

> **Didático.** O ESA não certifica PL/SIL e não valida função de segurança. A aba Segurança do Godot é uma simulação de ensino; as regras dela são hipótese/decisão do ESA, não a lógica real.

| Item | O que é | Sinal no PLC | Origem | Status |
|---|---|---|---|---|
| FN1 | Botão de emergência, 2 canais | %I5000.0 (CH1), %I5000.4 (CH2) | tags; esquema pág. 84 | confirmado |
| FN2 | Botão de emergência, 2 canais | %I5000.1 (CH1), %I5000.5 (CH2) | idem | confirmado |
| SF6 | Seletora de bypass do scanner, 2 canais | %I5000.2, %I5000.6 | idem | confirmado; regra do bypass não identificada |
| -80FQ1 / -80FQ2 | Scanners a laser via PROFINET | %I100.0 / %Q100.0 e %I120.0 / %Q120.0 (UDT udtSFT - Laser) | tabelas Profinet | confirmado; modelo SICK microScan3 = hipótese |
| -KF001.10 | F-DI, 6ES7136-6BA01-0CA0 | %I5000.x | esquema pág. 84 | confirmado |
| -KF001.20 | F-DQ, 6ES7136-6DC00-0CA0 | %Q5010.0 a %Q5010.7, %Q5020.0 a %Q5020.7 | esquema pág. 84 | confirmado |
| STO TL1 a TL4 | CH1/CH2 por drive: TL1 %Q5010.0/.1, TL2 .2/.3, TL3 .4/.5, TL4 .6/.7 | idem | tags | confirmado (TL1 a TL4 = tração e direção, matriz 07) |
| STO TL5 a TL8 | TL5 %Q5020.0/.1, TL6 .2/.3, TL7 .4/.5, TL8 .6/.7 | idem | tags | confirmado o endereço; função em divergência |
| SF1 reset de emergência | botão, lâmpada %Q0.4 | %I0.6 | tags; esquema pág. 85 | confirmado |
| SF2 reset de falha | botão | %I0.7 | idem | confirmado |
| Blocos F | FB - SFT - Main (FB1000), Emergency (FB75), Generals (FB58), PLS (FB70, sys - SFT - Laser FB64), Wheels (FB69, FB85), Lift (FB19, FB114), SafetyTAG (FB142), DoubleQAContactors (FB40) | n/a | árvore da cópia | confirmado (nomes); lógica não identificada |

Etapas citadas nos títulos das redes dos blocos (sem lógica): reconhecimento global, reintegração, modo automático, emergência de bordo (FRONT LEFT, REAR RIGHT, TABLE LEFT, TABLE RIGHT), STO 1 e 2 com feedback de tração e de direção, SLS.

## Divergências a conferir
1. Os comentários das tags chamam TL5 a TL8 de "drive tração"; o esquema (pág. 49) liga TL5 a MA3 (elevação).
2. Os blocos citam quatro posições de emergência de bordo; o F-DI só tem FN1 e FN2 (podem estar em série).
3. Retornos de STO em %I3.2 a %I3.5 e %I6.0 a %I6.3: associação a cada TL não confirmada.

## Falta mapear
Lógica real (F_LAD) de emergência, bypass e scanner; zonas do scanner; local físico de FN1/FN2; modelo dos botões; mapa do retorno de STO.
