# ESA Academy · Regras de criação dos insumos

**Versão 0.5 · 30/12/2026 · Status: aprovado para início em 30/12/2026**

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
├── tutorial.html       o que o aluno abre: passos, prints, vídeos e exercícios
├── midia\              prints e vídeos usados no tutorial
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

## 7. Tutorial de uso (regra do usuário, 30/12/2026)
Cada lição e o uso geral da Academy têm um tutorial **em HTML** (no lugar de PDF), didático e com os recursos da página.

- **Um passo por tela ou bloco:** o que fazer, onde clicar, o que deve aparecer e o que fazer se não aparecer.
- **Prints** com marcação do ponto a clicar, do TIA, do PLCSIM e do simulador.
- **Vídeos curtos**, um por tarefa, com legenda em português.
- **Recursos da página:** índice, busca, imagem ampliável, lista de verificação, dicas escondidas e perguntas ao final.
- **Abre sem internet**, pelo arquivo no PC: `tutorial.html` com a pasta `midia\`.
- **Testado:** uma pessoa que não participou segue o tutorial sozinha antes de ele ser dado como Validado.
- Prints e vídeos com TIA, elétrico ou manual ficam no PC: não vão para o GitHub nem são publicados na internet.
- Não mostrar senhas, licenças, contatos pessoais ou outros projetos abertos nas capturas.

## 8. GitHub (versionamento)
- Repositório: o mesmo do ESA (`DukePrime/esa-amr-simulator`), com a Academy em `docs/academy/` (proposta; um repositório próprio é possível depois).
- A versão que vale dos textos é a do GitHub. A pasta `ESA Academy` no PC é a cópia de trabalho e guarda o que não pode ser publicado (`midia`, prints, vídeos, projeto TIA).
- Trabalho em branch separado. Entrar na `main` (pull request e merge) só com o pedido do usuário.
- Commit pequeno, com mensagem que diga o que mudou, e a linha da cronologia no mesmo commit.
- Se alguém editar um arquivo no PC, a edição é levada ao GitHub antes de uma nova cópia por cima.
- Não vão para o GitHub: itens da seção 5, senhas e licenças.

## 9. Checkpoint (para continuar depois)
- **Quando:** quando o usuário pedir, antes de uma pausa e ao fechar um marco.
- **Onde:** `docs/checkpoints/AAAA-MM-DD.md`, com o mais recente apontado em `docs/CHECKPOINT.md`. Horário de Brasília.
- **Conteúdo:** o que está pronto e com que evidência; o que falta; estado do PC (programas abertos, projeto salvo ou não, o que foi baixado no PLC); próximo passo, na ordem.
- **Para retomar:** ler `docs/CHECKPOINT.md` primeiro.

## 10. Marcos do projeto
Um marco só fecha com o critério de aceite cumprido e a confirmação do usuário. Registrar em `docs/MARCOS.md`.

| Marco | Entrega | Critério |
|---|---|---|
| A1 | Plano e regras | Usuário aprova |
| A2 | Guia do padrão | Usuário aprova o texto |
| A3 | Blocos originais de tração e direção no projeto de teste | Comando do TIA move o simulador e o retorno volta |
| A4 | Lição piloto com tutorial em HTML | Uma pessoa da equipe faz sozinha |
| A5 | Correção automática da piloto | Reprova um bloco errado de propósito |
| A6 | Módulos M3 a M5 | Mesmo critério da piloto |

## 11. Skills de frontend e backend (pedido do usuário, 30/12/2026)
| Parte | O que é | Skills |
|---|---|---|
| Frontend | Tutorial em HTML e telas da Academy no Godot | `frontend-design` (visual e uso), `dataviz` (gráficos), `esa-godot` (simulador) |
| Backend | Ponte PLCSIM, correção dos exercícios, registro dos resultados | `codebase-design` (divisão em módulos), `tdd` (testes antes do código), `senior-engineering-partner` (revisão e segurança), `esa-teste-plcsim`, `esa-padrao-tia` |

Antes de criar ou mudar uma parte, carregar a skill correspondente. O backend é local, no PC do usuário: skills de nuvem (por exemplo, de backend na Vercel) não se aplicam enquanto não houver essa decisão.

