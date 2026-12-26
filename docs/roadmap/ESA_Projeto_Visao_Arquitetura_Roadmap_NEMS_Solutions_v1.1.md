# ESA — Engineering Simulator for AMRs
## Documento Mestre de Visão, Arquitetura e Plano de Desenvolvimento

**Organização responsável pelo projeto: NEMS Solutions**

**Versão:** 1.0 — Documento conceitual inicial  
**Data:** 24 de dezembro de 2026  
**Status:** Base para especificação detalhada (SRS) e análise do AMR real  
**Projeto:** ESA — Engineering Simulator for AMRs  
**Organização responsável:** NEMS Solutions

> **Nota de status:** este documento consolida as decisões e propostas definidas até o momento. Não representa uma especificação final validada contra os arquivos do AMR. Itens ainda não confirmados estão identificados como pendências ou hipóteses.

---

## 1. Resumo executivo

O ESA será uma plataforma de engenharia, simulação 3D e formação profissional em robótica móvel industrial. O sistema utilizará um AMR industrial real como equipamento de referência, relacionando modelo mecânico, projeto elétrico, automação, navegação, comunicação, operação e diagnóstico.

O ESA não deverá ser apenas um visualizador 3D nem somente um simulador de deslocamento. Seu diferencial será permitir que o aluno compreenda como os subsistemas do AMR se relacionam e como uma alteração, condição ou falha em um componente afeta o comportamento do equipamento.

A arquitetura de referência informada é:

- Controlador principal: Siemens S7-1500.
- Ambiente de engenharia: TIA Portal e bibliotecas Siemens.
- SIMOVE Carrier Control: utilização parcial.
- SIMOVE ANS+: utilizado no equipamento de referência.
- Navegação híbrida: ANS+, navegação por indução/frequência e PGV para posicionamento preciso em estações.
- Hardware: arquitetura multimarcas.
- Software: projeto-fonte disponível para análise.

A implementação deverá combinar modelos comportamentais próprios do ESA com integrações reais opcionais, sempre condicionadas a versões, licenças, interfaces e permissões.

## 2. Visão e objetivos

### 2.1 Visão

Criar um laboratório virtual integrado de engenharia e aprendizagem, no qual profissionais possam explorar, configurar, operar, simular e diagnosticar AMRs industriais com base em uma arquitetura real.

### 2.2 Objetivo geral

Desenvolver uma plataforma didática que reproduza, em ambiente virtual, os principais elementos e comportamentos de um AMR industrial, conectando mecânica, elétrica, automação, navegação, comunicação, segurança funcional em nível didático e manutenção.

### 2.3 Objetivos específicos

1. Visualizar o AMR real em 3D e explorar seus componentes.
2. Relacionar componentes físicos aos diagramas elétricos e sinais de I/O.
3. Ensinar a arquitetura de controle baseada em Siemens S7-1500 e TIA Portal.
4. Demonstrar a interação entre SIMOVE Carrier Control e SIMOVE ANS+ dentro do escopo efetivamente utilizado.
5. Ensinar navegação híbrida: laser/SLAM, indução por frequência e posicionamento PGV.
6. Simular estados, sequências, comandos, permissivos e intertravamentos.
7. Criar falhas controladas e exercícios de diagnóstico.
8. Permitir a inclusão futura de novos modelos de AMR e dispositivos de diferentes fabricantes.
9. Oferecer recursos para instrutores criarem aulas, missões e avaliações.

## 3. Público-alvo e personas

| Perfil | Necessidades principais |
|---|---|
| Operador | Entender modos, comandos, estados e condições de operação |
| Técnico de manutenção | Interpretar alarmes, sinais, dispositivos e causas de falhas |
| Engenheiro de automação | Entender CLP, sequências, redes e integração |
| Engenheiro de robótica | Estudar navegação, localização, cinemática e planejamento |
| Instrutor | Preparar aulas, demonstrações, exercícios e avaliações |
| Aluno | Aprender por exploração, experimentação e resolução de problemas |

## 4. Caracterização do AMR de referência

| Característica | Informação confirmada pelo usuário | Implicação no ESA |
|---|---|---|
| SIMOVE Carrier Control | Parcial | Modelar apenas os recursos identificados no projeto real; não presumir cobertura completa |
| SIMOVE ANS+ | Sim | Criar módulo de navegação laser/ANS+ |
| Controlador | Siemens S7-1500 | Basear o modelo de controle no programa e arquitetura reais |
| Hardware | Multimarcas | Criar biblioteca independente de fabricantes |
| Software | Projeto-fonte disponível | Fazer análise de blocos, tags, sequências, alarmes e interfaces |

