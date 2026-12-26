# 09 — Programa v4: controle de ângulo da direção (TL2 e TL4)

Status: **Validado (teste registrado, 26/12/2026 04:30)**: download feito, 4 drives em operação e ângulo de TL2/TL4 seguindo o alvo no PLCSIM. Pendente: confirmação do usuário na tela; kP, limite e zona morta seguem estimados. Data: 26/12/2026.

## O que muda em relação à v3
- **Encoders de direção simulados** (decisão de projeto, só simulador): a página calcula o ângulo da roda de cada módulo e a ponte escreve em `%IB49..52` (TL2, dianteira) e `%IB53..56` (TL4, traseira), formato 6004 Position Value (U32, CANopen). Escala: centro 32768 = 0°, 1440° em 65536 valores (baseada no DB `Parameters`: 12 bits × 16 voltas, ±720). Sentido invertido e preset do AMR real **não** simulados.
- **Malha proporcional no PLC** (como o AMR real, que roda em modo velocidade e usa `RPM = kP × desvio`): em `FC_Drives_Real`, para TL2 e TL4, com `ControleAngulo` = TRUE e o drive em Estado 40: `VelocidadeRpm = KpRpmPorGrau × (AnguloAlvoGraus − AnguloGraus)`, limitado a `RpmMax`, zero dentro da zona morta. **Estimados** (os do AMR real não foram lidos): kP = 20 rpm/°, RpmMax = 200 rpm, zona morta 0,2°. Alvo limitado a ±90°.
- A direção do drive virtual passa a ter 3889 cnt/° (calculado, ver `docs/06`, seção 4n); 1 rpm do motor ≈ 0,043°/s da roda.
- Os 4 drives e a vigilância da ponte (Erro 5) seguem iguais à v3. A v3 está guardada em `Drives_Real_v3_validada.scl`.

## Passo a passo
1. Feche a ponte antiga e a página. Os arquivos novos já estão em `Ponte_PLC_real` (`plcsim-ponte-parte3.ps1`, `drive-virtual.html`, `Drives_Real.scl`, `teste-4-drives.ps1`; cópias da v3 com final `.bak_v3`).
2. No TIA, projeto `Teste_CM_CAN`: o bloco já foi importado e compilado (0 erros). Faça o **download** para o PLCSIM Advanced (`AMR_Test`).
3. Abra `EXECUTAR-parte3.bat`, abra a página e clique em conectar (uma página só).
4. `teste-4-drives.ps1 -Modo Ligar` (4 drives em Estado 40).
5. `teste-4-drives.ps1 -Modo Angulo -AlvoFrente 30 -AlvoTras -30`: o ângulo lido do encoder deve ir a ±30° e o desvio cair a ~0; as rodas devem girar na tela.
6. `teste-4-drives.ps1 -Modo Zerar` ao terminar.

Esperado: a direção leva alguns segundos (200 rpm de motor ≈ 8,6°/s da roda); com a ponte parada, Erro 5 como na v3.

## Resultado do teste (26/12/2026, instância `AMR_Test`, logs em `Ponte_PLC_real\logs_teste_4_drives`)
- Verificar: TL1–TL4 em Estado 0, Erro 0, sw 0250. Ligar: os 4 em Estado 40, sw 0637; 300 rpm = 50000 pps comandados e lidos.
- Ângulo +30 (TL2) / −30 (TL4): TL2 chegou a 30,19° em ~9 s e TL4 a −29,64° em ~15 s (saiu de +78,7°, pois o `Ligar` gira a direção a 300 rpm), sem ultrapassar nem oscilar, Erro 0.
- Ângulo −20 / +20: TL2 −19,8° e TL4 +19,8° em ~9 s; rampa limpa (−200 → −80 → −5 → 0 rpm). A página mostrou as rodas giradas nas vistas 2D e 3D (prints `v4_pagina_conectada_AMR_Test.jpg` e `v4_angulo_-20_+20_vista3D_2D.jpg`).
- Zerar: comandos em 0 nos 4; os drives continuam habilitados. Erro final de 0,2 a 0,36° (zona morta de 0,2°).

## Observações
1. O script usava `ReadSingle`/`WriteSingle`, que a API do PLCSIM Advanced não tem; o certo é `ReadFloat`/`WriteFloat` (corrigido).
2. O modo `Ligar` põe 300 rpm também em TL2/TL4 e gira a direção; rode `Zerar` ou ponha a velocidade da direção em 0 antes do modo `Angulo` para partir de 0°.

## Painel de operação (IHM do simulador, não do AMR real) — Em revisão
Na página do drive virtual, seção "Painel de operação": **Ligar** (liga os 4 drives sem girar a direção), **Parar**, **Reconhecer falha**, velocidade de tração (TL1/TL3, ±300 rpm) e ângulo das direções (TL2/TL4, ±90°). Abaixo, o estado de cada drive em português com o que fazer ("Parado: clique em Ligar", "Bloqueado por erro 4: Reconhecer falha e depois Ligar"). Os botões escrevem comandos na `DB_Drives_Real` pela ponte (`/cmd`); o programa do PLC continua no comando e não precisa de download novo. Usa os arquivos novos `drive-virtual.html` e `plcsim-ponte-parte3.ps1` (reinicie a ponte). Se a página mostrar "outra página conectada", use "Usar esta página".
