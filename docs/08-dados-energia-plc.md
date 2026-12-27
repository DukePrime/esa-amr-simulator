# 08 · Dados de Energia no projeto PLC (levantamento de leitura)

**Status geral: Em revisão.** Levantamento feito em 27/12/2026, só leitura, na cópia `AMR_copia_leitura` (PLC `-100KE1.1`). O projeto original não foi aberto nem alterado e a cópia não foi salva nem compilada.
Complementa `08-matriz-energia.md` (lado elétrico, PDF). Aqui fica o lado do PLC: tags, endereços e blocos. Não há código Siemens nem do integrador neste arquivo, só nomes e função resumida.

Legenda: **Confirmado** = lido na tabela de tags ou no bloco da cópia. **Hipótese** = leitura minha, sem prova. **Decisão** = escolha de projeto do ESA.

## 1. Bateria pelo CAN transparente `-KF001.72`

| Item | Valor | Status | Origem |
|---|---|---|---|
| Módulo | `-100KE1.1.-KF001.72.CAN transparent` | Confirmado | tabela "Defaul tag table" |
| Byte de status / controle | `%IB3999` / `%QB3999` | Confirmado | idem |
| Dados de entrada | `%IB4000` a `%IB4079` (80 bytes) | Confirmado | idem |
| Dados de saída ao BMS | `BMS_Outputs.01 a .08` = `%QB4000` a `%QB4007` | Confirmado | idem |
| Tag agregada | `BatteryData` em `%I4000.0`, tipo UDT `utdBattery - CanInput` (tabela CANBUS - Inputs) | Confirmado | tabela CANBUS |
| DB do módulo | `-100KE1.1.-KF001.72` (DB7); também existem `.70` (DB3) e `.71` (DB4) | Confirmado | árvore do software |
| Todos os bytes são `USInt`; valores de 16 bits vêm em pares High/Low | Confirmado | idem |

Mapa dos bytes de entrada (nomes exatamente como na tabela):

| Bytes | Grupo | Campos |
|---|---|---|
| 4000-4001 | BatteryInformation | 1_SumV High/Low |
| 4002-4003 | | 1_Curr High/Low |
| 4004-4005 | | 1_Soc High/Low |
| 4006-4007 | | 1_Life, 1_None |
| 4008-4011 | | 2_Power High/Low, 2_TotalEnergy High/Low |
| 4012-4015 | | 2_MosTemp, 2_BoardTemp, 2_HeatTemp, 2_HeatCurr |
| 4016-4023 | Cell | Voltage_MaxV High/Low, MaxVNO, MinV High/Low, MinNO, DiffV High/Low |
| 4024-4031 | Temperature.Statistics | MaxT, MaxTNo, ikB, MinTNo, DiffT, NONE1-3 |
| 4032-4039 | Status.Information | ChgMosState, DisChgMosState, PreMosState, HeatMosState, FanMosState, NONE1-3 |
| 4040-4047 | Status.Information.1 | BatState, ChgDetect, LoardDetect, DOState, DIState, NONE1-3 |
| 4048-4055 | Status.Information.2 | CellNumber, ntcNumber, RemainCapacity1-4, CycleTime High/Low |
| 4056-4063 | FailureInformation | Fault_Voltage, Temperature, Current_SOC, SystemTemp, MOS, System, Protection, Balancing |
| 4064-4071 | ChargingInformation | Rest_Chg_Time High/Low, Wakeup_Source, NONE1-5 |
| 4072-4079 | Limiting | Limit.Cur State/High/Low, SOH High/Low, PWM.Duty High/Low, NONE |

**Não identificado ainda:** escala e unidade de cada valor (tensão, corrente, SOC, potência, temperatura). A conversão está no bloco `sys - Selettra BMS - Conversion` (SCL), que não foi lido por completo. Não atribuir escala ao 3D/simulador antes de ler. Também falta o layout interno do UDT `utdBattery - CanInput` e o significado dos bits de falha (`Fault_*`).
**Hipótese:** o módulo CAN transparente repassa quadros do BMS e o PLC só os reagrupa (nome "CAN transparent" e bytes High/Low); o protocolo do BMS não foi confirmado.

## 2. Blocos de energia no PLC (só nome e função resumida)

