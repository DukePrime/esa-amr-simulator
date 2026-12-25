# Instrução 04 — Ponte mínima com o PLCSIM Advanced (parte 1)

Status: **Em revisão**. Executado em 25/12/2026 18:27: conexão com `AMR_Test` (Run) e escrita/leitura de %IB1/%IB2 OK. 18:31: %QB1 alterado no TIA (00→01→00), lido pela ponte e ecoado em %IB1, eco OK.

## Objetivo
Provar que um programa externo alcança a CPU virtual `AMR_Test` pela API do PLCSIM Advanced e lê/escreve os endereços do módulo CAN: %QB1/%QB2 (comando do PLC) e %IB1/%IB2 (estado de volta ao PLC). Ainda **sem** o drive virtual.

## Antes de começar
1. PLCSIM Advanced aberto, instância `AMR_Test` ligada e em **RUN** (com o `Software PLC_2` carregado).
2. A pasta `bridge/` do repositório copiada para o PC (ex.: `D:\! Selettra IA\ESA\bridge`).

## Passo a passo
1. Duplo clique em `EXECUTAR-parte1.bat`.
2. A janela mostra: DLL encontrada, instâncias registradas, estado da `AMR_Test`, métodos de E/S da API e um autoteste (escreve A5 5A em %IB1/%IB2 e lê de volta).
3. Depois fica em eco. No TIA (online com o `Software PLC_2`), altere %QB1/%QB2 numa tabela de observação e veja a linha mudar na janela.
4. **Para parar:** Ctrl+C ou feche a janela. A instância não é alterada.
5. Envie ao Claude um print da janela ou o arquivo de `bridge\logs\`.

## Segurança
- Só aceita a instância `AMR_Test`; nunca cria, liga, para, coloca em RUN nem remove instâncias.
- Não abre porta de rede nesta parte.
- Se a CPU escrever em %IB1/%IB2 pelo programa, o autoteste pode falhar: isso é informação útil, não erro da ponte.

## Limites conhecidos
Escrito a partir da documentação pública da API, sem acesso a um PLCSIM Advanced aqui; nomes de métodos podem precisar de ajuste na primeira execução.
