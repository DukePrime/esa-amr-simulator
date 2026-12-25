# Tutorial: módulo CAN do ESA (CM CAN / CANopen Manager no PLCSIM)

Data do registro: 2026-12-25. Projeto de teste: `Teste_CM_CAN` (TIA Portal V20), em `04_Automacao/Projetos_TIA/Teste_CM_CAN`. **Não é o projeto AMR original e ele não deve ser alterado.**

## 1. Por que fizemos isso

O ESA quer ensinar como os subsistemas do AMR se relacionam e como uma falha em um componente afeta o equipamento. No AMR de referência (SL250905) os drives de tração, direção e elevação (TL1 a TL8, MOONS MBDV) e o sensor Götting falam **CANopen** com o PLC, por módulos CM CAN (ver `docs/03-drives-moons-eds.md`: rede 1 com TL1 a TL4 e Götting, rede 2 com TL5 a TL8).

Para simular o AMR sem o hardware, o PLC do projeto precisa rodar no PLCSIM e o ESA precisa "fazer o papel dos drives". Antes de investir nisso, era preciso responder uma pergunta barata e decisiva: **o PLC simulado aceita o módulo CAN e dá para trocar dados com ele pelos endereços de I/O?**

## 2. Objetivo

1. Montar um projeto pequeno, isolado do AMR, só com o módulo CAN (`-KF002.70`, no Software PLC_2, CPU 1505SP F).
2. Compilar, baixar no PLCSIM V20 e conectar online sem erros.
3. Provar a troca de bytes nos dois sentidos (drive para PLC e PLC para drive).
4. Descobrir o que o simulador **não** cobre, para planejar o restante.

## 3. Passo a passo (o que foi feito e validado)

### 3.1 Projeto de teste e CANopen Manager
- Criado o projeto `Teste_CM_CAN` com dois dispositivos: `-KF001` (CPU 1515SP PC) e `-KF002` (CPU 1515SP PC com o Software PLC_2, 1505SP F). A versão de firmware V30.1 foi usada por ser a do AMR.
- No módulo `-KF002.70`, modo **CANopen Manager**. Nó 2 configurado com o EDS da MOONS (`can-eds-moons/`; três EDS: MBDV20, DulAxes, SingleAxis).
- **Envio (PLC para drive):** Transmit PDO-001, COB-ID `202` (hex), objeto no índice `2000` com 2 subíndices de 8 bits.
- **Por que 202:** nos EDS da MOONS o RPDO1 do drive é `$NODEID+0x200`, então para o nó 2 é 0x202 (controlword 6040).

### 3.2 Erros de compilação e como foram resolvidos
Ao compilar o `-KF002` apareceram erros no Software PLC_2:

| Erro | Causa | Solução validada |
|---|---|---|
| Password for confidential PLC configuration data is not configured | CPU de software exige senha para dados confidenciais | Software PLC_2 > Properties > Protection & Security: definir senha (criada pelo próprio usuário, só para teste, nunca no chat ou no repositório). Validado 13:15:56. |
| PLC communication certificate cannot be configured without the password | Dependia do erro anterior | Sumiu junto com a senha. |
| At least one user must have the runtime right "Full access" | Controle de acesso da CPU exige um usuário com acesso total | Resolvido pelo Nagabe. **Não foi registrado qual caminho usou.** O download avisou que desativaria o controle de acesso, o que sugere essa opção, mas não confirma. |

Cuidados: **não** usar "Protect this project" (irreversível). Desativar o controle de acesso serve **só** para o projeto de teste, nunca para o AMR.

Avisos que não bloqueiam e seguem abertos: download completo necessário; "This COB ID is not assigned to a valid receive PDO"; X2 PROFINET sem sub-rede.

### 3.3 Download e conexão online
- Download do `-KF002` concluído às 13:28:48 (0 erros, 1 aviso); Software PLC_2 iniciou.
- O Go online falhou com "Connection to Software PLC_2 ... failed". O `ipconfig` mostrou que nenhum adaptador estava na rede do PLC e que o adaptador **Ethernet 5** estava com IP automático (169.254.x.x).
- Solução: o Ethernet 5 é o "Siemens PLCSIM Virtual Ethernet Adapter". Foi fixado em `192.168.73.100 / 255.255.255.0` e a conexão foi feita por ele no **Extended go online**. Funcionou.

