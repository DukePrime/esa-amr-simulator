# Instrução 03 — Executar e testar o drive virtual (etapa 1)

1. Abra o artefato https://claude.ai/artifact/HAs2qUNMd2YcfYgFA8XeRh, ou `dist/drive-virtual.html` no navegador (duplo clique). Ou, com Node 20+: `npm test` e `npm start`.
2. Clique **Partida automática**; confira estado *Operação habilitada* e statusword `0x0637`.
3. Tração: mova a velocidade e veja a rampa. Direção: troque o drive, mova a posição.
4. No quadro 4, clique **Partida dos quatro drives**, mova velocidade e ângulo do módulo 1 e teste os modos *Paralelo*, *Oposto* e *Independente*. Troque o drive no seletor do alto para ver TL1 a TL4 um a um.
5. Teste as 3 falhas e o reset `0080`.
6. Registre ok/erro em `docs/CRONOLOGIA.md` e, se estiver certo, marque como **Validado**.

Detalhes, prints e limites: `docs/tutorial-drive-virtual.md`.
