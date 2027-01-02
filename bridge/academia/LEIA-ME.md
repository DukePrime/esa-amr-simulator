# Corretor da L01 (ESA Academy) — v0.4, Em revisão

Script `corrigir_L01.ps1` (e `EXECUTAR-corretor.bat`): aplica os critérios do tutorial da L01 na instância PLCSIM Advanced `AMR_Test`, lendo e escrevendo **só** o `DB_Aluno_Teste` (interface de teste do ESA) e, como sentinela, as saídas dos DBs de instância do aluno. Não baixa nada, não cria/para instâncias e não escreve nos comandos do AMR.
Saída: PASSOU / FALHOU (com causa provável) / NAO EXECUTADO (pré-condição ausente e o que fazer), **com resumo separado por Parte A (tração) e Parte B (direção)**. Relatório em `02_Licoes\L01_Tracao_e_direcao\evidencias\corretor_<data>.txt` (fora do git).

Local na máquina do projeto (fora do git): `ESA Academy\04_Simulador\corretor_L01\`. O material do instrutor (gabarito, `ensaio_variantes.ps1`, testes) fica em `ESA Academy\05_Instrutor\L01_Tracao_e_direcao\`, fora da pasta que o aluno abre.

Pré-condições para não ficar "NAO EXECUTADO": tração A2 a A4 exigem o drive em SW 0637 (TIA, Watch table_2: Mode.Manual e Forward em TRUE); A5 exige "Drive em falha" no Godot; B4 exige um fim de curso acionado (Godot, Testar fim de curso).
Uso: aluno baixa seu bloco no PLC (download feito pelo próprio aluno), depois executa o `.bat`.

Status (Em revisão): v0.3 provado em 31/12/2026 (gabarito SCL e LAD passam; vazio e variantes E1 a E5 reprovam). v0.4 (02/01/2027) só muda o resumo por parte e os caminhos; rodado contra o ensaio de aluno: Parte A passa A1 a A5.
