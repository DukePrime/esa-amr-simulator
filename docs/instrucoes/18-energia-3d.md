# 18 · Aba Energia: vista 3D com a posição das peças (27/12/2026)

Status: **Em revisão** (não validado pelo usuário). Didático; não valida segurança.

## Atualização: prévia aprovada aplicada no Godot (27/12/2026)
A vista usa agora `godot/esa_prova/dados/energia_prancha.json` (no git), com os 15 itens numerados, cor por função e legenda. Sem `*`: posição do modelo 3D. Com `*`: posição aproximada lida do projeto elétrico. Botões **Vista 3D** e **Vista de cima**. O usuário aprovou a prévia ("ok aplique no godot"); a tela no Godot ainda precisa da conferência dele. O `energia_posicoes.json` e os níveis cad/provável/zona abaixo ficam como registro da primeira versão.

## O que é
Abaixo do diagrama unifilar da aba Energia há uma vista 3D do AMR (contorno do chassi do CAD, mesmo estilo do Drive virtual) com caixas nas posições das peças de energia. Arraste para girar, roda aproxima, clique numa caixa para selecionar o componente (ficha e diagrama acompanham). A linha abaixo da vista diz o que se sabe da posição do componente selecionado.

## De onde vêm as posições (fonte e nível de evidência)
- **Fonte:** CAD `M005932-CJTO AMR MONTADO COMPLETO.glb` (mesmo referencial do `amr-leve.glb`, conferido em 5 peças). Caixas lidas por `godot/esa_prova/ferramentas/posicoes_glb.js`. O resultado fica em `dados/energia_posicoes.json`, **fora do git** (derivado do CAD, como `modulo_detalhe.json`). Sem esse arquivo a aba mostra um aviso e segue sem a vista.
- **Manual de operação** (documento do cliente, fica fora do git): seções 3.5 a 3.8 confirmam o que fica na traseira (QB1, XG2), o contato de carga na lateral direita e os itens do painel principal.
- **Projeto elétrico:** as folhas de layout (páginas 52 a 65 do PDF) mostram onde cada tag fica. A versão anterior deste arquivo dizia que não havia desenho de layout; isso estava errado.

| Item | Nível | Base |
|---|---|---|
| GB1 bateria | cad | peça `HC-48V105…`; lista de peças dá 423×300×245 mm, o CAD mede ~443×300×245 |
| Contatos de carga (QA7) | cad | peças `CONTATO_CARREGAMENTO_COBRE` ×2 e base de polímero; o contator em si **não foi localizado** |
| QB1 seccionadora | provável | peça `chave_s…` (nome truncado) |
| FC3 disjuntor 100 A | provável | peça `5SP4…` (código 5SP4191-7 da lista), nome truncado |
| FC1, FC2, FC4, FC5 | zona | quatro `BASE_FIXAÇÃO_DISJUNTORES`; qual disjuntor em qual base **não identificado** |
| TB1 fonte, QA4 contator | não identificado | nenhuma peça associada com segurança |
| Resistores (6), suporte de contator | não identificado | existem no CAD; função elétrica não identificada |

Cores na tela: verde = cad, âmbar = provável, azul = zona, cinza = não identificado.

## Posições lidas do projeto elétrico (aplicadas no Godot)
Aproximadas, a partir dos desenhos. Confirmar no AMR.

| Tag | Onde | Folha (página do PDF) |
|---|---|---|
| QB1, XG2 | painel da traseira | Vista traseira (54) |
| FC1, FC2, FC3, FC6 a FC14 | régua na lateral direita frontal | 57 e 58 |
| FC4, TB1, FC5, QA4 | gaveta central, acima da bateria | 63 e 64 |
| GB1, QA7, XD1, XD2 | compartimento da bateria | 65 |
| XG1 | lateral esquerda traseira | 62 |

**Divergência em aberto:** o modelo 3D traz uma peça `5SP4…` (provável FC3) na traseira direita, e o projeto elétrico põe o FC3 na régua da lateral direita frontal. Confirmar no AMR qual vale.

## Para conferir (pendências)
1. Abrir o modelo completo e confirmar `chave_s…` e `5SP4…` (nomes truncados).
2. Identificar TB1 e QA4 no CAD (peças com códigos numéricos `1632683`, `1632691`, `1632712`, `1634316`, `1635380` não casam com a lista de peças lida).
3. Aplicar no Godot as posições da tabela acima, depois que o usuário aprovar a prévia.

Capturas (fora do git): `00_Gestao/Imagens/energia_3d_gb1.png`.

## Como repetir para Segurança e as demais abas (plano, 27/12/2026)
O usuário pediu o mesmo para Segurança e outras abas. Reaproveitar o que já existe:
1. Listar as peças do CAD do sistema: `node ferramentas/posicoes_glb.js <glb> "<regex dos nomes>"` (ex.: Segurança: `CAIXA_EMERGENCIA`, `SCANNER_`, `MICS3`, `IME18`, `CAIXA_SELETORA`, `SINALACUST`).
2. Ligar cada peça ao componente do esquema/lista de peças (tag) e classificar: cad / provável / zona / não identificado. Sem evidência = "não identificado".
3. Gravar `dados/<sistema>_posicoes.json` (fora do git) no mesmo formato de `energia_posicoes.json`.
4. Reusar `Vista3DEnergia` (hoje com o caminho do JSON fixo; ao usar em outra aba, parametrizar o caminho) e ligá-la à seleção da aba.
Nota: antes de depender do nome da peça, conferir o manual de operação e as folhas de layout do projeto elétrico.

## Fluxo de energia (27/12/2026, em revisão)
Na aba Energia, ao ligar ou desligar peças pela ficha, a vista 3D mostra pontos correndo nos trechos com tensão (amarelo 48 V, azul 24 V, verde carregamento) e linha cinza nos trechos sem tensão. A energia avança trecho a trecho, a partir da bateria. A lógica é a mesma do diagrama (`EnergiaSim.calc()`), os trechos estão em `fluxos` no `energia_prancha.json` e o efeito em `interface/fluxo_energia.gd`.

- Simulado: indica presença de tensão, não mede corrente nem consumo.
- O trajeto é ilustrativo, não é a rota real dos cabos.
- Nos trechos de carregamento os pontos saem da bateria para mostrar onde há tensão; numa carga real a corrente vai no sentido contrário.
- Durante o exercício de defeito o fluxo fica apagado, para não entregar a resposta.
