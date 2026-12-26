# Instrução 06 — CM CAN do projeto de teste com o mapa real do AMR (RASCUNHO)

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

## Passos (a executar pelo usuário, com o TIA em Teste_CM_CAN)

1. Abrir `Teste_CM_CAN`, abrir a configuração de hardware do módulo CM CAN (-KF002.70).
2. CANopen Manager > General: Node ID 1, taxa 1000 kbit/s, SDO 2000 ms, BootUp 30 s, startup checks desmarcados.
3. Faixa de E/S: hoje o módulo de teste tem início 0 e tamanho 128 **bits** (16 bytes) em cada sentido (lido por Openness). O AMR tem 1999 a 2126 (128 bytes). Abrir "Module parameters" e "I/O addresses" do módulo, ver se há opção de aumentar o tamanho e mandar um print; **não mude o início para 1999 sem avisar** (mudar o início muda os endereços do programa de partida).
4. CANopen node: criar M1..M4 com o EDS Moons, Node IDs 2 a 5, Loose configuration; heartbeat 100 ms com o Manager monitorando 250 ms.
5. Em cada nó, conferir/ajustar TPDO1/2 e RPDO1/2/3 como na tabela (os padrões do EDS já coincidem em COB-ID; conferir os objetos mapeados).
6. Compilar o hardware e **baixar uma única vez** (na interface do TIA; o Openness não baixa em CPU de segurança).
7. Responder com um print das tags de E/S geradas (para eu ajustar a ponte e o PLC aos endereços reais).

Depois (por mim, sem tocar o AMR): ponte e página passam a falar o mapa real; programa de partida usa 2000.. e velocidade em pulsos/s.
