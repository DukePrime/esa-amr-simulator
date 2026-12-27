# Checkpoint atual: 27/12/2026 02:15 (Brasília)

Detalhes em [checkpoints/2026-12-27.md](checkpoints/2026-12-27.md).

- Na `main`: vista 3D aprovada e ficha da peça (PR 11 e PR 12). No branch `claude/project-thread-0ej6t5`, sem merge: abas Energia, Segurança e Elevação, miniaturas e bateria virtual.
- `Teste_CM_CAN` (PLC_2) compila com 0 erros; nada baixado.
- **Para retomar:** responder "pode ligar a bateria" (editar o `Main` do teste e a bateria virtual escrever no PLC de teste). A coordenação havia mandado seguir, mas o trabalho parou antes por causa deste checkpoint.
- Abas Navegação, IHM e Automação/comunicação: pausadas até a estratégia ser aprovada.

---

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
