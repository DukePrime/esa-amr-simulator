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
6. Repetir com **PLCSIM Advanced (V8.0 Upd1 no PC; corrigido em 25/12/2026)** (criar a instância virtual, carregar, RUN).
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

## Registro de execução — 24/12/2026 (parcial)

- Projeto `Teste_CM_CAN` em `04_Automacao/Projetos_TIA/Teste_CM_CAN` (o `AMR` ficou fechado, sem alterações).
- Catálogo: o Open Controller de hardware fica em `PC systems > SIMATIC S7 Open Controller > ET 200SP Open Controller > CPU 1515SP PC F`; usado `6ES7 677-2SBx2-0xB0`, V20.8.
- O CM CAN (`6ES7 137-6EA00-0BA0`, V1.2) só encaixou no slot de rack `1002` (rótulo "2"); os slots 2–32 são do PC e recusam o módulo.
- Compilação de hardware: 1 erro ("The operating mode has not yet been determined") + 4 avisos (download completo, nível de proteção, sub-rede). O erro indica que o modo de operação do CM CAN ainda precisa ser configurado.
- Próximo: definir o modo do CM CAN, compilar software, iniciar no PLCSIM V20 e no PLCSIM Advanced (V8.0 Upd1 no PC; corrigido em 25/12/2026) e registrar o resultado.

### Atualização 24/12/2026 14:48

- Em `-KF001.70` (CM CAN) > Properties > General > Module parameters > **Operating mode**: opções `CANopen Manager`, `CANopen Slave`, `CAN transparent`. Escolhido `CANopen Manager`; surge a seção `CANopen Manager` nas propriedades.
- Nova compilação de hardware: o erro de modo some e aparecem 2: "A definition of the CAN process data is required" e "A definition of the CAN node is required". Ou seja, o módulo exige ao menos um nó CANopen e seus dados de processo (PDO) para compilar.
- Implicação para o ESA: o exercício de configurar o CAN passa por cadastrar nós (drives MOONS, encoders, Götting) e mapear PDOs; o simulador precisará reproduzir esses nós. Arquivos EDS dos equipamentos reais ainda não foram recebidos (a confirmar).
- Próximo: adicionar um nó CANopen genérico com PDOs mínimos, compilar e testar no PLCSIM.

### Correção 24/12/2026 15:30 — onde importar o EDS

Fonte: manual do CM CAN (A5E48404255), cap. 7. O EDS não usa "Manage general station description files" (isso é GSD). Caminho correto: CM CAN > Properties > **CANopen Manager** > adicionar **CANopen node** > seção *Electronic Data Sheet (EDS)* > **Import EDS file...**. A importação pode levar vários minutos; depois dela o EDS fica embutido no projeto (não é atualizável depois). Alternativa do manual: definir o dicionário de objetos manualmente. O EDS do nó também pode ser exportado.

### Atualização 24/12/2026 15:29 — nó e EDS

- CM CAN > Properties > CANopen Manager > **CANopen node**: duplo clique em `<Add>` cria `Node_1` (Node ID 2).
- Na seção *Electronic Data Sheet (EDS)* do nó: **Import EDS file...** > `CANOPEN_EDS_MBDV_Servo_SingleAxis_V1.1.eds`. Resultado: "Import completed with warnings" (`EDS line: 10 - value '3.0' is invalid`, que é o `FileVersion=3.0` do arquivo do fabricante). Fabricante, produto "MDB CANopen Drive" e código de pedido foram lidos; File version aparece 0.0.
- Compilação de hardware: o erro do nó some. Resta: "A definition of the CAN process data is required". Falta ativar ao menos um PDO em *Transmit process data objects* (lista PDO-001…) e mapear objetos do dicionário (que depende de definir entradas em *Transmit/Receive data object dictionary* com endereços de E/S). Esse é o próximo passo e é decisão de projeto didática (quais objetos o aluno mapeia).

### Atualização 24/12/2026 15:32 — hardware compila sem erros

Sequência que zerou os erros de compilação de hardware (CM CAN em modo CANopen Manager, nó importado do EDS):
1. **Transmit data object dictionary (OD)** > duplo clique em `<Add>`: cria o índice `2000 hex` ("Transmit OD_1"). Em *Object dictionary index definition*, duplo clique em `<Add>` duas vezes: subíndices `2000.01` e `2000.02`, ambos `Unsigned 08` (1 byte cada, juntos = 2 bytes, tamanho da controlword 6040).
2. **Transmit process data objects (PDOs)** > PDO = `PDO-001` > **Define PDO** (atenção: cliques repetidos criam PDOs extras; use *Reset PDO* para remover). Definir **COB-ID = 202 hex** (RPDO1 do nó 2 = 0x200 + 2), marcar *Active*.
3. Em *All usable OD entries*, marcar *Use* nos dois subíndices (a tabela *OD entries used in the PDO* os lista).
4. Compilar hardware: 0 erros, 5 avisos. O aviso "This COB ID is not assigned to a valid receive PDO" indica que falta o PDO de recepção correspondente no nó (RPDO1 do EDS); o nível de proteção e a sub-rede são avisos normais de projeto novo.

Observação: o OD/PDO acima é mínimo, só para provar que o CM CAN compila. O mapeamento real do AMR deve vir do bloco `sys - MoonsBLDV` (FB14) / `sys - CIA402` (FB5).
