# 12 — Mover o AMR inteiro com a lógica original (reta, caranguejo, curva)

Status: **Validado no simulador** (teste registrado em 26/12/2026: reta, caranguejo, curva, giro no lugar e falha). Em aberto: aviso 70B1_0300 nos movimentos com giro.

## Como funciona
- **PLC:** os blocos originais do AMR (biblioteca LSimoveC, modo manual, N-Pivot) calculam ângulo e velocidade dos dois módulos. Eles ficam só no projeto TIA, no PC (não vão para o GitHub).
- **Adaptação (nossa):** `FB_Movimento_AMR` liga a saída desses blocos aos 4 drives. Comando pela `DB_Movimento_Cmd`: `Habilitar` e `vNormX/Y/A` de −1 a 1 (500 mm/s, 350 mm/s, 25°/s).
- **Rampas:** valores iniciais de `DB_Drives_Real` ajustados (`bridge/plc/Drives_Real.scl`).
- **Aula da lógica:** `Treinamento\logica_movimento\` na pasta do projeto, no PC.

## Como comandar
**Ligar** e depois "Mover o AMR": reta = só Frente/trás; caranguejo = Lado; curva = Frente/trás + Giro; giro no lugar = só Giro. As rodas se alinham antes de andar. **Zerar movimento** para o AMR. Os controles por módulo e o **Testar fim de curso** desabilitam o movimento do AMR antes de agir.

## Hipóteses a confirmar no teste
Sentido do ângulo (positivo = esquerda), unidades dos parâmetros, limite de velocidade que no AMR vem da segurança (aberto no simulador) e direção limitada a ±90° (o projeto original permite ±110°).

## Carregar e testar
1. No TIA (`Teste_CM_CAN`): botão direito no `Software PLC_2` → **Carregar no dispositivo → Software (todos os blocos)**, no `AMR_Test`; deixe em RUN. Só assim os valores iniciais (rampas, ângulos) entram: uma carga só das alterações mantém os valores antigos.
2. Feche a janela da ponte, abra `EXECUTAR-parte3.bat` e recarregue a página com Ctrl+F5.
3. Ligar; testar Frente 0,2 m/s, depois Lado, depois Frente + Giro; por último o fim de curso (antes: **Parar** e **Ligar**).
4. Observar: sentido das rodas e do AMR; no caranguejo, se a roda oscila ou inverte perto de 90° (folga de 0,3° até a zona proibida).

## Aviso 70B1_0300 nas curvas e no giro
É esperado com a lógica original: aparece quando o AMR gira acima de cerca de 2,3 °/s. A causa está no bloco de odometria do LSimoveC (análise, em revisão). O aviso só sinaliza; tração e direção continuam. Reta e caranguejo não o disparam.
