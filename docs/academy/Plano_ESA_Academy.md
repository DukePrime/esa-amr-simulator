# ESA Academy · Plano para validação

**Versão 0.6 · 30/12/2026 · Status: aprovado para início em 30/12/2026** (nada deste plano foi programado ainda)

## 1. Objetivo
O aluno aprende a **ler** o programa padrão de um AMR no TIA Portal, a **modificar** e, quando precisar, a **construir o bloco do zero** dentro do mesmo padrão, vendo o efeito no simulador.

## 2. Para quem (confirmado)
Técnicos e engenheiros da equipe, **estagiários e trainees**. Técnicos e engenheiros já conhecem o básico do TIA Portal (tags, blocos, download no PLCSIM). Estagiários e trainees podem não conhecer, então começam por um nivelamento (M0). Quem já conhece pula o M0 depois de um teste curto (proposta).

## 3. Relação com o ESA
O ESA Academy é um projeto com pasta própria que **usa a base técnica do ESA**: ponte com o PLCSIM, drives virtuais, 3D do CAD, matrizes de rastreabilidade e topologia. O ESA continua sendo o simulador. A Academy cuida de lições, exercícios e correção.

## 4. Três níveis em cada lição
| Nível | O aluno faz | Aprova quando |
|---|---|---|
| 1. Ler | Segue o sinal no bloco original, no elétrico e no 3D | Explica o caminho e acha onde ele trava |
| 2. Modificar | Muda uma rampa ou limite, ou corrige uma falha plantada | O comportamento pedido aparece no simulador |
| 3. Construir | Escreve o bloco a partir da especificação | Passa nos testes de comportamento e de padrão |

## 5. Guia do padrão (primeira entrega)
Escrito a partir do projeto original, com exemplos próprios (sem copiar blocos):
- organização das pastas e nomes;
- um subsistema = `FB - Nome` (lógica) + `Nome` (DB de dados) + blocos `sys - Nome` (apoio);
- `UDT` para os dados de cada dispositivo;
- E/S separada da lógica;
- habilitação, partida, parada, falhas e reset;
- simulação, comentários e o que um bloco precisa ter para ser aceito.

## 6. Ferramentas do aluno
| Ferramenta | Situação |
|---|---|
| Guia do padrão | A criar |
| Projeto TIA do aluno, com E/S prontas e blocos vazios | A criar (parte do `Teste_CM_CAN`, sem alterar o AMR original) |
| Simulador com ponte PLCSIM | Existe (elevação com o bloco original; tração e direção ainda com programa de teste do ESA) |
| Cenários de teste e injeção de falhas | A criar |
| Conferência automática do padrão (nomes e estrutura) | A criar; viabilidade a provar |
| Dicas em etapas e solução de referência | A criar por lição |

**Lição aprendida:** o PLCSIM não lê por fora os membros de um DB otimizado. Os exercícios precisam de uma interface de teste definida (E/S e um DB de teste não otimizado) para a correção funcionar.

## 7. Trilha
| Módulo | Tema | Base que já existe |
|---|---|---|
| M0 | Nivelamento (tags, tipos de dados, FC, FB, DB, UDT, LAD e SCL, download no PLCSIM) e ambiente (ponte e simulador) | Tutoriais do ESA |
| M1 | Tração: partida CiA 402 e velocidade (**lição piloto, parte A**) | Drives virtuais |
| M2 | Direção: ângulo, encoder e fim de curso (**lição piloto, parte B**) | Leitura do `sys - Steer`; BG1 a BG4 mapeados |
| M3 | Sensores e E/S: exercícios complementares | Matriz de tração e direção |
| M4 | Roda completa e cinemática (uso do SIMOVE, sem reescrever) | Topologia e diagrama |
| M5 | Elevação: quatro fusos | Bloco original já move a mesa no PLCSIM |
| M6 | Energia e comunicação (bateria CAN) | Matriz de energia |
| M7 | Segurança, **somente didática** | Matriz de segurança |
| Depois | Navegação, IHM, Fleet Manager | Fase 2 do roadmap |