| Bloco | Função resumida (lida na lógica) | Status |
|---|---|---|
| `FB - Battery` (FB31, DB `Battery`) | Classifica o SOC do BMS: Cheio 100 a 75 %, Normal 75 a 50 %, Baixo 50 a 30 %, Crítico abaixo de 30 %. Envia ao MC a flag "bateria carregando" (do `ChgDetect` do BMS) e ao HMI os estados. Alarmes: 01 crítico sem carga (falha), 02 erro de carga do BMS (falha), 03 bateria baixa (aviso). | Confirmado |
| `sys - Selettra BMS` (FB55) e `sys - Selettra BMS - Conversion` (FB20) | Converte os bytes do CAN em tensão, corrente, SOC, vida, potência, energia total, ChgDetect e SOH, copia para o HMI. Alarmes do BMS: sobretensão níveis 1 e 2, subtensão níveis 1 e 2, sobrecorrente de carga níveis 1 e 2, bloqueio por baixa tensão de carga. | Confirmado (nomes); conversão não lida |
| `FB - Charger` (FB71, DB `Charger`) | Pedido de carga vem do MC (`chargeBattery`) em modo automático; só inicia com o veículo parado (interlock com `Wheels.Status.Standstill`). Comanda o contator de carga e compara com o retorno; falha se não houver retorno em 2 s: alarme "Charger Contactor Feedback QA7". | Confirmado |
| `FB - Hibernation` (FB111) e `DigOutSleepMode` (FB167) | Pedido de "desligar" vindo do MC (`StandBy.ShutDown`), bloqueado se há missão rodando, rodas em movimento, carga iniciada e bateria não cheia. O comentário no bloco diz que o modo sleep exige um comando TCP de um sistema superior ao SCALANCE. Há também ajuste de endereço IP do cliente. | Confirmado; DigOutSleepMode não lido |
| `FB - Breakers` (FB83, DB `Breakers`) | Lê os retornos FC1 a FC14 e gera 12 alarmes de falha, um por disjuntor, mais dois resumos (powertrain e elevação). | Confirmado |
| `FB - Contactors` (FB29) | Só encaminha os grupos de alarme de contatores ao MC; a lógica dos contatores QA não está neste bloco. | Confirmado |

Observação de projeto (ESA, **Decisão**): o bloco `FB - Charger` comenta que a falha QA7 usa o retorno `%I2.5`, mas o comentário da tag diz "QA?". Isso é uma inconsistência de nome a confirmar no esquema (hipótese: o retorno é do QA7). Mostrar ao usuário antes de tomar como fato.

## 3. Disjuntores, contatores e carga: tags de I/O

Retornos de disjuntores (entradas):

| Tag/Função (comentário da tag) | Endereço | Status |
|---|---|---|
| FC1, retorno do carregamento por oportunidade (carregador automático) | `%I1.4` | Confirmado |
| Disjuntor eletrônico (FC1/FC5 aparece nas duas referências, ver nota) | `%I1.6` | Confirmado o endereço; nome a esclarecer |
| FC2, carregamento externo (manual) | `%I1.5` | Confirmado |
| FC6, drive de tração dianteiro | `%I1.7` | Confirmado |
| FC7, direção dianteira | `%I2.0` | Confirmado |
| FC8, tração traseira | `%I2.1` | Confirmado |
| FC9, direção traseira | `%I2.2` | Confirmado |
| FC11, freios dos motores de tração | `%I2.4` | Confirmado |
| FC10, elevação dianteira esquerda | `%I5.0` | Confirmado |
| FC12, FC13, FC14 (elevação) | `%I5.1`, `%I5.2`, `%I5.3` | Confirmado |

Nota: o bloco `FB - Breakers` usa `FC5` como "Eletronic Braker", enquanto a tag do endereço `%I1.6` está nomeada como "disjuntor eletrônico FC1". Não decidir qual é o nome correto sem o esquema elétrico.

Contatores e carga:

