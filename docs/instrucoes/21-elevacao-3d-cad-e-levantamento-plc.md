# 21 · Elevação em 3D com peças do CAD e levantamento do que comanda a elevação no PLC

**Status: Em revisão.** Feito em 27/12/2026. Capturas (fora do git): `00_Gestao/Imagens/elevacao_3d_baixada.png` e `elevacao_3d_levantada.png`.

## Parte 1 · 3D da aba CAN 2 (`interface/pagina_can2.gd`, classe `Vista3D`)
Usa o `amr-leve.glb` (CAD do AMR, fora do git) no mesmo estilo da vista do Drive virtual CAN 1: contorno ciano do chassi, módulos de tração/direção e as peças da elevação sólidas. Carrega só quando a aba é aberta.

| Item | Origem | Situação |
|---|---|---|
| 4 conjuntos motor + macaco `TZDS-H1-1500-24` (MA3 a MA6), em x = ±781, z = ±333 mm | CAD | confirmado (posição); canto de cada TL é hipótese |
| Eixo vertical de cada macaco em x = ±859, z = ±307 mm | CAD (células de carga, flanges e buchas centradas aí) | aproximado (deduzido da simetria das peças) |
| 8 sensores `IME18-08BPSZCOK` com a chapa "DETECÇÃO_FUSO", a y ≈ 237 mm (alto) e y ≈ 90 mm (baixo), x = ±804, z = ±307 | CAD | confirmado (posição); que alto = BG11 a BG14 e baixo = BG15 a BG18 é hipótese |
| Mesa (aros, travessas, tampas) e 4 células de carga `MCC-2000KG` que sobem e descem | CAD | confirmado (peças); movimento é simulado |
| Haste do macaco (cilindro amarelo) | ESA | esquemática: o fuso não existe como peça separada no CAD |
| Curso de ≈ 150 mm | distância entre os dois sensores do fuso (147 mm) | estimado; o curso real não foi identificado |
| Frente = +x; TL5 diant. esq., TL6 diant. dir., TL7 tras. esq., TL8 tras. dir. | docs/10 e FB - Lift (FL, FR, RL, RR) | hipótese (ordem) |

**Projeto elétrico:** não traz o posicionamento físico dos motores (só identificação: MA3 a MA6, drives TL5 a TL8, cabos WG30 a WG48, STO XG104/105/203/204, local +H111). A posição vem do CAD. O código do PLC usa os nomes FL, FR, RL, RR para os quatro macacos.

Animação: cada canto move suas células de carga e a haste com a altura simulada; a mesa segue o plano médio dos quatro cantos (inclinação real, pequena); rótulos TL/MA mudam de cor (verde habilitado, âmbar parado, vermelho falha ou disjuntor aberto); sensores acendem quando o simulador os considera acionados. Mouse: arrastar gira, roda aproxima.

## Parte 2 · o que comanda a elevação no PLC (cópia `AMR_copia_leitura`, somente leitura)
- `Program blocks/Lift`: `FB - Lift`, `sys - Lift`, `sys - Lift - External`, `Spindle/sys - Spindle` e `sys - Spindle - PositionControl`, `Resources/sys - Lift - PositionControl` e `sys - Lift - JogControl`, DB `Lift`; segurança em `! - Safety/SFT - Lift`. Drive pelos blocos `Drivers/CIA402/sys - CIA402` e `Drivers/Moons/BLDV/sys - MoonsBLDV`.
- **Destino:** `"Global".interface.mc.fromMc.basic.targetElevation` vira `Request.Data.Setpoint` do `FB - Lift` (GoTo). O `FB - Lift` tem quatro fusos FL, FR, RL, RR, habilita sempre (com atraso de 2 s no bloqueio) e propaga o reset (1 s) aos quatro.
- **Cada fuso (`sys - Spindle`):** habilitar, partir em modo velocidade, resetar, posição-alvo e posição atual (`Encoder.Status.ScaledValue`), `Inputs.HomeSensor`, falha do drive, alarmes de erro de seguimento (mensagens 1 e 2), bits para a IHM (AllWayUp, AllWayDown, LimitSwitch, Fault etc.).
- **Fim de curso:** com RPM positivo, o `sys - Spindle` zera a velocidade quando `HomeSensor` cai (o sensor "home" é o limite superior, ativo-alto em operação). Descendo, zera a velocidade quando a posição do encoder passa do mínimo configurado. O simulador hoje trata o home como posição baixa: **divergência a corrigir** depois de confirmar a polaridade no PLCSIM.
- **Mapa de I/O:** TL5 a TL8 usam o mesmo UDT `udtMoonsBLDV` dos drives de tração: saídas `%Q3000.0`, `%Q3016.0`, `%Q3032.0`, `%Q3048.0` (16 B) e entradas `%I3000.0`, `%I3012.0`, `%I3024.0`, `%I3036.0` (12 B), mais encoders `%ID3048`, `%ID3052`, `%ID3056`, `%ID3060`. O módulo `-KF001.71` no projeto AMR tem nós M1 a M4 e ENC1 a ENC4.

### O que faltaria para o 3D ser bidirecional com o PLCSIM (não implementado)
1. **Teste_CM_CAN:** hoje só tem o `-KF001.70` mapeado (tração e direção). Faltaria um segundo CM CAN (equivalente ao `-KF001.71`) com os endereços 3000 a 3063, ou remapear os quatro drives de elevação para uma faixa livre do projeto de teste.
2. **Lógica de teste:** sem o `FB - Lift`, o comando no PLC seria escrever controlword e velocidade nos quatro blocos de saída (tabela de observação ou um bloco mínimo, só no Teste_CM_CAN, nunca no AMR original).
3. **Ponte:** hoje tem `/painel`, `/cmd`, `/io4` e `/bateria`, só para os drives de tração. Faltaria uma rota nova que leia os quatro blocos de 16 B de saída e escreva os quatro de 12 B de entrada (statusword, velocidade, posição) e os encoders, com o Godot atuando como os drives (como na tração).
4. **Sinais digitais:** disjuntores `%I5.0` a `5.3`, retorno dos freios `%I5.4` a `5.7`, STO `%I6.0` a `6.3`, sensores `%I6.4` a `7.3`, presença `%I4.7`, célula de carga `%IW9`. Esses bytes colidem com os bytes dos drives de tração e com o que já foi discutido para a Energia (`%IB1`/`%IB2`): decidir um módulo digital livre no teste antes de mapear.
5. **Polaridade e escala** (sensores, encoder, curso) continuam não identificadas: validar no PLCSIM.
6. Para o Godot "obedecer" o comando, o sentido é PLC → ponte → Godot (controlword e velocidade movem o 3D) e Godot → ponte → PLC (statusword, posição e sensores). Só a elevação simulada existe hoje (CAN 2 não usa a ponte).

Nada foi alterado, salvo ou compilado no TIA; nenhum código Siemens foi copiado.
