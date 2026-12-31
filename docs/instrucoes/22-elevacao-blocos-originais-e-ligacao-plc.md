# 22 — Elevação: blocos originais do AMR no PLC de teste e ligação bidirecional com o Godot

Data: 27/12/2026. Status: **Em revisão** (compila; falta o módulo CM CAN da elevação no Teste_CM_CAN e o teste no PLCSIM).

## Regra do usuário (permanente)
Todas as lógicas vêm do TIA original. O comando é sempre bidirecional: o que o TIA envia tem que surtir efeito no ESA, e o ESA devolve o retorno (posição, estado do drive, sensores). Quando ligado ao PLC, o Godot não inventa comportamento: só faz o papel dos drives, encoders e sensores.

## O que foi feito no Teste_CM_CAN (Software PLC_2, só compilado, sem download)
Os arquivos Siemens ficam em `04_Automacao\Export_AMR_elevacao` (fora do git). A AMR_copia_leitura só foi lida e exportada; nada foi salvo, compilado ou alterado nela.

1. Backup do Teste antes da elevação (`Backups_TIA\Teste_CM_CAN_antes_elevacao_20261227.zap20`).
2. Exportação dos blocos da elevação do AMR (`ExportBlocks`) e remoção dos textos pt-BR (o Teste só tem a cultura en-US).
3. Importação em camadas (UDTs → FBs): FB - Lift, sys - Lift, sys - Lift - External, JogControl, PositionControl, sys - Spindle e PositionControl, sys - CIA402, sys - MoonsBLDV, sys - EncoderTZBOT, sys - Request(WithHMI), sys - TrapezoidalProfile, sys - Limit - MIN, st - limiter, DB Lift.
4. Contexto de dados puros: UDTs do mc, DBs Global, Pls, Breakers, CanOpen, constante `CANOpenDevices` (valor 8 no AMR; a importação avisou que ela já existe no Teste, na tabela LSimoveC_Constantes).
5. `Parameters_Lift`: só o membro `Lift` do DB Parameters do AMR (curso 7 a 168, VelMax 6, jog 0,5, Pitch 7, GearRation 24, encoder TZBOT 12 bits × 1200 voltas, escala -175..175, preset 78, InvertDirection/InvertScale em FL e RR).
6. `STANDARD <> SFT`: o nome tem `<>` e não exporta; criado um **stub do ESA** com `Lift.Enabled` e `Emergency.FromSafety.Restored.OnBoard/Ok`. É simulado.
7. Tags de E/S na tabela `Elevacao_IO` (tags com tipo UDT, como o AMR): TL5..TL8 Inputs em %I3000.0/3012.0/3024.0/3036.0, Outputs em %Q3000.0/3016.0/3032.0/3048.0, encoders BS2/BS3/BS5/BS6 em %ID3048/3052/3056/3060, home em %I3065.4..7 (hipótese do ESA).
8. `FC_Elevacao_Chamada` (código do ESA em `bridge/plc/FC_Elevacao_Chamada.scl`) copia as E/S como o FC - Hardware Inputs/Outputs do AMR, força as entradas de contexto em TRUE (simulado) e chama `FB - Lift_DB` com `prm := Parameters_Lift.Lift`, `this := Lift`. O `Main` chama o bloco no OB1.
9. Resultado: 0 erros; 2 avisos esperados (E/S sem módulo configurado; ProDiag).

## Não copiado
FB - SFT - Lift, FB - SFT - Spindle, SFT - Lift (segurança; o ESA não valida segurança), sys - Alarms_LiftTask, DBs Parameters e HMI inteiros. Nenhum erro na lógica original foi encontrado.

