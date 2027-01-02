# Aba "Diagrama de blocos" no Godot (tração e direção)

Status: **Em revisão** (01/01/2027, 22:50 Brasília). Aprovado pelo usuário como aba nova ("um novo aba está ótimo"); as abas existentes não mudaram.

## O que é
Uma aba nova, `Diagrama de blocos`, com o diagrama de blocos do TIA (tração e direção) em versão interativa. Blocos e ligações acendem conforme o estado dos drives, com o valor em cada bloco. Clique num bloco para ver selo, fonte e valor. Arquivo: `godot/esa_prova/interface/pagina_diagrama.gd`; registro da aba em `interface/pagina.gd`.

## De onde vêm os estados (regra: o Godot não inventa comportamento)
- Os valores são os dos drives virtuais do ESA. Com a ponte ligada ("Conectar ao PLC"), eles seguem o PLC de teste (`AMR_Test`) e a aba mostra "PLC de teste"; sem a ponte, o mesmo simulador das abas CAN 1 comanda e a aba mostra "simulado".
- Esta aba só mostra; comande pela aba CAN 1 ou pelo TIA.
- **Com sinal:** controlword, velocidade alvo (pulsos/s) e modo por drive (%Q); statusword e erro (%I); ângulo dos encoders; BG1 a BG4; com a ponte, Habilitar e vNorm X/Y/A do comando (SIMOVE).
- **Sem leitura (apagados, selo N):** estado interno de `NP_SteeringControl`, `sys - canOpenSlaves` (nó Operational) e `sys - Wheel`. A ligação SIMOVE → blocos está tracejada (H).

## Conferido por leitura no export do TIA (cópia, sem abrir o projeto)
Export: `D:\! Selettra IA\AGV_IO\tia_export\-100KE1.1\blocks`.
- `sys - Wheel` chama `sys - Train` e `sys - Steer`; cada um instancia o seu `sys - MoonsBLDV` e `sys - CIA402`; `sys - Steer` usa `sys - EncoderTZBOT` (C).
- `FC - Read Inputs`: -BG1 → Front.Right, -BG2 → Front.Left, -BG3 → Rear.Right, -BG4 → Rear.Left (C, programa). O comentário das tags do TIA que põe BG1 e BG3 como "traseira" diverge do programa; vale o programa. O sentido físico de direito e esquerdo continua H.
- O ângulo de acionamento (92°) é decisão de projeto.

## Passos feitos
1. Prévia HTML aprovada: `D:\! Selettra IA\ESA Academy\02_Licoes\M4_Roda_completa\previa\diagrama_interativo_previa.html` (fora do git).
2. Backup da pasta do usuário: `D:\! Selettra IA\ESA\Godot\_backups\esa_prova_antes_diagrama_2027-01-01`.
3. Implementado em `Godot\esa_prova_dev`, testado (72/72 testes), copiado para `Godot\esa_prova` e para `godot/esa_prova` do repositório.
4. Na pasta do usuário: `Godot_v4.8-stable_win64.exe --headless --path . --import` (cache de classes registrou `PaginaDiagrama`).
5. Conferência com prints (fora do git): a janela abre com conteúdo na aba CAN 1 e a aba nova acende ao habilitar os drives (`ESA Academy\02_Licoes\M4_Roda_completa\godot_aba_*.png`). Os prints foram feitos numa instância de teste minha, sem fechar o Godot do usuário.

## Falta
Ver a aba na janela do usuário (reabrir o Godot para carregar a aba nova), conferir com a ponte ligada ao `AMR_Test`, e aprovar o layout.

## Ajuste de tamanho (01/01/2027, 23:05)
Pedido do usuário: blocos menores e sem rolagem. A aba deixou de usar barra de rolagem: o diagrama é desenhado na escala que cabe na área livre (menor entre largura e altura) e fica centralizado; textos de apoio ficaram mais curtos. Na tela 1920x1080 os blocos ficaram cerca de 22% menores que antes (a altura limita); redução maior só deixaria espaço vazio. Não consegui emular janelas menores no teste; a escala é calculada do tamanho real da área. Print: `ESA Academy\02_Licoes\M4_Roda_completa\godot_aba_diagrama_sem_scroll.png` (fora do git).
