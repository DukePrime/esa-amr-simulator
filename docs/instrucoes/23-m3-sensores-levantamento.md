# M3 · Sensores e E/S: levantamento (31/12/2026, Em revisão)
Leitura só de consulta da cópia `Teste_CM_CAN`; o AMR original não foi tocado. Material completo da lição fica fora do git (ESA Academy).

- Fins de curso de direção BG1 a BG4 em %I3.6, %I3.7, %I4.0, %I4.1: **normalmente fechados** (o `sys - Steer` usa o contato negado; FALSE = atuado). C, leitura do bloco.
- Efeito: RPM < 0 com o sensor Right atuado, ou RPM > 0 com o Left atuado, zera o RPM antes do drive, salvo `HMI.BypassSensors`. C.
- **Achado no original (não alterado):** a mensagem 02 "Left Limit Sensor" lê o sensor Right (conferido no XML exportado). O limite de RPM está correto; só o alarme esquerdo parece ligado ao contato errado.
- Sentido físico de Right e Left: não identificado (H).
- Elevação: sensores BG10 e BG11 a BG18 em `docs/10-matriz-elevacao.md`; o home é NF, medido na L02.

## Página "Sensores e E/S" no Godot (31/12/2026, Em revisão)
- Aprovada a prévia v5 pelo usuário. Aba nova "Sensores e E/S" (`godot/esa_prova/interface/pagina_sensores.gd`), dois boxes empilhados: fins de curso da direção (BG1 a BG4) e sensores de elevação (BG10, BG11 a BG18), cada um com o 3D ao lado da tabela.
- Os 3D são os mesmos viewports das abas CAN 1 e CAN 2 (para girar a câmera, usar essas abas). Clique na linha destaca a peça do CAD (direção: módulo dianteiro/traseiro, BG1+BG2 e BG3+BG4 são uma peça só) ou uma esfera no sensor da elevação (IME18).
- Estado: direção a partir do ângulo simulado e do `bg_forcado`; elevação a partir do `ElevacaoSim`. Origem "PLC de teste" quando a ponte está ligada, senão "simulado". BG10 não é simulado. Nada novo foi inventado: polaridade dos BG15 a BG18 e BG10 = N, posição física = H.
- Limite conhecido: o tamanho do 3D depende do viewport original (a imagem recorta/ajusta); a seleção de BG3/BG4 só destaca se o módulo traseiro estiver visível.
- Testes: 72/72. Backup dos arquivos anteriores: `D:\! Selettra IA\ESA\Godot\backup_antes_sensores_20261231\`.

**31/12/2026 17:02:** o usuário confirmou que a página atende. Vale para o layout; polaridades e posições H/N seguem sem validação.
