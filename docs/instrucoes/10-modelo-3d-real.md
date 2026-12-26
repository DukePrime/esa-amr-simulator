# 10 · Modelo 3D real do AMR na vista do chassi (Em revisão)

**Origem:** GLB do CAD fornecido pelo usuário (`SL250905 - AGVs Logísticos Ônibus MBB - Durr.glb`, 70 MB). Confirmado nele: 2843 nós planos, 482 malhas, ~1,8 milhão de triângulos, exportado por THREE.GLTFExporter; módulos de tração/direção a x = ±735 mm; motor `TZ08-D15S04-FS` ×2; placa-base `P015455-BASE_TRAÇÃO_DIREÇÃO` ×2.

**Decisões de projeto / hipóteses (não confirmadas):** o CAD não tem grupos de roda ou direção. Agrupei por posição: tudo abaixo da placa-base (y < 281 mm) a até 260 mm do centro de cada módulo gira com a direção; o rotor da roda é o conjunto de componentes redondos e coaxiais do TZ08. Frente = +X do CAD. O simulador passou a usar 1,47 m entre módulos, lido do CAD (antes 1,2 m estimado); a confirmar na máquina.

## Passo a passo
1. Gerar o modelo leve (uma vez, precisa do GLB real):
   `npm i --no-save @gltf-transform/core meshoptimizer` e depois `node scripts/prepara-glb.mjs "<caminho do GLB real>"` (saída: `ui/modelo/amr-leve.glb`, ~7,5 MB). Variáveis `RAZAO` e `ERRO` ajustam a simplificação.
2. Gerar a página: `node scripts/build-standalone.mjs`.
3. Usar na ponte: copiar `amr-leve.glb` para a pasta da ponte (`Ponte_PLC_real`), junto de `drive-virtual.html` e do `plcsim-ponte-parte3.ps1` novo (rota `/modelo/amr-leve.glb`), reiniciar a ponte e abrir `http://127.0.0.1:8402/`.
4. Sem a ponte: abrir `drive-virtual.html` e clicar em **Carregar modelo (.glb)** no quadro 5, escolhendo `amr-leve.glb`.
5. Conferir: o chassi aparece amarelo; ao mandar ângulo, os conjuntos abaixo da placa giram; ao mandar velocidade, o rotor da roda gira. Se a direção ou a frente estiver invertida, avisar.

**Teste registrado:** Chromium (render em software) carregou o arquivo e desenhou o AMR sem erros de página; `npm test` 60 passam. A animação de roda/direção ainda não foi conferida visualmente.
