# ESA — Marcos do projeto

Atualizar a cada mudança de estado. Primeira versão: **sem data definida** (resposta do usuário em 24/12/2026). Datas-alvo só serão definidas depois que o escopo da Fase 1 for validado (RoadMap, seção 17: "estimativas de prazo só depois de avaliar volume e qualidade dos arquivos").

| Marco | Critério de conclusão | Estado | Data |
|---|---|---|---|
| M0 — Contexto e repositório | pasta oficial, repositório privado, README e CLAUDE.md | **Concluído** | 24/12/2026 |
| M1 — Inventário técnico | arquivos, versões e lacunas registrados; 10 pendências respondidas ou justificadas | Em andamento (5 respondidas ou parciais, 5 abertas) | — |
| M2 — Ligação com o TIA Portal | leitura de blocos, tags e lógica pelo Claude | **Concluído** (somente leitura) | 24/12/2026 |
| M3 — Objetivos e escopo do MVP | persona, ciclo de ensino e ordem de construção aprovados | **Concluído** (decisões do usuário) | 24/12/2026 |
| M4 — Viabilidade do CAN no PLCSIM | teste de bancada em software registrado | Em andamento: hardware montado e compilado com 1 erro (modo do CM CAN); falta rodar no PLCSIM | — |
| M4b — Decisão sobre o plano B do CAN | usuário decide se o ESA simula os drives por fora | **Aberta** (usuário ainda não decidiu) | — |
| M4c — Drive virtual MOONS (plano B do CAN, ver M4b) | etapa 1: lógica + testes + tela (**Validada** em 25/12/2026); etapa 2: 4 drives; etapa 3: ligação ao PLCSIM Advanced | Etapa 1 **Validada** (usuário, 25/12/2026); etapa 2 (4 drives, 2D/3D) **Validada pelo usuário em 26/12/2026** (melhoria das vistas 2D e 3D fica para o futuro); etapa 3 em andamento: PLCSIM Advanced V8.0 Upd1 e instância `AMR_Test` em RUN; ponte parte 1 executada com sucesso na conexão e em %IB1/%IB2 (25/12/2026); %QB1 alterado no TIA foi lido e ecoado em %IB1; parte 2 (PLC → drive virtual, controlword/statusword) **Validada por teste registrado** em 25/12/2026 (0231, 0233, 0637 no PLCSIM Advanced); programa de partida do PLC (TL1) **Validado por teste registrado** (20:09); "sem resposta" também validado (20:17: página fechada → Erro 3, Estado 90, sw 0000); mapa real do AMR configurado no módulo CM CAN do projeto de teste em 26/12/2026 (compila sem erros; **Em revisão**, falta download pelo usuário); programa do PLC, ponte e página refeitos para o mapa real em 26/12/2026 (compila, 52 testes; **Em revisão**, sem teste com PLC); download feito pelo usuário e **partida e velocidade dos 4 drives (TL1–TL4) Validadas por teste registrado** em 26/12/2026; pendente: sem resposta e reset de falha no mapa novo, e fazer o programa retomar a partida sozinho se o drive sair de operação | —; programa v2 baixado e testado em 26/12/2026: erro 2 (falha de um drive), erro 3/4 (ponte fechada) e recuperação por ReconhecerFalha + nova partida **Validados por teste registrado**; limitação: ponte encerrada à força não é detectada (melhoria v3); v3 (contador de vida da ponte em %IB63, Erro 5) baixada e **Validada por teste registrado** em 26/12/2026: ponte morta à força para os 4 drives em ≤1 s; v4 (controle de ângulo da direção com encoders simulados) escrita e compilada em 26/12/2026, **Validado por teste registrado** em 26/12/2026 (ângulo ±30° e ±20° atingidos no PLCSIM, sem oscilar); parâmetros da malha estimados; modelo 3D real do AMR (GLB leve) na vista do chassi em 26/12/2026 (**Em revisão**, ver instrução 10); v5 (fins de curso da direção, erro 6 ao passar de ±90°) baixada e **Validada pelo usuário** em 26/12/2026; módulo de roda com o CAD real, rótulos e quadro de status na vista 3D aprovados |
| M5 — Matriz de rastreabilidade semente | tag EPLAN ↔ endereço ↔ BOM ↔ nó 3D da fatia 1 | Em andamento: rascunho em `07-matriz-rastreabilidade.md` (Em revisão) | — |
| M6 — Projeto-modelo didático (fatia 1) | projeto TIA derivado do SL250905, sem blocos proprietários indevidos | A fazer | — |
| M7 — SRS | requisitos verificáveis com critério de aceite | A fazer | — |
| M8 — Protótipo 3D | AMR do GLB com árvore de sistemas e seleção | A fazer | — |
| M9 — Ponte PLC ↔ ESA | PLC simulado comanda o AMR em 3D | A fazer | — |

