# 17 · Bateria virtual (BMS) no simulador Godot

**Status: Em revisão, NÃO VALIDADA.** 27/12/2026. Escalas: `docs/08-dados-energia-plc.md` (seção "Escala e unidade dos bytes do BMS").

- **Núcleo:** `nucleo/bateria_virtual.gd` (`BateriaVirtual`) monta 81 bytes (`[0]` = `%IB3999`, `[1..80]` = `%IB4000..%IB4079`) com a escala dos comentários do bloco de conversão, decodifica de volta e guarda os 8 bytes que o PLC escreveria em `%QB4000..4007` (função não nomeada na UDT: só guardados).
- **Tela:** aba Energia, bloco "Bateria virtual": SOC, tensão, corrente (negativa = carga), temperatura, falha (lista de categorias) e os primeiros bytes em hexadecimal. A corrente vem do estado dos contatores da aba (carregador QA7 fechado = carga; QA4 e QB1 = descarga).
- **Hipóteses/decisões do ESA (não validadas):** 80 bytes em `%IB4000`; 16 células; curva de tensão por SOC; bit exato dos bytes de falha; byte `%IB3999` fixo em 0.
- **Testes:** `t_bateria_virtual_bytes` e `t_bateria_virtual_falhas_e_saidas` (66/66).
- **Não feito:** ligação ao PLC/ponte e ao projeto `Teste_CM_CAN` (aguarda confirmação do usuário).

## Preparo do `Teste_CM_CAN` (27/12/2026) · Em revisão

Só no PC; nada baixado. Backup antes: `04_Automacao/Backups_TIA/Teste_CM_CAN_antes_bateria_20261227.zap20`.

1. **Módulo:** o usuário copiou/colou o CM CAN `-KF001.72` do `AMR_copia_leitura` para o `-KF002` (PLC_2) do `Teste_CM_CAN`. Conferido por Openness: 6ES7 137-6EA00-0BA0 V1.2, endereços I 3999 (1024 B) / Q 3999 (128 B). As 11 mensagens CAN não são expostas pelo Openness; vieram da cópia.
2. **Blocos:** exportados em XML do `AMR_copia_leitura` (só leitura) para pastas em `04_Automacao/` (fora do git) e importados no PLC_2. O XML trazia textos multilíngues `pt-BR` que o `Teste_CM_CAN` não tem como idioma; esses itens foram removidos **só das cópias** antes de importar (texto de comentário, sem efeito na lógica).
3. **Resultado da compilação (PLC_2):** `sys - Selettra BMS`, `sys - Selettra BMS - Conversion`, DB `Battery` e todos os UDTs de bateria compilam. **23 erros** restantes, todos de dependências do projeto original:
   - `FB - Battery`: tipo `LSimoveC_typeInterfaceMC` (biblioteca SIMOVE) ausente.
   - `sys - Alarms`: DBs globais `Alarms - NEW`, `System`, `Null`, `DB - Main`, `Generals`, `Alarms` ausentes.
4. **Decisão pendente do usuário:** como resolver (importar mais dependências do original, ou usar só o decodificador do BMS com um alarme mínimo). A lógica original não foi alterada.

### Dependências importadas (27/12/2026, só PC, sem baixar)

Seguindo o padrão do projeto (reaproveitar os blocos do original, inclusive LSimoveC), importei no PLC_2 só o que faltava, sem substituir nada existente: tipo `LSimoveC_typeInterfaceMC` e `...MCToCC`, UDTs de navegação/PGV/sistema/alarme, DBs `Alarms`, `Alarms - NEW`, `Generals`, `System`, `Null`. **`FB - Battery`, `sys - Selettra BMS` e `Conversion` compilam.**

**Restam 9 erros, parados de propósito:**
- `sys - Alarms` lê `"DB - Main".Generals.statAlarms.Aux...`. `DB - Main` é o DB de instância de `FB - Main`, o programa principal inteiro (inclui `FB - Lift`). Importá-lo traria o programa principal e poderia alterar o que já funciona nos drives do Teste. Não importado.
- `udtNavigation - Route` precisa da constante PLC `RouteIP - NR` (= 5, tabela "Defaul tag table" do original) e do UDT `udtnavigation - Route - IP`; sem isso `udtAnsHost - MNG` e o DB `Null` não compilam.

### Compilação limpa do PLC_2 (27/12/2026, só PC, sem baixar)

**Resultado: 0 erros, 0 avisos** no `Software PLC_2` do `Teste_CM_CAN`.

