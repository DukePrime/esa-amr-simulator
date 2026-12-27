# 15 · Aba Segurança no simulador Godot (simulada)

**Status: Em revisão.** 27/12/2026. Dados: `docs/09-matriz-seguranca.md`. **Didático: não certifica PL/SIL nem valida função de segurança.**

## Como usar
1. Rode o projeto Godot e clique em **Segurança** (o título do cabeçalho muda para o nome da aba).
2. Selecione FN1, FN2, SF6, FQ1 ou FQ2 e use os botões da ficha (Acionar, Bypass, Invadir área).
3. Veja o STO dos 8 drives, "o que o PLC lê" (F-DI) e "o que o PLC comanda" (F-DQ, STO) e os alarmes simulados.
4. **Exercício:** Iniciar exercício esconde um defeito (emergência, scanner, F-DI, programa F ou F-DQ). Meça entrada e saída de cada peça e confirme a defeituosa. Pista: se só TL1 a TL4 perdem o STO, o problema é de scanner.

## Regras de ensino (hipótese, não é a lógica real)
Emergência ou falha F remove o STO de todos os drives; área do scanner invadida remove o STO de TL1 a TL4, salvo bypass SF6. A lógica real está em blocos F_LAD, não lidos.

## Arquivos
`dados/seguranca.json`, `nucleo/sistema_sim.gd`, `interface/sistema.gd`, `interface/diagrama_sistema.gd` (genéricos para as próximas abas). Testes `t_sistema_seguranca_*` (60/60 passam).