### 4.1 Materiais de referência a inventariar

- Projeto-fonte TIA Portal e respectivas versões.
- Bibliotecas e blocos Siemens utilizados.
- Configuração de hardware e rede.
- Projeto elétrico em formato nativo e PDF.
- Modelo 3D mecânico e arquivos neutros disponíveis.
- Documentação do SIMOVE Carrier Control e ANS+ aplicável à versão instalada.
- Configuração dos sensores de navegação e posicionamento.
- Lista de alarmes, mensagens e diagnósticos.
- Telas e recursos da IHM.
- Manuais de fabricantes e fichas técnicas dos dispositivos.

**Regra de engenharia:** nenhum componente ou recurso deve ser atribuído ao AMR de referência sem evidência nos arquivos, na lista de materiais ou na confirmação técnica.

## 5. Escopo do produto

### 5.1 Dentro do escopo

- Visualização e exploração 3D do AMR.
- Biblioteca de componentes e dispositivos multimarcas.
- Visualizador e navegação por diagramas elétricos.
- Mapeamento de sinais, tags e I/O.
- Modelo comportamental do controle S7-1500.
- Integrações externas opcionais.
- Simulação de navegação híbrida.
- Simulação de operação e movimentação.
- Simulação de falhas e diagnóstico.
- Conteúdo didático, missões e avaliações.
- Arquitetura extensível para outros AMRs.

### 5.2 Fora do escopo inicial

- Substituir o software de engenharia Siemens ou os produtos SIMOVE.
- Certificar funções de segurança ou validar PL/SIL.
- Substituir comissionamento, testes de aceitação ou validação em equipamento real.
- Executar código proprietário sem licença ou autorização.
- Garantir equivalência dinâmica ou física perfeita sem ensaios e dados de validação.
- Gerenciar uma frota produtiva real como sistema de produção.

## 6. Arquitetura funcional do ESA

![Arquitetura lógica proposta](imagens/arquitetura_esa.png)

### 6.1 Módulos funcionais

| Módulo | Função | Entregáveis principais |
|---|---|---|
| AMR 3D Explorer | Explorar estrutura e componentes | Modelo 3D, árvore de componentes, seleção contextual |
| Electrical Explorer | Entender circuitos e conexões | Diagramas, referências cruzadas, terminais e I/O |
| PLC & Control Lab | Entender o controle | Estados, sequências, tags, permissivos e intertravamentos |
| Navigation Lab | Entender a navegação | Mapa, localização, trajetórias, indução e PGV |
| Network & Integration Lab | Entender comunicação | Topologia, endereços, protocolos e diagnóstico |
| Fault & Troubleshooting Lab | Diagnosticar falhas | Injeção de falhas, alarmes, causas e soluções |
| Learning Manager | Gerenciar aprendizagem | Aulas, missões, avaliações e progresso |
| Project Manager | Gerenciar projetos ESA | Configurações, versões, bibliotecas e rastreabilidade |

### 6.2 Experiência integrada

A informação deve ser navegável entre módulos. Exemplo: ao selecionar um scanner no AMR 3D, o aluno deverá poder abrir sua ficha técnica, localizar o dispositivo no projeto elétrico, consultar os sinais associados no CLP e iniciar um exercício de diagnóstico.

## 7. Arquitetura técnica

### 7.1 Princípio arquitetural

Separar o **núcleo de simulação** das interfaces gráficas e dos adaptadores industriais. Essa separação permite que o ESA funcione sem conexão com equipamentos externos e, quando possível, conecte-se a ambientes reais ou simulados.

![Arquitetura lógica](imagens/arquitetura_esa.png)

### 7.2 Camadas

1. **Presentation Layer:** interface 2D/3D, painéis, ferramentas e experiência do aluno.
2. **Engineering Modules:** AMR 3D, elétrica, controle, navegação, redes, diagnóstico e aprendizagem.
3. **Simulation Core:** máquina de estados, eventos, relógio de simulação, movimento, sensores virtuais e falhas.
4. **Integration Layer:** adaptadores Siemens, protocolos industriais e interfaces de terceiros.
5. **Project Data Layer:** modelos, componentes, diagramas, tags, parâmetros, alarmes e exercícios.

### 7.3 Tecnologias candidatas

