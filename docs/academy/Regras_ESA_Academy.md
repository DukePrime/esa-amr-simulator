# ESA Academy · Regras de criação dos insumos

**Versão 0.3 · 30/12/2026 · Status: Em revisão**

## 1. Fontes de dados, em ordem de confiança
| Fonte | Onde está | Serve para | Cuidado |
|---|---|---|---|
| Projeto TIA do AMR | Cópia `ESA\04_Automacao\Projetos_TIA\AMR_copia_leitura` | Lógica, blocos, endereços, parâmetros, nós CAN | Só leitura: sem salvar, compilar ou baixar. Parâmetros lidos offline são valores iniciais |
| Projeto elétrico E250905.AGV.001 R1V3 | Arquivos do projeto | Componentes, cabos, bornes, disjuntores, folhas | Documento do cliente: folhas não vão para o GitHub |
| Manual de operação | Arquivos do projeto | Modos, operação, posição de itens | Documento do cliente, com contatos pessoais: nunca vai para o GitHub |
| CAD do AMR (STEP/GLB) | PC do usuário | Posição e forma das peças | Conferir direitos de uso antes de ensinar terceiros |
| Lista de peças (BOM) | Projeto elétrico | Modelos e quantidades | |
| Documentos do ESA | `docs/` do repositório | Matrizes, mapa de bytes, tutoriais | São resumos: em caso de dúvida, voltar à fonte |
| Teste no PLCSIM `AMR_Test` | Registro em `docs/CRONOLOGIA.md` | Comportamento real do bloco | PLCSIM não é a máquina |
| Fabricante e internet | Endereço citado | Dados de catálogo | É **hipótese** até conferir no AMR |

**Quando duas fontes divergem** (exemplo: redução 44,57 no TIA e 27,48 no site), registrar as duas, mostrar ao usuário e não escolher sozinho. Erro na lógica original: mostrar antes de mudar.

## 2. Classificação de cada informação
- **C**: confirmado em arquivo do projeto (citar arquivo, folha, página ou bloco).
- **U**: informado pelo usuário.
- **H**: hipótese.
- **D**: decisão de projeto do ESA.
- **—**: não mapeado. Não se preenche por suposição.

## 3. Como cada insumo é criado
| Insumo | Feito a partir de | Como | Quem valida |
|---|---|---|---|
| Guia do padrão | Blocos originais | Regra descrita com exemplo próprio, sem copiar código | Usuário |
| Ficha do componente | Matriz de rastreabilidade | Um ID ligando 3D, circuito, E/S, tag, bloco, alarme e exercício | Equipe de automação |
| Roteiro da lição | Guia e fichas | Três níveis, com objetivo e critério de aprovação | Usuário |
| Especificação do exercício | Comportamento do bloco original | Entradas, saídas, comportamento, falhas e o que não pode | Usuário |
| Projeto TIA do aluno | `Teste_CM_CAN` | Cópia com E/S prontas e blocos vazios | Teste no PLCSIM |
| Cenários de teste | Especificação | Passo, estímulo, resultado esperado; um bloco errado de propósito deve reprovar | Teste registrado |
| Objetos 3D | CAD | Adaptar, recriar ou modelar no SolidCraft; peça didática marcada como tal | Usuário |
| Desenhos e diagramas | Fichas | Tracejado para hipótese, com a fonte no rodapé | Usuário |
| Prints do TIA | Tela do TIA | Para o tutorial; ficam no PC, fora do GitHub | — |

## 4. Modelo de pasta de uma lição
```
02_Licoes\LNN_Nome
├── roteiro.md          objetivo, níveis, passos
├── fontes.md           cada dado com fonte e classificação
├── especificacao.md    exercício do nível 3
├── testes.md           cenários e resultados
└── evidencias\         prints e registros
```

## 5. Regras de publicação
- Blocos Siemens e do integrador, folhas do elétrico, manual, prints do TIA e binários do CAD não vão para o GitHub.
- Status só vira **Validado** com confirmação do usuário ou teste registrado.
- Toda etapa nova gera uma linha na cronologia.
- O código do aluno fica separado e marcado como do aluno.
- A Academy não certifica PL/SIL nem valida segurança.

## 6. Recursos que podem ser acionados na criação (autorizado pelo usuário em 30/12/2026, quando necessário)
| Recurso | Uso | Limite |
|---|---|---|
| FreeCAD | Modelar e converter peças 3D | Trabalhar em cópia |
| CADCraft | Desenho 2D, DXF e PDF | |
| SolidCraft | Modelar, recriar e adaptar os objetos 3D | Peça didática marcada como tal |
| Siemens (TIA Portal, PLCSIM, documentação) | Programar, testar e consultar | Original só leitura; download de CPU F é do usuário |
| AutoTIA | Ler blocos (decodificador de LAD para SCL) e apoiar o TIA | Ativar quando for preciso; leitor online só em leitura |
| REA | Análise quando não houver outro caminho | Não usar para contornar proteção de blocos Siemens ou do integrador; conferir a licença antes |


## 7. Tutorial de uso ideal (regra incluída em 30/12/2026)
Cada lição e cada ferramenta da Academy tem um **tutorial didático em HTML**, não em PDF, para aproveitar melhor os recursos.
- **Formato:** uma página HTML autocontida por tutorial (abre no navegador, sem servidor), com passos numerados, índice, blocos de código com botão de copiar, avisos "Confirmado / Hipótese / Decisão de projeto" e etiqueta visual de dado real, simulado ou não validado.
- **Recursos:** prints das telas, vídeos curtos por passo (um assunto por vídeo), animações, diagramas (SVG) e, quando útil, elementos interativos (caixas de verificação, "o que acontece se...", quiz curto). Todo recurso visual tem legenda e texto alternativo.
- **Estrutura de cada tutorial:** objetivo, pré-requisitos, passo a passo, resultado esperado, erros comuns e como diagnosticar, exercício, critérios de aceite, fontes.
- **Ideal de uso:** o aluno segue sozinho, no ritmo dele, do ambiente pronto até o resultado verificado no simulador.
- **Onde ficam os arquivos:** tutoriais em `ESA Academy\02_Licoes\<lição>\tutorial\`; prints e vídeos em `05_Evidencias` e referenciados pelo HTML. **Prints e vídeos do TIA ou de material Siemens/integrador não vão para o GitHub**; no repositório entra só o HTML com os recursos próprios (SVG, capturas do simulador sem material protegido). O tutorial completo, com mídia, é distribuído fora do git.
- **Qualidade:** testar o tutorial com uma pessoa da equipe; vídeos sem dados pessoais; arquivos de mídia com tamanho razoável; o HTML funciona offline.
- **Status:** "Em revisão" até o Nagabe aprovar.
