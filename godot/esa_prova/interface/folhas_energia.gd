class_name FolhasEnergia
extends VBoxContainer
# Diagrama da aba Energia = as folhas do projeto eletrico (imagem da propria folha, fora do git), com o estado SIMULADO por cima:
# trechos com tensao destacados e o estado das pecas em etiquetas. Configuracao em dados/folhas_energia.json.
# Roda aproxima, arraste move, duplo clique volta ao tamanho inteiro.

signal clicou(tag: String)

const CAMINHO := "res://dados/folhas_energia.json"
const PASTA := "res://dados/folhas/"
const COR := {"48": Color(1.0, 0.66, 0.0, 0.50), "24": Color(0.10, 0.50, 1.0, 0.45), "carga": Color(0.0, 0.75, 0.30, 0.50)}

var sim: EnergiaSim
var sel := "GB1"
var cfg := {}
var atual := 0
var tela: Control
var botoes: Array[Button] = []
var zoom := 1.0
var desl := Vector2.ZERO
var _tex := {}
var _sel_antes := ""
var _press := Vector2.ZERO
var _moveu := false

func _init() -> void:
	var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO)) if FileAccess.file_exists(CAMINHO) else null
	if r is Dictionary:
		cfg = r
	add_theme_constant_override("separation", 4)
	var abas := HFlowContainer.new()
	add_child(abas)
	var i := 0
	for f in cfg.get("folhas", []):
		var b := Button.new()
		b.text = String(f["titulo"])
		b.add_theme_font_size_override("font_size", 12)
		b.toggle_mode = true
		var k := i
		b.pressed.connect(func() -> void: mostrar(k))
		abas.add_child(b)
		botoes.append(b)
		i += 1
	tela = Control.new()
	tela.clip_contents = true
	tela.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tela.custom_minimum_size = Vector2(700, 560)
	tela.mouse_filter = Control.MOUSE_FILTER_STOP
	tela.draw.connect(_desenhar)
	tela.gui_input.connect(_entrada)
	add_child(tela)
	mostrar(0)

func mostrar(i: int) -> void:
	atual = i
	zoom = 1.0
	desl = Vector2.ZERO
	for k in botoes.size():
		botoes[k].set_pressed_no_signal(k == i)
	tela.queue_redraw()

# Ao escolher uma peca na arvore, abre a primeira folha em que ela aparece.
func atualizar(tag: String) -> void:
	sel = tag
	if tag != _sel_antes:
		_sel_antes = tag
		if not _tem(atual, tag):
			for i in cfg.get("folhas", []).size():
				if _tem(i, tag):
					mostrar(i)
					break
	tela.queue_redraw()

func _tem(i: int, tag: String) -> bool:
	var fs: Array = cfg.get("folhas", [])
	if i >= fs.size():
		return false
	for p in fs[i]["pecas"]:
		if p["tag"] == tag:
			return true
	return false

func _textura(pag: int) -> Texture2D:
	if not _tex.has(pag):
		var caminho := ProjectSettings.globalize_path(PASTA + "p%03d.png" % pag)
		var img := Image.load_from_file(caminho) if FileAccess.file_exists(caminho) else null
		if img == null:
			return null
		img.generate_mipmaps()
		_tex[pag] = ImageTexture.create_from_image(img)
	return _tex[pag]

# Retangulo da folha na tela (coordenadas de referencia -> pixels).
func _escala() -> float:
	var ref: Array = cfg["ref"]
	return minf(tela.size.x / float(ref[0]), tela.size.y / float(ref[1])) * zoom

func _p(x: float, y: float) -> Vector2:
	var ref: Array = cfg["ref"]
	var s := _escala()
	var base := (tela.size - Vector2(ref[0], ref[1]) * s / zoom) * 0.5
	return base + desl + Vector2(x, y) * s

