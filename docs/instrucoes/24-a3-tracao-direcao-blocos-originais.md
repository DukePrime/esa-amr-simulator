# 24 — A3: blocos originais de tração e direção no projeto de teste

Status: **Em revisão** (compila sem erros; ainda não baixado no CLP nem testado com o simulador).
Data: 30/12/2026. Projeto: `Teste_CM_CAN` (CLP `-KF002`). Nenhum download foi feito. O projeto AMR original e sua cópia de leitura não foram alterados.

## O que foi feito (passo a passo)
1. Backup do `Teste_CM_CAN` em `.zap20` (restaurar = abrir o arquivo). Projeto já estava salvo.
2. Exportação somente leitura, da cópia do AMR, de 13 blocos (FB - Wheels, sys - Wheel, Train, Steer, Wheels - External/Interlocks/Odometry, EncoderPreset, SteeringSpeedMultiplier, VelocityProfile, SpeedProfile, DB MoveCtrl, DB Wheels) e dos tipos (UDTs) de que dependem.
3. Importação no teste **sem alterar a lógica**. Os textos multilíngues em pt-BR (todos vazios) foram removidos do XML porque o teste só tem en-US; é o único ajuste feito aos arquivos.
4. Dependências trazidas do original: DBs `Mc`, `PGV`, `HMI`, `Charger`, `AGmoVe`, `Exclusion`, `Calibration`, `Navigation` (agora instância de `udtNavigation - MNG`, como no original) e UDTs correspondentes.
5. Ajustes **nos DBs do próprio teste** (não no original): `Parameters` ganhou `Siemens` (parâmetros LSimoveC) e `Wheels` copiados do original, mantendo `Batteries`; `Debug` ganhou o bit `Murilo`; tag `AlwaysFALSE` (%M0.3) criada.
6. Segurança **não foi copiada**. `STANDARD <> SFT` continua sendo um stub do ESA (**simulado**), agora com `Wheels.FromSafety.Enabled` e `Front/Rear.FromSafety.Enabled` = TRUE por valor inicial. Não valida segurança.
7. Criados `FB - Wheels_DB` e `FC_Tracao_Direcao_Original` (SCL), que chama `FB - Wheels` com os mesmos argumentos do `FB - Main` original.
8. Compilação: 0 erros (1 aviso antigo de ProDiag do `FB - Lift_DB`).

## O que NÃO foi feito (decisão pendente)
- `FC_Tracao_Direcao_Original` **não é chamada pelo Main**, e `FC_Movimento_E_Drives` (drives reais do ESA) continua ativa. Chamar as duas ao mesmo tempo colocaria dois escritores nas saídas CAN. Trocar exige ligar a camada CAN/CIA402 do bloco original às saídas reais do teste.
- Critério de A3 (comando do TIA move o simulador e o retorno volta): **não testado**.

## Como voltar atrás
Abrir o `.zap20` da pasta `Projetos_TIA\Teste_CM_CAN\Backups` (antes_A3_tracao_direcao_20261230).

## Atualização (30/12/2026, mais tarde): chamada trocada no Main
- `Main` agora chama, nesta ordem: `FC_Tracao_Direcao_Original`, `FC_Bateria`, `FC_Elevacao_Chamada`. `FC_Movimento_E_Drives` e `FC_Drives_Real` continuam no projeto, **sem chamada** (para voltar). Resultado: um único escritor nas saídas CAN %QB1..%QB64. Compila com 0 erros (1 aviso antigo de ProDiag; 1 aviso de conversão de sinal na FC nova).
- `FC_Tracao_Direcao_Original` faz o papel do `FC - Hardware Inputs/Outputs` do AMR: copia os bytes do módulo CAN de teste (mesmos endereços da ponte, little-endian) para `Wheels.Front/Rear.Train/Steer.Drive.Input/Outputs` (TL1 a TL4) e lê os encoders de direção BS1 (%IB49..52) e BS4 (%IB53..56). Não foi preciso mudar a ponte nem a aba CAN 1 do Godot (mesmo layout de bytes).
- **Hipóteses (não confirmadas):** ordem dos bytes little-endian e layout de entrada SW(2) Vel(4) Erro(2) Corrente(2) Temperatura(2) herdados do `Drives_Real`; `System.Status.Booted` e `Pls.Safe` forçados em TRUE (simulado); como o AMR recebe comando de movimento (modo manual: `Wheels.Request.External.vNorm.x/y/a` com `Generals.Status.Mode.Manual`) ainda precisa ser verificado no PLCSIM.
- **Efeito colateral:** o painel antigo do ESA (`DB_Movimento_Cmd`) deixa de mover o AMR, porque `FC_Movimento_E_Drives` não é mais chamada. O comando passa a vir do TIA, conforme a regra permanente.

