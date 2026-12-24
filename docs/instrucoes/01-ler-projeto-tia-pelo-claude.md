# Instrução 01 — Ler um projeto TIA pelo Claude (somente leitura)

Validado em 24/12/2026 com o projeto `AMR` (TIA Portal V20).

## Pré-requisitos
- TIA Portal V20 instalado e o usuário no grupo Windows "Siemens TIA Openness".
- Servidor local `tia-portal` ativo no computador (ligação com o AutoTIA).
- A pasta do projeto liberada para a sessão do Claude, se for preciso ler arquivos.

## Passos
1. **Abrir o projeto no TIA Portal** pela interface (o Claude não precisa fechar nem salvar nada).
2. Pedir ao Claude para **listar os processos do TIA** e **anexar ao projeto aberto** pelo nome.
3. Ler, nesta ordem: dispositivos, árvore de hardware do PLC, árvore de blocos, tabelas de tags, tags de uma tabela, lógica de um bloco.
4. Para respostas longas, o servidor devolve só o início e um identificador de continuação; o Claude lê as páginas seguintes e junta.

## Cuidados
- Só **um projeto** fica aberto por vez no TIA. Criar outro projeto exige fechar o atual.
- Não compilar, salvar, carregar no PLC nem importar blocos sem pedido explícito.
- O projeto `AMR` contém **alterações de simulação**; ver `docs/01-inventario.md`, seção 12.
- Arquivos `.zap20` não se leem fora do TIA: abrir no TIA antes.
