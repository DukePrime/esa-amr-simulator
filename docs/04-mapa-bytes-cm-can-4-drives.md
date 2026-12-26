# Proposta de mapa de bytes do CM CAN para os 4 drives (TL1 a TL4)

Status: **proposta, em revisão** (25/12/2026). Nada foi alterado no TIA. Depende de aprovação do usuário.

## Fatos confirmados (com origem)
| Fato | Origem |
|---|---|
| O módulo de teste usa hoje %IB0..%IB15 e %QB0..%QB15 (16 bytes por sentido); %IB0 = status do Manager, %QB0 = controle do Manager | `docs/tutorial-modulo-can.md`; leitura do TIA em 25/12/2026 (Input 0 e Output 0 com 128 bits) |
| O CM CAN (6ES7137-6EA00-0BA0) aceita até 60 nós, 128 PDOs de envio/recepção e **até 256 bytes de espaço de endereço por módulo** | folha de dados Siemens do módulo (mouser.com/datasheet/3/5917/4/6ES71376EA000BA0_datasheet_en.pdf) |
| PDOs padrão do EDS MOONS (nó N): RPDO2 0x300+N = 6040+607A; RPDO3 0x400+N = 6040+60FF; TPDO1 0x180+N = 6041; TPDO2 0x280+N = 6064; TPDO3 0x380+N = 606C | `can-eds-moons/` e `docs/03-drives-moons-eds.md` |
| TL1 e TL3 são tração, TL2 e TL4 direção; CAN1 leva TL1 a TL4, o sensor Götting e o encoder TZBOT | `docs/03-drives-moons-eds.md` (PDF elétrico) |
| A ordem dos bytes no CANopen é o menos significativo primeiro | EDS e teste de 25/12/2026 (IB1=37, IB2=02) |

## Não confirmado (hipótese ou pendência)
- **IDs de nó, velocidade (baud) e PDOs realmente usados no AMR:** só o projeto `AMR` (blocos FB14/FB5 e a configuração do CM CAN) mostra isso. O `AMR` **não está aberto** no TIA agora (só o `Teste_CM_CAN`). Os IDs 1 a 4 abaixo são provisórios.
- **Se a faixa de I/O do módulo pode ser ampliada no TIA** além dos 128 bits atuais: a folha de dados diz 256 bytes, mas ainda não testei no `Teste_CM_CAN`.
- **Como o TIA entrega valores de 32 bits:** byte a byte (USInt, ordem CANopen) ou já como DInt. Precisa de um teste.

## Proposta (decisão de projeto)
Usar os **PDOs do próprio EDS MOONS** (importar o EDS nos 4 nós), como a máquina real deve fazer, em vez do dicionário de teste 2000/2001. Cada drive usa 6 bytes de comando e 6 de status. Endereços empacotados, mantendo o TL1 igual ao teste atual (%QB1/%QB2 = controlword, %IB1/%IB2 = statusword), para a ponte parte 2 continuar valendo.

| Drive | Nó (provisório) | PLC → drive (%QB) | drive → PLC (%IB) |
|---|---|---|---|
| (Manager) | n/a | QB0 controle do Manager | IB0 status do Manager |
| TL1 tração | 1 | QB1-2 controlword 6040; QB3-6 velocidade 60FF (RPDO3) | IB1-2 statusword 6041 (TPDO1); IB3-6 velocidade real 606C (TPDO3) |
| TL2 direção | 2 | QB7-8 6040; QB9-12 posição 607A (RPDO2) | IB7-8 6041; IB9-12 posição real 6064 (TPDO2) |
| TL3 tração | 3 | QB13-14 6040; QB15-18 60FF | IB13-14 6041; IB15-18 606C |
| TL4 direção | 4 | QB19-20 6040; QB21-24 607A | IB19-20 6041; IB21-24 6064 |
| Contador de vida (opcional) | n/a | n/a | IB25 (a ponte incrementa; o PLC trata contador parado como "sem resposta") |

Total: 26 bytes por sentido. **Recomendo ampliar a faixa para 32 bytes (0 a 31)** por sentido, com margem para erro (603F) e modo (6061) se o aluno precisar.

Observações:
- A ponte deve ler esse mapa de uma tabela (arquivo de configuração), e não ter os endereços fixos no código, porque o TIA pode gerar endereços diferentes.
- O sensor Götting e o encoder TZBOT (mesma CAN) ficam **fora** desta etapa (não há ainda drive virtual para eles).
- Tudo aqui é didático e provisório até o `AMR` ser lido.

## O que fazer, na ordem
1. Aprovar este desenho.
2. Ler o `AMR` (somente leitura) para trocar IDs e PDOs provisórios pelos reais. Opções: o usuário abre o `AMR` no TIA, ou eu recupero uma **cópia** do `AMR.zap20` numa pasta nova (isso fecha o `Teste_CM_CAN` no TIA, que precisa ser salvo antes). O projeto `AMR` original nunca é alterado.
3. No `Teste_CM_CAN` (nunca no `AMR`): ampliar a faixa de I/O, adicionar os nós TL2 a TL4, configurar os PDOs e compilar.
4. Atualizar a ponte e a página para 4 drives e testar passo a passo, com registro.