## Diagnóstico de 30/12/2026: CPU não ficava em RUN (causa provada)
- Buffer de diagnóstico do `-KF002` (print do usuário, 20:04:04): evento 3 "Area length error in FC 45", evento 2 "Programming error (OB start event) - CPU changes to STOP mode (no OB processing)", evento 1 "System initiated request: STOP". Ajuda: "No assigned OB was called for the occurring interrupt event".
- FC45 = `sys - Alarms` (bloco original, não alterado). Em NW9 ele grava `"Alarms - NEW".Alarms[#IdxAlarm]` com `#IdxAlarm := "Alarms - NEW".Aux.idx`. O array é `Array[1..MaxAlarmDebug]` (1 a 100) e `Aux.idx` começa em 0, então o índice 0 estoura a área.
- No AMR original quem inicializa é o `FB - Main`, NW1 "Alarms Init": `"Alarms - NEW".Aux.idx := 1` e `"Alarms - NEW".Alarms := "Null".Alarms`, a cada ciclo. O Main do Teste não tinha esse trecho. (DB `Alarms - NEW` idêntico no AMR e no Teste, sem valor inicial.)
- Correção do nosso lado (teste): as duas linhas do NW1 do `FB - Main` foram copiadas, sem alterar lógica, para o início de `FC_Tracao_Direcao_Original`. Compila com 0 erros. Falta novo download pelo usuário e confirmar RUN.
- Sem OB121 para esconder o erro.

## Roteiro do primeiro teste de movimento (30/12/2026, Em revisão)
Condições lidas no AMR (só leitura) e o estado no teste: `sys - Wheels - External` zera os comandos manuais se a emergência não estiver restaurada ou o HMI estiver desconectado (no teste: `Restored.Ok`=TRUE, `HMI.Status.Disconnected`=FALSE, `System.Status.Booted`=TRUE, `Pls.Safe`=TRUE, sem falha). O modo Manual (`"Generals".Status.Mode.Manual`) está FALSE no teste (a lógica `Generals` do AMR não foi importada): é preciso forçar TRUE na tabela. `FB - Wheels` só libera a cinemática (`Status.EnableMoveControl`) com os 4 drives `Starter.Started` e sem `Request.Stop`/`StopMC`. `Request.External.vNorm` normalizado: 1,0 = velocidade máxima configurada (não existe "valor pequeno" no comando manual; o limite vem de `Parameters.Siemens.undercarriage`). Hipótese a confirmar no teste: os drives virtuais do Godot (CAN 1) levam `Starter.Started`.
Tabela `Tracao_Direcao_Teste` (criada vazia no `Teste_CM_CAN`; linhas em `D:\! Selettra IA\ESA Academy\02_Licoes\L01_Tracao_e_direcao\Tracao_Direcao_Teste_linhas.txt`, fora do git).

## Resultado do teste de movimento (30/12/2026, 20:3x, Em revisão)

Teste feito no TIA do usuário (online em AMR_Test, RUN) com a tabela "Watch table_2", Godot CAN 1 conectado à ponte. Valores lidos no TIA e no PLCSIM.

**O que funcionou (provado por leitura):**
- Caminho de retorno: o PLC lê StatusWord 16#0250 e encoders 32768 vindos do Godot.
- Com `Generals.Status.Mode.Manual` = TRUE e `Wheels.Input.ManualComands.Forward` = TRUE: `vNorm.x` = 1,0; `MovingRequest`, `EnableMoveControl`, `Wheels.Status.Enabled` TRUE; os 4 `Starter.Started` TRUE; ControlWord 16#000F e StatusWord 16#0637 nos 4 drives. Os Starts só ocorrem com um comando manual ativo (TOF de 2 s do NW17 do FB - Wheels).

