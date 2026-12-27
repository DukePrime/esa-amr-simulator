# ESA · prova de conceito em Godot 4.8 (27/12/2026)

Como rodar (sem instalador): duplo clique em `ABRIR-godot.bat` (usa `..\..\Ferramentas\Godot\Godot_v4.8-stable_win64.exe`).
Teste automático: `Godot_v4.8-stable_win64_console.exe --path . -- --teste --saida=<pasta>` (grava `resultado.json` e `tela.png`).
Argumentos só de teste: `--url=`, `--ang=`, `--rpm=`.

## O que faz
- Carrega `amr-leve.glb` (escala 0,001) e gira `ESA_Direcao_Frente/Tras` (eixo Y) e `ESA_Roda_Frente/Tras` (eixo Z).
- Lê por GET `http://127.0.0.1:8402/painel` (ponte, instância AMR_Test). Por padrão **não** comanda o PLC.
- Sem ponte: modo LOCAL `[SIMULADO]` com o núcleo GDScript (`nucleo/`) e um painel de operação (Ligar, Parar, Reconhecer falha, rpm, ângulos, falha de aula); teclado ←/→, A/D, ↑/↓.
- **Ponte bilateral (só AMR_Test):** o botão *Assumir ponte* faz o Godot assumir a conexão (a página web desconecta), alimentar os 4 drives virtuais e os encoders de direção (POST /io4) e mandar comandos (POST /cmd: ligar, parar, reconhecer, velocidade, angulo) com os limites do painel web (2130 rpm, 90°). *Soltar ponte* para os drives e encerra. Teste automático: `-- --saida=<pasta> --auto-ponte` (grava `resultado_ponte.json` e `tela_ponte.png`).
- Testes do núcleo: `Godot_v4.8-stable_win64_console.exe --headless --path . --script res://testes/run_tests.gd` (50 testes).
- Piso com grade de 1 m e uma estação (caixa laranja) que se arrasta com o botão esquerdo. Câmera: botão direito/meio gira, roda aproxima.
- Legenda na tela: `[LIDO]` do PLC simulado, `[SIMULADO]` gerado aqui, `[NÃO VALIDADO]` suposição visual.

## Observações
- `amr-leve.glb` aqui é uma **cópia corrigida** do `04_Automacao\Ponte_PLC_real\amr-leve.glb`: o Godot recusa 8 accessors vazios (count 0, sem uso). `ferramentas\fixglb.js` remove esses accessors; o original não foi alterado.
- A ponte devolve ângulo -720 enquanto nenhuma página alimenta o encoder simulado; a prova mostra "sem leitura" nesse caso.
- Sem material Siemens neste projeto. O modelo CAD é do AMR de referência (direitos de uso: ver `00_Gestao\Contratos_e_Direitos`).

## Como gerar o modelo (`amr-leve.glb`) — não versionado
O `.glb` e a pasta `.godot/` ficam fora do Git. Gere a cópia compatível com o Godot a partir do modelo do simulador web:

```
node ferramentas/fixglb.js ../../ui/modelo/amr-leve.glb amr-leve.glb
```

(a partir de `godot/esa_prova`). Depois abra o projeto no Godot 4.8; ele importa o `.glb` sozinho.
`ABRIR-godot.bat` usa `..\..\Ferramentas\Godot\...` e só serve na estrutura de pastas do PC do projeto; no clone do Git abra o Godot manualmente com `--path godot/esa_prova`.

## Interface igual a da página web (stage 2)

`main.tscn` abre uma janela 1600x1000 com a mesma interface de `ui/index.html` (cabeçalho, ligação com o PLC,
resposta do drive, comando do PLC, painel de operação, falhas, AMR com dois módulos, vista 3D, gráficos,
parâmetros e registro de eventos), em `interface/` (`pagina.gd`, `tema.gd`, `vista2d.gd`, `grafico.gd`).
A vista de cima usa `amr_topo.webp` (não vai ao git); gere-a com:
`node ferramentas/extrai_topo.js ../../ui/amr-topo.js amr_topo.webp`.
Capturas de tela para comparar: `godot --path . -- --captura --saida=<pasta>`.
