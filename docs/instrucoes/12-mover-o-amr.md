# 12 — Mover o AMR inteiro: reta, caranguejo e curva (programa v6)

Status: **Em revisão — não carregar no PLC.** Em 26/12/2026 o usuário definiu a lógica original do AMR como padrão obrigatório; a cinemática própria abaixo será substituída pelos blocos originais.

## Como comandar (Painel de operação → "Mover o AMR")
Primeiro **Ligar**. Depois:
| Movimento | Controles |
|---|---|
| Linha reta | só **Frente/trás** |
| Caranguejo | **Lado** (com ou sem Frente/trás) |
| Curva | **Frente/trás** + **Giro** |
| Girar no lugar | só **Giro** |

**Zerar movimento** para o AMR. As rodas viram primeiro; a tração só anda com as duas a menos de 5° do alvo.
Positivo = frente, esquerda e anti-horário. Os controles individuais de tração e direção desligam o comando do veículo.

## Origem dos valores
- **Lido no AMR real** (`Parameters`, cópia só leitura, valores iniciais offline): pivôs em x = ±735 mm; roda 200 mm; redução 44,57 (tração) e 140 (direção); modo manual 500 / 350 / 25 (frente, lado, giro); ganho de direção 2,5 e velocidade de direção 128.
- **Presumido:** as unidades (mm/s, °/s), que o arquivo não traz; o sentido das reduções.
- **Decisões de projeto:** cinemática própria no formato vXYA do SIMOVE (N-Pivot), sem blocos da Siemens; direção limitada a ±90° (o AMR real permite ±110°), com inversão da tração; saturação proporcional a 500 mm/s por roda; espera das rodas com 5°.
- **Não lido:** a lógica do modo manual do AMR real.
- **Não simulado:** o sentido invertido dos drives do AMR real (`InvertDirection`).

## Instalar
Como na instrução 11: compilar `Drives_Real.scl` no `Teste_CM_CAN` (v5 em `Drives_Real_v5_validada.scl`), **download pelo usuário**, atualizar ponte e página e reiniciar a ponte.

## Testar, nesta ordem
1. Reta: Frente 0,2 m/s; depois ré.
2. Caranguejo: Lado 0,2 m/s; as rodas vão a 90° e o AMR anda de lado.
3. Curva: Frente 0,3 m/s e Giro 10 °/s.
4. Falhas: **Testar fim de curso** durante a operação; depois Reconhecer falha e Ligar. O AMR deve ficar parado até um novo comando.