Ordem de construção do AMR completo: tração e direção, energia, segurança didática, elevação, navegação, diagnóstico (transversal). Ver `docs/00-objetivos-revisados.md`, seção 6.

**Decisão de 26/12/2026 (vale para M6 e seguintes):** a lógica de movimento segue os blocos do projeto TIA original do AMR, copiados só no PC do usuário; nada de bloco proprietário no GitHub.

**26/12/2026:** AMR inteiro comandado pelo PLC com a lógica original (reta, caranguejo, curva, giro no lugar), testado no simulador.

## Pendências do movimento (26/12/2026)
- Aviso 70B1_0300: causa identificada no bloco original (só sinaliza; dispara com giro acima de cerca de 2,3 °/s). Por ora fica como no original (escolha da coordenação, pode ser revista pelo usuário). Em revisão.
- Fim de curso com o programa novo: erro 6 nos 4 drives. Validado (teste no simulador).
- Prints da lógica para o treinamento: 7 capturas no PC do usuário, citadas no tutorial. Validado (usuário).

**Decisão de 26/12/2026:** plataforma do ESA é o **Godot**, com meta de experiência no estilo Factory IO focada em AMR e recursos de aprendizagem. O protótipo web (three.js) e a ponte continuam como referência.

**26/12/2026 (Godot):** painel no Godot comanda o PLC simulado (teste no simulador). Faltam vistas 2D, status completo, editor de piso e exercícios. Ver `instrucoes/13-simulador-no-godot.md`.

**Escopo em duas fases (decisão do usuário, 26/12/2026):** 1) o AMR, com sua estrutura interna e programação (foco atual); 2) cenário de Fleetmanager com outros dispositivos. O editor de piso e as estações ficam para depois da estrutura do AMR.

**27/12/2026 (Godot, interface):** a tela do Godot repete a página web (painéis, veículo 2D, Vista 3D com legendas, gráficos, parâmetros, registro). Em revisão. Corrigido em 27/12/2026: o erro 6 no mover de lado vinha da troca de I/O do Godot (HTTPRequest ~90 ms; agora ~34 ms com TCP sem atraso) e o caranguejo passou a parar em 90,0°. Falha injetada: o PLC não envia 0080 ao drive; a ordem é Reset 0080 no drive, Reconhecer falha, Ligar (igual à página). Falta conferência do usuário.

**27/12/2026 (Godot, vista 3D):** corpo transparente com contorno do chassi, módulos de tração e direção com acabamento das fotos e faixa nas rodas aprovado pelo usuário e levado para `main`.

**27/12/2026 (Godot, ficha da peça):** nas vistas 3D (chassi em "Corpo transparente" e módulo) passar o mouse destaca motor de tração, motor de direção, encoder BS, fins de curso BG e roda; clicar abre a ficha com tag, drive, endereços, cabos, origem e status de cada campo, copiados só da matriz 07. Arrastar e zoom não abrem ficha. Aprovado pelo usuário em 27/12/2026 (Validado como funcionalidade). Continua valendo: a identificação da peça no 3D é leitura visual (hipótese) e a matriz 07 ainda é rascunho em revisão.

**27/12/2026 (Energia, PLC):** levantadas as tags e blocos de energia da cópia do projeto (bateria por CAN transparente, disjuntores FC, contator de carga, hibernação). Em revisão; falta ler a conversão do BMS e fechar nomes de QA7 e do disjuntor eletrônico (`docs/08-dados-energia-plc.md`).

**27/12/2026 (Godot, aba Energia):** aba "Energia" simulada ao lado do Drive virtual (árvore, diagrama unifilar, ficha, o que o PLC lê, 24 V, bateria simulada, exercício de defeito). Em revisão; sem PLC. Falta conferir QA4 (comando), escala do BMS e retornos FC6 a FC14 (`docs/instrucoes/14-aba-energia-no-godot.md`).

**27/12/2026 (Godot, aba Segurança):** aba simulada com emergência, scanners, bypass SF6, F-DI/F-DQ e STO de TL1 a TL8, só didática (não valida segurança); regras de ensino marcadas como hipótese. Em revisão; divergências em `docs/09-matriz-seguranca.md`. O cabeçalho agora mostra o nome da aba ativa.