## Ponte e Godot
- Ponte (`bridge/plcsim-ponte-parte3.ps1`): nova rota `POST /elevacao` (escreve %IB3000..3067, lê %QB3000..3063), com zeragem em 3 s sem resposta e na saída. Backup `.bak_v8_antes_elevacao`.
- Godot (aba CAN 2): opção "Ligar ao PLC de teste" (desligada por padrão). Ligada, o ESA segue as saídas do PLC, devolve status/velocidade dos drives, encoders (inverso do sys - EncoderTZBOT), disjuntores, freios, STO e sensor de home. Curso 161 mm (168 − 7) e mm por volta 7/24 (hipótese: Pitch/GearRation).
- 71/71 testes (novo: `t_elevacao_plc`).

## Confirmado, hipótese, decisão
- Confirmado (Parameters do AMR): limites 7 e 168, 10000 pulsos/volta, Pitch, GearRation, parâmetros do encoder, inversões FL/RR; home do sys - Spindle é o limite superior.
- Hipótese: ordem dos bytes do CM CAN (usado big-endian S7); bytes digitais %IB3064..3067 e home em %I3065.4..7; polaridade do home; sentido positivo sobe nos cantos sem inversão; pitch em mm/volta.
- Decisão do ESA: stub de segurança, entradas de contexto em TRUE.

## Roteiro de teste (quando o módulo CM CAN da elevação estiver no Teste)
1. No TIA, no Teste_CM_CAN, confira que o módulo está no -KF002 e que os endereços são %I/%Q 3000 a 3063 (se não, ajuste no módulo ou nas tags de `Elevacao_IO`).
2. Compile hardware e software e baixe o PLC_2 (o download é seu).
3. Inicie a ponte (`bridge\EXECUTAR-parte3.bat`) e o Godot; na aba CAN 2 ligue "Ligar ao PLC de teste".
4. Na tabela de monitoramento do Teste (`Elevacao_Teste`, vazia: adicione as linhas no TIA), modifique os bits `"Lift".Request.Enable."!On"`, depois `Request.Home."!On"` ou `Request.GoTo."!On"` com `Request.Data.Setpoint` entre 7 e 168 (os nomes exatos estão no DB Lift).
5. Observe: os 4 cantos sobem/descem no 3D, `"Lift".Status.PositionControl.CurrentPosition` acompanha, e o home acende no topo.

## Resultado do teste ao vivo (28/12/2026, Em revisão)

- Ponte com `/elevacao` e Godot (`godot --path . -- --auto-elev --saida=<arquivo.jsonl>` liga a aba CAN 2 ao PLC e grava o estado a cada 0,25 s).
- Godot → TIA confirmado: com a mesa em 80,5 mm no Godot, `HMI.ToHmi.CurrentPosition` do FB - Lift = 87,5 mm (7 mm de mínimo + 80,5), ou seja, o encoder chegou e a escala bate.
- TIA → Godot confirmado no nível do drive: após comando GoTo pela interface HMI do FB (`bridge/teste/lift_hmi.ps1 -Acao goto -Alvo 100`), as saídas dos 4 drives passam por 0x0080 → 0x0006 → 0x0007 → 0x000F e o Godot decodifica o mesmo.
- Ainda sem movimento: velocidade 0 e o drive volta a 0x0000 após ~2 s. Falta o `"Lift".Request.Enable."!On"` (o DB `Lift` é otimizado e o PLCSIM Advanced não expõe esses membros; só o Modify da tabela no TIA escreve). Home e GoTo completos ficam para o próximo teste, com o usuário aplicando o Modify.
- Nada na lógica original foi alterado; requisições zeradas ao final.

## Resultado final do teste (28/12/2026, Em revisão): a elevação se move

**Causa do "não vi nada acontecer"** (CONFIRMADO no código original exportado, `sys - Spindle` net 14): `RPM > 0` ∧ **NÃO** `Inputs.HomeSensor` ∧ **NÃO** `HomingMode` → `RPM := 0` e `AllWayUp := TRUE`. O sensor de home é um contato **normalmente fechado**: o bit fica 1 com a mesa livre e cai para 0 no limite superior. O ESA enviava o inverso (HIPÓTESE antiga `home_ativo_alto := true`); sem o bit, o controle de posição rodava (`ControlSpeed` ≈ 2,5), mas `Request.Values.RPM` ficava em 0, a posição não mudava e o alarme de erro de posição travava o habilitador.

