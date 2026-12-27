# 13. Simulador no Godot

**Status:** comando do PLC simulado **Validado por teste no simulador** (26/12/2026); uso com o mouse pelo usuário **Em revisão**.

## O que já existe (`godot/esa_prova`)
3D do AMR, estação que se arrasta no piso, painel de operação (modo local simulado e modo ligado à ponte) e os cálculos dos drives em GDScript. As vistas 2D, o editor de piso e os exercícios ainda não existem.

## Abrir
No PC do usuário: `D:\! Selettra IA\ESA\Godot\esa_prova\ABRIR-godot.bat` (Godot 4.8 em `Ferramentas\Godot`). O modelo 3D não está no git; ver o `README.md` do projeto.

## Comandar o PLC simulado
1. PLCSIM Advanced com `AMR_Test` em RUN e a ponte aberta (`EXECUTAR-parte3.bat`).
2. No Godot, clicar **Assumir ponte** (a página web perde a conexão).
3. **Ligar**, escolher a rotação e o ângulo.
4. Para ver no TIA: `Teste_CM_CAN` online, `DB_Drives_Real` em monitoração (`TL1_VelocidadeRpm`, `TL3_VelocidadeRpm`, `TL2_AnguloAlvoGraus`, `TL4_AnguloAlvoGraus`).
5. **Parar** e **Soltar ponte**.

## Testes
`Godot_v4.8-stable_win64_console.exe --headless --path . --script res://testes/run_tests.gd` (50 testes).

## Interface completa e teste na ponte (27/12/2026)
- Abra com `ABRIR-godot.bat`. A janela repete a página `http://127.0.0.1:8402/`.
- **Conectar ao PLC** liga o Godot à ponte sem tomar a vez de outra página. Se outra página estiver conectada, aparece **Usar esta página**, que assume a ponte (a outra desconecta).
- Teste automático contra o AMR_Test: `godot --path . -- --auto-ponte --saida=<pasta>` (gera `resultado_ponte.json` e capturas; usar só com a ponte do AMR_Test e o programa v5 baixado). No fim ele faz Parar e solta a ponte.
- Capturas da interface sem a ponte: `godot --path . -- --captura --saida=<pasta>` (`--raiox` liga o corpo transparente).
- Vista 3D: o nó `ESA_Motor` do `amr-leve.glb` é o quadro do módulo (legendas BG, BS, MA); sem o glb, usa desenho simplificado.

## Falha injetada e reconhecer (27/12/2026)
O programa do PLC não manda o reset 0080 ao drive virtual: "Reconhecer falha" só limpa o erro do PLC. Depois de **Drive em falha**: 1) envie **0080 Reset de falha** no drive (coluna "Comando do PLC"); 2) **Reconhecer falha** no painel; 3) **Ligar**. Se reconhecer antes do reset do drive, o PLC volta ao erro 2.

## Troca de I/O rápida
O `HTTPRequest` do Godot levava ~90 ms por troca com a ponte e a direção passava de 90° (erro 6) no caranguejo. `nucleo/http_rapido.gd` usa TCP com TCP_NODELAY (~34 ms) só no `/io4`. Teste: `godot --path . -- --diag=lado --saida=<pasta>` (ou `--diag=falha`).

## Aparência do CAD na Vista 3D (27/12/2026)
O `amr-leve.glb` só traz POSITION (sem normais): o Godot sombreava por face e o módulo parecia um bloco chapado. `main.gd` agora recalcula normais suaves (como o three.js) no `ESA_Motor` e nos módulos do chassi, e converte as cores do glb para a mesma aparência da página (roda laranja, corpo prateado).

## Corpo transparente (27/12/2026, pedido do usuário)
Com "Corpo transparente" marcado, cada peça do chassi fica com 5% de opacidade (as camadas somam, então o conjunto aparece como um contorno amarelado). Os dois módulos TZ08-D15S04-FS inteiros (motor de tração, motor de direção, engrenagem, carcaça e roda) ficam 100% opacos: azul com roda laranja. Só esses são separáveis com segurança no glb (nós `ESA_Direcao_Frente/Tras`). As peças `TZDS-H1-1500-24-abEncoder` (4) são encoders, mas não dá para afirmar a que motor pertencem, então ficam no chassi transparente.

