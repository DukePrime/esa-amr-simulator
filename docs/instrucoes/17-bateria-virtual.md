# 17 · Bateria virtual (BMS) no simulador Godot

**Status: Em revisão, NÃO VALIDADA.** 27/12/2026. Escalas: `docs/08-dados-energia-plc.md` (seção "Escala e unidade dos bytes do BMS").

- **Núcleo:** `nucleo/bateria_virtual.gd` (`BateriaVirtual`) monta 81 bytes (`[0]` = `%IB3999`, `[1..80]` = `%IB4000..%IB4079`) com a escala dos comentários do bloco de conversão, decodifica de volta e guarda os 8 bytes que o PLC escreveria em `%QB4000..4007` (função não nomeada na UDT: só guardados).
- **Tela:** aba Energia, bloco "Bateria virtual": SOC, tensão, corrente (negativa = carga), temperatura, falha (lista de categorias) e os primeiros bytes em hexadecimal. A corrente vem do estado dos contatores da aba (carregador QA7 fechado = carga; QA4 e QB1 = descarga).
- **Hipóteses/decisões do ESA (não validadas):** 80 bytes em `%IB4000`; 16 células; curva de tensão por SOC; bit exato dos bytes de falha; byte `%IB3999` fixo em 0.
- **Testes:** `t_bateria_virtual_bytes` e `t_bateria_virtual_falhas_e_saidas` (66/66).
- **Não feito:** ligação ao PLC/ponte e ao projeto `Teste_CM_CAN` (aguarda confirmação do usuário).
