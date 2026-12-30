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