## Vista 3D "vidro ciano" (27/12/2026, pedido do usuário)
Com "Corpo transparente": chassi quase invisível (vidro ciano a ~1,6%) com as **arestas do CAD** em ciano com brilho (glow); os dois módulos TZ08 sólidos em prata com a roda laranja; linha amarela tracejada ligando os módulos (**ilustrativa**, não é cabo real); sem scanner (peças SCANNER/MICROSCAN omitidas) e sem controlador; HUD de status (Status, Dianteiro, Traseiro) mantido; legendas de texto sob as vistas removidas. As legendas da vista do módulo permanecem.
As arestas são geradas do glb por `node ferramentas/arestas_glb.js amr-leve.glb chassi_arestas.bin` (gera também `chassi_arestas_casca.bin`) (fica na pasta do projeto Godot; derivado do CAD, não vai ao git). Sem o `.bin`, só falta o contorno. Nas capturas de teste o mouse real é ignorado (`--distc=<m>` ajusta a câmera).

## Corpo transparente só com estrutura, bateria, drives e motores (27/12/2026)
Com "Corpo transparente": todo o interior é ocultado; ficam (1) o **contorno da estrutura** do chassi (só peças grandes, diagonal ≥ 700 mm, passo 5 de `arestas_glb.js`), (2) os dois **módulos de tração/direção** (drives e motores TZ08) sólidos em prata com a roda laranja, (3) as **peças de suporte da bateria** (peças `*_BATERIA_*` do CAD: rolete, guia, trava, batente, encosto) sólidas em verde. **Atenção:** o CAD leve não traz a bateria em si, só o suporte; encoders e demais componentes elétricos não são separáveis com segurança e ficam ocultos. A captura de teste `--captura` também grava `amr_3d_corpo_transparente.png` (1920x1080, só a vista 3D). O PNG de referência fica em `00_Gestao\Imagens\` (fora do git).

**Correção (27/12/2026):** o glb tem a bateria como nó `HC-48V105-15S1P-IP54-V3-20250726` (sólida em verde) e os 4 conjuntos `TZDS-H1-1500-24-abEncoder_*` (motor/macaco nos cantos — **dedução pela posição**, não confirmada), mostrados sólidos em prata como motores. Os suportes `*_BATERIA_*` voltaram a ficar ocultos e a linha tracejada foi removida. Posição de drives MOONS não foi inventada: não está no CAD.

**Ajuste final (27/12/2026, pedido do usuário):** com "Corpo transparente" ficam só o **contorno limpo da estrutura principal** (`arestas_glb.js ... 40 20 1000`) e os **módulos TZ08 (motores de tração e direção)** sólidos. Bateria e os 4 conjuntos TZDS-H1 ficam ocultos.

**Casca do chassi (27/12/2026, pedido do usuário):** as peças da casca (CHAPA_FRONTAL/TRASEIRA, LATERAL_FRONTAL/TRASEIRA/CENTRAL/CANTO, PORTA_LATERAL, TAMPA_LATERAL, FECHAMENTO_TRASEIRO) entram no contorno com arestas mais fortes (branco-ciano, quina de 45°), mostrando as linhas frontal, traseira e lateral. Continuam sólidos só os dois módulos TZ08.

**Vista idêntica ao gabarito (27/12/2026):** "Corpo transparente" reproduz `referencia/vista-aprovada.png` / `render-referencia.cjs`: arestas da casca (quina 45°, 80%) e das peças grandes (≥1500 mm, quina 75°, 40%) em ciano aditivo (`arestas_glb.js` usa exatamente esses critérios), módulos TZ08 sólidos (prata + roda laranja), piso escuro `#23272c` com juntas a cada 520 mm, fundo/neblina `#15181c`, FOV 28, câmera em (0,85R; 1,05R; 1,25R) da caixa do AMR olhando c.y−90 mm e área de vista na proporção 1600:950. Arrastar e zoom continuam; o quadro de status fica. A captura de teste grava `amr_3d_corpo_transparente.png` em 1600x950 para comparar com o gabarito. **Ainda difere:** módulos sem o flat shading do gabarito (ficavam chapados no Godot, usei normais suaves), brilho/glow das linhas é o do Godot (não o blur composto), o rastro azul fica oculto nesta vista.