| Área | Tecnologia candidata | Observações |
|---|---|---|
| Aplicação 3D | Unity + C# | Candidata; validar importação, desempenho e licenciamento |
| Núcleo comportamental | C# | Deve funcionar desacoplado da cena 3D |
| Dados estruturados | JSON | Configuração portátil e legível |
| Banco local | SQLite | Catálogo, histórico, exercícios e progresso |
| Integração | OPC UA | Candidato inicial para troca estruturada de dados |
| Integração S7 | Adaptador compatível com a interface disponível | Validar modelo, segurança, licenças e versões |
| Simulação Siemens | PLCSIM / PLCSIM Advanced, quando aplicável | Integração opcional, não requisito para o modo autônomo |
| Modelo mecânico | STEP ou formato neutro convertido | Validar hierarquia, malhas, materiais e escala |
| Diagramas | PDF e formato nativo do projeto | Definir mecanismo de indexação e navegação |

**Decisão pendente:** Unity não deve ser considerado fechado até a análise do modelo 3D, do tamanho do projeto e dos requisitos de visualização.

### 7.4 Modos de execução

- **Autônomo:** o núcleo ESA simula controle e dispositivos por modelos próprios.
- **Integrado:** o ESA comunica-se com PLC/ambiente de simulação externo, quando disponível.
- **Híbrido:** algumas funções são executadas por um controlador externo e outras permanecem simuladas pelo ESA.

O modo ativo deve ser visível ao aluno e registrado no projeto/sessão.

## 8. Automação Siemens: S7-1500, TIA Portal e SIMOVE

### 8.1 S7-1500

O S7-1500 é o controlador de referência. A análise do projeto-fonte deverá identificar:

- Configuração da CPU e firmware.
- Organização de blocos e bibliotecas.
- OBs, FBs, FCs e DBs relevantes.
- Tags PLC e mapeamento de I/O.
- Sequências e máquinas de estados.
- Modos Manual, Automático, Serviço e demais modos existentes.
- Permissivos, intertravamentos e condições de falha.
- Comunicação com dispositivos e subsistemas.
- Diagnósticos e alarmes.

O ESA deverá converter o conhecimento extraído em uma especificação de comportamento. A execução do programa original será opcional e dependerá da compatibilidade e das permissões.

### 8.2 SIMOVE Carrier Control — utilização parcial

O ESA deverá documentar a parcela realmente utilizada. O levantamento deve responder:

- Quais funções do Carrier Control estão presentes?
- Quais blocos ou bibliotecas são utilizados?
- Qual é a relação com o S7-1500?
- Quais funções de movimento ou navegação são atribuídas ao Carrier Control?
- Como é realizada a interface com ANS+?
- Quais recursos são proprietários e quais podem ser reproduzidos por comportamento equivalente?

Não presumir que Carrier Control seja integralmente utilizado apenas porque aparece na arquitetura.

### 8.3 SIMOVE ANS+

O ANS+ deve ser representado como sistema de navegação laser baseado em características do ambiente, com foco didático em:

- Mapa e características do ambiente.
- Localização estimada.
- Odometria e informação de movimento.
- Sensores laser e dados relevantes.
- Planejamento de trajetória.
- Navegação e replanejamento.
- Detecção e tratamento de obstáculos.
- Interfaces com controle de movimento.
- Estados e diagnósticos relevantes.

O ESA poderá simular esses conceitos com modelos próprios. Isso não significa executar o algoritmo proprietário do ANS+.

## 9. Navegação híbrida: ANS+ + indução + PGV

![Navegação híbrida](imagens/navegacao_hibrida.png)

### 9.1 Responsabilidades

| Tecnologia | Responsabilidade didática | Cenários |
|---|---|---|
| SIMOVE ANS+ | Navegação laser, mapa, localização e trajetória | Deslocamento autônomo em áreas mapeadas |
| Indução por frequência | Detectar e seguir referência magnética/indutiva no piso | Trajetos guiados e corredores definidos |
| PGV | Referência local e posicionamento de precisão | Estações de trabalho, transferência e parada precisa |

**Atenção:** fabricante, modelo, princípio exato, interface e sinais do PGV ainda devem ser confirmados. A sigla PGV não deve ser associada automaticamente a um fabricante sem evidência do projeto.

### 9.2 Estratégia de seleção

O ESA deverá representar um gerenciador de missão/modo que seleciona a tecnologia conforme a zona, missão, estado do veículo e lógica do equipamento real.

A arquitetura não deve presumir que as três tecnologias estejam simultaneamente fundindo dados. O comportamento poderá ser:
- Seleção por região ou trecho.
- Transição controlada entre modos.
- Uso de referência local para correção de posição.
- Confirmação de parada dentro de tolerância.
- Retorno ao modo de navegação apropriado após a estação.

A estratégia real será determinada pelo projeto-fonte e pela documentação dos dispositivos.

### 9.3 Sequência didática ilustrativa

