# Instrução 05 — Ponte PLCSIM Advanced, parte 2 (PLC ↔ drive virtual)

Status: **Em revisão**. Em 25/12/2026 o protocolo, a segurança (403 para origem/Host indevidos) e o "sem resposta" após ~3 s foram testados com a ponte real no PLCSIM; e o teste ponta a ponta com a página e o Modify no TIA (0006, 0007, 000F → 0231, 0233, 0637) foi registrado às 19:15: **Validado por teste registrado**, aguardando confirmação do usuário.

## Objetivo
Fazer o programa do PLC (simulado no PLCSIM Advanced, instância `AMR_Test`) comandar o drive virtual da página: o PLC escreve o controlword, o drive responde com o statusword.

## Mapa de bytes (decisão de projeto, a confirmar com o projeto TIA real)
| Sentido | Endereço | Conteúdo |
|---|---|---|
| PLC → drive | %QB1 | controlword (6040), byte menos significativo |
| PLC → drive | %QB2 | controlword, byte mais significativo |
| drive → PLC | %IB1 | statusword (6041), byte menos significativo |
| drive → PLC | %IB2 | statusword, byte mais significativo |

Exemplos: 000F = QB1 0F, QB2 00. Statusword 0237 = IB1 37, IB2 02; com "alvo atingido" (bit 10) fica 0637 = IB1 37, IB2 06. Compare no PLC com máscara 006F.
**Sem resposta:** statusword 0000 (IB1 00, IB2 00).

## Passo a passo
1. PLCSIM Advanced aberto, `AMR_Test` em RUN, TIA online com o `Software PLC_2`.
2. Duplo clique em `bridge\EXECUTAR-parte2.bat` e deixe a janela aberta (aparece "Escutando em http://127.0.0.1:8402/").
3. Abra `bridge\drive-virtual.html` (no PC; no repositório é `dist\drive-virtual.html`) **do disco** (duplo clique; a versão publicada na internet não alcança o localhost). Se o navegador pedir permissão de rede local, permita.
4. No quadro "Ligação com o PLC", clique **Conectar ao PLC**. A etiqueta fica verde. Na janela da ponte aparece "Página conectada".
5. No TIA, na watch table `Teste_CAN`, altere %QB1 para 06, depois 07, depois 0F (Modify). O drive deve passar por 0231, 0233 e 0637, visíveis na tela e em %IB1/%IB2.
6. Teste "sem resposta": ative a falha "Sem resposta" na página. %IB1/%IB2 vão a 00 00. Ou feche a página: em ~3 s a ponte escreve 00 00.
7. **Para parar:** Ctrl+C na janela da ponte (ela escreve 00 00 antes de sair). Se matar a janela à força, %IB1/%IB2 ficam com o último valor.

## Segurança
- Só escuta em 127.0.0.1; recusa chamadas com Host ou origem fora de `null` (arquivo local) e localhost.
- Só usa a instância `AMR_Test`; lê %QB1/%QB2 e escreve %IB1/%IB2. Nunca cria, liga, para nem remove instâncias.

## Limites
Só controlword/statusword; modo e velocidade seguem na tela. Escrito sem PLCSIM aqui: pode precisar de ajuste na primeira execução (enviar print da janela ou o log em `bridge\logs\parte2-*.txt`).

## Limite conhecido
Se a ponte for morta à força (Gerenciador de Tarefas, X da janela), %IB1/%IB2 ficam com o último valor, porque o script não consegue escrever 00 00. Só Ctrl+C grava. Ideia para a próxima etapa (com aval do usuário): contador de vida em um byte livre de entrada e um bloco no PLC que trata contador parado como "sem resposta" (como o heartbeat do CANopen).
