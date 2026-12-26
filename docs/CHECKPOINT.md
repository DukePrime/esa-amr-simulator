# Checkpoint — 26/12/2026 05:52 (Brasília)

Trabalho pausado a pedido do usuário. Código e documentação estão no branch `claude/project-thread-0ej6t5`, [PR 6](https://github.com/DukePrime/esa-amr-simulator/pull/6) aberto, **sem merge**.

## Pronto
| Item | Status |
|---|---|
| Drive virtual (TL1–TL4), ponte com o PLCSIM, partida, velocidade, falhas e vigilância da ponte (v3) | Validado (ver `MARCOS.md`) |
| Controle de ângulo da direção (v4) | Validado por teste registrado; ganhos da malha são estimados |
| Painel de operação e botão "Usar esta página" | Testados no PLCSIM |
| Modelo 3D real, primeira versão | Testada no PC; roda errada e paralamas girando |
| Modelo 3D real, versão corrigida (roda certa, corpo transparente) | **Em revisão**: no PC o modelo carregou, o corpo ficou transparente e os 4 drives ligaram, sem erro de envio no log. **Falta ver no PC** a roda e a direção girando e os paralamas fixos |

## Estado do PC
- Pasta: `D:\! Selettra IA\ESA\04_Automacao\Ponte_PLC_real`. Página: http://127.0.0.1:8402/ (só abre com a ponte rodando).
- Instalação da versão corrigida: concluída (arquivos conferidos por SHA256; origem em `novo_v4e`). A versão anterior ficou como `.bak_v4d`: para voltar, copiar por cima de `drive-virtual.html`, `plcsim-ponte-parte3.ps1` e `amr-leve.glb`.
- **A ponte está parada** desde 05:50:49, com os drives parados.
- Programa v4 no PLCSIM `AMR_Test`, projeto `Teste_CM_CAN`. O projeto AMR real não foi alterado.

## Para retomar
1. Abrir o PLCSIM Advanced e deixar `AMR_Test` em RUN. Executar `EXECUTAR-parte3.bat` na pasta da ponte.
2. Abrir a página, clicar em **Conectar** e, no Painel de operação, em **Reconhecer falha** e **Ligar**. Não clicar em **Partida dos quatro drives** depois: com os drives já ligados, isso causou erro 4. Se aparecer "outra página", usar **Usar esta página**.
3. No quadro 5, marcar **Corpo transparente** e, pelos controles do **Painel de operação**, mandar velocidade e ângulo para conferir roda e direção (instrução 10).

## Pendências
1. Usuário: confirmar o modelo 3D corrigido e decidir o merge do PR 6.
2. Conferir na plaqueta ou com o fornecedor: redução da tração (44,57 no DB, 27,48 no site), da direção (140 no DB, 122,5 no site) e corrente do motor de direção (12 A no elétrico, 23 A no site). O simulador usa 44,57 e 140.
3. Confirmar na máquina: 1,47 m entre módulos (lido do CAD) e os lados esquerdo/direito.
4. Ler do projeto real os ganhos da malha de direção e os PDOs restantes do módulo `.71`.
5. Simular corrente e temperatura dos drives.
