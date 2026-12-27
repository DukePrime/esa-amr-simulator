# 18 · Aba Energia: vista 3D com a posição das peças (27/12/2026)

Status: **Em revisão** (não validado pelo usuário). Didático; não valida segurança.

## O que é
Abaixo do diagrama unifilar da aba Energia há uma vista 3D do AMR (contorno do chassi do CAD, mesmo estilo do Drive virtual) com caixas nas posições das peças de energia. Arraste para girar, roda aproxima, clique numa caixa para selecionar o componente (ficha e diagrama acompanham). A linha abaixo da vista diz o que se sabe da posição do componente selecionado.

## De onde vêm as posições (fonte e nível de evidência)
- **Fonte:** CAD `M005932-CJTO AMR MONTADO COMPLETO.glb` (mesmo referencial do `amr-leve.glb`, conferido em 5 peças). Caixas lidas por `godot/esa_prova/ferramentas/posicoes_glb.js`. O resultado fica em `dados/energia_posicoes.json`, **fora do git** (derivado do CAD, como `modulo_detalhe.json`). Sem esse arquivo a aba mostra um aviso e segue sem a vista.
- **Manual de operação:** a pasta `07_Operacao/Manuais_Operador` só tem o README; **não há manual para consultar**. O projeto elétrico (PDF) traz esquemas e lista de peças, **sem desenho de layout**. Então as posições vêm só do CAD, ligadas ao esquema pelos nomes/códigos das peças.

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

## Para conferir (pendências)
1. Abrir o modelo completo e confirmar `chave_s…` e `5SP4…` (nomes truncados).
2. Identificar TB1 e QA4 no CAD (peças com códigos numéricos `1632683`, `1632691`, `1632712`, `1634316`, `1635380` não casam com a lista de peças lida).
3. Se houver manual de operação ou desenho de layout, colocar em `01_Referencia_AMR/Manuais` para confirmar.

Capturas (fora do git): `00_Gestao/Imagens/energia_3d_gb1.png`.

## Como repetir para Segurança e as demais abas (plano, 27/12/2026)
O usuário pediu o mesmo para Segurança e outras abas. Reaproveitar o que já existe:
1. Listar as peças do CAD do sistema: `node ferramentas/posicoes_glb.js <glb> "<regex dos nomes>"` (ex.: Segurança: `CAIXA_EMERGENCIA`, `SCANNER_`, `MICS3`, `IME18`, `CAIXA_SELETORA`, `SINALACUST`).
2. Ligar cada peça ao componente do esquema/lista de peças (tag) e classificar: cad / provável / zona / não identificado. Sem evidência = "não identificado".
3. Gravar `dados/<sistema>_posicoes.json` (fora do git) no mesmo formato de `energia_posicoes.json`.
4. Reusar `Vista3DEnergia` (hoje com o caminho do JSON fixo; ao usar em outra aba, parametrizar o caminho) e ligá-la à seleção da aba.
Nota: antes de depender do nome da peça, procurar manual de operação/layout em `01_Referencia_AMR/Manuais` (hoje vazio).
