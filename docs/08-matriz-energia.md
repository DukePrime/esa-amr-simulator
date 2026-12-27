# Matriz de Energia (rascunho)

Status geral: **Em revisão**. Fonte: projeto elétrico E250905.AGV.001 R1V3 (fora do git), páginas do PDF indicadas. "Confirmado" significa lido no esquema; não foi conferido na máquina. Os dados lidos na cópia do PLC ficam em `08-dados-energia-plc.md`.

| Item | O que é | Sinal no PLC | Página do PDF | Status |
|---|---|---|---|---|
| -GB1 | Bateria LiFePO4 48 V 105 Ah (Selenergy), BMS 100 A e comunicação CAN/RS485 pela lista de peças | CAN via -KF001.72 (protocolo não identificado) | 77; lista de peças | confirmado; protocolo falta |
| -QB1 | Seccionadora geral 125 A | sem retorno visto na página | 79 | confirmado |
| -FC3 | Disjuntor C 100 A, barramento de potência (XD3/XD4) | sem retorno visto na página | 79 | confirmado |
| -FC4 | Disjuntor C 10 A da fonte | sem retorno visto na página | 80 | confirmado |
| -TB1 | Fonte DC/DC 60-72 V para 24 V / 10 A (contato DC OK 13/14 sem ligação vista) | nenhum visto | 80 | confirmado |
| -FC5 | Disjuntor eletrônico 24 V / 40 A, 4 saídas de 10 A | retorno I1.6 (-KF001.30) | 81 | confirmado |
| -QA4 | Contator que liga as saídas 1 a 3 do FC5 (2P1, 3P1, 4P1); a saída 4 (5P1) é direta | comando na folha #0500/01 (a ler) | 81 | confirmado |
| -FC1 | Disjuntor C 63 A, carregamento por oportunidade | retorno I1.4 (-KF001.30) | 78 | confirmado |
| -QA7 | Contator do carregamento por oportunidade (contatos -AA1/-AA2) | retorno I2.5 (-KF001.31); comando a ler | 78 | confirmado |
| -FC2 | Disjuntor C 63 A, carregamento manual (tomada -XG2) | retorno I1.5 (-KF001.30) | 78 | confirmado |
| Potenciais | Entradas, controle, acionamentos e hibernação (XD10 a XD13) | não se aplica | 82 | confirmado |

## Falta mapear
- Protocolo e bytes da bateria no CAN.
- Comandos de QA4 e QA7, hibernação e botões de ligar (folhas de comandos, páginas 88 a 91).
- Retornos dos demais disjuntores FC* (acionamentos, páginas 93 a 114).
