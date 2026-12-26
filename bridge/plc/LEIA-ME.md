> **Substituído em 26/12/2026** por `Drives_Real.scl` (mapa real, 4 drives; ver `docs/instrucoes/07-carga-programa-real-e-teste.md`). O texto abaixo descreve o programa antigo de 1 drive.

# Programa de partida do TL1 no PLC (projeto de teste Teste_CM_CAN)

Status: **Em revisão** (25/12/2026). Importado e compilado no `Software PLC_2` (0 erros, 0 avisos). **Ainda não baixado na `AMR_Test`**: o download pelo Openness é bloqueado em CPU de segurança ("Loading or overloading fail-safe data in Openness is not permitted"); o download é feito pelo usuário no TIA.

- `Partida_TL1.scl`: `DB_Partida_TL1` (comandos Iniciar, Parar, ReconhecerFalha; Estado, Erro, ControlWord, StatusWord) e `FC_Partida_TL1` (máquina de passos CiA 402).
- `Main.s7dcl`: o OB `Main` passa a chamar `FC_Partida_TL1` a cada ciclo (a versão original, vazia, está em `export_main_original/` no PC).
- Passos: 0 parado (0000) → 10 envia 0006 e espera 0231 → 20 envia 0007 e espera 0233 → 30 envia 000F e espera 0237/0637 (máscara 006F) → 40 operando. Erro 1 tempo esgotado (3 s), 2 drive em falha, 3 sem resposta (statusword 0000).
- Mapa: controlword em %QB1 (byte baixo) e %QB2 (byte alto); statusword em %IB1 (baixo) e %IB2 (alto). Só o TL1; o mapa dos 4 drives espera aprovação.
- Só o `Teste_CM_CAN` foi alterado; o projeto `AMR` não foi tocado.