**Motores detalhados (27/12/2026):** na vista "Corpo transparente" os dois módulos TZ08 do chassi saem e entram os módulos detalhados `ESA_Motor` do `amr-leve.glb` em x=±735 mm, y=3,5 mm, como em `referencia/render-referencia.cjs`: cada componente conexo recebe cor por classe (quadro prata, topo grafite, motor de tração azul, motor de direção verde, molas brancas, encoder roxo, fim de curso vermelho) e arestas escuras a 32°; **só a roda é amarela**. A direção gira o módulo e a roda gira em torno do eixo dela. Gere os dados com `node ferramentas/modulo_detalhe.js amr-leve.glb modulo_detalhe` (cria `modulo_detalhe.json/.bin`, fora do git); sem eles a vista usa os TZ08 de antes. Cores por classe são classificação geométrica do gabarito (hipótese visual), não identificação confirmada de componente.

**Acabamento conforme as fotos (27/12/2026):** paleta do gabarito atualizado a partir das fotos e do desenho do módulo enviados pelo usuário: quadro prata claro com a parte alta (y>212) preta, motores/topo/encoder em cinza-preto, molas pretas, freio zincado (nova classe `freio`), fim de curso prata, roda amarela e cubo ilustrativo (cilindro) no centro da roda. Arestas dos módulos em cinza-azulado 38%. Regerar os dados com `node ferramentas/modulo_detalhe.js amr-leve.glb modulo_detalhe`. O cubo é ilustrativo (as fotos mostram a flange, mas o CAD não tem esse corpo). Luzes extras do gabarito não foram replicadas.

**Giro das rodas corrigido (27/12/2026):** na vista "Corpo transparente" a roda orbitava/balançava porque eu havia deslocado a malha pela translação do nó da roda (cópia do gabarito estático). Agora o nó da roda fica no pivô do CAD (0,48; 100; 0 mm) e a malha e o cubo ficam no referencial dele, exatamente como na vista 3D do módulo: rolagem em torno do eixo z local com `-roll_angle` e direção girando o módulo inteiro em y com `steer_angle_deg`, por módulo (TL1/TL2 e TL3/TL4). Roda e cubo giram juntos.

**Ficha da peça ao clicar (27/12/2026):** nas duas vistas 3D (no chassi só com "Corpo transparente" ligado), passar o mouse destaca a peça com uma caixa amarela e clicar abre a ficha no canto superior direito do quadro; "Fechar" volta. Arrastar (mais de 5 px) e a roda do mouse não abrem ficha. Os dados ficam em `dados/componentes.json` (10 componentes: motores de tração TL1/TL3, motores de direção TL2/TL4, encoders BS1/BS4, pares de fins de curso BG1/BG2 e BG3/BG4, rodas dianteira/traseira), copiados **só** de `docs/07-matriz-rastreabilidade.md`. Cada campo tem valor, status (confirmado, informado pelo usuário, hipótese, decisão de projeto, não validado, não identificado) e origem; campo que a matriz não traz aparece como "não identificado". As três divergências da matriz aparecem nas fichas dos componentes envolvidos. A seleção usa caixas por componente conexo geradas por `node ferramentas/modulo_detalhe.js amr-leve.glb modulo_detalhe` (campo `caixas`); entre as caixas atingidas vale a de menor volume. **Limites:** a identificação no 3D é leitura visual por posição (hipótese, marcada na ficha); no CAD motor, encoder e fins de curso estão fundidos no TZ08; os dois fins de curso de um módulo não são distinguidos (a ficha lista o par); a roda só é selecionada fora do corpo do motor. Teste: `t_componentes_json_valido` e `t_pick_raio_caixa`; a captura `--captura` imprime `PICK ...` para cada classe e salva `pagina_ficha.png`.