**27/12/2026 (Godot, aba Elevação):** 4 cantos (TL5 a TL8, MA3 a MA6) com disjuntor, STO, drive, freio e sensores, exercício com 16 defeitos. Em revisão; lacunas em `docs/10-matriz-elevacao.md`.

**27/12/2026 (elevação com a lógica original):** FB - Lift e dependências copiados do AMR para o Teste_CM_CAN (compila; sem download) e aba CAN 2 ligável ao PLC pela ponte, nos dois sentidos. Regra permanente do usuário registrada em CLAUDE.md. Em revisão; pendentes o módulo CM CAN da elevação no Teste e o teste no PLCSIM (`docs/instrucoes/22-elevacao-blocos-originais-e-ligacao-plc.md`).

**27/12/2026 (elevação nos dois sentidos):** a mesa sobe e desce no PLCSIM `AMR_Test` pelo FB - Lift original, comandada pelo TIA, depois de corrigir a polaridade do home no ESA. Em revisão até o usuário confirmar no Godot.

**30/12/2026 (ESA Academy):** marcos A1 a A6 definidos em `docs/academy/Regras_ESA_Academy.md`, seção 10. A1 aprovado pelo usuário em 30/12/2026 ("Creio que já temos como dar início ao projeto"). Em andamento: A2 (guia do padrão) e A3 (blocos originais de tração e direção).

**30/12/2026 (A3, tração e direção):** tração para frente comandada pelo TIA com o FB - System original: **Validado** (o usuário viu as rodas e o AMR andarem no Godot, "sim eu vi", 21:35, repassado pela coordenação). Direção (Left/Right a -90°) e ré (Backward): medidos no PLCSIM, **Em revisão** até confirmação visual do usuário. Causa da rampa travada: encoder de direção do Godot com zero errado, corrigido (raw 0).

**30/12/2026 (A3, direção e ré):** Left/Right (rodas a -90°) e Backward comandados pelo TIA com os blocos originais: **Validado** pelo usuário ("sim eu vi", 22:10 Brasília, ao ver os três no 3D do Godot). Pendentes: fins de curso da direção, RotateLeft/RotateRight.


**30/12/2026 (A3, giro e fins de curso da direção):** RotateLeft/RotateRight comandados pelo TIA e fins de curso virtuais BG1 a BG4 do Godot: **Validado** pelo usuário ("vi gira e acender os fim de curso", 22:21 Brasília). Ressalva: o ângulo de acionamento dos fins de curso (92°) continua **Hipótese**. Pendente: lição piloto.


**30/12/2026 (A2, guia do padrão de programação):** guia **aprovado pelo usuário** ("aprovado", 22:40 Brasília). Arquivo local, fora do git: `D:\! Selettra IA\ESA Academy\01_Padrao_de_programacao\Guia_do_padrao_de_programacao.md`. Próximo: lição piloto (L01, tração e direção).


**30/12/2026 (A4, lição piloto L01):** iniciada. Primeira versão em `D:\! Selettra IA\ESA Academy\02_Licoes\L01_Tracao_e_direcao` (tutorial.html, especificação, fontes, testes, gabarito do instrutor), **Em revisão**. Critério do marco (uma pessoa da equipe faz sozinha) ainda não cumprido. Faltam: projeto do aluno com blocos vazios, compilar e testar a solução de referência, prints do TIA, corretor (A5).


**30/12/2026 (A4, L01):** T7 e T8 do gabarito passaram parcialmente no PLCSIM; clareza do tutorial aprovada pelo usuário; versão LAD compilada (não testada). Segue **Em revisão**. Próximo: A5 (correção automática); ver docs/checkpoints/2026-12-31.md.

**30/12/2026 (A5, correção automática):** iniciado, v0.1 Em revisão. Script em `bridge/academia/` (e na pasta da lição). Rodado no gabarito: 7 passou, 0 falhou, 5 não executados. Falta provar a reprovação com o bloco vazio e as variantes E1 a E5.

**31/12/2026 00:12 (checkpoint A4/A5):** corretor aprova gabarito SCL e LAD (A1 a A5, B1 a B5) e reprova o bloco vazio; falta E1 a E5 e aluno real. Ver docs/checkpoints/2026-12-31.md. Segue Em revisão.
**31/12/2026 (A5):** corretor v0.2 prova a reprovação do vazio e das variantes E1 a E5 e aprova o gabarito SCL e LAD. Segue Em revisão (falta aluno real).
**31/12/2026 (A5):** corretor v0.3 provado em vazio, SCL, LAD e variantes E1 a E5. Segue Em revisão (falta aluno real).
**31/12/2026 (A5):** L01 construída do zero só pelo tutorial (ensaio) e aprovada pelo corretor v0.3. Em revisão (falta aluno humano).
**31/12/2026 (A5):** L01 feita de ponta a ponta como aluno (ensaio); 2.1 suspenso; Em revisão.
**31/12/2026 12:00 (L02):** causa da falha de partida da elevação provada (watchdog do CIA402 x latência do Godot); projetos L02 do aluno/gabarito compilados. Elevação segue Em revisão (falta confirmação visual).

