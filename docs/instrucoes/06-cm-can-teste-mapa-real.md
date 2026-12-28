# Instrução 06 — CM CAN do projeto de teste com o mapa real do AMR (CONFIGURADO NO TESTE)

Status: **Em revisão.** Troca do mapa aprovado em 25/12 pelo mapa real **autorizada pelo usuário** (26/12). Correspondência TL1–TL4 = M1–M4 (nós 2 a 5) **confirmada pelo usuário** em 26/12 (informação do usuário, não vista no projeto). Fonte dos valores: `docs/06-dados-reais-amr-can.md`.
Projeto: apenas o descartável `Teste_CM_CAN` (backup em `04_Automacao\Backups_Teste_CM_CAN`). Nunca o `AMR`.

## Valores a usar (lidos no AMR real)

| Item | Valor | Origem |
|---|---|---|
| Node ID do CANopen Manager | 1 | print 4g |
| Taxa | 1000 kbit/s | print 4g |
| max. SDO timeout / BootUp timeout | 2000 ms / 30 s | print 4g |
| Startup checks | todos desmarcados | print 4g |
| Nós | M1..M4 = Node ID 2, 3, 4, 5; EDS "MDB CANopen Drive" (Moons) | prints 4b, 4d–4f |
| Em cada nó | "Loose configuration" marcado; "mandatory" e "No NMT" desmarcados | prints |
| Heartbeat do nó | transmit 100 ms; Manager (nó 1) monitora 250 ms | print 4c (M1) |
| TPDO1 0x180+Nó | ativo, síncrono cíclico (1 SYNC): 6041 + 606C | 4i (M1) |
| TPDO2 0x280+Nó | ativo, evento, inibição 200×100 µs: 603F + 6078 + 2019.01 | 4i (M1) |
| TPDO3, TPDO4 | inativos | 4i |
| RPDO1 0x200+Nó | ativo, síncrono cíclico (1 SYNC): 6040 + 60FF | 4i |
| RPDO2 0x300+Nó | ativo, síncrono acíclico: 6060 + 6060 (preenchimento) | 4i |
| RPDO3 0x400+Nó | ativo, síncrono acíclico: 6083 + 6084 | 4i |
| RPDO4 | inativo | 4i |
| Faixa de E/S do módulo | 1999 a 2126 (128 bytes) | print 30 |
| Endereços por drive (do mapa do AMR) | saída 16 B a partir de 2000, 2016, 2032, 2048; entrada 12 B a partir de 2000, 2012, 2024, 2036 | tags |

## NÃO LIDO (não presumir; conferir antes)

- Período do SYNC do CM CAN.
- PDOs de M3 e M4 (só M1 e a visão geral de M2 foram vistos).
- Como a faixa de 128 bytes é definida no módulo (página "Module parameters" não lida) e se o módulo de teste aceita.
- Se o EDS "MDB CANopen Drive" já está instalado no TIA do projeto de teste.

## Como foi feito (Claude, por controle de tela, em 26/12/2026) — Em revisão

Executado no `Teste_CM_CAN` (janela conferida a cada passo; o AMR original não foi tocado). Para repetir:

1. Módulo CM CAN (-KF002.70) > CANopen Manager > General: taxa 1000 kbit/s.
2. Criar nós M1..M4 (Node ID 2, 3, 4, 5), EDS SingleAxis V1.1 (aviso "EDS line 10 - value '3.0'" é inofensivo), "mandatory" desmarcado. Heartbeat: transmit 100 ms; Manager monitora 250 ms.
3. PDOs de cada nó: TPDO1 (PDO-001) síncrono cíclico {6041, 606C}; TPDO2 (PDO-002) específico da aplicação, event timer 0, inibição 200 {603F, 6078, 2019.01}; RPDO1 (PDO-001) síncrono cíclico {6040, 60FF}; RPDO2 (PDO-002) síncrono acíclico {6060, 6060}; RPDO3 (PDO-003) síncrono acíclico {6083, 6084}; PDO-004 inativo. O objeto 6060 é mapeado duas vezes (clicar a caixa duas vezes; a caixa **acrescenta** linha, não alterna). Linhas erradas saem com Delete.
3. **Tamanho e endereços do módulo vêm do Manager**, não de "Module parameters": em *Transmit data object dictionary* (saídas, endereço Q) e *Receive data object dictionary* (entradas, endereço I) criar os objetos. Saídas: índices 2000, 2002, 2003, 2004 (um por drive), subíndices ControlWord U16, TargetVelocity I32, ModesOfOperation I8, Reserved I8, ProfileAcceleration U32, ProfileDeceleration U32 (16 B cada). Entradas: 2001, 2005, 2006, 2007, subíndices StatusWord U16, VelocityActualValue I32, ErrorCode U16, Current I16, Temperature U16 (12 B cada). Os endereços são alocados em sequência a partir do **byte 1** (byte 0 = byte do Manager).
4. PDOs do Manager (um "Define PDO" para cada COB-ID; o nó preenche a tabela "Receiver/Sender of COB ID" sozinho):
   - Recepção (entradas): 18x/28x de cada nó (182, 282, 183, 283, 184, 284, 185, 285) mapeando os objetos de entrada do drive correspondente (.01–.02 no 18x; .03–.05 no 28x).
   - Transmissão (saídas): 20x síncrono cíclico {.01,.02}; 30x síncrono acíclico {.03,.04}; 40x síncrono acíclico {.05,.06} (x = Node ID: 202–205, 302–305, 402–405).
5. Salvar (Ctrl+S) e compilar o hardware. Resultado em 26/12: **0 erros, 4 avisos** (download completo necessário, módulo sem sub-rede, perda de sinal/precisão no valor "8"). Por Openness (`GetDeviceItemIoAddresses`): CANopen Manager entrada início 0 com 512 bits (64 B), saída início 0 com 1024 bits (128 B).

## Endereços resultantes (dentro do módulo, início 0)

| Drive | Saída (16 B) | Entrada (12 B) |
|---|---|---|
| M1 / TL1 (nó 2) | Q 1–16 | I 1–12 |
| M2 / TL2 (nó 3) | Q 17–32 | I 13–24 |
| M3 / TL3 (nó 4) | Q 33–48 | I 25–36 |
| M4 / TL4 (nó 5) | Q 49–64 | I 37–48 |

Diferenças para o AMR real (não presumir igualdade): endereços iniciam em 0, não em 1999/2000; firmware do módulo de teste V1.0 (AMR V1.2); PDOs de M3 e M4 do AMR **lidos depois na cópia e idênticos** a M1/M2 (`docs/06-dados-reais-amr-can.md`, 4k); período do SYNC não lido.

## Próximos passos

- Conferir o mapa final gerando as tags de E/S na compilação de software e baixar **uma única vez** na interface do TIA (CPU de segurança: o download é do usuário).
- Depois (por mim, sem tocar o AMR): programa de partida, ponte e página passam a falar este mapa (16 B/12 B por drive, velocidade em pulsos/s, modo 3 também no byte Reserved).
