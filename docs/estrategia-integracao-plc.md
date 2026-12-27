# Estratégia de integração PLC ↔ bateria e dispositivos

Status: **Em revisão** (proposta; decisão do usuário pendente). Pedido em 27/12/2026: antes dos exercícios, definir a interação entre o PLC, a bateria e os principais dispositivos.

## Princípio (decisão proposta)
- **PLC (PLCSIM Advanced, `AMR_Test`)**: roda a lógica do projeto original. É quem decide.
- **Godot**: faz o papel da máquina. Escreve as entradas do PLC (retornos, bytes da bateria) e lê as saídas (contatores, STO, freios).
- **Um único modelo elétrico** para todas as abas: bateria → disjuntores → 24 V → dispositivos. Um defeito numa aba aparece nas outras.

## Sinais por dispositivo
| Dispositivo | Godot → PLC | PLC → Godot | Fonte |
|---|---|---|---|
| Bateria | %IB3999, %IB4000 a %IB4079 | %QB3999, %QB4000 a %QB4007 | `08-dados-energia-plc.md` |
| Disjuntores | I1.4 a I1.7, I2.0 a I2.2, I2.4, I5.0 a I5.3 | | idem |
| Carregador | retorno I2.5, presença I4.7 | comando Q1.1 (QA7) | idem |
| Drives TL1 a TL4 | já ligados (CM CAN) | já ligados | instruções 12 e 13 |
| Segurança | %I5000.x | %Q5010.x, %Q5020.x | `09-matriz-seguranca.md` |

## Fases
1. Modelo elétrico único no Godot, sem PLC: consumo baixa a carga, disjuntor desarmado derruba o dispositivo.
2. Bateria no PLC. Antes: ler a escala dos bytes no bloco de conversão do BMS.
3. Disjuntores e carregador no PLC: QA7 liga, retorno volta, a carga sobe.
4. Segurança no PLC. Testar antes o que o PLCSIM Advanced permite nas entradas F.
5. Exercícios.

## O que depende do usuário
Download do projeto de teste no TIA em cada fase (os blocos originais são copiados só no PC). O projeto `AMR` original não é alterado.
