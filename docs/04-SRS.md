# ESA — Especificação de Requisitos de Software (SRS)

Versão: **0.3 (rascunho para revisão)** · Data: 26/12/2026 (0.2 em 25/12, 0.1 em 24/12/2026) · Marco: M7 (ver `MARCOS.md`)
Status: **Em revisão.** Nada aqui vira "Validado" sem confirmação do usuário (regra do `CLAUDE.md`).

## Como ler este documento

Cada item tem uma **origem** e um **estado**:

| Marca | Significado |
|---|---|
| **[D]** Decisão | dita pelo usuário (fonte: `00-objetivos-revisados.md`) |
| **[E]** Evidência | lida nos arquivos reais (PDF elétrico, TIA, EDS, 3D); a fonte vem citada |
| **[P]** Proposta | inferência do Claude, **precisa de aprovação** |
| **[A]** Em aberto | depende de teste ou de resposta que ainda não existe; **não tratar como decidido** |

Os requisitos usam as palavras **deve** (obrigatório na versão indicada) e **pode** (opcional). Cada requisito tem um critério de aceite verificável. Os IDs `ESA-REQ-3D-001 a 009` do documento mestre (seção 24) continuam valendo e são herdados aqui.

---

## 1. Introdução

### 1.1 Finalidade
Definir o que o ESA deve fazer, para quem, e como se verifica que fez. O SRS fecha a Fase 2 do plano (RoadMap seção 17) e alimenta o modelo de dados (Fase 3) e o protótipo (Fase 4).

### 1.2 Produto
ESA (Engineering Simulator for AMRs): plataforma de engenharia, simulação 3D e formação em robótica móvel industrial, baseada em um AMR real. O diferencial é o aluno ver **como uma alteração, condição ou falha em um componente afeta o comportamento do equipamento** (RoadMap seção 1).

### 1.3 Referência de engenharia
AMR **SL250905 (MD1500)**, projeto elétrico E250905.AGV.001 R1V3, CPU 1515SP PC2 F, TIA Portal V20 **[E]**. É o único alvo; o projeto-modelo do aluno **deriva** dele **[D]**.

### 1.4 Documentos relacionados
`roadmap/ESA_Projeto_…_v1.1.md` (mestre) · `00-objetivos-revisados.md` (decisões mais novas; **prevalece sobre o mestre onde divergem**) · `01-inventario.md` · `02-navegacao-modos.md` · `03-drives-moons-eds.md` · `CRONOLOGIA.md` · `MARCOS.md`.

### 1.5 Definições
AMR: robô móvel autônomo. MC: Master Control (gerenciador de frota). STO: Safe Torque Off. PDO/NMT/EDS: objetos e arquivo de descrição do CANopen. PLCSIM / PLCSIM Advanced: simuladores de CLP da Siemens. UDT: tipo de dado do TIA.

---

## 2. Visão geral

### 2.1 Usuário-alvo **[D]**
O **engenheiro de automação**: programa no TIA Portal e **vê o AMR reagir no simulador**. Aprende a estrutura padrão de programação do projeto. O instrutor é usuário secundário **[P]** (acompanha e avalia).

### 2.2 Ciclo de ensino **[D/P]**
1. O aluno abre o projeto-modelo no TIA Portal.
2. Carrega no PLC simulado.
3. O ESA lê as saídas do PLC, move o AMR em 3D e **devolve** sensores, encoders e feedbacks.
4. O aluno observa AMR, sinais e alarmes, corrige a lógica e repete.
5. O ESA verifica critérios de aceite do exercício e registra o resultado.

### 2.3 Ambiente do aluno **[D]**
O aluno usa o **TIA Portal e o PLCSIM do próprio computador**, com licença própria. O ESA **não distribui software Siemens**.

### 2.4 Escopo final e escopo da v1
- **Escopo final [D]:** AMR **completo** (não só um exercício). A ordem das fatias é de entrega, não de escopo.
- **Escopo da primeira versão (v1) [D]:** **começar só com tração e direção** (fatia 1), do programa no TIA até o AMR reagir na tela, no ciclo programar → simular → observar. Decisão do usuário em 25/12/2026. O restante dos requisitos segue como proposta, sem aprovação. A **arquitetura** (seção 5) cobre o AMR completo desde o início; só o **conteúdo** entra por fatias (seção 8).
- **Data da v1: não existe [A]** (resposta do usuário, 24/12/2026). Não definir prazo antes de validar este escopo (RoadMap seção 17).

### 2.4.1 Revisão de escopo de 26/12/2026 (ESA parecido com o Factory I/O) **[D + P]**

**Decisão do usuário (26/12/2026, texto literal):** "No escopo deveria ser algo parecido com o Factory IO com as funcionalidades a mais para aprendizagem."

**Leitura (minha, a confirmar):** o ESA é um **ambiente 3D de simulação ligado ao PLC do aluno**, no estilo do Factory I/O: o aluno programa o CLP no TIA e o mundo virtual (aqui, o AMR) responde por sensores e atuadores virtuais. O ESA acrescenta o que o Factory I/O não tem para este caso: o AMR real do SL250905, o CAN, a rastreabilidade componente a circuito a tag, falhas de diagnóstico e exercícios com critério de aceite.

**O que o SRS já cobria e continua valendo:** ciclo programar → simular → observar (§2.2); modo integrado como núcleo (RF-PLC); sensores e atuadores virtuais respondendo no endereço que o PLC espera (RF-PLC-02, 03); fatia 1 tração e direção (decisão de 25/12); falhas injetáveis (RF-DIA); exercícios com critério (RF-ENS).

**O que muda ou fica mais forte:**

