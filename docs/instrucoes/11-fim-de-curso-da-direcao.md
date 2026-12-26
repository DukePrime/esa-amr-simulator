# 11 — Fins de curso da direção e falha ao passar de ±90° (programa v5)

Status: **Validado** pelo usuário em 26/12/2026 ("esta funcionando corretamente", sem detalhar o que viu).

Se o botão responder "Comando desconhecido", a ponte aberta é a antiga: feche e abra o `EXECUTAR-parte3.bat`. Se não houver falha, confirme que o programa v5 foi baixado.

## O que foi lido no AMR real e o que é requisito novo
- **Lido (bloco `sys - Steer`, cópia só leitura, `docs/06`, seção 4p):** há sensores de fim de curso direito e esquerdo que **zeram o RPM no sentido bloqueado**.
- **Não verificado:** se o AMR real gera alarme ou falha nesse caso, e o ângulo exato em que os sensores atuam.
- **Requisito do usuário (26/12/2026):** a direção não pode passar de ±90°; se passar, gera falha.
- **Decisões de projeto:** sensores simulados a partir do ângulo (atuam em ±90,5°, folga para não falhar parado em 90°); a falha é o **erro 6** nos **4 drives** (o veículo para); depois de reconhecer e ligar, a direção só anda para dentro do curso e volta sozinha para 90°.

## Instalar
1. `Drives_Real.scl` (v5) no projeto de teste `Teste_CM_CAN`: importar a fonte externa, gerar os blocos, compilar. A v4 está em `Drives_Real_v4_validada.scl`.
2. **Download para a `AMR_Test` pelo TIA (feito pelo usuário; CPU F).**
3. Atualizar `plcsim-ponte-parte3.ps1` e `drive-virtual.html` e reiniciar a ponte.

## Testar
No Painel de operação: **Ligar** e depois **Testar fim de curso**. Em cerca de 10 s a direção dianteira passa de 90°: os 4 drives mostram "Bloqueado por erro 6" e o rótulo do fim de curso esquerdo fica vermelho. **Reconhecer falha** e **Ligar**: a roda volta para 90°.