1. ANS+ conduz o AMR até uma região de aproximação.
2. O controle identifica a condição de transição para a trajetória indutiva, se aplicável.
3. O sensor de indução detecta a referência de frequência e o veículo acompanha o trajeto.
4. Na estação, o PGV fornece a referência necessária ao posicionamento fino.
5. O controle executa a correção de posição e verifica a tolerância.
6. A estação é declarada concluída quando os permissivos e critérios definidos forem satisfeitos.

Essa sequência é um cenário de ensino, não uma afirmação de sequência já comprovada no AMR real.

### 9.4 Parâmetros configuráveis

- Velocidade por zona e modo.
- Frequência ou identificação da referência indutiva.
- Condições de aquisição/perda de sinal.
- Distância de aproximação.
- Tolerância de parada.
- Tempo máximo de aquisição e posicionamento.
- Condições de confirmação da estação.
- Regras de transição e recuperação.

Valores numéricos só deverão ser inseridos quando obtidos da documentação ou validados com o equipamento.

## 10. Biblioteca multimarcas de hardware

O ESA deverá separar a função do dispositivo da marca do fabricante. Cada dispositivo será descrito por uma ficha estruturada.

### 10.1 Campos mínimos

| Campo | Descrição |
|---|---|
| ID interno | Identificador único no ESA |
| Categoria | Scanner, RFID, drive, BMS, I/O, sensor etc. |
| Fabricante/modelo | Identificação real |
| Função | Papel no AMR |
| Alimentação | Tensão e requisitos relevantes |
| Interface | PROFINET, IO-Link, CAN, Ethernet, sinais discretos etc. |
| Entradas/saídas | Sinais e dados trocados |
| Variáveis | Tags associadas |
| Diagnósticos | Estados e códigos de falha |
| Modelo virtual | Regras de comportamento simulado |
| Referências | Manual, datasheet, desenho e circuito |

### 10.2 Categorias iniciais

- CLP e módulos de I/O.
- Scanners e dispositivos de segurança.
- Sensores de navegação.
- RFID e identificação.
- Drives e motores.
- BMS e bateria.
- IHM e interfaces de operação.
- Comunicação industrial e infraestrutura de rede.

Fabricantes como SICK, Pepperl+Fuchs, Balluff, Götting, Leadshine e Kinco podem ser incluídos quando confirmados na lista de materiais do AMR de referência. A lista é ilustrativa e não constitui BOM validada.

## 11. Modelo 3D e Digital Twin

### 11.1 Requisitos

- Importar modelo mecânico de referência.
- Preservar dimensões e escala.
- Separar peças e conjuntos relevantes.
- Criar hierarquia de componentes.
- Permitir seleção e destaque de componentes.
- Exibir ficha técnica e função.
- Animar rodas, direção, mecanismos e elementos móveis.
- Relacionar componentes 3D a diagramas, tags e alarmes.
- Permitir diferentes níveis de detalhe para desempenho.

### 11.2 Fidelidade em níveis

| Nível | O que significa | Critério |
|---|---|---|
| Visual | Geometria e aparência | Correspondência visual com o modelo recebido |
| Funcional | Estados e respostas | Comportamento coerente com o componente real |
| Dinâmico | Movimento e resposta física | Parâmetros e modelo validados por ensaio |
| Integrado | Troca de dados com controle externo | Interface testada e rastreável |

Não prometer simulação física de alta fidelidade sem dados de massa, inércia, atrito, cinemática, motor e validação experimental.

## 12. Simulação de controle e operação

O núcleo deve representar:

- Estado geral do AMR.
- Estado de inicialização.
- Modos de operação.
- Disponibilidade e permissivos.
- Missão ativa e etapas.
- Comandos de movimento.
- Velocidade e orientação.
- Estado de navegação.
- Estado de estação.
- Bateria e condições de energia, quando disponíveis.
- Alarmes ativos e históricos.
- Recuperação de falhas.

### 12.1 Máquina de estados

A máquina de estados deverá ser extraída do programa real. Como referência de organização, poderão existir estados como desligado, inicializando, pronto, manual, automático, executando missão, aguardando estação, falha e recuperação. Os nomes e transições definitivos devem refletir o programa real.

### 12.2 Sincronismo

Definir um relógio de simulação controlável:
- Pausar, avançar e reiniciar.
- Velocidade de simulação ajustável.
- Registro temporal de eventos.
- Repetição determinística de cenários de teste, sempre que possível.

## 13. Diagnóstico e manutenção

O módulo de diagnóstico será uma das principais ferramentas pedagógicas.

### 13.1 Fluxo de diagnóstico