| Tema | SRS v0.2 | Com o escopo estilo Factory I/O |
|---|---|---|
| Papel do ESA | simulador do AMR **mais** base de rastreabilidade e diagnóstico | **ambiente de simulação 3D conectado ao PLC** vem em primeiro lugar; rastreabilidade e diagnóstico são recursos de aprendizagem em cima dele |
| Interação | o aluno observa e injeta falhas | o aluno **opera o mundo virtual** (acionar botões, joystick, seletoras, forçar sensores) como num painel de simulação, **com o PLC no controle** |
| Cenas | um AMR, sem cenário | **cenas** com piso, o AMR e, mais adiante, elementos do entorno (estação, carregador, obstáculos, fio no piso); **a lista de cenas é dúvida aberta** |
| Conexão com o PLC | uma ponte para o PLCSIM Advanced | **configuração de ligação** (tabela de sinais ↔ endereços) visível e editável, como o "Drivers" do Factory I/O; mais de um tipo de driver é opcional |
| Controle da simulação | relógio (RF-PLC-08) | botões **Executar / Pausar / Passo / Reiniciar** ao estilo Factory I/O, também para o 3D |
| Aprendizagem | exercícios e critérios | igual, **mais** modos guiados (demonstração, laboratório, desafio, RoadMap 14) já na v1 ou depois: **dúvida aberta** |
| Fidelidade | funcional | funcional continua; **movimento do AMR no piso** (odometria simples) passa a importar para a cena |
| Elevação, navegação, MC, energia, segurança | fatias 2 a 6 | **sem mudança** de ordem; a v1 segue só com tração e direção |

**Novos requisitos propostos [P], todos para a v1 salvo indicação:**

| ID | Requisito | Critério de aceite |
|---|---|---|
| RF-CEN-01 | O ESA **deve** ter uma **cena 3D** com piso e o AMR, onde o movimento comandado pelo PLC aparece em tempo de simulação | AMR percorre o piso conforme velocidade e ângulo vindos do PLC (reta, caranguejo, curva e giro no lugar já testados na ponte, 26/12) |
| RF-CEN-02 | O aluno **deve** poder **acionar controles virtuais** (joystick, seletora manual/automático, botões de reset e de partida, fins de curso, disjuntores) | Acionar o controle muda a entrada do PLC no endereço correto |
| RF-CEN-03 | **Deve** haver uma **tela de ligação** com a tabela sinal ↔ endereço ↔ origem (ESA ou PLC), com estado da conexão | A tela lista todos os sinais da fatia 1 e mostra o valor atual |
| RF-CEN-04 | **Deve** haver controle **Executar / Pausar / Passo / Reiniciar** da simulação | Pausar congela o 3D e a escrita nas entradas do PLC; Reiniciar volta ao estado inicial |
| RF-CEN-05 | **Pode** haver **mais de uma cena** (ex.: pista com fio no piso, estação, esteiras, outros robôs, Fleet Manager) | **Fase 2**; detalhar ao fim da Fase 1 |
| RF-CEN-06 | Os **recursos de aprendizagem** (ficha do componente, rastreio a circuito e tag, selo de origem do dado, falhas, critérios) **devem** estar disponíveis dentro da cena, sem trocar de programa | Selecionar uma roda na cena abre ficha, circuito, tag e falhas dela |

**Comparação com o Factory I/O (levantada na conversa do drive virtual, a partir de docs.factoryio.com; não reverificada aqui):** o Factory I/O tem editor de cenas, drivers de PLC, painel de tags e injeção de falhas. O ESA já tem ligação com o PLC, AMR em 3D e algumas falhas. **Faltam** editor de cenários e painel de tags (este último coberto por RF-CEN-03). Diferenciais **sugeridos, ainda não confirmados pelo usuário [P]:** exercícios guiados, diagnóstico ligado ao elétrico e ao TIA, avaliação do aluno. O **editor de cenários** não está nos requisitos: é a dúvida 2 abaixo.

**Decisão do usuário, 27/12/2026 (duas vertentes) [D]:** "Ideia é ter 2 vertentes: uma para o AMR, onde vamos abordar a estrutura e programação do AMR. A outra (2ª fase) é, com o AMR todo estruturado, simular um cenário de Fleet Manager com interação com outro dispositivo (esteiras, robôs etc.). Importante: o foco inicial é no AMR e na estrutura interna, como já foi evidenciado no Roadmap."

- **Fase 1 (foco inicial):** o AMR e sua estrutura interna: estrutura e programação. A v1 é a fatia tração e direção.
- **Fase 2:** com o AMR completo, **cenário de Fleet Manager** com outros dispositivos (esteiras, robôs etc.). Requisitos de cenário com outros dispositivos e de Fleet Manager/MC ficam **fora da v1**; só se detalham ao fim da Fase 1.
- **Efeito:** a dúvida 1 abaixo está respondida (começa só com o AMR; outras máquinas entram na Fase 2). Para a dúvida 2, **leitura minha [P]:** cenas com outros dispositivos e o editor de cenários ficam na Fase 2; na v1 basta piso e AMR. Falta o usuário confirmar. RF-CEN-05 passa a ser Fase 2.

**Decisão do usuário, 27/12/2026 (simuladores por sistema) [D]:** "vamos criar, mas vai ter um papel diferente: vai ter a mesma função do Drive virtual MOONS, a diferença é que vai abordar outros temas": **Energia** (bateria, disjuntores, fontes), **Segurança** (controlador, scanners, emergência) e **navegação, automação, IHM, elevação e comunicação** (este último grupo com pergunta de viabilidade, respondida na conversa do simulador no Godot, não aqui).

