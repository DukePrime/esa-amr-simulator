# M3 · Sensores e E/S: levantamento (31/12/2026, Em revisão)
Leitura só de consulta da cópia `Teste_CM_CAN`; o AMR original não foi tocado. Material completo da lição fica fora do git (ESA Academy).

- Fins de curso de direção BG1 a BG4 em %I3.6, %I3.7, %I4.0, %I4.1: **normalmente fechados** (o `sys - Steer` usa o contato negado; FALSE = atuado). C, leitura do bloco.
- Efeito: RPM < 0 com o sensor Right atuado, ou RPM > 0 com o Left atuado, zera o RPM antes do drive, salvo `HMI.BypassSensors`. C.
- **Achado no original (não alterado):** a mensagem 02 "Left Limit Sensor" lê o sensor Right (conferido no XML exportado). O limite de RPM está correto; só o alarme esquerdo parece ligado ao contato errado.
- Sentido físico de Right e Left: não identificado (H).
- Elevação: sensores BG10 e BG11 a BG18 em `docs/10-matriz-elevacao.md`; o home é NF, medido na L02.