1. O instrutor ou cenário injeta uma falha.
2. O AMR virtual apresenta o sintoma correspondente.
3. O aluno consulta IHM, alarmes e estados.
4. O aluno localiza o componente no modelo 3D.
5. Consulta sinais, circuito e comunicação.
6. Formula uma causa provável.
7. Executa a ação corretiva no laboratório.
8. Verifica se o sistema retorna a um estado operacional.

### 13.2 Estrutura da base de falhas

Cada registro deverá conter:
- ID do alarme.
- Texto original e tradução, quando aplicável.
- Classe: falha, aviso ou mensagem.
- Subsistema.
- Condição de disparo.
- Sintoma observado.
- Causas possíveis.
- Procedimento de diagnóstico.
- Solução validada.
- Condições para reset.
- Referência documental.
- Nível de dificuldade.
- Status de validação.

Não apresentar causas especulativas como soluções validadas. Distinguir conteúdo confirmado, hipótese e orientação didática.

## 14. Modos de aprendizagem

![Modos de aprendizagem](imagens/modos_aprendizagem.png)

### 14.1 Demonstração

O sistema apresenta automaticamente componentes, sequências e fenômenos, com explicações e visualizações guiadas.

### 14.2 Laboratório

O aluno pode alterar parâmetros autorizados, acionar comandos, observar variáveis, testar dispositivos e acompanhar as consequências.

### 14.3 Desafio

O aluno recebe uma missão ou falha e precisa concluir uma tarefa sem receber imediatamente a resposta. O instrutor define critérios e nível de ajuda.

### 14.4 Gestão educacional

- Cadastro de cursos e módulos.
- Trilhas de aprendizagem.
- Exercícios por competência.
- Pontuação e critérios de aprovação.
- Registro de tentativas.
- Relatórios do instrutor.
- Evidências e histórico de aprendizagem.

## 15. Requisitos não funcionais

| ID | Requisito | Critério inicial |
|---|---|---|
| RNF-01 | Modularidade | Módulos desacoplados e interfaces documentadas |
| RNF-02 | Extensibilidade | Adicionar dispositivo sem reescrever o núcleo |
| RNF-03 | Rastreabilidade | Ligar componente, circuito, tag, alarme e exercício |
| RNF-04 | Usabilidade | Interface adequada a aluno e instrutor |
| RNF-05 | Desempenho | Meta definida após teste do modelo 3D real |
| RNF-06 | Portabilidade | Projetos e configurações exportáveis |
| RNF-07 | Reprodutibilidade | Cenários de falha repetíveis |
| RNF-08 | Segurança digital | Controle de acesso e proteção de conexões externas |
| RNF-09 | Observabilidade | Logs de eventos, erros e estados |
| RNF-10 | Manutenibilidade | Código, dados e documentação versionados |

## 16. Segurança e limitações

O ESA é um simulador didático. Qualquer representação de scanner, parada de emergência, circuito de segurança, intertravamento, velocidade segura ou função de proteção será uma representação virtual para aprendizagem.

O ESA:
- Não certifica PL, SIL ou categoria de segurança.
- Não substitui análise de risco.
- Não substitui testes de validação em hardware real.
- Não deve ser conectado a máquinas em produção sem projeto de integração, análise de risco e autorização.
- Deve identificar visualmente quando um sinal é simulado e quando vem de um controlador externo.

## 17. Plano de desenvolvimento

| Fase | Atividades | Entrega / gate |
|---|---|---|
| 1. Descoberta | Inventário, formatos, versões, análise do projeto-fonte | Relatório de engenharia do AMR |
| 2. SRS | Requisitos, casos de uso, interfaces, arquitetura e aceitação | Especificação aprovada |
| 3. Modelo de dados | Componentes, tags, diagramas, alarmes e relações | Biblioteca e esquema de dados |
| 4. Protótipo 3D | Importação e interação com o AMR | AMR 3D explorável |
| 5. Núcleo | Estados, eventos, movimento e dispositivos virtuais | Simulação autônoma |
| 6. Navegação | ANS+, indução, PGV e transições | Laboratório de navegação |
| 7. Integração | Interfaces Siemens e protocolos selecionados | Modo integrado validado |
| 8. Diagnóstico | Falhas, alarmes, causas e exercícios | Laboratório de troubleshooting |
| 9. Ensino | Aulas, desafios, avaliações e relatórios | Ambiente educacional |
| 10. Validação | Comparação com comportamento real e correções | Versão piloto |

Cada fase deverá possuir critérios de entrada e saída, responsável, riscos, evidências e controle de versão. Estimativas de prazo só devem ser feitas após avaliar volume e qualidade dos arquivos.