- **Efeito:** além do drive virtual de tração e direção, cada sistema do AMR terá um **dispositivo virtual próprio**, com a mesma função do drive virtual (responder ao PLC como o equipamento real, com falhas e leitura no 3D). Isso confirma a ordem das fatias 2 a 5 (§8) e cobre RF-DEV para esses sistemas.
- **Em aberto [A]:** se esses simuladores entram **na v1** ou numa versão seguinte da Fase 1. O usuário não disse. Até lá, a v1 segue **só tração e direção** (decisão de 25/12) e os demais são **FUT**.
- **Viabilidade** de navegação, automação, IHM, elevação e comunicação: não avaliada neste SRS; depende de levantamento por sistema (ex.: IHM e navegação têm bloqueios de licença e de blocos Siemens, R-03).

**Dúvidas que só o Nagabe pode resolver:**

1. ~~**Referência**~~ **Respondida (27/12/2026):** começa só com o AMR do SL250905; outros dispositivos e Fleet Manager na Fase 2.
2. **Cenas da v1:** leitura minha é piso e AMR, com o resto na Fase 2. **A confirmar.**
3. **Modos de aprendizagem:** a v1 tem só **laboratório** (programar e observar) ou também **demonstração** e **desafio** com pontuação?
4. **Instrutor:** gestão de turma, relatórios e exercícios cadastrados entram na v1 ou ficam depois?
5. **Quem usa:** o aluno programa em **um PLC próprio** (TIA e PLCSIM Advanced dele). Isso exige a **licença do Advanced para cada aluno**. Confirma que é esse o modelo, ou o ESA deve também rodar **sem PLC** (modo autônomo, RF-PLC-07) na v1?
6. **Plataforma:** **desktop Windows** ou **web**? O Factory I/O é desktop Windows. Decide RNF-08 e a escolha de tecnologia (RA-06).
7. **Nome e identidade:** o ESA deve parecer Factory I/O na interface (menus, paleta de peças) ou ter identidade própria?
8. **Edição e distribuição:** o aluno recebe o projeto-modelo do TIA derivado do SL250905. A decisão de 26/12/2026 diz que os blocos originais ficam **só no PC do usuário**, fora do GitHub. Como o aluno os recebe, então? **Aberto (jurídico e de distribuição).**

### 2.5 Fora de escopo **[E/D]**
- Substituir TIA Portal, PLCSIM ou produtos SIMOVE.
- Certificar PL/SIL ou validar função de segurança (RoadMap seção 16). Safety é **didática**.
- Substituir comissionamento ou testes em equipamento real.
- Garantir equivalência dinâmica/física sem ensaios (RoadMap 11.2).
- Gerenciar frota produtiva real.
- Distribuir blocos Siemens (LSimoveC, ANS+, FB1515) sem confirmar a licença (ver R-03).

