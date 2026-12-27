class_name DiagramaEnergia
extends Control
# Diagrama unifilar da aba Energia (didatico, nao e o esquema eletrico). Coordenadas em um quadro de 900x520.

signal clicou(tag: String)

const QUADRO := Vector2(900, 520)
const LARG := 110.0
const ALT := 50.0
var sim: EnergiaSim
var db := {}
var sel := "GB1"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(720, 430)

func _escala() -> float:
	return minf(size.x / QUADRO.x, size.y / QUADRO.y)

func _orig() -> Vector2:
	return (size - QUADRO * _escala()) * 0.5

func _p(x: float, y: float) -> Vector2:
	return _orig() + Vector2(x, y) * _escala()

func _fio(pts: Array, vivo: bool) -> void:
	var cor := Color("#2fe6e6") if vivo and sim.aula == "" else Color("#4a535e")
	for i in pts.size() - 1:
		draw_line(_p(pts[i].x, pts[i].y), _p(pts[i + 1].x, pts[i + 1].y), cor, 3.0 * maxf(_escala(), 0.7))

func _texto(txt: String, pos: Vector2, tam: int, cor: Color, centro := false, fim := false) -> void:
	var f := ThemeDB.fallback_font
	var larg := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var x := pos.x - (larg * 0.5 if centro else (larg if fim else 0.0))
	draw_string(f, Vector2(x, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _draw() -> void:
	if sim == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1a1e23"))
	var c := sim.calc()
	_fio([Vector2(140, 255), Vector2(200, 255)], c["bat"])
	_fio([Vector2(310, 255), Vector2(350, 255)], c["bus"])
	_fio([Vector2(460, 255), Vector2(640, 255)], c["pw"])
	_fio([Vector2(480, 255), Vector2(480, 355), Vector2(500, 355)], c["pw"])
	_fio([Vector2(610, 355), Vector2(640, 355)], c["a"])
	_fio([Vector2(750, 355), Vector2(780, 355)], c["v"])
	_fio([Vector2(835, 380), Vector2(835, 430)], c["o"])
	_fio([Vector2(85, 230), Vector2(85, 105), Vector2(200, 105)], c["bat"])
	_fio([Vector2(140, 175), Vector2(200, 175)], c["bat"])
	_fio([Vector2(85, 175), Vector2(140, 175)], c["bat"])
	_fio([Vector2(310, 105), Vector2(350, 105)], c["c1"])
	_fio([Vector2(460, 105), Vector2(560, 105)], c["ch"])
	_fio([Vector2(310, 175), Vector2(560, 175)], c["c2"])
	_fio([Vector2(890, 355), Vector2(890, 495), Vector2(560, 495)], c["o"])
	_fio([Vector2(780, 455), Vector2(560, 455)], c["qa"])
	var s := _escala()
	var mut := Color("#8a96a3")
	_texto("Contatos de carga -AA1/-AA2", _p(568, 109), int(12 * s + 2), Tema.TXT)
	_texto("Tomada de carga manual -XG2", _p(568, 179), int(12 * s + 2), Tema.TXT)
	_texto("Potência: drives (XD3/XD4)", _p(648, 250), int(12 * s + 2), Tema.TXT)
	_texto("Entradas, controle, acionamentos", _p(548, 448), int(12 * s + 2), Tema.TXT, false, true)
	_texto("Hibernação (direto)", _p(548, 499), int(12 * s + 2), Tema.TXT, false, true)
	for comp in db.get("componentes", []):
		var tag: String = comp["tag"]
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
		var r := Rect2(_p(comp["x"], comp["y"]), Vector2(LARG, ALT) * s)
		var fundo := Color("#3a2226") if st == "trip" else Color("#252b33")
		var borda := Color("#5a6572")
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
			var li := minf(r.size.y - 6.0, 34.0 * maxf(s, 0.8))
			draw_texture_rect(ico, Rect2(r.position + Vector2(4, (r.size.y - li) * 0.5), Vector2(li, li)), false, Color(1, 1, 1, 0.55 if oculto else 1.0))
			dx = li * 0.5 + 2.0
		_texto("-" + tag, r.position + Vector2(r.size.x * 0.5 + dx, r.size.y * 0.42), int(12 * s + 3), Tema.TXT, true)
		_texto(rotulo, r.position + Vector2(r.size.x * 0.5 + dx, r.size.y * 0.78), int(11 * s + 2), mut, true)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var s := _escala()
		for comp in db.get("componentes", []):
			var r := Rect2(_p(comp["x"], comp["y"]), Vector2(LARG, ALT) * s)
			if r.has_point(e.position):
				clicou.emit(comp["tag"])
				return