| Função | Endereço | Status |
|---|---|---|
| QA7, contator de carregamento por oportunidade: comando | `%Q1.1` (A1) | Confirmado |
| QA7, retorno | `%I2.5` (comentário "QA?") | Confirmado o endereço; nome do contator a esclarecer |
| BG10, presença de carregamento externo | `%I4.7` | Confirmado |
| QA10/QA11, relés de freio (retorno) | `%I3.0` / `%I3.1` | Confirmado |
| QA5/QA6, bypass de freio (retorno) | `%I2.7` / `%I2.6` | Confirmado |
| QA12 a QA15, relés de freio da elevação (retorno) | `%I5.4` a `%I5.7` | Confirmado |
| QA8, QA9, QA16, reset de encoder (saídas) | `%Q1.2`, `%Q1.3`, `%Q1.4` | Confirmado |

Fontes de alimentação (24 V etc.): **não foram encontradas tags de PLC** que meçam ou diagnostiquem fontes. As fontes aparecem só no esquema elétrico (ver `08-matriz-energia.md`). Para o simulador, a fonte seria apenas modelo elétrico (decisão futura), sem sinal real do PLC.

## 4. O que falta

1. Ler `sys - Selettra BMS - Conversion` (escala e unidade) e o layout do UDT `utdBattery - CanInput`.
2. Referências cruzadas de `%I2.5`, `%Q1.1`, `FC1`/`FC5` para fechar as dúvidas de nome (contator QA7 e disjuntor eletrônico).
3. Ler `DigOutSleepMode` e a parte de hibernação por Scalance (o gatilho é externo).
4. Ligar cada tag ao ID do componente em `08-matriz-energia.md`.
5. Conferir tudo contra o esquema elétrico `E250905.AGV.001`.
6. Segurança (STO, emergência, SF6 bypass de scanner): tags lidas (`%I5000.x`, `%Q5010.x`, `%Q5020.x`) mas ficam para o levantamento de Segurança.

*O ESA é didático: não certifica PL/SIL nem valida funções de segurança.*

## Escala e unidade dos bytes do BMS (lido em 27/12/2026, só leitura da cópia)

Fonte: tipo `utdBattery - CanInput` (80 USInt, ordem dos membros) e comentários do bloco `sys - Selettra BMS - Conversion` (FB20, SCL) da cópia `AMR_copia_leitura`; nada foi salvo nem compilado e o código não foi copiado, só escala e unidade. A conversão trata os quadros CAN do BMS "Board 05" (IDs 0x040280 a 0x040D80, dez quadros). **Hipótese:** os 80 bytes da struct ocupam `%IB4000` a `%IB4079` na mesma ordem (80 bytes = 80 membros); o deslocamento abaixo é a posição na struct (endereço = 4000 + deslocamento).

| Deslocamento | Grandeza | Escala / unidade (comentário do bloco) | Status |
|---|---|---|---|
| 0-1 | Tensão total do pack | 16 bits big-endian, 0,1 V/bit | confirmado (comentário do bloco) |
| 2-3 | Corrente | 0,1 A/bit com deslocamento: (valor − 30000)/10; positivo = descarga, negativo = carga | confirmado |
| 4-5 | SOC | 0,1 %/bit | confirmado |
| 6 | Life | byte direto 0 a 255 | confirmado |
| 8-9 | Potência | 1 W/bit | confirmado |
| 10-11 | Energia total | 1 Wh/bit | confirmado |
| 12, 13, 14 | Temp. MOS, placa, filme aquecedor | 1 °C/bit, deslocamento −40 °C | confirmado |
| 15 | Corrente do aquecedor | 1 A/bit | confirmado |
| 16-17, 19-20, 22-23 | Tensão máx., mín. e diferença de célula | 1 mV/bit (18 e 21: nº da célula) | confirmado |
| 24, 26 | Temp. máx. e mín. dos sensores | 1 °C/bit, −40 °C (25 e 27: nº do sensor; 28: diferença 1 °C/bit) | confirmado |
| 32-36 | Estado dos MOS: carga, descarga, pré-carga, aquecimento, ventilador | valor do byte (codificação não identificada) | parcial |
| 40 | Estado da bateria | 0 repouso, 1 carregando, 2 descarregando | confirmado |
| 41, 42 | Carregador e carga detectados | 1 = conectado | confirmado |
| 43, 44 | Mapa de DO e DI | bits; DI0 chave de energia, DI1 chave auxiliar, DI2 chave por software | parcial (índices de bit não preservados na leitura) |
| 48, 49 | Nº de células, nº de sensores NTC | contagem | confirmado |
| 50-53 | Capacidade restante | 32 bits big-endian, mAh | confirmado |
| 54-55 | Ciclos | contagem de ciclos | confirmado |
| 56-63 | Bytes de falha (tensão, temperatura, corrente/SOC, diferencial/temp., MOS, sistema, proteção, balanceamento) | bits 0 = ok, 1 = falha, em níveis 1 (aviso) e 2 (proteção); inclui curto-circuito, bloqueio de carga por baixa tensão e fuga térmica | parcial (bit exato não preservado na leitura) |
| 64-71, 72-79 | Tempo restante de carga, fonte de acordar, limites de corrente, SOH, PWM | codificação não lida | não identificado |