### 2.6 Premissas e dependências
| # | Premissa | Estado |
|---|---|---|
| PR-1 | O aluno tem TIA Portal V20 e PLCSIM | **[D]** |
| PR-2 | O aluno tem **PLCSIM Advanced**, a ponte principal do ESA com o PLC | **[E] no PC do usuário:** a ponte roda com o **PLCSIM Advanced V8.0 Upd1** (instância `AMR_Test` em RUN, 25 e 26/12/2026; ver `MARCOS.md` M4c). **[A] para o aluno:** a licença do aluno segue sem confirmação |
| PR-3 | O módulo CM CAN funciona no PLCSIM | **[E] parcial (25/12/2026):** no PLCSIM V20 comum, os bytes de comando e status do módulo passam nos dois sentidos, mas a **rede CANopen não é simulada** (ver R-01 e `KF002_erro_compilacao.md`) |
| PR-4 | Direitos sobre o código do SL250905 | **[D]** o usuário declara autorização incondicional; **não há documento** no repositório. Registrar a fonte antes de distribuir |
| PR-5 | Tecnologia de implementação | **[D] motor 3D: Godot** (usuário, 26/12/2026: "vou escolher o Godot"; comparou three.js, Godot e Unity). **[A]** linguagem dentro do Godot (GDScript ou C#), OPC UA e SQLite seguem candidatos |

---

## 3. Perfil de uso e casos de uso

| ID | Caso de uso | Ator | Fatia |
|---|---|---|---|
| UC-01 | Explorar o AMR em 3D e abrir a ficha do componente | Aluno | v1 |
| UC-02 | Seguir um componente até circuito, I/O, tag e bloco PLC | Aluno | v1 |
| UC-03 | Programar o projeto-modelo no TIA e ver o AMR responder | Aluno | v1 |
| UC-04 | Configurar o CAN (CM CAN, DB de configuração, NMT, PDO) e ver o efeito | Aluno | v1 **[D]** |
| UC-05 | Provocar e diagnosticar uma falha | Aluno | v1 (1 falha) |
| UC-06 | Concluir um exercício e ver o resultado dos critérios | Aluno | v1 |
| UC-07 | Cadastrar exercício, critérios e falhas; ver resultados da turma | Instrutor | pós-v1 **[P]** |
| UC-08 | Usar o AMR sem PLC externo (modo autônomo) para demonstração | Aluno / Instrutor | pós-v1 **[P]** |

---

## 4. Requisitos funcionais

Prioridade: **V1** = obrigatório na primeira versão; **FUT** = fatia posterior (arquitetura já prevê). Todos os requisitos estão em estado **[P]** até o usuário aprovar, salvo onde indicado.

### 4.1 Modelo de dados e rastreabilidade (RF-DAD)

| ID | Requisito | Critério de aceite | Prior. |
|---|---|---|---|
| RF-DAD-01 | O ESA **deve** manter **uma entidade única por componente** (ID) ligada a: 3D, circuito, terminais, I/O, tag, bloco PLC, comportamento simulado, alarme e exercício (RoadMap 24.1) **[E]** | Para cada componente da fatia 1, as 9 ligações existem ou estão marcadas "não mapeado" com motivo | V1 |
| RF-DAD-02 | **Deve** importar tags e endereços do projeto TIA, usando o identificador EPLAN presente no nome da tag (`-BG15:4`, `-TL1:STO.4`) como chave **[E]** (`01-inventario.md` §13) | Matriz semente da fatia 1 gerada por regra, sem cadastro manual de tag | V1 |
| RF-DAD-03 | **Deve** manter tabela de-para **3D ↔ tag elétrica**, porque os nomes do GLB não usam tags elétricas **[E]** (`01-inventario.md` §9) | Todo componente da fatia 1 selecionável no 3D resolve para sua tag ou aparece como "sem vínculo" | V1 |
| RF-DAD-04 | **Deve** registrar a **origem de cada dado** e exibi-la: *real* (lido dos arquivos), *simulado* ou *não validado* (RoadMap 24 ESA-REQ-3D-009) | Todo campo exibido tem selo de origem; dado sem fonte não é exibido como fato | V1 |
| RF-DAD-05 | **Deve** preservar o texto original dos comentários de tag, inclusive erros de digitação (`FEEDBACL`, `ELVAÇÃO`), e guardar o texto normalizado separado **[E]** | Os dois textos existem; a tela usa o normalizado e mostra o original sob demanda | V1 |
| RF-DAD-06 | **Deve** exportar e importar o projeto e a configuração em formato aberto (JSON) (RNF-06 do mestre) | Ida e volta sem perda | FUT |

### 4.2 Exploração 3D (RF-3D)

Herda `ESA-REQ-3D-001` a `-009`. Acréscimos pela evidência:

| ID | Requisito | Critério de aceite | Prior. |
|---|---|---|---|
| RF-3D-01 | **Deve** carregar o GLB do SL250905 (67 MB, 2.842 nós, **sem hierarquia por sistema**) **[E]** | Modelo carregado e navegável na máquina-alvo (ver RNF-01) | V1 |
| RF-3D-02 | **Deve** montar a árvore de sistemas por **regras de nome e pela BOM**, não por leitura do arquivo **[E]** | Árvore com sistemas Tração, Direção, Elevação, Energia, Segurança, Navegação, Comunicação; componentes da fatia 1 no lugar certo | V1 |
| RF-3D-03 | **Deve** reduzir a malha: agrupar fixadores (arruelas, parafusos) e criar níveis de detalhe **[E]** | Fixadores fora da seleção padrão; ganho medido contra o modelo bruto | V1 |
| RF-3D-04 | **Deve** conferir escala e unidade (provável mm; altura de 2,3 m a verificar) **[E]** | Dimensões do 3D reconciliadas com o CAD/PDF, ou divergência registrada | V1 |
| RF-3D-05 | **Deve** animar as rodas de tração e a rotação das rodas de direção (módulos 1 e 2) conforme o estado simulado | Velocidade e ângulo lidos do estado simulado movem o 3D de forma coerente | V1 |
| RF-3D-06 | **Deve** destacar no 3D o componente ao selecioná-lo na tag, no circuito ou no alarme, e vice-versa | Seleção bidirecional entre 3D, tabela de sinais e lista de alarmes | V1 |
| RF-3D-07 | **Deve** usar os GLBs de catálogo MOONS (MBDV-53SAC, MBDV-520AC) para os drives, quando o vínculo for confirmado **[E]** | Drive TL1 a TL4 exibido com seu modelo de catálogo | V1 |
| RF-3D-08 | **Pode** oferecer vista explodida de conjuntos (ESA-REQ-3D-003) | Conjunto afasta-se e retorna | FUT |

### 4.3 Ponte PLC ↔ ESA (RF-PLC)

O modo **integrado** é o **núcleo** do v1 **[D]** (muda RoadMap 7.4, que dava o autônomo como principal).

| ID | Requisito | Critério de aceite | Prior. |
|---|---|---|---|
| RF-PLC-01 | O ESA **deve** ler as **saídas** do PLC simulado relevantes à fatia 1 (STO, freio, comandos dos drives) e **escrever** as **entradas** simuladas (feedbacks de STO e de freio, fins de curso da direção, encoders, status dos drives) | Mudar uma saída no TIA altera o estado exibido; mudar um estado simulado altera a entrada no PLC; latência medida e registrada | V1 |
| RF-PLC-02 | **Deve** usar os **mesmos endereços e tipos** do projeto TIA (ex.: `%I3.2…%I6.3` feedback de STO; `Q5010.0…Q5010.7` STO de TL1 a TL4) **[E]** | Matriz de endereços do ESA confere com a tabela de tags exportada do TIA | V1 |
| RF-PLC-03 | O dispositivo virtual **deve** responder **como o PLC espera** (endereços, bytes, tempos) **[D]** | Projeto-modelo roda sem alarme de comunicação nem de timeout causado pelo ESA | V1 |
| RF-PLC-04 | A ponte **deve** usar a interface de **PLCSIM Advanced** **[P]**; se o aluno só tiver o PLCSIM V20 (o único confirmado instalado, 25/12/2026), a ponte **muda** e este requisito precisa ser revisto; a troca programática de dados com o V20 **não está confirmada [A]** | Ponte funcionando com PLCSIM Advanced V7.0; comportamento sem Advanced declarado como "não suportado" até decisão | V1 |
| RF-PLC-05 | O ESA **deve** mostrar o **modo ativo** (integrado, autônomo, híbrido) e registrá-lo na sessão (RoadMap 7.4, 16) | Modo visível na interface e presente no log da sessão | V1 |
| RF-PLC-06 | **Deve** indicar visualmente o que é **simulado pelo ESA** e o que vem **do controlador** (RoadMap 16) | Cada sinal tem selo ESA/PLC | V1 |
| RF-PLC-07 | **Pode** funcionar em modo **autônomo** (núcleo ESA simula o controle) para demonstração | Cenário roda sem PLC | FUT |
| RF-PLC-08 | **Deve** sincronizar o relógio do ESA com o do PLC simulado no modo integrado, com pausa, passo e velocidade ajustável (RoadMap 12.2) | Pausa no ESA congela a lógica; passo avança um ciclo | V1 |

### 4.4 Simulação do CAN e dos escravos CANopen (RF-CAN)

O aluno **deve aprender a configurar o CAN** (CM CAN, DB de configuração, NMT, PDO) **[D]**. O ESA **não pode esconder o CAN**: a configuração do aluno precisa **ter efeito**. A **forma** depende de teste ainda não concluído **[A]**.

| ID | Requisito | Critério de aceite | Prior. |
|---|---|---|---|
| RF-CAN-01 | O ESA **deve** simular os **escravos CANopen** do AMR: 8 drives MOONS (TL1 a TL8), encoders TZBOT e sensor Götting HG G-19370ZC **[E]** (`03-drives-moons-eds.md`) | Cada nó responde a NMT, heartbeat, PDO e SDO conforme o perfil CiA 402 e o EDS | V1 (drives TL1 a TL4 e encoders BS1 a BS3 da fatia 1; demais FUT) |
| RF-CAN-02 | O mapeamento de PDO usado **deve vir do projeto TIA** (FB14 `sys - MoonsBLDV`, FB5 `sys - CIA402`), **não** do padrão do EDS **[E]** | Mapa de PDO extraído do TIA; divergências do EDS listadas | V1 |
| RF-CAN-03 | A **configuração errada** do aluno (ID de nó, baud rate, PDO ausente) **deve** produzir **sintoma observável** coerente: nó não responde, heartbeat perdido, drive não habilita | Cada erro de configuração do catálogo produz o sintoma esperado, repetível | V1 |
| RF-CAN-04 | **Estratégia de entrega do CAN:** o **drive virtual** (plano B, M4c) já existe e foi **validado por teste registrado** (4 drives TL1 a TL4, partida, velocidade, falhas, vigilância da ponte e controle de ângulo, 25 e 26/12/2026). **A decisão formal de adotar o plano B ainda não foi dada pelo usuário [A]**. Opção 1: CM CAN com escravos simulados por trás **(inviável como imaginada: o PLCSIM V20 não simula a rede CANopen; só os bytes do módulo trafegam)**. Opção 2 (**plano B**): o ESA faz o papel dos drives **pelos endereços de I/O do módulo** (ex.: `%IB1/%IB2` e `%QB1/%QB2` no teste) e o aluno configura o CAN no TIA **sem ver a rede rodar**. A opção 2 é a que o teste sustenta; **o usuário ainda não decidiu** | Decisão registrada pelo usuário em `MARCOS.md` (M4b) **antes** de projetar a ponte CAN | V1 (decisão) |
| RF-CAN-05 | O ESA **deve** ter **três barramentos** (CAN 1: TL1 a TL4, Götting, BS1; CAN 2: TL5 a TL8 e encoders; CAN 3: folha 76, **sem conteúdo lido ainda**) **[E]** | Modelo de dados comporta 3 redes; CAN 3 marcado "a levantar" | V1 (modelo) |
| RF-CAN-06 | **Deve** exibir diagnóstico CAN (estado NMT de cada nó, heartbeat, erros), espelhando a tela "status CAN" da IHM real **[E]** | Tela lista nós com estado e tempo desde o último heartbeat | V1 |
| RF-CAN-07 | O ID de nó de cada drive **deve** vir do projeto TIA; **não** do PDF (chaves SW1 a SW5 sem valor legível) **[E]** | ID de cada nó rastreado ao hardware do TIA ou marcado "pendente" | V1 |

### 4.5 Dispositivos virtuais da fatia 1 (RF-DEV)

Fatia 1 = tração e direção (STO, freio, drives, encoders, joystick, modo manual) **[D/P]**.

| ID | Requisito | Critério de aceite | Prior. |
|---|---|---|---|
| RF-DEV-01 | **Drives TL1 a TL4**: modelo funcional com estados CiA 402 (habilitado/falha), STO por **2 canais** cada, freio em TL1 e TL3 **[E]** | Sem STO nos dois canais o drive não habilita; STO atuado derruba o torque; feedback de STO volta ao PLC | V1 |
| RF-DEV-02 | **Tração** (módulos 1 e 2: MA1 e MA2, 1500 W) e **direção** (400 W): velocidade e ângulo simulados no nível **funcional**, não dinâmico **[D]** (11.2 do mestre: funcional + integrado) | Comando de velocidade e ângulo produz movimento coerente; sem promessa de física fiel | V1 |
| RF-DEV-03 | **Encoders absolutos TZBOT** CANopen com posição coerente com o movimento | Posição do encoder acompanha o ângulo/rotação simulados | V1 |
| RF-DEV-04 | **Fins de curso da direção** (BG1 a BG4) e **feedback de freio** (-QA10, -QA11) **[E]** | Ao atingir o limite, a entrada correspondente muda | V1 |
| RF-DEV-05 | **Joystick** (-SZ1:x) e **seletora de modo manual/automático** (-SF3) acionáveis na interface **[E]** | Acionar o joystick no ESA altera as entradas `%I0.0…%I0.5` | V1 |
| RF-DEV-06 | **Disjuntores dos drives** (-FC6…-FC14) com feedback **[E]** | Desarmar um disjuntor leva o drive a falha e o feedback ao PLC | V1 |
| RF-DEV-07 | Drives de **elevação** TL5 a TL8 (MA3 a MA6) | Modelados no catálogo de dados; comportamento só na fatia 4 | FUT |
| RF-DEV-08 | **Elevação = TL5 a TL8** é a adotada **[A]**: a p.48 do PDF rotula MA4 a MA6 como "Tração", contra o modelo do motor, o cabo e as legendas de STO | Confirmação com quem desenhou o elétrico; até lá, marcar "não validado" | V1 (confirmar) |
| RF-DEV-09 | **Sensor Götting HG G-19370ZC** (fio indutivo no piso **[D]**): modelado no catálogo; **uso no código [A]**: falta ler `Gotting/FB - Gotting` (DB21) para saber se alimenta o modo `Line` ou outra função | Leitura do bloco registrada antes de especificar o comportamento | FUT (navegação) |
| RF-DEV-10 | **Frequências do fio e parâmetros do Götting** não constam no PDF **[E]**: não inventar | Parâmetro sem fonte aparece como "desconhecido" | FUT |

### 4.6 Projeto-modelo didático (RF-MOD)

| ID | Requisito | Critério de aceite | Prior. |
|---|---|---|---|
| RF-MOD-01 | O aluno **não deve** receber o projeto real do cliente; **deve** receber um **projeto-modelo derivado do SL250905** **[D/E]** | Projeto-modelo tem blocos didáticos no lugar de blocos do cliente; revisão confirma nenhum dado do cliente (Mercedes/Dürr) | V1 |
| RF-MOD-02 | O projeto-modelo **deve** manter a **estrutura padrão observada**: trio `FB - <Nome>` + DB + `sys - <Nome>`; pasta `! - Common`; UDT por sufixo (`…MNG`, `…PRM`, `…SFT`, `…FromMC`, `…ToMC`, `…INPUTS`, `…OUTPUTS`); I/O isolado em 4 FCs; alarmes por bloco; safety isolada; LAD/SCL/F-LAD **[E]** (`00-objetivos-revisados.md` §4) | Revisão contra a lista; desvios justificados | V1 |
| RF-MOD-03 | Cada exercício **deve** ter **um bloco para o aluno completar**, com contrato (entradas, saídas, comportamento esperado) | Bloco com lacuna + gabarito + critérios | V1 |
| RF-MOD-04 | **Blocos Siemens** (LSimoveC, ANS+, FB1515) **só** entram no projeto-modelo se a licença permitir repassá-los **[A]** (R-03) | Parecer registrado, ou substituição por bloco didático próprio | V1 (decisão) |
| RF-MOD-05 | A origem do projeto aberto é incerta (renomeado `AMR`, **carrega alterações de simulação**, FB162 substituído). **Nunca** usar essa cópia como fonte de verdade; **extrair do original** `SL250905 - AGV_Log_Onibus2.0_V20` **[E]** | Extração feita do original, comparação com a cópia registrada | V1 |
| RF-MOD-06 | A **safety** no PLCSIM é didática; o modelo **deve** avisar que não valida segurança **[E/D]** | Aviso fixo nas telas e no exercício de safety | V1 |

### 4.7 Diagnóstico e alarmes (RF-DIA)

| ID | Requisito | Critério de aceite | Prior. |
|---|---|---|---|
| RF-DIA-01 | O ESA **deve** exibir os alarmes publicados pelo PLC (`Alarms`, `AlarmsToMC`; mensagens "Message NN - FAULT/WARNING" por bloco) **[E]** | Alarme gerado no PLC aparece no ESA com texto original e normalizado | V1 |
| RF-DIA-02 | **Deve** permitir **injetar falhas** no dispositivo virtual (STO sem feedback, drive em falha, encoder travado, perda de heartbeat, disjuntor aberto) | Cada falha do catálogo da fatia 1 tem sintoma, alarme e causa documentados e é **repetível** (RNF-07 do mestre) | V1 (≥1 falha completa; meta 5) |
| RF-DIA-03 | **Deve** associar cada falha a componente, sintoma, alarme, causa provável e ação corretiva (RoadMap 13.2) | Registro completo por falha | V1 |
| RF-DIA-04 | A **base de alarmes ANS+** (`alarmes_ANS_revisado.tsv`, ~178 linhas, de outro projeto do usuário) **pode** alimentar a base de falhas **[E, relato não verificado]** | Importação só após verificar o arquivo | FUT |
| RF-DIA-05 | O primeiro cenário de navegação **pode** ser a transição **ANS+ → linha** (3 passos observáveis, 6 mensagens, falha "Line Not Found") **[E]** (`02-navegacao-modos.md`) | Cenário reproduz os 3 passos e a falha | FUT (fatia 5) |
| RF-DIA-06 | Ramos do código desabilitados por constante falsa **não** devem ser reproduzidos (lista "não reproduzir") **[E]** | Lista mantida e respeitada | V1 |

### 4.8 Avaliação e ensino (RF-ENS)

| ID | Requisito | Critério de aceite | Prior. |
|---|---|---|---|
| RF-ENS-01 | O ESA **deve** verificar **critérios de exercício** sobre o comportamento observado e registrar o resultado (ex.: *freio só libera com STO ok*) **[D]** | Critério verdadeiro/falso por execução, com evidência no log | V1 |
| RF-ENS-02 | **Deve** oferecer **1 exercício completo** de tração e direção (RoadMap 22.4), do bloco com lacuna ao critério de aprovação | Aluno completa o exercício e o ESA aprova ou aponta o critério que falhou | V1 |
| RF-ENS-03 | **Deve** oferecer **1 exercício de configuração de CAN** (UC-04), sujeito a RF-CAN-04 **[A]** | Exercício definido após a decisão do CAN | V1 |
| RF-ENS-04 | Modos de aprendizagem: demonstração, laboratório, desafio (RoadMap 14) | Laboratório obrigatório no v1; demais | FUT |
| RF-ENS-05 | Gestão do instrutor (turmas, relatórios) | — | FUT |

---

## 5. Requisitos de arquitetura

Cobrem o AMR completo desde o início **[D]** e seguem o princípio do RoadMap 7.1.

| ID | Requisito | Critério de aceite |
|---|---|---|
| RA-01 | **Núcleo de simulação separado** da cena 3D e dos adaptadores industriais | Núcleo roda por linha de comando, sem interface gráfica |
| RA-02 | **Camada de I/O** única, com os endereços do projeto TIA | Uma tabela de I/O alimenta ponte, 3D e tela de sinais |
| RA-03 | **Adaptador de PLC** substituível (PLCSIM Advanced hoje; outro amanhã) | Trocar o adaptador não altera o núcleo |
| RA-04 | **Camada CAN** com nós virtuais independentes do transporte (CM CAN real ou simulação externa), por causa de RF-CAN-04 **[A]** | Mesmo nó virtual funciona nas duas estratégias |
| RA-05 | Entidade de componente única (RF-DAD-01) como base de todas as camadas | Nenhum dado de componente duplicado entre módulos |
| RA-06 | Motor 3D **Godot [D]**; linguagem, OPC UA e SQLite **não fixados [A]** | Decisão registrada como ADR após protótipo e teste de desempenho do GLB no Godot |

---

## 6. Requisitos não funcionais

| ID | Requisito | Critério inicial | Origem |
|---|---|---|---|
| RNF-01 | Desempenho 3D | Meta **definida após teste do GLB real**; registrar FPS e memória na máquina-alvo | mestre RNF-05 **[A]** |
| RNF-02 | Tempo de resposta da ponte | Latência PLC ↔ ESA medida e menor que o ciclo configurado do OB; **valor-alvo a definir** | **[A]** |
| RNF-03 | Rastreabilidade | Ligações da entidade única (RF-DAD-01) | mestre RNF-03 |
| RNF-04 | Reprodutibilidade | Cenário de falha repete o mesmo sintoma; relógio controlável | mestre RNF-07 |
| RNF-05 | Observabilidade | Logs de evento, erro e estado, com carimbo de tempo da simulação | mestre RNF-09 |
| RNF-06 | Modularidade e extensibilidade | Novo dispositivo sem reescrever o núcleo | mestre RNF-01/02 |
| RNF-07 | Idioma | Interface e documentação em português (Brasil); inglês pode vir depois **[P]** | CLAUDE.md |
| RNF-08 | Plataforma | **Windows**, no computador do aluno **[P]**. Com o Godot, desktop é o caminho natural, mas o usuário **não disse expressamente** desktop ou web **[A]** (pendência 10; dúvida 6 da §2.4.1) | `01-inventario.md` |
| RNF-09 | Segurança digital | Ponte com PLC apenas local e **nunca** ligada a máquina em produção | mestre RNF-08 e seção 16 |
| RNF-10 | Dados de cliente | Nenhum arquivo do cliente (Mercedes/Dürr) no repositório; GLB e PDF só no armazenamento do projeto | `01-inventario.md` §5 |
| RNF-11 | Manutenibilidade | Código, dados e documentos versionados; cronologia e marcos atualizados a cada etapa | CLAUDE.md |

---

## 7. Interfaces externas

| Interface | Descrição | Estado |
|---|---|---|
| PLC simulado | PLCSIM Advanced V7.0 (instalado no PC do usuário) **[E]**; PLCSIM V20 Upd2 como alternativa | **[A]** edição licenciada |
| Projeto TIA | Leitura de tags, blocos e hardware; no PC do usuário o acesso é por TIA Openness (somente leitura) **[E]** | Em uso na Fase 1 |
| CANopen | CiA 301 / CiA 402; EDS MOONS `SingleAxis V1.1` (candidato), `MBDV20` (candidato para o 520AC); **qual EDS vale para cada modelo não está confirmado** **[E/A]** | **[A]** |
| PROFINET | PGV (2) e scanners SICK microScan3 (2): telegramas e UDTs `Pgv100_*` já existem no projeto **[E]** | FUT |
| Master Control / VDA 5050 | MC escolhe o modo de navegação; simulador do MC necessário na fatia 5 **[E]** | FUT |
| Modelo 3D | GLB (THREE.GLTFExporter r170) **[E]** | V1 |
| Diagramas | PDF EPLAN 2025, 126 páginas; o formato nativo EPLAN **não** foi recebido **[E]** | V1 (via PDF) |

---

## 8. Escopo por fatia (entrega do AMR completo)

| Fatia | Conteúdo | Dependências | Estado do SRS |
|---|---|---|---|
| **1. Tração e direção** (v1) | STO, freio, TL1 a TL4, encoders, joystick, modo manual | CAN 1 | **Detalhada** (seção 4) |
| 2. Energia e contatores | bateria, BMS (`sys - Selettra BMS`), disjuntores, fontes, carregamento; **dispositivo virtual próprio, como o drive virtual (decisão 27/12)** | fatia 1 | A detalhar |
| 3. Segurança didática | controlador de segurança, emergência, scanners, bypass, reset; **dispositivo virtual próprio (decisão 27/12)** | fatias 1 e 2 | A detalhar |
| 4. Elevação | 4 motores (TL5 a TL8), fins de curso, pesagem (4 células) | fatias 1 a 3; CAN 2 | A detalhar |
| 5. Navegação | PGV, linha (Götting), ANS+, MC, modos | base completa; simulador do MC | A detalhar |
| 6. Diagnóstico | transversal; começa na fatia 1 | — | Parcial (RF-DIA) |

Detalhar cada fatia **antes** de iniciá-la, com a mesma estrutura da seção 4.

---

## 9. Critérios de aceite da v1

A v1 está aceita quando **todos** forem verdadeiros **[P]**:

1. O GLB do SL250905 abre no ESA, com árvore de sistemas e seleção, na máquina-alvo (RF-3D-01 a 04, 06).
2. Para cada componente da fatia 1, o aluno vai do 3D ao circuito, ao endereço, à tag e ao bloco (RF-DAD-01 a 03).
3. Programar o projeto-modelo no TIA e carregar no PLC simulado **move o AMR em 3D** e devolve os feedbacks (RF-PLC-01 a 03, RF-DEV-01 a 06).
4. O ESA mostra o modo ativo e o que é simulado versus vindo do PLC (RF-PLC-05, 06).
5. O aluno configura o CAN no TIA e **a configuração tem efeito observável**, pela estratégia decidida em RF-CAN-04 (RF-CAN-03).
6. Uma falha injetada produz sintoma, alarme e causa coerentes e repetíveis (RF-DIA-02, 03).
7. Um exercício completo termina com resultado por critério (RF-ENS-01, 02).
8. Todo dado exibido tem origem marcada: real, simulado ou não validado (RF-DAD-04).
9. Nenhum dado do cliente está no repositório e o projeto-modelo não contém o projeto real do cliente (RF-MOD-01, RNF-10).

---

## 10. Riscos

| ID | Risco | Impacto | Mitigação | Estado |
|---|---|---|---|---|
| R-01 | **A rede CANopen não é simulada no PLCSIM V20.** Teste de 25/12/2026 com `-KF002` (CPU 1505SP F V30.1, projeto de teste `Teste_CM_CAN`): download sem erros; bytes do módulo CM CAN passam **nos dois sentidos** (PLCSIM→TIA e TIA→PLCSIM). Isso prova o caminho da imagem de processo, **não** a comunicação CAN com drive, e os avisos de COB ID persistem **[E]**. A carga anterior no CPU V20.8 F tinha sido bloqueada por incompatibilidade de módulo simulado | A ponte CAN passa a ser por bytes de I/O; escravos CANopen não rodam "por trás" do módulo | Decidir o plano B (RF-CAN-04); mapear no TIA quais bytes são status, controle e PDO | **Parcialmente respondido; decisão aberta** |
| R-02 | Aluno só tem PLCSIM V20, sem o Advanced | Sem API de co-simulação; ponte não funciona | Ponte validada **só** com o Advanced V8.0 Upd1; decidir suporte mínimo para o aluno | **Aberto** (dúvida 5, §2.4.1) |
| R-03 | **Licença dos blocos Siemens** (LSimoveC, ANS+, FB1515) e do código do cliente | Não poder repassar o projeto-modelo | Parecer; blocos didáticos próprios | **Aberto (jurídico)** |
| R-04 | GLB pesado e sem hierarquia | Baixo desempenho; árvore de sistemas por regra, sujeita a erro | LOD, agrupamento, tabela de-para | Aberto |
| R-05 | Projeto TIA aberto traz alterações de simulação | Extração errada de comportamento | Extrair do original | Aberto |
| R-06 | Rótulo MA4 a MA6 ("Tração" na p.48) contradiz o resto do PDF | Fatia 4 mal especificada | Confirmar com o projetista | Aberto |
| R-07 | EDS por modelo de drive não confirmado | Nó virtual com objetos errados | Ler identidade 0x1018 do drive real ou do FB14 | Aberto |
| R-08 | Safety F no PLCSIM é didática | Aluno achar que validou segurança | Aviso fixo (RF-MOD-06) | Mitigado no requisito |
| R-09 | Sem data nem responsável pela v1 | Sem marco confiável | Definir após validar este escopo | **Aberto** |

---

## 11. Rastreabilidade com o documento mestre

| Mestre (RoadMap v1.1) | Este SRS |
|---|---|
| 18 (MVP: 9 entregas) | seção 9 cobre 3D, árvore, ligação elétrica, mapa de tags, estado, movimento, falha, atividade; **navegação híbrida demonstrativa** (entrega 7) fica para a fatia 5 **[P]** |
| 7.4 (modos) | RF-PLC-04, 05, 07: **integrado é o núcleo** |
| 11.2 (fidelidade) | RF-DEV-02: **funcional + integrado** |
| 23.1 (6 laboratórios) | começa por **1** (tração e direção) |
| 24 (ESA-REQ-3D-001 a 009) | herdados em 4.2 |
| 15 (RNF-01 a 10) | seção 6 |

## 12. Pendências para aprovação do usuário

1. ~~Aprovar o escopo da v1~~: **decidido** (só tração e direção, 25/12/2026). Falta o usuário aprovar a **lista de requisitos V1**.
2. **Nomear a licença** (PLCSIM Advanced? qual edição?). A captura de 25/12 mostra só o V20 Upd2. Decide RF-PLC-04.
3. **Decidir o plano B do CAN** (RF-CAN-04, M4b). O teste de 25/12 mostra que a rede CANopen não é simulada, só os bytes do módulo.
4. **Confirmar MA4 a MA6 = elevação** com o projetista (RF-DEV-08).
5. **Definir quem usa a cronologia e os marcos** e se há data para a v1 (R-09).
6. **Registrar a fonte da autorização** sobre o SL250905 (PR-4).
7. **Confirmar edição da ponte** quando houver desktop ou web (RNF-08).
