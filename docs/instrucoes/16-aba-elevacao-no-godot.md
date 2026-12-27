# 16 · Aba Elevação no simulador Godot (simulada)

**Status: Em revisão.** 27/12/2026. Dados: `docs/10-matriz-elevacao.md`.

1. Clique em **Elevação**. O diagrama mostra os 4 cantos: disjuntor, STO, drive, freio, motor e sensores.
2. Selecione **SUBIR** ou **DESCER** e use os botões da ficha. Desarme um disjuntor, remova um STO, falhe um drive ou trave um freio e veja o motor do canto parar, o alarme simulado e as tabelas "o que o PLC lê/comanda".
3. **Exercício:** Iniciar exercício esconde um defeito em um canto (16 possíveis). Meça entrada e saída das peças do canto parado e responda.

Regras de movimento são de ensino (hipótese). Sem PLC, sem escrita. Arquivos: `dados/elevacao.json` (genérico SistemaSim/PaginaSistema). Testes `t_sistema_elevacao_*` (63/63).