Alarmes do `sys - Selettra BMS` (FB55): 7 mensagens (sobretensão nível 1 e 2, subtensão nível 1 e 2, sobrecorrente de carga nível 1 e 2, bloqueio de carga por baixa tensão); o bloco repassa tensão, corrente, SOC, Life, potência, energia total, carregador detectado e SOH à IHM.

Impacto no ESA: a aba Energia pode mostrar tensão, corrente e SOC com escala real, marcados "lido do PLC (comentário do bloco), valores simulados". Falta confirmar o mapeamento dos 80 bytes em `%IB4000` e o bit exato dos bytes de falha.

### Informação do usuário (27/12/2026, a registrar como "informado")
A rede CAN da bateria já existe no programa original; é **CAN bus puro (não CANopen)** e usa o **modo transparente** do módulo CM CAN (-KF001.72). Isso explica os bytes crus em `%IB4000..4079` e o conversor próprio (`sys - Selettra BMS - Conversion`), em vez de objetos CANopen como nos drives. Status: informado pelo usuário; a configuração do módulo (velocidade, IDs, modo) ainda não foi lida.

### Configuração do módulo CM CAN -KF001.72 (lida na tela da cópia, 27/12/2026, só leitura)
Fonte: propriedades do módulo no TIA aberto pelo usuário (`AMR_copia_leitura`); prints em `00_Gestao/Imagens/tia_cmcan72_*.jpg` (fora do git). Nada foi alterado.

| Parâmetro | Valor lido | Status |
|---|---|---|
| Modo | CAN transparent (CAN bus puro) | confirmado |
| Taxa de transmissão | 250 kbit/s | confirmado |
| Endereços | entradas a partir de %I 3999 (1024 B), saídas a partir de %Q 3999 (128 B) | confirmado |
| Mensagem de transmissão | `BMS_Outputs`, ID 0400FF80 (hex), 29 bits, ordem de bytes "Adjust" (CAN little endian, S7 big endian), envio cíclico/mudança de valor/remoto/ativação, ciclo 2000 ms, 8 bytes em %QB4000..4007 (BMS_Outputs.01..08, Unsigned 8) | confirmado |
| Mensagens de recepção | 10, todas 29 bits, ordem "Adjust", "Update on power = Yes", 8 bytes cada: BatteryInformation.1 (%IB4000..4007, ID 04028005), BatteryInformation.2 (4008..4015), Cell.Voltage (4016..4023), Temperature.Statistics (4024..4031), Status.Information (4032..4039), Status.Information.1 (4040..4047), Status.Information.2 (4048..4055), FailureInformation (4056..4063), ChargingInformation (4064..4071), Limiting (4072..4079) | confirmado (nomes, tamanhos, endereços); ID lido só da 1ª (04028005); os demais seguem a lista de quadros do bloco de conversão (0x0403.., 0x0404.., 0x0405.., 0x0406.., 0x0407.., 0x0408.., 0x0409.., 0x040B.., 0x040D..) com o mesmo final 8005: hipótese, a conferir |
| Proxies (transmissão/recepção) | não abertos | não identificado |

Isso **confirma** a hipótese de que a struct `utdBattery - CanInput` ocupa %IB4000..%IB4079, na ordem das mensagens acima. Cada mensagem de 8 bytes carrega um grupo da struct (BatteryInformation.1 = tensão, corrente, SOC, vida; etc.).
