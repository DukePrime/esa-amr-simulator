# Checkpoint atual: 28/12/2026 00:20 (Brasília)

Detalhes em [checkpoints/2026-12-28.md](checkpoints/2026-12-28.md).

- Branch `claude/project-thread-0ej6t5` (sem merge, sem PR): elevação com a lógica original do AMR. Último commit de código: `a0a7b36`.
- `Teste_CM_CAN`: blocos da elevação copiados do AMR (FB - Lift e dependências) e módulo `-KF001.71` no `-KF002` (colado pelo usuário). PLC_2 compila com 0 erros; hardware com 0 erros. Projeto salvo. Nada baixado por mim.
- Ponte (`bridge/plcsim-ponte-parte3.ps1`): rota nova `/elevacao`. Godot, aba CAN 2: opção "Ligar ao PLC de teste". 71/71 testes.
- **Bloqueio:** o download do usuário falhou (print de 28/12): o destino era um PLCSIM genérico `SIM-01500-APLC` R41.24, e a instância `AMR_Test` não aparecia mais registrada no PLCSIM Advanced.
- **Para retomar:** (1) recriar/ligar `AMR_Test` como Software/Open controller (como em 25/12), em RUN; (2) baixar `Software PLC_2` com hardware e software (ação do usuário); (3) rodar `EXECUTAR-parte3.bat`; (4) ligar a aba CAN 2 ao PLC; (5) adicionar linhas na tabela `Elevacao_Teste` e testar. Detalhes em `docs/instrucoes/22-…`.

---

# Checkpoints anteriores

# Checkpoints anteriores

## Checkpoint de 26/12/2026 12:48 (Brasília)

Estado depois do merge: código e documentação estão no `main` ([PR 6](https://github.com/DukePrime/esa-amr-simulator/pull/6) mergeado a pedido do usuário).

## Pronto
| Item | Status |
|---|---|
| Drive virtual (TL1–TL4), ponte com o PLCSIM, partida, velocidade, falhas e vigilância da ponte (v3) | Validado (ver `MARCOS.md`) |
| Controle de ângulo da direção (v4) | Validado por teste registrado; ganhos da malha são estimados |
| Painel de operação e botão "Usar esta página" | Testados no PLCSIM |
| Modelo 3D real, primeira versão | Testada no PC; roda errada e paralamas girando |
| Modelo 3D real, versão corrigida (roda certa, corpo transparente) | **Em revisão**: no PC a direção e a roda se movem; sentido confirmado (esquerda no positivo); paralamas fixos indicados por uma comparação de prints, falta o usuário confirmar |

## Estado do PC
- Pasta: `D:\! Selettra IA\ESA\04_Automacao\Ponte_PLC_real`. Ponte nova instalada (com atualização da lista de tags); versão anterior em `.bak_v4f`.
- `drive-virtual.html` no PC tem o limite de 1500 ms; falta só a correção do aviso "Conecte a página".
- Programa v4 no PLCSIM `AMR_Test`, projeto `Teste_CM_CAN`. O projeto AMR real não foi alterado.

## Para retomar
1. Abrir o PLCSIM Advanced e deixar `AMR_Test` em RUN. Executar `EXECUTAR-parte3.bat` na pasta da ponte.
2. Abrir a página, clicar em **Conectar** e, no Painel de operação, em **Reconhecer falha** e **Ligar**. Não clicar em **Partida dos quatro drives** depois: com os drives já ligados, isso causou erro 4. Se aparecer "outra página", usar **Usar esta página**.
3. No quadro 5, marcar **Corpo transparente** e, pelos controles do **Painel de operação**, mandar velocidade e ângulo para conferir roda e direção (instrução 10).

## Pendências
1. Usuário: confirmar a olho os paralamas fixos no modelo 3D.
2. Conferir na plaqueta ou com o fornecedor: redução da tração (44,57 no DB, 27,48 no site), da direção (140 no DB, 122,5 no site) e corrente do motor de direção (12 A no elétrico, 23 A no site). O simulador usa 44,57 e 140.
3. Confirmar na máquina: 1,47 m entre módulos (lido do CAD) e os lados esquerdo/direito.
4. Ler do projeto real os ganhos da malha de direção e os PDOs restantes do módulo `.71`.
5. Simular corrente e temperatura dos drives.
