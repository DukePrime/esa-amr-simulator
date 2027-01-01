# 10 · Matriz de Elevação (rascunho)

**Status geral: Em revisão.** Fontes: tabelas de tags da cópia `AMR_copia_leitura` (só leitura, nada salvo nem compilado), bloco `sys - Spindle` e `FB - Lift` (lógica LAD lida), docs 01, 03 e 06. Nenhum bloco Siemens/integrador foi copiado.

| Item | O que é | Sinal no PLC | Origem | Status |
|---|---|---|---|---|
| Drives TL5 a TL8 | MOONS MBDV-53SAC 40 A, CAN 2 (-KF001.71); TL5 FL, TL6 FR, TL7 RL, TL8 RR | %Q3000.0/%I3000.0, %Q3016.0/%I3012.0, %Q3032.0/%I3024.0, %Q3048.0/%I3036.0 | docs/03 e 06; tags | confirmado |
| Motores MA3 a MA6 | TZBOT TZDS-H1-1500-24, 1500 W | via drive | docs/01 e 03 | confirmado (modelo); posição por canto = decisão por ordem TL5–TL8 |
| Disjuntores FC10, FC12, FC13, FC14 | um por drive | %I5.0, %I5.1, %I5.2, %I5.3 | tags | confirmado |
| Freios QA12 a QA15 | relé de freio | retorno %I5.4 a %I5.7 | tags | confirmado o retorno; comando do PLC não identificado |
| Feedback STO TL5 a TL8 | retorno do STO | %I6.0 a %I6.3 | tags | confirmado; polaridade a confirmar |
| Posição inicial BG11 a BG14 | por motor | %I6.4 a %I6.7 | tags | confirmado; polaridade não identificada |
| Fim de curso baixo BG15 a BG18 | por motor | %I7.0 a %I7.3 | tags | **sem leitura no TIA (não confirmado)**: não constam na tabela de tags do export `AGV_IO` nem na cópia (consulta 01/01/2027); polaridade não identificada |
| Presença de carga externa BG10 | fim de curso | %I4.7 | tags | endereço confirmado; **sem leitura no TIA (nenhum bloco do export o lê; não confirmado)** |
| Célula de carga | entrada analógica | %IW9 | tags | confirmado; quantidade, posição e escala não identificadas |
| Lógica de elevação | `FB - Lift` (destino vindo do MC, habilitar, reset), `sys - Spindle` (habilita, referencia, parte em velocidade, limite de posição, alarmes de erro de seguimento) | n/a | DescribeBlockLogic da cópia | confirmado (resumo; código não copiado) |

## Resumo da lógica lida (sem copiar código)
Habilitação com atraso de 2 s e reset em pulso de 1 s propagado aos 4 cantos; o movimento é em velocidade (RPM) com limite de curso: subida corta se o sensor de posição inicial perde sinal e descida corta abaixo do limite mínimo de posição do encoder; falha de seguimento de posição gera alarme/falta por canto.

## Divergências e lacunas
1. Lista de cabos (pág. 48) chama MA4 a MA6 de "tração"; modelo e legendas indicam elevação (decisão: elevação).
2. Comando do relé de freio, encoder por canto, polaridade dos sensores e escala da célula de carga: não identificados.
3. A regra de que o fim de curso baixo (BG15 a BG18) não corta o movimento no simulador segue o sys - Spindle (usa limite do encoder); conferir.