func _desenhar() -> void:
	tela.draw_rect(Rect2(Vector2.ZERO, tela.size), Color("#1a1e23"))
	if cfg.is_empty() or sim == null:
		return
	var f: Dictionary = cfg["folhas"][atual]
	var tex := _textura(int(f["pag"]))
	var fonte := ThemeDB.fallback_font
	if tex == null:
		tela.draw_string(fonte, Vector2(20, 40), "Imagem da folha não encontrada. Rode ferramentas/extrair_folhas.ps1 (as folhas ficam fora do git).", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.AMBAR)
		return
	var ref: Array = cfg["ref"]
	var s := _escala()
	tela.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tela.draw_texture_rect(tex, Rect2(_p(0, 0), Vector2(ref[0], ref[1]) * s), false)
	var calc := sim.calc()
	if sim.aula == "":
		for v in f["vivos"]:
			if not calc.get(v["c"], false):
				continue
			var pts := PackedVector2Array()
			var p: Array = v["p"]
			for i in range(0, p.size(), 2):
				pts.append(_p(p[i], p[i + 1]))
			tela.draw_polyline(pts, COR.get(v["k"], Color.YELLOW), maxf(8.0 * s, 3.0))
	for pc in f["pecas"]:
		var tag: String = pc["tag"]
		var r := Rect2(_p(pc["r"][0], pc["r"][1]), Vector2(pc["r"][2], pc["r"][3]) * s)
		if tag == sel:
			tela.draw_rect(r.grow(4), Color("#e0a800"), false, 2.5)
		var e := _estado(tag, calc)
		var tam := int(clampf(15.0 * s + 2.0, 9.0, 22.0))
		var larg := fonte.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var cx := Rect2(Vector2(r.position.x, r.position.y - tam - 6), Vector2(larg + 8, tam + 4))
		tela.draw_rect(cx, e[1])
		tela.draw_string(fonte, cx.position + Vector2(4, tam), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)

# [texto, cor] da etiqueta de estado de uma peca.
func _estado(tag: String, calc: Dictionary) -> Array:
	var verde := Color("#1d7a46")
	var cinza := Color("#5a6572")
	var verm := Color("#b3333d")
	if tag == "SF3":
		return ["SF3: " + sim.sf3.to_upper(), cinza if sim.sf3 == "off" else verde]
	if tag == "GB1":
		return ["%d %%" % sim.soc, verde if sim.soc > 0 else verm]
	var st: String = sim.estado.get(tag, "ok")
	if sim.aula != "" and tag != "QA7":
		return ["?", cinza]
	if st == "trip":
		return ["DESARMADO", verm]
	if tag == "QA4" or tag == "QA7":
		var fechado: bool = calc["qa"] if tag == "QA4" else calc["q7"]
		return ["FECHADO", verde] if fechado else ["ABERTO", cinza]
	return ["LIGADO", verde] if st == "ok" else ["DESLIGADO", cinza]

func _entrada(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and mb.pressed:
			var novo := clampf(zoom * (1.15 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), 1.0, 5.0)
			# aproxima em torno do ponteiro
			var antes := _p(0, 0)
			var ponto := (mb.position - antes) / _escala()
			zoom = novo
			desl += mb.position - _p(ponto.x, ponto.y)
			if zoom == 1.0:
				desl = Vector2.ZERO
			tela.queue_redraw()
			tela.accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.double_click:
				mostrar(atual)
			elif mb.pressed:
				_press = mb.position
				_moveu = false
			elif not _moveu:
				_escolher(mb.position)
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if mm.button_mask != 0 and mm.position.distance_to(_press) > 4.0:
			_moveu = true
			desl += mm.relative
			tela.queue_redraw()

func _escolher(pos: Vector2) -> void:
	if cfg.is_empty():
		return
	var s := _escala()
	for pc in cfg["folhas"][atual]["pecas"]:
		var r := Rect2(_p(pc["r"][0], pc["r"][1]), Vector2(pc["r"][2], pc["r"][3]) * s)
		if r.grow(14).has_point(pos):
			clicou.emit(pc["tag"])
			return