## 18. Escopo do primeiro MVP

O primeiro MVP deverá provar que o conceito funciona antes de expandir o produto.

### Entregas mínimas

1. Um AMR de referência importado em 3D.
2. Árvore de componentes navegável.
3. Uma seleção de componentes ligada ao projeto elétrico.
4. Mapa inicial de tags e sinais do S7-1500.
5. Máquina de estados simplificada, validada contra o projeto-fonte.
6. Um cenário de movimentação.
7. Um cenário de navegação híbrida demonstrativo.
8. Um cenário de falha com diagnóstico.
9. Uma atividade de aprendizagem com critério de conclusão.

### Critérios de aceite do MVP

- O modelo 3D corresponde ao equipamento de referência em escala e conjuntos principais.
- O aluno consegue selecionar um componente e consultar seus dados.
- Existe rastreabilidade demonstrável entre componente, circuito e sinal.
- A sequência simulada possui comportamento documentado.
- A falha injetada produz sintoma coerente e repetível.
- O sistema identifica claramente dados reais, simulados e ainda não validados.

## 19. Riscos e estratégias de mitigação

| Risco | Impacto | Mitigação |
|---|---|---|
| Projeto-fonte incompleto | Mapeamento incorreto | Inventário e lista de lacunas |
| Bibliotecas proprietárias | Integração limitada | Modelos comportamentais próprios |
| Modelo 3D pesado ou sem hierarquia | Baixo desempenho | Simplificação e níveis de detalhe |
| Versões Siemens incompatíveis | Integração indisponível | Matriz de versões e testes antecipados |
| Dados insuficientes de navegação | Simulação imprecisa | Definir níveis de fidelidade e validar |
| PGV não identificado | Modelo incorreto | Confirmar fabricante, modelo e interface |
| Confusão entre simulado e real | Risco operacional | Identificação visual e logs de origem |
| Escopo excessivo | Atraso e retrabalho | MVP e gates de aprovação |

## 20. Pendências que precisam ser resolvidas

1. Qual é o modelo, fabricante e versão do AMR?
2. Qual versão do TIA Portal e firmware da CPU S7-1500?
3. Quais versões e componentes do SIMOVE Carrier Control e ANS+ estão instalados?
4. Qual é o fabricante e modelo do PGV?
5. Quais dispositivos realizam a navegação por indução e quais frequências/referências utilizam?
6. O modelo 3D está em STEP, JT, SolidWorks, Inventor ou outro formato?
7. Qual software foi usado para gerar os diagramas elétricos?
8. Quais interfaces estão disponíveis para conexão com o S7-1500 ou PLCSIM?
9. Quais partes do software-fonte podem ser analisadas e reutilizadas segundo as licenças aplicáveis?
10. Qual será o sistema operacional e o ambiente de distribuição do ESA?

## 21. Próxima sequência prática

A sequência recomendada é:

**Passo 1 — Receber os arquivos:** projeto TIA Portal, diagramas elétricos, modelo 3D e documentação de navegação.

**Passo 2 — Criar inventário:** registrar arquivos, versões, formatos, integridade e lacunas.

**Passo 3 — Analisar o controle:** extrair blocos, tags, estados, sequências, alarmes e interfaces relevantes.

**Passo 4 — Criar matriz de rastreabilidade:** componente → circuito → I/O → tag → função → alarme → atividade didática.

**Passo 5 — Fechar o SRS:** transformar as descobertas em requisitos verificáveis e critérios de aceite.

**Passo 6 — Construir o MVP:** começar pelo AMR 3D, dados reais e uma sequência funcional de ponta a ponta.

---

## Apêndice A — Matriz de rastreabilidade recomendada

| ID | Componente | Circuito | Sinal/tag | Função | Alarme | Exercício |
|---|---|---|---|---|---|---|
| A preencher | A preencher | A preencher | A preencher | A preencher | A preencher | A preencher |

## Apêndice B — Regras de documentação

- Toda informação técnica deve possuir origem identificável.
- Separar informação confirmada, hipótese e decisão de projeto.
- Preservar fabricante, modelo, revisão e versão dos documentos.
- Não inventar parâmetros, frequências, tolerâncias ou endereços.
- Manter histórico de alterações.
- Relacionar cada requisito a um teste ou critério de aceite.
- Utilizar nomes e identificadores consistentes entre 3D, elétrica, software e diagnóstico.

## Apêndice C — Glossário

