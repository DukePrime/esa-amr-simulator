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