**O que NÃO se moveu:**
- Sem forçar nada além do comando, `vSetpointRamped` ficou 0 e `TargetVelocity` 0.
- Faltam no Teste: `FB - System` não roda (`System.Status.Runtime` = 0, `SystemMode.bootingComplete` = FALSE, `emergencyStopSS1/STO` = FALSE). Esses valores vêm do FB - System original, que o FB - Main original chama.
- Forçando como teste `Runtime`=10, `bootingComplete`, `emergencyStopSS1`/`STO`: a rampa passou a 500 e `TargetVelocity` dos drives 1 e 3 foi a -354676 (comando de tração chegou ao Godot). A velocidade real devolvida e os encoders continuaram parados nesse instante (leitura do Godot ainda a confirmar, Em revisão).
- Esterçamento (Left, RotateLeft): `vNorm` y/a = 1 e `vSetpoint` y=350, a=25, mas `vSetpointRamped.a` e `TargetVelocity` dos drives 2 e 4 ficaram 0; encoders de direção em 32768. Causa não provada.

**Causa raiz provada:** o Teste não executa o `FB - System` original (Runtime, SystemMode). Não foi alterado nada no projeto; correção proposta: importar o `FB - System` do AMR e chamá-lo no glue `FC_Tracao_Direcao_Original`, recompilar e o usuário faz o download. Aguarda aprovação.

**Estado final:** todos os comandos em FALSE, TIA offline, CPU em RUN. O valor `System.Status.Runtime` = 10,0 ficou escrito no DB (nada o sobrescreve; volta a 0 no próximo download/reinício). A "Watch table_2" não foi salva (o TIA estava online).

Atalhos úteis: selecionar o cabeçalho da linha e usar Shift+F5 (Modify selection now), Ctrl+F2 (Modify to 1), Ctrl+F3 (Modify to 0). Uma linha apagada da tabela mantém o último modify ativo: zere antes de apagar.

## FB - System original no Teste e fins de curso da direção (30/12/2026, Em revisão)

**Backup antes de mexer:** `D:\! Selettra IA\ESA\04_Automacao\Backups_TIA\Teste_CM_CAN_20261230_antes_FB-System`.

### O que foi tentado (decisão do usuário: importar o FB - System inteiro, sem mudar a lógica)
Exportado do AMR (somente leitura) e importado no Teste, sem alterar lógica (só removidos os textos pt-BR de título/comentário, pois o Teste só tem en-US): `FB - System`, `sys - 00 - Booting`, `sys - 01/02/03`, `sys - Stepper`, `sys - ProfinetDiag`, DBs `Recipe`, `Emergency`, `Hibernation`, UDTs `typeDiagnostics`, `udtEmergency - MNG`, `udtHibernation - MNG`, `udtRecipe`, `udtRecipe - AgvData`, `udtSystem - PRM`. Criado `FB - System_DB` e a chamada no glue (PRM = `"Global".interface.mc.fromMc.basic.omSiemensReserve02`, this = `"System"`, mc = `"Mc"`, como no FB - Main NW35 do AMR).

### Resultado: NÃO compila no Teste (18 erros) — por isso foi revertido
| Bloco | Erro | Motivo |
|---|---|---|
| `sys - 00 - Booting` | `sys - StepActive` inexistente; `"STANDARD <> SFT".System.ToSafety.Id/Booted/ExchangeID.*` não definidos | falta o bloco `sys - StepActive` e o trecho System do DB de segurança `STANDARD <> SFT` do Teste |
| `sys - Stepper` | `"Aux".Stepper.idx/CurrentStep` não definidos | falta o DB global `Aux` |
| `sys - 02/03` | `Local~PlcAddress` não definido | constante de hardware do CLP do AMR ausente no Teste |
| `sys - ProfinetDiag` | `Local~PROFINET_IO-System` não definido | o Teste não tem o sistema PROFINET IO do AMR |

Regra do usuário seguida: nenhum bloco foi alterado para compilar. Revertido: removidos do Teste `FB - System`, `FB - System_DB`, Booting, 01/02/03, Stepper, ProfinetDiag e os DBs Recipe/Emergency/Hibernation; o glue voltou a não chamar o FB - System. Os UDTs importados ficaram (inofensivos). O Teste compila com **0 erros** (2 avisos). Para trazer o FB - System seria preciso importar também `sys - StepActive`, `STANDARD <> SFT` completo, DB `Aux` e criar as constantes de hardware (decisão do usuário). O glue com a chamada está guardado em `bridge/plc/FC_Tracao_Direcao_Original_com_FB-System_NAO_COMPILA.scl.txt`.

