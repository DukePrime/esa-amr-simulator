# Ponte PLCSIM Advanced ↔ drive virtual

Status: **Parte 1 escrita, ainda NÃO executada** (25/12/2026). Não foi testada: foi escrita a partir da documentação da API e sem acesso a um PLCSIM Advanced aqui. Pode precisar de ajuste na primeira execução (o script imprime a lista de métodos da API para facilitar).

## Parte 1: a API alcança a CPU e os endereços?
`EXECUTAR-parte1.bat` (duplo clique) roda `plcsim-ponte-parte1.ps1`, que:
1. carrega a API do PLCSIM Advanced instalada no PC;
2. conecta **somente** à instância `AMR_Test` já criada no painel (recusa qualquer outra; nunca cria, liga, para, coloca em RUN, nem remove instâncias);
3. escreve A5 5A em `%IB1/%IB2` e lê de volta;
4. fica em eco: o que o PLC põe em `%QB1/%QB2` aparece em `%IB1/%IB2`.

Não abre porta de rede. **Para parar:** Ctrl+C ou feche a janela. O registro fica em `logs\`.

Para ver o eco mudar, altere `%QB1`/`%QB2` no TIA (tabela de observação, online com o `Software PLC_2`).

## Parte 2 (depois): ligação com o drive virtual
A lógica do drive fica na página (`dist/drive-virtual.html`). A ponte vai trocar dados com ela por localhost (escutando só em 127.0.0.1). Só começa depois que a parte 1 provar que a API funciona.