## 6b. Linguagens
SCL **e** LAD. Cada exercício parte do bloco original correspondente e usa a mesma linguagem dele. Quando o trecho original usar as duas, a lição mostra as duas.

## 8. Lição piloto: tração e direção (roda dianteira)
Um módulo de roda completo: TL1 (tração), TL2 (direção), encoder BS1 e fins de curso BG1 e BG2. É feita em duas partes, na ordem.

| | Parte A: tração (TL1) | Parte B: direção (TL2) |
|---|---|---|
| Ler | Caminho do comando até o drive: `sys - Wheel`, `sys - MoonsBLDV`, `sys - CIA402`, `%Q2000` e `%I2000` | `sys - Steer`, encoder `%ID2048`, fins de curso e a malha de ângulo (uso do SIMOVE) |
| Modificar | Mudar a velocidade e a rampa; achar uma falha de habilitação | Mudar o limite de velocidade; corrigir um fim de curso trocado |
| Construir | Bloco que parte o drive (CiA 402), envia a velocidade em RPM, para e reseta falha | Bloco que leva a roda ao ângulo pedido pelo encoder (controle proporcional) e bloqueia só o sentido do fim de curso |
| Testes do ESA | Partida, velocidade nos dois sentidos, parada, falha do drive e reset | Ir a um ângulo, chegar ao fim de curso, voltar, cabo do sensor rompido, encoder parado |

**Antes da lição (trabalho nosso):** hoje o `Teste_CM_CAN` move tração e direção com um programa de teste do ESA. É preciso trazer os blocos originais para ele, como foi feito na elevação, sem alterar o AMR original.

**A confirmar:** contato dos fins de curso (aberto ou fechado) e associação sensor e borne. O sensor home da elevação é fechado e o simulador errou nisso.

## 9. Pasta no PC
```
D:\! Selettra IA\ESA Academy
├── 00_Plano
├── 01_Padrao_de_programacao
├── 02_Licoes\L01_Tracao_e_direcao
├── 03_Projeto_TIA_aluno
├── 04_Simulador        (cena da Academy no Godot, usando a base do ESA)
└── 05_Evidencias
```

## 10. Regras
- O projeto AMR original nunca é alterado.
- Blocos Siemens e do integrador não vão para o GitHub.
- O código do aluno é uma exceção à regra "toda lógica vem do TIA original": fica separado e marcado como **do aluno**.
- Dado real, simulado e não validado aparecem identificados.
- A Academy não certifica PL/SIL nem valida função de segurança.
- Antes de ensinar terceiros: conferir os direitos de uso do programa e do CAD.

As fontes de dados, a forma de criar cada insumo e a validação estão em `Regras_ESA_Academy.md`.

## 10b. Tutorial de uso
O material do aluno é um tutorial em HTML, didático, com prints e vídeos, que abre sem internet (regra 7 de `Regras_ESA_Academy.md`). Entra na fase 2, junto com a lição piloto.

## 11. Fases e critério de aceite
| Fase | Entrega | Aceite |
|---|---|---|
| 1 | Guia do padrão | Você aprova o texto |
| 2 | Lição piloto completa (os três níveis) com tutorial em HTML | Uma pessoa da equipe faz sozinha |
| 3 | Correção automática da lição piloto | Detecta um bloco errado de propósito |
| 4 | M3 a M5 | Mesmo critério da piloto |
| 5 | M6, M7 e o restante | A definir depois |

## 11b. Controle do projeto
Versões no GitHub, checkpoints para continuar de onde parou e marcos A1 a A6: ver as regras 8, 9 e 10 de `Regras_ESA_Academy.md`. O marco A1 foi aprovado em 30/12/2026; em andamento: A2 e A3.

## 12. Decisões (30/12/2026)
| Pergunta | Resposta |
|---|---|
| Nome | ESA Academy (substitui "ESA Lab") |
| Público | Técnicos, engenheiros, estagiários e trainees |
| Linguagem | SCL e LAD, com os exercícios baseados no original |
| Reaproveitar o ESA | Sim |
| TIA V20 e PLCSIM Advanced por aluno | Sim |
| Lição piloto | Tração e direção |