**31/12/2026 13:25 (elevação validada):** o usuário confirmou no 3D a mesa subindo e descendo comandada pelo TIA, com o FB - Lift original no PLCSIM. **Validado** para o movimento entre 40 e 160 mm. Curso por volta (7/24), topo de 168 mm, gabarito e exercícios da lição 2 seguem sem validação.

**31/12/2026 17:05:** página "Sensores e E/S" do Godot aceita pelo usuário (layout). Lição 3: levantamento da direção feito, exercícios a criar.

**01/01/2027 — L03 (fins de curso da direção):** gabarito 7/7, aluno vazio 1/7 e falha 2.1 (4/7) em SCL, e gabarito LAD 7/7 e aluno vazio LAD 1/7, provados no PLCSIM pelo corretor (**Validado por teste registrado**); prints do TIA do `sys - Steer` feitos (fora do git); aluno real, prints de download e tabela de teste pendentes (**Em revisão**).
**01/01/2027 — L03 (elevação, leitura do home BG11 a BG14):** gabarito SCL 7/7, falha do canto trocado 4/7 e aluno vazio SCL 0/7 provados no PLCSIM pelo corretor (**Validado por teste registrado**); gabarito LAD 7/7 e aluno vazio LAD 0/7 também provados (o corretor não distingue SCL de LAD), tudo **Validado por teste registrado**; aluno real, prints de download/tabela e versão LAD da falha pendentes (**Em revisão**); BG10 e BG15 a BG18 sem leitura no TIA (não confirmado), fora das lições.
**01/01/2027 — Godot, aba "Diagrama de blocos" (M4, prévia do módulo):** implementada como aba nova, sem mudar as atuais; estados vêm dos drives (PLC de teste quando a ponte está ligada, senão simulado) e blocos sem sinal ficam apagados; BG1/BG3 conferidos no programa (direita). **Em revisão** até o usuário ver na janela dele. Ver `docs/instrucoes/25-aba-diagrama-de-blocos-godot.md`.
**01/01/2027 — M4 (roda completa e cinemática):** levantamento só leitura feito e proposta de lições L04A a L04E escrita (aguarda aprovação do usuário). Aba "Diagrama de blocos" do Godot criada como referência visual (Em revisão). Nenhum projeto TIA criado.

**02/01/2027 — M4, L04B (seis movimentos):** lição escrita e provada no PLCSIM com os três projetos (gabarito 12/12, aluno vazio 5/12, falha do sinal de ré 10/12). **Em revisão** até o usuário aprovar. Restam L04A, L04C, L04D e L04E (aguardam aprovação da lista) e a confirmação de esquerda = +y e anti-horário = +a.

**02/01/2027 — M4, L04A (velocidade da roda):** lição escrita e provada no PLCSIM (gabarito 8/8, aluno vazio 2/8). **Em revisão** até o usuário aprovar. M4 já tem L04A e L04B provadas; restam L04C, L04D e L04E e a confirmação de esquerda = +y e anti-horário = +a.

**02/01/2027 — M4, L04C (roda completa, Ler):** tutorial com as duas imagens, 10 perguntas e gabarito do instrutor escritos (sem PLC). **Em revisão** até o usuário aprovar. M4 tem L04A, L04B (provadas no PLCSIM) e L04C (material); restam L04D e L04E (aguardam aprovação) e a confirmação de esquerda = +y e anti-horário = +a.

**02/01/2027 — M4 (roda completa e cinemática):** cinco lições escritas; L04A (8/8, vazio 2/8), L04B (12/12, vazio 5/12, falha 10/12), L04D (falha 7/8, só C7) e L04E (8/8, vazio 1/8) provadas no PLCSIM; L04C (Ler) escrita sem PLC. **Em revisão** até o usuário aprovar. Resta confirmar no físico esquerda = +y e anti-horário = +a.

**02/01/2027 — Lição 1 ensaiada e material do aluno arrumado:** Parte A do ensaio passa no corretor (ensaio feito pelo autor, não vale como aluno real); corretor e material do instrutor fora da pasta do aluno nas lições 1 a 4. **Em revisão**.
