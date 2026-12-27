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
