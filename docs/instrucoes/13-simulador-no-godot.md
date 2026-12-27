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