- Importados mais: UDT `udtnavigation - Route - IP`. A constante `RouteIP - NR` (= 5) já existia no Teste.
- **`DB - Main` é um SUBSTITUTO SÓ DE TESTE.** No original, `DB - Main` é o DB de instância do `FB - Main` (programa principal inteiro). No Teste criei um DB global de mesmo nome com apenas `Generals.statAlarms` (tipo `udtAlarm - MNG`), que é o único trecho que `sys - Alarms` lê. O bloco `sys - Alarms` não foi alterado. Não representa o programa principal do AMR e não deve ir para o AMR real.
- **Ainda não feito:** nenhum bloco chama `FB - Battery` (no original quem chama é o `FB - Main`); a ligação dos bytes do módulo (`%I3999...`) ao `Input.CANOpen` de `FB - Battery` é o próximo passo e mexe no `OB Main` do Teste; aguarda decisão do usuário. Nada foi baixado ao PLC.

### Bateria ligada no `Teste_CM_CAN` (27/12/2026) · Em revisão, **não baixada nem testada no PLC**

Autorizado pelo usuário ("pode ligar a bateria"). Só no PC; PLC_2 compila **0 erros, 0 avisos**. Backup antes: `04_Automacao/Backups_TIA/Teste_CM_CAN_antes_ligar_bateria_20261227.zap20`.

Criado no PLC_2 (tudo aditivo; chamadas dos drives intactas):
- Tag `BatteryData` (`%I4000.0`, tipo `utdBattery - CanInput`) na `Default tag table`: mesma tipagem do original.
- DB `Parameters` (só `Batteries : udtBattery - PRM`) e DB `mc_bateria` (`LSimoveC_typeInterfaceMC`), próprios do teste. No original o `FB - Battery` recebe `"Parameters".Batteries` e `"Global".interface.mc`.
- Instance DB `FB - Battery_DB` (DB11).
- `FC_Bateria`: copia `BatteryData` para `"Battery".BMS.Input.CANOpen` e chama `FB - Battery`. **Essa cópia de bytes é nossa, não do original** (não foi encontrado no original quem a faz).
- `Main`: rede 1 (`FC_Movimento_E_Drives`) inalterada; rede 2 nova chama `FC_Bateria`.

Limites: `DB - Main` segue substituto só de teste; o alarme do original (`sys - Alarms`) roda com ele. A opção de a bateria virtual do Godot escrever no PLC **não foi feita** (aguarda definição da ponte/OK).

**Teste (quando o usuário baixar):** baixar só o PLC_2; escrever os 81 bytes da bateria virtual em `%IB4000..4079` (PLCSIM ou ponte) e ver em `"Battery".BMS.Status` SOC/tensão/corrente e `"FB - Battery_DB".HMI.ToHMI`.

### Opção "Ligar ao PLC de teste" na aba Energia (27/12/2026) · Em revisão, **não testada ao vivo**

Autorizado pelo usuário ("pode alterar a ponte"). Backup da ponte: `04_Automacao/Ponte_PLC_real/plcsim-ponte-parte3.ps1.bak_v8_antes_bateria`.

- **Ponte** (`bridge/plcsim-ponte-parte3.ps1`, rota nova `POST /bateria`): escreve só `%IB3999..%IB4079` (81 bytes) e lê só `%QB4000..%QB4007`, na instância `AMR_Test`. Sem chamada por 3 s, zera os 81 bytes. A lógica dos drives (`/io4`, `/cmd`, `/painel`) não foi alterada. Sintaxe conferida (0 erros).
- **Godot** (aba Energia): caixa "Ligar ao PLC de teste", **desligada por padrão**; ligada, envia a cada 0,2 s e mostra os `%QB4000..4007` lidos. Testada só contra um servidor falso local: 5 envios de 81 bytes, SOC 800 (80,0 %) e tensão 531 (53,1 V); 66/66 testes do Godot.
- **Ainda não feito:** teste com o PLCSIM. A ponte não estava rodando e não a iniciei (ela escreve nos bytes dos drives). Se `%IB3999..` ficar fora da área de E/S configurada na instância do PLCSIM, a ponte devolve 500 com a mensagem do PLCSIM e a aba mostra o erro.
- **Hipóteses a conferir no teste:** ordem dos bytes (big-endian) e escala do `docs/08`; se o `"Battery"` no PLC mostrar valor trocado ou fora de escala, relatar antes de mudar lógica original.

**Como testar:** 1) fechar a ponte atual (Ctrl+C) e abrir `04_Automacao\Ponte_PLC_real\EXECUTAR-parte3.bat` (precisa reiniciar para pegar a rota nova); 2) abrir o Godot, aba Energia, marcar "Ligar ao PLC de teste"; 3) com SOC 80, 40 e 20 % (barra), conferir `"Battery".BMS` e `"FB - Battery_DB".HMI.ToHMI` no TIA; 4) escolher uma falha e ver o bit mudar; 5) conferir que os drives continuam ligando.
