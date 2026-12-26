# 10 · Modelo 3D real do AMR na vista do chassi (Em revisão)

**Origem:** GLB do CAD fornecido pelo usuário (`SL250905 - AGVs Logísticos Ônibus MBB - Durr.glb`, 70 MB). Confirmado nele: 2843 nós planos, 482 malhas, ~1,8 milhão de triângulos, exportado por THREE.GLTFExporter; módulos de tração/direção a x = ±735 mm; motor `TZ08-D15S04-FS` ×2; placa-base `P015455-BASE_TRAÇÃO_DIREÇÃO` ×2.

**Lido do CAD:** frente = +X (`P015514-CHAPA_FRONTAL` em x = +1085 mm, `P015525-CHAPA_TRASEIRA` em −1085). As peças "ESQUERDA" ficam em z = +455, que é o lado direito de quem anda para +X: os nomes de lado parecem seguir quem olha o AMR de frente (a confirmar). Distância entre módulos: 1,47 m, já usada no simulador. Roda Ø200 × 60 mm, medida na malha do TZ08.

**Decisões de projeto:** o CAD não separa roda e direção. Gira com a direção a peça TZ08 inteira, inclusive o anel superior, que no conjunto real pode ser fixo (não separado no CAD). Paralamas, barras e suportes ficam fixos. A marca amarela na roda e as cores azul/laranja da vista transparente não existem no CAD.

## Passo a passo
1. Gerar o modelo leve (uma vez, precisa do GLB real):
   `npm i --no-save @gltf-transform/core meshoptimizer` e depois `node scripts/prepara-glb.mjs "<caminho do GLB real>"` (saída: `ui/modelo/amr-leve.glb`, ~7,5 MB). Variáveis `RAZAO` e `ERRO` ajustam a simplificação.
2. Gerar a página: `node scripts/build-standalone.mjs`.
3. Usar na ponte: copiar `amr-leve.glb` para a pasta da ponte (`Ponte_PLC_real`), junto de `drive-virtual.html` e do `plcsim-ponte-parte3.ps1` novo (rota `/modelo/amr-leve.glb`), reiniciar a ponte e abrir `http://127.0.0.1:8402/`.
4. Sem a ponte: abrir `drive-virtual.html` e clicar em **Carregar modelo (.glb)** no quadro 5, escolhendo `amr-leve.glb`.
5. Conferir: marcar **Corpo transparente (ver rodas e direção)**, logo abaixo do título do quadro 5. A roda motriz aparece em azul e a roda em laranja. Com ângulo positivo o módulo gira para a esquerda; com velocidade, a marca amarela da roda gira. Também dá para arrastar a câmera e olhar por baixo.

**Teste registrado (26/12/2026):** primeira versão no PC com `AMR_Test`: modelo carregado, 4 drives em operação, 29,8° e 100 rpm. Versão corrigida no PC (26/12, `AMR_Test`): direção ±30° e 100 rpm, módulo gira com o ângulo e a marca da roda muda entre prints. Sentido conferido no PC: ângulo positivo vira a roda para a esquerda. Paralamas fixos: uma comparação de prints indica que sim; falta o usuário confirmar a olho. `npm test`: 60 passam.

## Conjunto de tração e direção (quadro do módulo)

Fonte: `D:\! Selettra IA\ESA\09_Simulacao_3D\Modelos_3D\motor.glb` (CAD do TZ08-D15S04-FS).
Depois do `prepara-glb.mjs`, rodar `node scripts/prepara-motor.mjs "<motor.glb>"`, que acrescenta o nó `ESA_Motor` ao `amr-leve.glb`.

Legenda informada pelo usuário: **BG** fins de curso direito e esquerdo; **BS** encoder de direção (não é acoplado ao motor); **MA** motor de tração, com encoder interno. A posição do **motor de direção** foi marcada pelo usuário na tela (conjunto do pinhão oposto ao do BS).

- Confirmado pelo CAD e pelas imagens de referência: a forma do conjunto.
- Hipótese: BS no conjunto do outro pinhão (por eliminação e pelo desenho de referência); os lados esquerdo e direito dos fins de curso são os indicados pelo usuário; a vista inicial é a do lado dos sensores, em que o esquerdo aparece à esquerda.
- Decisão de projeto: cores ilustrativas; o conjunto inteiro gira com a direção (no AMR real parte do topo pode ser fixa no chassi); o anel de envelope de giro do CAD foi removido.
