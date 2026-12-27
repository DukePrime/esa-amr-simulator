# 19 · Aba Energia: diagrama igual ao projeto elétrico (27/12/2026)

Status: **Em revisão**. Pedido do usuário: "quero que seja idêntico ao projeto elétrico". Didático; não valida segurança.

## O que mudou
O diagrama simplificado foi substituído pelas próprias folhas do E250905.AGV.001 R1V3, com o estado simulado por cima.

| Aba | Folha (página do PDF) |
|---|---|
| Bateria, Carregamento, Distribuição 48 V, Conversor, Disjuntor eletrônico, Potenciais, 0 V | 77 a 83 |
| Chave SF3 e comandos | 88 |
| Acionamentos QA4 e QA7 | 93 |
| Freios FC11 | 95 |
| Drives FC6, FC7, FC8, FC9, FC10, FC12, FC13, FC14 | 99 a 113 (ímpares) |

## Passo a passo
1. Gerar as imagens (uma vez, ou quando o elétrico mudar de revisão): `powershell -ExecutionPolicy Bypass -File ferramentas\extrair_folhas.ps1 -Pdf "<caminho do PDF>"`. As imagens ficam em `dados/folhas/`, **fora do git** (documento do cliente).
2. Abrir o Godot, aba **Energia**. Escolher a folha nos botões; roda aproxima, arraste move, duplo clique volta.
3. Clicar na peça (ou na árvore) para ver a ficha e ligar, desligar ou desarmar. A chave **SF3** tem botões OFF, MANUAL e AUTO.

## Comportamento corrigido (folhas 88, 93 e 95)
- `QA4` só fecha com 24 V de hibernação e `SF3` fora de OFF.
- `QA7` segue o comando `Q1.1` (simulado pelo botão Fechar) e abre sem 24 V.
- `FC11` alimenta os freios direto da fonte `TB1`.
- `FC6` a `FC10` e `FC12` a `FC14` alimentam os oito drives.

## Limites
- A faixa colorida indica tensão simulada no positivo (e nos retornos de 24 V). Os negativos não são destacados.
- Relés QA1 a QA3, QA5, QA6 e QA8 a QA16 aparecem nas folhas, mas não são simulados.
- Se a revisão do PDF mudar, as coordenadas em `dados/folhas_energia.json` precisam ser conferidas (`ferramentas/gerar_folhas_cfg.py`).

## Mudança de rumo (27/12/2026): ícones em vez das folhas
O usuário não gostou das folhas do PDF na aba. Pedido: manter a ideia do projeto elétrico, mas com **imagens dos componentes** (ícones) e **fluxo de energia** entre eles. A aba agora usa `interface/unifilar_energia.gd` (`UnifilarEnergia`): os 19 componentes (GB1, QB1, FC1 a FC14, QA4, QA7, TB1) na ordem das folhas 77 a 113, com partículas que correm só onde a simulação tem tensão (laranja 48 V, azul 24 V, verde carga). Os rótulos TL1 a TL8 dos drives vêm dos títulos das folhas 99 a 113. Os caminhos dos fios são ilustrativos. `folhas_energia.gd` e as folhas ficam no código, sem uso na aba, caso se queira voltar. Em revisão até o usuário confirmar.

## Setores e consumidores de 24 V (27/12/2026)
O usuário perguntou se o diagrama tinha todos os consumidores (scanners, sensores). Não tinha. Agora a aba tem **Visão geral** (blocos por sub-rede, contagem de cargas, estado energizado e fluxo entre eles; clique abre o setor) e um botão por setor: Bateria e carga; Potência 48 V e drives; 24 V e proteção (FC4, TB1, FC5, QA4, SF3, FC11); 24 V Entradas (XD10); 24 V Controle (XD11); 24 V Acionamentos (XD12); Hibernação (XD13). Cada setor mostra o caminho desde a bateria, os ícones e o fluxo. Selecionar uma peça na árvore abre o setor dela. Sub-redes de comunicação (CAN, PROFINET) ficam fora desta aba.

Consumidores (bornes e páginas lidos no texto do PDF, folhas 84 a 126; **tags e bornes confirmados, função só onde o título da folha diz**):
- XD10 (2P1, depois do QA4): botões e seletoras SF1 a SF6 (88, 89), joystick SZ1 (90), entradas digitais KF001.30 a .33 (85, 115 a 118), sensores BG1 a BG18 (115 a 118), entradas e I/O dos drives TL1 a TL8 (99 a 114).
- XD11 (3P1, depois do QA4): CPU e F-DI KF001/KF001.10 (84), módulos CAN KF001.70/71/72 (87), IHM PH1 (120), switch XF1 (122).
- XD12 (4P1, depois do QA4): scanners FQ1 e FQ2 (92), saídas digitais KF001.40/.50 (86), sirene PJ1 e relés QA1 a QA3 (93, acionados pelas saídas), LEDs PF1 a PF4 (97) e PF5 a PF14 (98), STO dos drives (100 a 114), PGV BY1/BY2 (119, fabricante a confirmar), BG20 (123), encoders BS1 a BS6 (124, 125), células de carga BG21 a BG24 (126).
- XD13 (5P1, direto, sem QA4): chave SF3 (88) e Scalance XF3 (121).
- Não identificado: botões de emergência FN1/FN2 (folha 91, sem borne XD lido) e relés QA8, QA9, QA16 (94). Posição do QA4 contra "entrada digital passa pelo QA4" (121): não conferido.
Os caminhos dos fios e as posições são ilustrativos. Em revisão até o usuário confirmar.
