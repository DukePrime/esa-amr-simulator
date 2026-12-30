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
