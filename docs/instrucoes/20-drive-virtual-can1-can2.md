# 20 · Drive virtual por rede CAN (CAN 1 e CAN 2)

**Status: Em revisão.** Feito em 27/12/2026. Pedido do usuário: a página Drive virtual Moons passa a ter uma aba por rede CAN, deixando claro a rede e o módulo, incluindo os drives de elevação.

## Abas
- **Drive virtual · CAN 1** (`-KF001.70`, tração e direção): a página original, sem mudar comportamento nem a ligação opcional ao PLC de teste, com uma faixa que diz a rede e o módulo. Rede CAN 1 (folhas 72 e 73): TL1 a TL4, encoders BS1 e BS4 (%ID2048, %ID2052), sensor Götting BG20 (%I2056.0, %QW2064). Nós do TIA: M1 a M4, ENC1, ENC2 e ANT1 (desabilitado). A associação dos nós aos drives e encoders é hipótese (ordem dos endereços).
- **Drive virtual · CAN 2** (`-KF001.71`, elevação): `interface/pagina_can2.gd`. **SOMENTE SIMULADA**: não escreve no PLC nem na ponte; está escrito na tela. TL5 a TL8 (diant. esq., diant. dir., tras. esq., tras. dir.), cada cartão com selo CAN 2 e -KF001.71, estado CiA 402, controlword, statusword, velocidade, altura, encoder, disjuntor FC10/FC12/FC13/FC14, freio QA12 a QA15, STO e sensores BG11 a BG18. Comandos: habilitar os 4, subir, descer, parar, desabilitar, reiniciar, referenciar, reset de falha, velocidade de comando, altura alvo, injetar falha por drive, abrir/fechar disjuntor e acionar STO por canto. Vista lateral e vista 3D com peças do CAD (ver doc 21) e três gráficos no tempo (altura, velocidade, corrente) com um traço por drive.

## Origem (docs/03, 06, 10)
- **Confirmado:** drives MBDV-53SAC 40 A, motores TZDS-H1-1500-24 (MA3 a MA6), disjuntores, retorno dos freios, STO, sensores, endereços %Q/%I 3000 em diante (TL5 %Q3000.0/%I3000.0; TL6 %Q3016.0/%I3012.0; TL7 %Q3032.0/%I3024.0; TL8 %Q3048.0/%I3036.0), encoders BS2, BS3, BS5, BS6 em %ID3048, %ID3052, %ID3056, %ID3060.
- **Hipótese:** canto de cada encoder, freio e sensor (ordem dos endereços); regra do freio (abre com o drive habilitado).
- **Não identificado:** comando do freio, polaridade dos sensores, célula de carga (%IW9), node ID CANopen de TL5 a TL8.
- **Estimado pelo ESA** (`nucleo/elevacao_sim.gd`): curso de cerca de 150 mm (doc 21), 0,5 mm por volta, 10000 contagens por volta, sensor inicial a 2 mm, corrente simulada.
- Não simula a lógica `FB - Lift` / `sys - Spindle` (sincronismo, limites, alarmes); só os 4 drives como unidades com comando conjunto.

## Testes
`t_elevacao_can2` (habilita, sobe, disjuntor aberto para só o canto, STO fecha o freio, referenciar, altura alvo). Total 70/70.

