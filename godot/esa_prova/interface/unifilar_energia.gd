class_name UnifilarEnergia
extends Control
# Diagrama da aba Energia: imagens dos componentes (icones) ligados na ordem do projeto eletrico E250905.AGV.001 R1V3,
# com fluxo de energia animado. DIDATICO: o desenho e a ordem da cadeia seguem o esquema; os caminhos dos fios sao ilustrativos.
# Fluxo: so corre onde o trecho tem tensao na simulacao (EnergiaSim.calc()). Cores: laranja 48 V, azul 24 V, verde carga.

signal clicou(tag: String)

const QUADRO := Vector2(1100, 600)
const LARG := 104.0
const ALT := 42.0
const COR_48 := Color("#ffb020")
const COR_24 := Color("#4aa8ff")
const COR_CARGA := Color("#3ddc84")
const COR_OFF := Color("#4a535e")
const VEL := 70.0
const ESPACO := 26.0

# Posicao (canto superior esquerdo) de cada componente no quadro.
const POS := {
	"GB1": Vector2(20, 270), "QB1": Vector2(170, 270), "FC3": Vector2(320, 270),
	"FC1": Vector2(170, 40), "QA7": Vector2(320, 40), "FC2": Vector2(170, 110),
	"FC4": Vector2(400, 450), "TB1": Vector2(540, 450), "FC5": Vector2(680, 450), "QA4": Vector2(820, 450),
	"FC11": Vector2(540, 530),
	"FC6": Vector2(720, 15), "FC7": Vector2(720, 65), "FC8": Vector2(720, 115), "FC9": Vector2(720, 165),
	"FC10": Vector2(720, 215), "FC12": Vector2(720, 265), "FC13": Vector2(720, 315), "FC14": Vector2(720, 365),
}
# Rotulos dos drives, como nos titulos das folhas 99 a 113 do projeto eletrico.
const DRIVE_TXT := {
	"FC6": "TL1 tração dianteira", "FC7": "TL2 direção dianteira", "FC8": "TL3 tração traseira", "FC9": "TL4 direção traseira",
	"FC10": "TL5 elevação diant. esq.", "FC12": "TL6 elevação diant. dir.", "FC13": "TL7 elevação tras. esq.", "FC14": "TL8 elevação tras. dir.",
}
# Trechos: [chave de calc(), cor, pontos]. A particula corre do primeiro ao ultimo ponto.
var trechos: Array = []
var sim: EnergiaSim
var db := {}
var sel := "GB1"
var _t := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(900, 480)
	mouse_filter = Control.MOUSE_FILTER_STOP
	db = JSON.parse_string(FileAccess.get_file_as_string("res://dados/energia.json"))
	_montar()

func _centro(tag: String, lado: String) -> Vector2:
	var p: Vector2 = POS[tag]
	match lado:
		"d": return p + Vector2(LARG, ALT * 0.5)
		"e": return p + Vector2(0, ALT * 0.5)
		"b": return p + Vector2(LARG * 0.5, ALT)
		_: return p + Vector2(LARG * 0.5, 0)

func _montar() -> void:
	var t: Array = []
	t.append(["bat", COR_48, [_centro("GB1", "d"), _centro("QB1", "e")]])
	t.append(["bus", COR_48, [_centro("QB1", "d"), _centro("FC3", "e")]])
	# Carregamento: sai direto da bateria (antes de QB1), como no esquema.
	var gx: float = _centro("GB1", "t").x
	t.append(["bat", COR_CARGA, [_centro("GB1", "t"), Vector2(gx, _centro("FC1", "e").y)]])
	t.append(["bat", COR_CARGA, [Vector2(gx, _centro("FC1", "e").y), _centro("FC1", "e")]])
	t.append(["bat", COR_CARGA, [Vector2(gx, _centro("FC2", "e").y), _centro("FC2", "e")]])
	t.append(["c1", COR_CARGA, [_centro("FC1", "d"), _centro("QA7", "e")]])
	t.append(["ch", COR_CARGA, [_centro("QA7", "d"), _centro("QA7", "d") + Vector2(10, 0)]])
	t.append(["c2", COR_CARGA, [_centro("FC2", "d"), _centro("FC2", "d") + Vector2(15, 0)]])
	# Potencia: barramento dos drives.
	var barra_x := 660.0
	var y0: float = _centro("FC3", "d").y
	t.append(["pw", COR_48, [_centro("FC3", "d"), Vector2(barra_x, y0)]])
	t.append(["pw", COR_48, [Vector2(barra_x, y0), Vector2(barra_x, _centro("FC6", "e").y)]])
	t.append(["pw", COR_48, [Vector2(barra_x, y0), Vector2(barra_x, _centro("FC14", "e").y)]])
	for tag in DRIVE_TXT:
		t.append(["d" + tag.substr(2), COR_48, [Vector2(barra_x, _centro(tag, "e").y), _centro(tag, "e")]])
	# Comando 24 V.
	var desce: float = _centro("FC4", "e").y
	t.append(["pw", COR_48, [_centro("FC3", "b"), Vector2(_centro("FC3", "b").x, desce), _centro("FC4", "e")]])
	t.append(["a", COR_48, [_centro("FC4", "d"), _centro("TB1", "e")]])
	t.append(["v", COR_24, [_centro("TB1", "d"), _centro("FC5", "e")]])
	t.append(["v", COR_24, [_centro("TB1", "b"), _centro("FC11", "t")]])
	t.append(["br", COR_24, [_centro("FC11", "d"), _centro("FC11", "d") + Vector2(26, 0)]])
	t.append(["o", COR_24, [_centro("FC5", "d"), _centro("QA4", "e")]])
	t.append(["qa", COR_24, [_centro("QA4", "d"), _centro("QA4", "d") + Vector2(24, 0)]])
	t.append(["o", COR_24, [_centro("FC5", "b"), _centro("FC5", "b") + Vector2(0, 85)]])
	trechos = t

