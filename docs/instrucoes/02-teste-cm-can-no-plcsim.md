# Instrução 02 — Teste: o CM CAN simula no PLCSIM?

Status: **roteiro, ainda não executado** (24/12/2026). Não exige bancada física, só TIA Portal V20 e PLCSIM.

## Objetivo
Saber se um módulo ET 200SP CM CAN (6ES7137-6EA00-0BA0) aparece e se comporta na simulação, e o que ele expõe ao programa.

## Passos
1. No TIA Portal V20, fechar o projeto atual e **criar um projeto novo** `Teste_CM_CAN` em `04_Automacao/Projetos_TIA/`.
2. Adicionar o Open Controller **CPU 1515SP PC** (6ES7677-2SB43-0GB1), como no AGV.
3. Adicionar à direita da CPU um módulo **CM CAN** (6ES7137-6EA00-0BA0).
4. Compilar o hardware e o software. Anotar erros e avisos.
5. Iniciar a simulação (**PLCSIM V20**), carregar e colocar em RUN. Anotar mensagens como "cannot be simulated" ou "not compiled for the selected device".
6. Repetir com **PLCSIM Advanced V7.0** (criar a instância virtual, carregar, RUN).
7. Com o PLC em RUN, abrir a tabela de observação nos endereços de I/O do CM CAN e anotar se os endereços existem e se mudam.
8. (Opcional) Importar o bloco de configuração `ET200SPCM_CANConfig_Selettra_2026-12-24.scl`, chamar com um DB de configuração e verificar se o `WRREC` termina com `DONE`.

## Registrar
Para cada passo: ok ou erro, texto da mensagem, versão do PLCSIM usada e data. Anotar em `docs/CRONOLOGIA.md` e atualizar o marco M4 em `docs/MARCOS.md`.

## Resultados possíveis e decisão
| Resultado | Consequência para o ESA |
|---|---|
| Módulo simula e expõe os endereços | o aluno configura o CAN no TIA e o ESA responde pelos escravos |
| Módulo não simula, bloco de configuração roda | ESA simula só os escravos; o aluno aprende a configuração sem módulo real |
| Nada roda | substituir a camada CAN por um bloco didático equivalente e ensinar a configuração em separado |
