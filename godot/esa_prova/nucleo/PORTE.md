# Porte do núcleo JS → GDScript (headless, sem ponte e sem PLC)

Origem: repositório `esa-amr-simulator`, branch `claude/project-thread-0ej6t5` (clone só leitura).

| JS (linhas) | GDScript (linhas) |
|---|---|
| drive/cia402.js (125) | nucleo/cia402.gd (88) |
| drive/config.js (74) | nucleo/drive_config.gd (36) |
| drive/virtual-drive.js (264) | nucleo/virtual_drive.gd (211) |
| drive/pdo.js (60) | nucleo/pdo.gd (57) + bytes_util.gd (32) |
| amr/amr.js (105) | nucleo/amr_sim.gd (99) |
| bridge/amr-map.js (94) | nucleo/amr_map.gd (81) |
| bridge/painel.js (42, só textos/limites) | nucleo/painel_texto.gd (60) |

NÃO portado: `bridge/plc-link.js` (cliente HTTP da ponte) e `ui/*`.
Testes: `testes/run_tests.gd` (50 testes, equivalentes aos de cia402, virtual-drive, amr, pdo, painel e amr-map sem rede).

Rodar:
`Godot_v4.8-stable_win64_console.exe --headless --path . --script res://testes/run_tests.gd`

Valores estimados (não vêm do manual MOONS nem do AMR real) continuam marcados como ESTIMADOS.