### Fins de curso da direção (ExtraStroke) — ligados
- Original (AMR, só leitura): `FC - Read Inputs` NW17–20: **BG2 = Front.Steer ExtraStroke.Left, BG1 = Front.Right, BG4 = Rear.Left, BG3 = Rear.Right** (Confirmado; os comentários "traseira" de BG1 são engano de texto, vale o código).
- Teste: `FC_Tracao_Direcao_Original` lê `%I57.0..%I57.3` = BG1..BG4 (contato NF, TRUE = livre). O endereço `%IB57` é **decisão de projeto**.
- Ponte (`plcsim-ponte-parte3.ps1`, backup `.antes-BG-20261230.bak`): escreve `%IB57`; se a página mandar o campo `ls` (bits 0..3) vale o dela, senão 15 (todos livres). **O Godot ainda não envia `ls`** (pendente: fins de curso virtuais no 3D). Sem a ponte reiniciada, `%IB57` fica 0 (todos no limite) e a direção continua parada.
- Causa da direção parada (provada antes): `sys - Steer` NW9/NW10 zeram o setpoint quando `ExtraStroke` é FALSE.

### O que muda / não muda
- Elevação e bateria: **nada muda** (o FB - System não está no Teste; `System.Status.Booted := TRUE` e `Pls.Safe := TRUE` continuam no glue).
- A rampa de tração continua dependendo de `System.Status.Runtime`/`SystemMode` (FB - System ausente): segue o bloqueio do teste de 30/12, pendente de decisão.

### O que o usuário faz
1. Reiniciar a ponte: fechar a janela atual e abrir `D:\! Selettra IA\ESA\04_Automacao\Ponte_PLC_real\EXECUTAR-parte3.bat` (aí `%IB57` passa a 15).
2. No TIA (projeto `Teste_CM_CAN`): conferir compilação (0 erros) e fazer o download (Online → Download to device). Eu não faço download.

## FB - System com dependências compilando no Teste (30/12/2026 21:0x, Em revisão)

Autorizado pelo usuário ("Sim, trazer as dependências"). Só no projeto `Teste_CM_CAN` (CPU `-KF002`), com backup `04_Automacao\Backups_TIA\Teste_CM_CAN_20261230_antes_dependencias`. O AMR original não foi alterado. Resultado: **compila com 0 erros** (2 avisos: conversão de sinal no glue e ProDiag do `FB - Lift_DB`, sem efeito). Projeto salvo. **Sem download** (o usuário faz).

| Item | Origem | Classificação |
|---|---|---|
| `sys - StepActive` (FC19) e DB `Aux` (DB42) | exportados do AMR (somente leitura), sem textos pt-BR | Confirmado (cópia) |
| `FB - System`, `sys - 00 - Booting`, `01/02/03`, `ProfinetDiag`, `Stepper`, `Emergency`, `Hibernation`, `Recipe` e UDTs | cópia do AMR | Confirmado (cópia) |
| `FB - System_DB` (DB6) | instância criada no Teste | Decisão de projeto |
| `STANDARD <> SFT` (DB24) | **não foi possível copiar**: o nome tem `<>` e o TIA recusa exportar para arquivo. O stub ESA ganhou `System.ToSafety` (Id, Booted, ExchangeID.SendOffset/ReceiveOffset) | Decisão de projeto (simulado, não é a segurança original) |
| `System_PRM_ESA` (`bridge/plc/DB_System_PRM_ESA.scl`) | no AMR o PRM vem de `Global.interface.mc.fromMc.basic.omSiemensReserve02` (receita do Master Control); no Teste esse campo da biblioteca LSimoveC é Bool, então o PRM vem deste DB | Decisão de projeto (simulado) |

Hardware só do Teste: a interface do CLP `-KF002/Software PLC_2` foi renomeada de "PROFINET onboard_1" para **PlcAddress**, ligada à sub-rede **PN/IE_1**, com um **sistema IO PROFINET** criado. Isso cria as constantes `Local~PlcAddress` e `Local~PROFINET_IO-System` usadas por `sys - 02/03` e `sys - ProfinetDiag`. Endereços de I/O (`%IB1..64`, `%IB57`, `%IB3000..`, `%IB3999..`), CM CAN, elevação e bateria não foram tocados.

Glue `FC_Tracao_Direcao_Original`: `"FB - System_DB"(PRM := "System_PRM_ESA".PRM, this := "System", mc := "Mc")`. `"System".Status.Booted := TRUE` segue forçado depois da chamada (o `Booting` original leva ~10 s e depende de receita e handshake de segurança que não existem no Teste). Decisão aberta para o usuário.