| Termo | Significado no contexto do ESA |
|---|---|
| AMR | Autonomous Mobile Robot |
| AGV | Automated Guided Vehicle |
| ANS+ | Sistema Siemens de navegação laser |
| Carrier Control | Tecnologia SIMOVE para controle de veículos, conforme escopo instalado |
| SLAM | Simultaneous Localization and Mapping |
| PGV | Designação do sistema de posicionamento informado; fabricante/modelo a confirmar |
| PLC/CLP | Controlador lógico programável |
| I/O | Entradas e saídas |
| Digital Twin | Representação digital conectada a dados e comportamento do ativo |
| MVP | Produto mínimo viável |
| SRS | Software Requirements Specification |


## 22. AMR Explorer — exploração tridimensional completa e modular

### 22.1 Conceito geral

O ESA deverá permitir duas escalas complementares de exploração: a visualização do AMR completo e a exploração aprofundada de sistemas, subsistemas e componentes individuais. O usuário poderá selecionar um conjunto no modelo 3D, isolá-lo, ocultar os demais elementos, consultar sua composição e retornar à visão global sem perder o contexto.

![Visão geral e modular dos sistemas do AMR](imagens/visao_modular_sistemas_amr.png)

A imagem acima é uma referência conceitual de organização visual. Ela não representa a configuração física validada do AMR de referência. A geometria, os componentes, os fabricantes e as conexões definitivas deverão vir do modelo 3D, projeto elétrico e lista de materiais reais.

### 22.2 Árvore hierárquica de sistemas

A estrutura inicial de navegação deverá contemplar:

| Sistema | Componentes e elementos a explorar |
|---|---|
| Direção e tração | Motores, drives, rodas, redutores, encoders, freios e transmissão |
| Energia e alimentação | Bateria, BMS, contatores, pré-carga quando existente, fusíveis, conversores e distribuição |
| Segurança | Controlador de segurança, scanners laser, emergência, reset, sensores e dispositivos de proteção |
| Navegação e posicionamento | ANS+, sensores de indução/frequência, PGV, encoders e referências locais |
| Automação e controle | S7-1500, módulos de I/O, módulos de comunicação e dispositivos distribuídos |
| Operação e comandos | IHM, botões, seletores, sinalizadores e buzzer |
| Mecanismos e acessórios | Elevação, mesas, roletes e mecanismos específicos do equipamento |
| Comunicação | PROFINET, switches, WLAN e interfaces efetivamente presentes |

A árvore é uma proposta inicial. A estrutura final deverá refletir a arquitetura real e poderá ser reorganizada conforme os conjuntos identificados no inventário técnico.

### 22.3 Interação por componente

Cada componente selecionável deverá possuir uma ficha técnica vinculada à base de dados do projeto, contendo, quando disponível:

- Identificação única e posição no modelo 3D.
- Sistema e subsistema ao qual pertence.
- Fabricante, modelo, código e revisão.
- Função no equipamento.
- Dados técnicos e parâmetros relevantes.
- Documentação e manual associados.
- Referência cruzada ao projeto elétrico, folha, circuito, borne e conector.
- Sinais de entrada e saída, tags e endereços do PLC.
- Blocos de programa relacionados.
- Estados operacionais e comportamento simulado.
- Alarmes, diagnósticos e exercícios associados.

O componente deve ser uma entidade única no modelo de dados. A representação 3D, a ficha técnica, o circuito elétrico, as tags do PLC e o comportamento de simulação serão referências diferentes para o mesmo identificador de componente, evitando cadastros desconectados.

### 22.4 Exemplo — sistema de direção e tração

O usuário deverá poder selecionar o sistema de direção e tração e visualizar seus componentes, incluindo, conforme a configuração real:

| Componente | Interação didática prevista |
|---|---|
| Motor de tração | Comando, sentido, velocidade e estado |
| Motor de direção | Referência angular, posição e estado |
| Drive | Habilitação, referências, diagnóstico e falhas simuladas |
| Encoder | Pulsos, velocidade e posição estimada |
| Contator | Comutação e verificação de realimentação |
| Freio | Aplicação/liberação condicionada a permissivos |
| Roda e transmissão | Rotação e deslocamento visual |
| Conversor de energia | Estados e variáveis elétricas simuladas |

Exercício ilustrativo: o aluno desenvolve no TIA Portal a lógica de habilitação do drive, verifica permissivos, libera o freio e comanda o motor. O ESA recebe os comandos, atualiza o comportamento virtual e devolve ao controlador os estados dos sensores simulados.

### 22.5 Exemplo — sistema de energia

O módulo poderá apresentar bateria, BMS, contatores principais, circuito de pré-carga quando existente, proteções, conversores DC/DC e distribuição de energia. Variáveis como tensão, corrente, potência, estado de carga e temperatura só deverão ser exibidas quando existirem dados de referência ou quando estiverem claramente identificadas como valores didáticos simulados.

