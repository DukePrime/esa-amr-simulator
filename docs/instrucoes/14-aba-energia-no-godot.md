# 14 · Aba Energia no simulador Godot (simulada)

**Status: Em revisão.** Feito em 27/12/2026. Referência visual: `godot/esa_prova/referencia/demo-energia.html`. Dados: `docs/08-matriz-energia.md` (esquema) e `docs/08-dados-energia-plc.md` (cópia do PLC, leitura).

## O que é
Uma aba "Energia" ao lado de "Drive virtual", no simulador Godot. É **simulada**: não fala com o PLC e **não escreve** nele. A ligação ao PLC (`AMR_Test`) vem depois.

## Como abrir
1. Abra o projeto Godot (`ABRIR-godot.bat`) e rode.
2. Na barra abaixo do cabeçalho, clique em **Energia**.

## O que tem na tela
- **Árvore de componentes** (esquerda): GB1, QB1, FC1, QA7, FC2, FC3, FC4, TB1, FC5, QA4.
- **Diagrama unifilar** (centro): o fio fica ciano quando há tensão. Cor da borda: verde ligado, cinza desligado, vermelho desarmado. Clique numa peça para selecionar.
- **Ficha** (direita): cada campo com valor, status (confirmado, hipótese, não identificado...) e origem. Mesmo formato de `componentes.json` (ID único, origem, status). Em peças que não são a bateria, botões Ligar/Desligar/Desarmar (contatores: Fechar/Abrir).
- **O que o PLC lê**: I1.4 (FC1), I1.5 (FC2), I1.6 (FC5), I2.5 (QA7). Só vale 1 quando o 24 V de entradas existe.
- **Alimentação 24 V**: entradas, controle, acionamentos, hibernação.
- **Bateria (simulada)**: controle de 0 a 100 %. Em 0 % a bateria fica sem tensão. Faixas como no `FB - Battery` (100-75 cheio, 75-50 normal, 50-30 baixo, abaixo de 30 crítico).

## Exercício
1. Clique em **Iniciar exercício**: um defeito aleatório fica escondido (QB1, FC3, FC4, TB1, FC5 ou QA4).
2. Veja "O que o PLC lê" e meça as peças (a ficha mostra entrada/saída com ou sem tensão).
3. Selecione a peça suspeita e clique em **É a peça selecionada**. O defeito está na primeira peça com entrada com tensão e saída sem.

## Limites (honestos)
- Tudo é simulado; corrente e tensão da bateria não aparecem (escala do BMS não lida).
- QA4: o comando no PLC ainda não foi mapeado.
- Modelo da fonte TB1 (Phoenix QUINT) veio da demonstração de referência: hipótese até conferir na lista de peças.
- Os retornos FC6 a FC14 não estão no diagrama (faltam conferir no esquema, págs. 93 a 114).
- O ESA é didático: não valida segurança.

## Arquivos
`dados/energia.json`, `nucleo/energia_sim.gd`, `interface/energia.gd`, `interface/diagrama_energia.gd`; abas em `interface/pagina.gd`. Testes: `t_energia_*` em `testes/run_tests.gd` (57/57 passam). Capturas ficam fora do git.

## Validação do diagrama unifilar (27/12/2026)
O usuário (Nagabe) conferiu o diagrama unifilar da aba Energia (GB1, QB1, FC1 a FC5, TB1, QA4, QA7 e as saídas) e confirmou: "está de acordo com o projeto elétrico". **Validado só o diagrama e a ordem da cadeia.** Continuam em revisão: vista 3D e fluxo (percursos ilustrativos), posições aproximadas (*), escala do BMS, QA4 (comando), FC6 a FC14 e a ligação com o PLC de teste (não testada ao vivo).