O que o usuário faz: (1) reiniciar a ponte `D:\! Selettra IA\ESA\04_Automacao\Ponte_PLC_real\EXECUTAR-parte3.bat`; (2) no TIA, abrir `D:\! Selettra IA\ESA\04_Automacao\Projetos_TIA\Teste_CM_CAN`, CPU `AMR_Test` → Online → Download to device; (3) repetir o teste de movimento.

## Teste de movimento pelo TIA com FB - System original (31/12/2026 21:30-21:36, Em revisão)

Ambiente: PLC AMR_Test em RUN, ponte `EXECUTAR-parte3.bat`, Godot aba CAN 1 conectado (%IB57 = 15). Comandos dados pelo TIA (Watch table_2, Modify now: clicar na linha, Ctrl+F2 e Shift+F5; para zerar Ctrl+F3 e Shift+F5).

**Achado (causa provada).** Com Forward ativo a rampa (`LSimoveC_UC_MoveCtrl_Ramp`) ficava travada em ~2 mm/s (setpoint 500) e o TargetVelocity voltava a 0. O bloco só acelera quando `accelerationReleased` = TRUE (leitura do SCL exportado) e foi medido FALSE com `statAllPivotsInTolerance` = FALSE. Não era `emergencyStopSS1/STO` nem `bootingComplete` (continuam TRUE/FALSE e a rampa subiu mesmo assim).
**Causa na nossa ponta (Decisão de projeto corrigida).** O Godot enviava o encoder de direção com zero em raw 32768. O `sys - EncoderTZBOT` do TIA (Parameters: CenterMode TRUE, 12 bits x 16 voltas, 65536 contagens = 1440 graus) lê 32768 como -720 graus. Zero correto = raw 0; negativo = 65536 - |raw|. Corrigido em `nucleo/amr_map.gd` do Godot (fora do git deste repositório; testes 71/71). Sem download no PLC.

**Medições depois da correção:**
| Comando | CW / SW | TargetVelocity | Rampa | Encoders direção |
|---|---|---|---|---|
| Forward | 000F / 0637 | -354676 (VelActual -354667) | x = 500 | raw 0 (0 grau) |
| Left | 000F / 0637 | -248273 | y = 350 | 61440 = -90 graus (frente e traseira), depois estável |
Tudo FALSE no fim; CW 0000, rampa 0. `Mode.Manual` continua TRUE escrito pelo programa.
**Pendente:** confirmação visual do usuário no Godot 3D; Backward, Right, RotateLeft/Right; fins de curso da direção. "Ligação bloqueada" aparece quando o PLC manda CW 0 (sem comando), não é falha.
Hipóteses mantidas: `Wheels.FromSafety.Enabled` = TRUE (stub), `System.Status.Booted` forçado no glue, `System_PRM_ESA` simulado.

### Direção e Backward pelo TIA (31/12/2026 21:37-21:40 Brasília, Em revisão)
Left 21:37:04 a ~21:37:25; Right 21:37:52 a ~21:38:10 (sobreposto com Backward até 21:39:20 por falha do Modify now, ver nota); Backward puro 21:39:36 a 21:40:00.
| Comando | Rodas (encoder F/R) | TL1/TL3 TargetVelocity | Rampa |
|---|---|---|---|
| Left | raw 61440 = -90° | -248273 | y = +350 |
| Right | permaneceu em -90° | +248273 | y = -350 |
| Backward + Right (acidental) | raw ~63943 = ~-35° | +354676 | x = -410, y = -287 |
| Backward | raw 0 = 0° | +354676 (oposto ao Forward) | x = -500 |
Fins de curso %IB57 = 15 durante todo o teste; sem falha; tudo FALSE no fim (CW 0000, rampa 0). Tração para frente: o usuário disse "sim eu vi" às 21:35 segundo a coordenação (status Em revisão até a citação do usuário constar). Direção: aguardando confirmação visual do usuário no 3D.
Nota de procedimento: Shift+F5 (Modify now) só vale com o monitor ligado (ícone de óculos) e às vezes precisa ser repetido; conferir o valor monitorado após cada comando.
Pendente: fins de curso da direção (bits ls do Godot), RotateLeft/Right.

