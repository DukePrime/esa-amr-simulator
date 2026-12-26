# 09 — Programa v4: controle de ângulo da direção (TL2 e TL4)

Status: **Em revisão** (compila sem erros; ainda sem download e sem teste no PLCSIM). Data: 26/12/2026.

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