### 3.4 Diagnóstico do módulo
Online & diagnostics do `-KF002.70`: "Module exists. OK", sem mensagens. **Limite:** isso só prova que o PLC simulado aceita o módulo; não há drive e nada é acusado.

### 3.5 Mapa de I/O do módulo
Entradas %IB0 a %IB15 e saídas %QB0 a %QB15 (128 bits cada).

| Endereço | Função |
|---|---|
| %IB0 | CANopen Manager.Status (status do módulo, **não** a statusword do drive) |
| %QB0 | Control do Manager (byte) |
| %QB1, %QB2 | Transmit OD_1.01 e 02 (comando ao drive) |
| %IB1, %IB2 | Receive OD_1.01 e 02 (status vindo do drive) |

### 3.6 Recepção (drive para PLC)
- Os avisos e a leitura dos tags mostraram que só existia o envio. Foi criado o **Receive data object dictionary** com o objeto `2001` (hex), 2 subíndices Unsigned8, e o **Receive PDO-001** com COB-ID `182` (hex).
- **Por que 182:** o TPDO1 do drive é `$NODEID+0x180`, ou seja, 0x182 para o nó 2 (statusword 6041).
- O índice 2001 é do dicionário do próprio Manager; não precisa ser 6041.
- CANopen envia o byte menos significativo primeiro (little-endian): o programa deve montar a palavra de 16 bits na ordem certa.

### 3.7 Teste dos dois sentidos no PLCSIM V20 (marco)
Download pela tela do TIA (Openness recusa download em CPU F), com autorização do Nagabe para reinicializar DBs e baixar o gerenciamento de usuários, só neste simulador. Resultado: "Loading completed (errors: 0; warnings: 0)", PLC virtual em RUN.

- **Drive para PLC:** no PLCSIM, `IB1:P = 16#37` e `IB2:P = 16#02`; o TIA leu `%IB1 = 55` e `%IB2 = 2`. **OK.**
- **PLC para drive:** no TIA, Modify `%QB1 = 16#0F` e `%QB2 = 16#05`; o PLCSIM mostrou `QB1 = 0F` e `QB2 = 05`. **OK.**

## 4. O que isso prova e o que não prova

- **Prova:** o PLCSIM V20 aceita o módulo CAN e os bytes do CANopen Manager trafegam pela imagem de processo, nos dois sentidos. O ESA pode fazer o papel dos drives escrevendo e lendo esses endereços.
- **Não prova:** comunicação CANopen real, nem que o simulador emule o barramento CAN. O PLCSIM Advanced (manual V6.0) lista CPs e fieldbus como não simulados; CANopen não é citado, então assuma "não simulado". Suporte do PLCSIM Advanced ao V20 não está confirmado.
- **Não resolvido:** a causa dos avisos de COB ID (hipótese: referem-se ao lado do nó/drive, que não está configurado como escravo).

## 5. Pontos em aberto

1. **IP do PLC contraditório:** `192.168.73.1` no log do Go online e nos ajustes, mas `192.168.0.1` lido na interface PLCSIM no teste final. Não tratar nenhum como regra até esclarecer.
2. Como trocar dados programaticamente (a API do PLCSIM Advanced precisa ser confirmada para V20).
3. Função exata de %QB0 (provável controle do Manager) e conversão de statusword/controlword em 16 bits.
4. Repetir o teste com o mapeamento real dos drives TL1 a TL8 (MOONS) quando o ESA assumir o papel deles.

## 6. Cronologia

| Data/hora | Marco |
|---|---|
| 24/12 | Criado `Teste_CM_CAN`; CANopen Manager, nó 2 com EDS MOONS, Transmit PDO 202 (índice 2000). |
| 25/12 13:15 | Senha dos dados confidenciais definida; 2 erros resolvidos. |
| 25/12 13:28 | Requisito de usuário com acesso total resolvido; download sem erros. |
| 25/12 ~16:40 | Go online funcionando pelo adaptador PLCSIM (192.168.73.100/24). |
| 25/12 16:43 | Módulo "OK" no diagnóstico (sem prova de CANopen real). |
| 25/12 17:1x | Receive PDO 182 (índice 2001) configurado e compilado. |
| 25/12 17:2x | **Teste dos dois sentidos aprovado no PLCSIM V20.** |

Detalhes e fontes: `docs/KF002_erro_compilacao.md` (branch `claude/project-thread-2be30d`).