### Giro (RotateLeft/RotateRight) e fins de curso virtuais (31/12/2026 22:17-22:19 Brasília, Em revisão)
Godot reaberto pelo usuário (versão com os fins de curso BG1 a BG4 em %IB57; acionam além de 92°, hipótese).
| Comando | Rodas F / T | TargetVelocity TL1 / TL3 | Rampa | %IB57 |
|---|---|---|---|---|
| RotateLeft (22:17:47 a 22:18:30) | -90° / +90° | -227492 / -227492 | a = +25 | 15 |
| RotateRight (22:18:30 a 22:18:50) | -90° / +90° | +227492 / +227492 | a = -25 | 15 |
| Left depois do giro (22:18:55 a 22:19:15) | -90° / +90° | -248273 / +248273 | y = +350 | 15 |
Observação: na fase Left a roda traseira ficou em +90° com a tração invertida, que é o mesmo movimento lateral por outro caminho (otimização do bloco original de menor giro). Nenhum fim de curso atuou dentro de ±90°. Tudo FALSE no fim (CW 0000, rampa 0), TIA offline e projeto salvo.
**Como ver um fim de curso atuar sem criar tags:** no Godot, aba CAN 1, botão "Testar fim de curso" (gira a direção dianteira TL2 além de 90°); com a versão nova, %IB57 do PLC cai para 14 ou 13 (bit do BG da frente) quando o ângulo passa de 92°. Ver em TIA: `Wheels.Front.Steer.ExtraStroke.Left/Right` na Watch table (ficam FALSE), ou no PLCSIM Advanced Tag table o byte de entrada %IB57. Esse ensaio depende do programa v5 do PLC antigo; no projeto de teste atual o bloco original zera o pedido da direção quando o sensor cai. **H**: não executei o ensaio para não provocar falha.


## Tutorial: repetir o teste de movimento e ver os fins de curso (31/12/2026)
Status: giro (RotateLeft/RotateRight) e a **indicação** dos fins de curso no Godot são **Validados** pelo usuário ("vi gira e acender os fim de curso", 22:21 Brasília). O ângulo de acionamento (92°) segue **Hipótese**. A **reação do programa do PLC** ao fim de curso **não foi medida**.

1. **Ponte:** execute `D:\! Selettra IA\ESA\04_Automacao\Ponte_PLC_real\EXECUTAR-parte3.bat` (escuta `http://127.0.0.1:8402/`). Não feche a janela.
2. **PLCSIM Advanced:** instância `AMR_Test` em RUN (menu do S7-PLCSIM Advanced, aba da instância; não crie nem remova instâncias).
3. **Godot:** abra `D:\! Selettra IA\ESA\Godot\esa_prova` com `D:\! Selettra IA\ESA\Ferramentas\Godot\Godot_v4.8-stable_win64.exe --path .` (ou o atalho que você usa). Aba **ESA · Drive virtual MOONS · CAN 1**, painel "Ligação com o PLC", botão **Conectar** (ponte 127.0.0.1:8402).
4. **TIA Portal:** abra `D:\! Selettra IA\ESA\04_Automacao\Projetos_TIA\Teste_CM_CAN\Teste_CM_CAN\Teste_CM_CAN.ap20`. Árvore do projeto: `-KF002 [CPU 1515SP PC]` > `Software PLC_2` > `Watch and force tables` > `Watch table_2`. Menu **Online > Go online** e o botão dos óculos (Monitor all).
5. **Comandar:** na `Watch table_2` clique na linha do comando (`"Wheels".Input.ManualComands.Forward/Backward/Left/Right/RotateLeft/RotateRight`), **Ctrl+F2** (valor 1 na coluna Modify), clique de novo na linha e **Shift+F5** (Modify now). Para parar: **Ctrl+F3** e **Shift+F5**. Confirme na coluna Monitor value; se não mudou, repita o Shift+F5.
6. **Ver no Godot (3D e aba CAN 1):** as rodas giram para ±90° em Left/Right/Rotate e voltam a 0° em Forward/Backward; o drive mostra "habilitado" (CW 000F, SW 0637).
7. **Ver os fins de curso:** no Godot, aba CAN 1, botão **Testar fim de curso** (gira a direção dianteira TL2 além de 90°). Os indicadores BG acendem quando o ângulo passa de 92° (BG1 direita e BG2 esquerda da frente, BG3 direita e BG4 esquerda de trás); no PLCSIM/TIA o `%IB57` cai de 15 para o valor do bit acionado. A reação do bloco original (zerar o pedido de direção) é **H**, não medida.
8. **Ao terminar:** todos os comandos FALSE, **Online > Go offline**, **Project > Save project** (Ctrl+S).
Observações: o painel de operação do simulador antigo não move mais o AMR; o comando vem só do TIA. Prints do TIA para este tutorial ficam em `D:\! Selettra IA\ESA Academy\05_Evidencias` (fora do git).