**Correção (lado ESA, sem tocar na lógica original):** `nucleo/elevacao_sim.gd` → `home_ativo_alto := false`. O bit %IB3065.4..7 passa a ser 1 enquanto a mesa não está no topo.

**Evidências (PLCSIM `AMR_Test` em RUN, bridge + Godot `--auto-elev`):**

| Passo | Resultado |
|---|---|
| Reset de alarmes (`Generals.Request.Reset`) | alarmes dos 4 fusos = 0 |
| GoTo 100 mm (interface HMI do FB - Lift) | CW 0x0080 → 0x0006 → 0x0007 → 0x000F; velocidade alvo ≠ 0; posição 87,5 → 100,3 mm em ~4 s; sem alarme |
| Godot | alturas 80,5 → 93,1 mm (4 cantos iguais) |
| GoTo 87,5 mm | Godot volta a 80,4 mm |

**Como repetir:** `bridge/teste/traza.ps1` (reset + GoTo 100 com amostragem), `amostra.ps1 -Cmd goto -Alvo 87.5 -Seg 9`, `reset_alarmes.ps1`. No TIA (Elevacao_Teste) monitore `Request.Enable.Status.REQ`, `FL.Notify.Started.IsTrue`, `Status.PositionControl.Enabled`, `FL.Request.Values.RPM`, `FL.Inputs.HomeSensor`.

**Ainda não validado:** movimento disparado pelo Modify no TIA pelo usuário; sentido/sinal, mm por volta (7/24) e ordem dos bytes continuam hipóteses. Os alarmes iniciais travados (FL=6, demais=4) vêm do estado antigo do PLC e são limpos pelo reset.

## Comando pelo TIA (Elevacao_Teste) — sequência testada (28/12/2026, Em revisão)

Testado no `AMR_Test` (RUN), com Modify na tabela `Elevacao_Teste` do `Teste_CM_CAN` (sem tags/blocos novos). O Godot do usuário estava ligado à ponte; a posição foi confirmada pelo PLC (`"Lift".Status.PositionControl.CurrentPosition`), não houve captura da tela do Godot.

Linhas a adicionar (nomes aceitos pelo TIA):

| Linha | Nome | Valor de Modify |
|---|---|---|
| Reset geral | `"Generals".Request.Reset.Status.REQ` | TRUE, depois FALSE |
| Alvo (mm) | `"FB - Lift_DB".instLift.HMI.GoTo.Data.TargetPosition` | ex.: 40.0 ou 160.0 |
| Disparo | `"FB - Lift_DB".instLift.HMI.GoTo.Position.On` | TRUE |

Sequência:
1. Marque só essas 3 linhas (desmarque as de `"Lift".Request.*`, que não comandam: o `Setpoint` é reescrito pelo FB).
2. Reset: valor TRUE, selecione a linha, botão direito → Modify → **Modify selection now** (Shift+F5); espere ~2,5 s; valor FALSE e Shift+F5 de novo.
3. Alvo e disparo: digite o alvo e TRUE e use **Modify now** (Shift+F9).
4. Resultado medido: 150,1 → 40 mm (parou em 39,9) e 40 → 160 mm (parou em 160,15), sem alarme; `FL.Request.Values.RPM` ≈ ±1260–1370 rpm durante o movimento.
5. Ao terminar, desmarque as 3 linhas para não reaplicar o Modify.

Observações: sem o Reset de alarmes as primeiras tentativas não moveram (causa não lida: membros do DB `Lift` são opacos); `Request.GoTo."!On"` e `Request.Data.Setpoint` da tabela não funcionam como comando (o FB reescreve o Setpoint a partir do MC). O comando original do MC é `Global.interface.mc.fromMc.basic.targetElevation` (modo AutoStart).

