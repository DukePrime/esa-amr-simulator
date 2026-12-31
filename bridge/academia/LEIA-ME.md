# Corretor da L01 (ESA Academy) — v0.1, Em revisão

Script `corrigir_L01.ps1` (e `EXECUTAR-corretor.bat`): aplica os critérios do tutorial da L01 na instância PLCSIM Advanced `AMR_Test`, lendo e escrevendo **só** o `DB_Aluno_Teste` (interface de teste do ESA). Não baixa nada, não cria/para instâncias e não escreve nos comandos do AMR.
Saída: PASSOU / FALHOU (com causa provável) / NAO EXECUTADO (pré-condição ausente e o que fazer). Relatório em `evidencias\corretor_<data>.txt` (fora do git).

Pré-condições para não ficar "NAO EXECUTADO": tração A2 a A4 exigem o drive em SW 0637 (TIA, Watch table_2: Mode.Manual e Forward em TRUE); A5 exige "Drive em falha" no Godot; B4 exige um fim de curso acionado (Godot, Testar fim de curso).
Uso: aluno baixa seu bloco no PLC (download feito pelo próprio aluno), depois executa o `.bat`.

Status: rodado contra o gabarito (31/12/2026): 7 passou, 0 falhou, 5 não executados. Reprovação provada só no papel (valores medidos do bloco vazio falhariam em A2a e B3); falta rodar de fato com o vazio e com as variantes E1 a E5 (cada uma exige download do usuário).