func _escala() -> float:
	return minf(size.x / QUADRO.x, size.y / QUADRO.y)

func _orig() -> Vector2:
	return (size - QUADRO * _escala()) * 0.5

func _p(v: Vector2) -> Vector2:
	return _orig() + v * _escala()

func atualizar(tag: String) -> void:
	sel = tag
	queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	queue_redraw()

func _texto(txt: String, pos: Vector2, tam: int, cor: Color, centro := false) -> void:
	var f := ThemeDB.fallback_font
	var larg := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, Vector2(pos.x - (larg * 0.5 if centro else 0.0), pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _ponto(pts: Array, d: float) -> Vector2:
	for i in pts.size() - 1:
		var seg: float = pts[i].distance_to(pts[i + 1])
		if d <= seg:
			return pts[i].lerp(pts[i + 1], d / maxf(seg, 0.001))
		d -= seg
	return pts[pts.size() - 1]

func _comprimento(pts: Array) -> float:
	var c := 0.0
	for i in pts.size() - 1:
		c += pts[i].distance_to(pts[i + 1])
	return c

func _draw() -> void:
	if sim == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1a1e23"))
	var c := sim.calc()
	var s := _escala()
	var vivo_ok: bool = sim.aula == ""
	for tr in trechos:
		var pts: Array = tr[2]
		var vivo: bool = vivo_ok and c.get(tr[0], false)
		var cor: Color = tr[1] if vivo else COR_OFF
		for i in pts.size() - 1:
			draw_line(_p(pts[i]), _p(pts[i + 1]), Color(cor, 0.55 if vivo else 1.0), 3.0 * maxf(s, 0.7))
		if vivo:
			var comp := _comprimento(pts)
			var n := int(comp / ESPACO) + 1
			for k in n:
				var d := fposmod(_t * VEL + k * ESPACO, maxf(comp, ESPACO))
				if d <= comp:
					draw_circle(_p(_ponto(pts, d)), 3.6 * maxf(s, 0.8), cor.lightened(0.45))
	var fs := int(12 * s + 2)
	_texto("Contatos de carga -AA1/-AA2", _p(_centro("QA7", "d") + Vector2(16, 4)), fs, Tema.TXT)
	_texto("Tomada de carga manual -XG2", _p(_centro("FC2", "d") + Vector2(20, 4)), fs, Tema.TXT)
	_texto("Freios", _p(_centro("FC11", "d") + Vector2(32, 4)), fs, Tema.TXT)
	_texto("Entradas, controle, acionamentos", _p(_centro("QA4", "d") + Vector2(30, 4)), fs, Tema.TXT)
	_texto("Hibernação (direto)", _p(_centro("FC5", "b") + Vector2(8, 92)), fs, Tema.TXT)
	_texto("Potência: drives (XD3/XD4)", _p(Vector2(430, 285)), fs, Tema.TXT)
	for tag in DRIVE_TXT:
		_texto(DRIVE_TXT[tag], _p(POS[tag] + Vector2(LARG + 10, 26)), int(11 * s + 2), Tema.MUT)
	_texto("48 V", _p(Vector2(20, 262)), fs, COR_48)
	_texto("24 V", _p(Vector2(660, 440)), fs, COR_24)
	_texto("carga", _p(Vector2(20, 30)), fs, COR_CARGA)
	var mut := Color("#8a96a3")
	for comp in db.get("componentes", []):
		var tag: String = comp["tag"]
		if not POS.has(tag):
			continue
		var st: String = sim.estado.get(tag, "ok")
		var ct: bool = comp.get("tipo", "") == "ct"
		var bat: bool = comp.get("tipo", "") == "bat"
		if tag == "GB1" and sim.soc == 0:
			st = "trip"
		var oculto: bool = sim.aula != "" and st != "ok" and tag != "QA7"
		var rotulo: String
		match st:
			"ok": rotulo = "fechado" if ct else (str(sim.soc) + " %" if bat else "ligado")
			"open": rotulo = "aberto" if ct else "desligado"
			_: rotulo = "sem carga" if bat else "DESARMADO"
		if oculto:
			rotulo = "?"
			st = "ok"
		var r := Rect2(_p(POS[tag]), Vector2(LARG, ALT) * s)
		var fundo := Color("#3a2226") if st == "trip" else Color("#252b33")
		var borda := COR_OFF
		match st:
			"ok": borda = Tema.VERDE
			"open": borda = mut
			"trip": borda = Tema.VERMELHO
		draw_rect(r, fundo)
		draw_rect(r, borda, false, 1.5 * maxf(s, 0.8))
		if tag == sel:
			draw_rect(r.grow(2), Color("#ffd200"), false, 3.0)
		var ico := Icones.da(comp, 64)
		var dx := 0.0
		if ico != null:
			var li := minf(r.size.y - 6.0, 36.0 * maxf(s, 0.8))
			draw_texture_rect(ico, Rect2(r.position + Vector2(4, (r.size.y - li) * 0.5), Vector2(li, li)), false, Color(1, 1, 1, 0.55 if oculto else 1.0))
			dx = li * 0.5 + 2.0
		_texto("-" + tag, r.position + Vector2(r.size.x * 0.5 + dx, r.size.y * 0.42), int(12 * s + 3), Tema.TXT, true)
		_texto(rotulo, r.position + Vector2(r.size.x * 0.5 + dx, r.size.y * 0.8), int(11 * s + 2), mut, true)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var s := _escala()
		for tag in POS:
			if Rect2(_p(POS[tag]), Vector2(LARG, ALT) * s).has_point(e.position):
				clicou.emit(tag)
				return