## Por que o GoTo às vezes não parte (provado em 31/12/2026 12:00, Em revisão)
- O `sys - CIA402` original tem um watchdog da sequência inteira de habilitação (`Parameters_Lift`: `ResponseTime` 1,5 s, `DebounceTime` 150 ms por passo, `ResetPulseTime` 250 ms). O drive precisa responder 0231, 0233 e 0637.
- Com o Godot CAN 2, a troca com a ponte é de ~250 ms e cada resposta do drive chega 0,5 a 0,7 s depois do ControlWord. O watchdog estoura (STEP_RETRY) e, esgotadas as tentativas, trava `StartFailed` (`statAlarm2.Message[2]`) nos 4 fusos até novo Reset.
- Contra-prova: emulador de drive (`bridge/teste/emul_drives_ponte.ps1`, Godot desligado). Troca a 20 ms completa em ~0,5 s (SW 0637); troca a ~400 ms nunca completa e repete 0231, 0233, 0250 a cada ~1,7 s; a ~250 ms fica no limite.
- A lógica original não foi alterada. Correção possível no lado ESA (Godot): troca mais rápida com a ponte. Pendente.

## Correção aplicada no Godot (31/12/2026 12:07, Em revisão)
- `godot/esa_prova/nucleo/http_rapido_thread.gd` (novo) e `interface/pagina_can2.gd`: a troca com a ponte (`/elevacao`) passa a rodar numa thread, sem depender dos quadros. Lógica original do TIA intocada. 72/72 testes do Godot passaram.
- Medido com uma instância de teste: ~26 atualizações/s (antes ~4/s); a sequência 0231, 0233, 0637 completa e a mesa vai de 87,5 a 40 mm em ~7 s.
- Pela Watch table `Elevacao_Teste` (Modify now), com o `L02_aluno_vazio` online: 160, 40, 160 e 40 mm, todas as pernas partiram. Na 3ª perna a posição lida foi 137,6 mm e só foi confirmada ao partir a 4ª; a 4ª chegou a 40,0 mm.
- Falta o usuário reiniciar o Godot dele para valer, e confirmar no 3D.

## Teste no 3D com o Godot corrigido (31/12/2026 12:32 a 12:38, Em revisão)
- Godot novo (PID 19800, aberto 12:22, com `http_rapido_thread.gd`), aba CAN 2 ligada ao PLC de teste; TIA com `L02_aluno_vazio` online, tabela `Elevacao_Teste`, Modify now (Shift+F9 duas vezes).
- 3 ciclos 40↔160 mm (6 pernas) com Reset antes de cada perna. Prints do Godot mostram: média da mesa 101,3 → 152,9 → 55,4 → 33,1 → 107,2 → 152,9 → 78,5 → 135,9 → 101,9 → 52,5 mm; as placas amarelas da mesa sobem e descem no 3D, o desenho lateral acompanha e os rótulos TL5 a TL8 ficam verdes em movimento. A diferença entre cantos ficou em 0,0 a 0,1 mm.
- Final: 40,04 mm, comandos em FALSE, TIA offline. Sem download e sem alterar a lógica original.
- Observação: o 3D mostra o movimento, mas o desenho da mesa é pequeno em relação ao chassi; a leitura mais clara é a altura média em mm e o desenho lateral. A confirmação do usuário (olhar) segue pendente.

## Validação pelo usuário (31/12/2026 13:25)

O usuário confirmou que viu a mesa se mover no 3D com o comando pela `Elevacao_Teste`. O movimento entre 40 e 160 mm passa a **Validado**. Não entram na validação: a relação de 7/24 mm por volta, o sentido e a ordem dos bytes (hipóteses) e o topo de 168 mm (não testado).
