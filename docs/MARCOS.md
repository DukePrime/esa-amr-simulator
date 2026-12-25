# ESA — Marcos do projeto

Atualizar a cada mudança de estado. Primeira versão: **sem data definida** (resposta do usuário em 24/12/2026). Datas-alvo só serão definidas depois que o escopo da Fase 1 for validado (RoadMap, seção 17: "estimativas de prazo só depois de avaliar volume e qualidade dos arquivos").

| Marco | Critério de conclusão | Estado | Data |
|---|---|---|---|
| M0 — Contexto e repositório | pasta oficial, repositório privado, README e CLAUDE.md | **Concluído** | 24/12/2026 |
| M1 — Inventário técnico | arquivos, versões e lacunas registrados; 10 pendências respondidas ou justificadas | Em andamento (5 respondidas ou parciais, 5 abertas) | — |
| M2 — Ligação com o TIA Portal | leitura de blocos, tags e lógica pelo Claude | **Concluído** (somente leitura) | 24/12/2026 |
| M3 — Objetivos e escopo do MVP | persona, ciclo de ensino e ordem de construção aprovados; **v1 só com tração e direção (25/12/2026)** | **Concluído** (decisões do usuário) | 25/12/2026 |
| M4 — Viabilidade do CAN no PLCSIM | teste de bancada em software registrado | **Concluído com ressalva** (PLCSIM V20): bytes do módulo passam nos dois sentidos; a rede CANopen não é simulada; não testado no PLCSIM Advanced. Detalhes em `KF002_erro_compilacao.md` | 25/12/2026 |
| M4b — Decisão sobre o plano B do CAN | usuário decide se o ESA simula os drives por fora | **Aberta** (usuário ainda não decidiu) | — |
| M5 — Matriz de rastreabilidade semente | tag EPLAN ↔ endereço ↔ BOM ↔ nó 3D da fatia 1 | A fazer | — |
| M6 — Projeto-modelo didático (fatia 1) | projeto TIA derivado do SL250905, sem blocos proprietários indevidos | A fazer | — |
| M7 — SRS | requisitos verificáveis com critério de aceite | **Rascunho v0.2 em revisão** (`docs/04-SRS.md`); escopo da v1 decidido, lista de requisitos sem aprovação | 25/12/2026 (rascunho) |
| M8 — Protótipo 3D | AMR do GLB com árvore de sistemas e seleção | A fazer | — |
| M9 — Ponte PLC ↔ ESA | PLC simulado comanda o AMR em 3D | A fazer | — |

Ordem de construção do AMR completo: tração e direção, energia, segurança didática, elevação, navegação, diagnóstico (transversal). Ver `docs/00-objetivos-revisados.md`, seção 6.
