# 12 — Mover o AMR inteiro com a lógica original (reta, caranguejo, curva)

Status: **Em revisão** — compilado no `Teste_CM_CAN`, ainda não carregado nem testado.

## Como funciona
- **PLC:** os blocos originais do AMR (biblioteca LSimoveC, modo manual, N-Pivot) calculam ângulo e velocidade dos dois módulos. Eles ficam só no projeto TIA, no PC (não vão para o GitHub).
- **Adaptação (nossa):** `FB_Movimento_AMR` liga a saída desses blocos aos 4 drives. Comando pela `DB_Movimento_Cmd`: `Habilitar` e `vNormX/Y/A` de −1 a 1 (500 mm/s, 350 mm/s, 25°/s).
- **Rampas:** valores iniciais de `DB_Drives_Real` ajustados (`bridge/plc/Drives_Real.scl`).
- **Aula da lógica:** `Treinamento\logica_movimento\` na pasta do projeto, no PC.

## Como comandar
**Ligar** e depois "Mover o AMR": reta = só Frente/trás; caranguejo = Lado; curva = Frente/trás + Giro; giro no lugar = só Giro. As rodas se alinham antes de andar. **Zerar movimento** para o AMR. Para comandar um módulo sozinho: **Parar** e **Ligar** de novo.

## Hipóteses a confirmar no teste
Sentido do ângulo (positivo = esquerda), unidades dos parâmetros, limite de velocidade que no AMR vem da segurança (aberto no simulador) e direção limitada a ±90° (o projeto original permite ±110°).

## Carregar e testar
1. No TIA (`Teste_CM_CAN`), baixe o software do `Software PLC_2` para o `AMR_Test`. Aceite parar os módulos e reinicializar os blocos; deixe a CPU em RUN. A reinicialização é necessária para os novos ângulos proibidos.
2. Feche a janela da ponte, abra `EXECUTAR-parte3.bat` e recarregue a página com Ctrl+F5.
3. Ligar; testar Frente 0,2 m/s, depois Lado, depois Frente + Giro; por último o fim de curso (antes: **Parar** e **Ligar**).
4. Observar: sentido das rodas e do AMR; no caranguejo, se a roda oscila ou inverte perto de 90° (folga de 0,3° até a zona proibida).