### 22.6 Exemplo — sistema de segurança

O módulo poderá permitir a exploração dos scanners laser, campos de proteção, botões de emergência, reset, sensores de presença, fins de curso, controlador de segurança e sinalização. O usuário poderá provocar eventos didáticos e observar as respostas lógicas e visuais do sistema.

**Limite de segurança:** o ESA não certifica PL, SIL ou categoria, não valida funções de segurança e não substitui análise de risco, testes em hardware real ou comissionamento. Toda função de segurança simulada deverá ser identificada como didática.

## 23. Integração entre componente, elétrica e TIA Portal

A navegação do ESA deverá conectar três dimensões de engenharia:

1. **Engenharia do componente:** identificação, função, fabricante, modelo, dados técnicos e documentação.
2. **Engenharia elétrica:** alimentação, terminais, conexões, proteções, folhas e referências cruzadas.
3. **Automação:** tags, endereços, sinais, blocos, comandos, estados, diagnósticos e comunicação com o controlador.

Ao selecionar um componente no AMR 3D, o usuário deverá poder abrir o circuito elétrico correspondente e consultar as variáveis e blocos relacionados no projeto de automação. Quando a integração com TIA Portal estiver ativa, o ESA deverá apresentar a origem dos sinais e distinguir dados simulados de dados recebidos do controlador.

### 23.1 Laboratórios de programação associados aos sistemas

| Laboratório | Técnicas e aplicação |
|---|---|
| Direção e tração | LAD/SCL, intertravamentos, controle de velocidade, permissivos e diagnóstico de drives |
| Energia | Estruturas de dados, supervisão de bateria, estados, alarmes e estratégias de operação |
| Segurança didática | Tratamento de estados, reset, permissivos e análise de eventos, sem substituir programação/validação de segurança real |
| Navegação | Máquinas de estados, sequenciamento, tratamento de timeout e integração de sensores |
| Operação | Gestão de modos, comandos, IHM e tratamento de falhas |
| Comunicação | Diagnóstico de conexão, qualidade de dados, timeout e recuperação |

## 24. Requisitos específicos — exploração modular e interação

| ID | Requisito | Critério de aceitação inicial |
|---|---|---|
| ESA-REQ-3D-001 | Visualização global e modular | Alternar entre AMR completo e módulos sem perder contexto |
| ESA-REQ-3D-002 | Árvore hierárquica | Navegar por sistema, subsistema, conjunto e componente |
| ESA-REQ-3D-003 | Isolamento de conjuntos | Ocultar, destacar ou explodir visualmente conjuntos selecionados |
| ESA-REQ-3D-004 | Ficha técnica contextual | Abrir dados e documentação do componente selecionado |
| ESA-REQ-3D-005 | Rastreabilidade elétrica | Localizar circuito, folha, borne e conexão quando mapeados |
| ESA-REQ-3D-006 | Rastreabilidade de automação | Relacionar componente a sinais, tags e blocos do PLC |
| ESA-REQ-3D-007 | Comportamento interativo | Alterar estados didáticos e observar respostas coerentes |
| ESA-REQ-3D-008 | Diagnóstico | Associar falhas, sintomas, alarmes e exercícios ao componente |
| ESA-REQ-3D-009 | Origem dos dados | Distinguir valores reais, simulados e ainda não validados |

### 24.1 Recomendação de arquitetura de dados

O ESA deverá manter uma base única de componentes e sistemas. Um drive, por exemplo, não deverá ser cadastrado separadamente no 3D, no visualizador elétrico e no módulo PLC. Um identificador único deverá relacionar:

**Componente → modelo 3D → circuito elétrico → terminais → I/O → tag → bloco PLC → comportamento simulado → alarme → exercício.**

Essa rastreabilidade é um dos principais diferenciais técnicos do ESA e deverá ser considerada desde o desenho do modelo de dados.

### 24.2 Modos de exploração

- **Exploração:** conhecer o AMR completo, navegar pela árvore e selecionar componentes.
- **Engenharia:** consultar dados, diagramas, conexões e relações entre sistemas.
- **Simulação:** interagir com dispositivos e observar respostas do modelo virtual.
- **Laboratório:** desenvolver lógica no TIA Portal, provocar falhas e diagnosticar resultados.


---

**Fim do documento — ESA v1.1 — complemento de exploração modular**

Este documento é uma base viva de engenharia. Deve ser atualizado à medida que os arquivos reais forem analisados e as decisões técnicas forem validadas.
