class_name DiagramaSistema
extends Control
# Diagrama das abas de sistema (didatico, nao e o esquema eletrico). Quadro em db["quadro"] = [largura, altura].

signal clicou(tag: String)

var sim: SistemaSim
var sel := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(700, 440)

func _quadro() -> Vector2:
	var q: Array = sim.db.get("quadro", [900, 520])
	return Vector2(q[0], q[1])

func _escala() -> float:
	return minf(size.x / _quadro().x, size.y / _quadro().y)

func _p(x: float, y: float) -> Vector2:
	return (size - _quadro() * _escala()) * 0.5 + Vector2(x, y) * _escala()

func _rect(c: Dictionary) -> Rect2:
	return Rect2(_p(c["x"], c["y"]), Vector2(c.get("w", 110), c.get("h", 50)) * _escala())

func _texto(txt: String, pos: Vector2, tam: int, cor: Color, centro := false, fim := false) -> void:
	var f := ThemeDB.fallback_font
	var larg := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var x := pos.x - (larg * 0.5 if centro else (larg if fim else 0.0))
	draw_string(f, Vector2(x, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _draw() -> void:
	if sim == null or sim.db.is_empty():
		return
	var s := _escala()
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1a1e23"))
	for f in sim.db.get("fios", []):
		var cor := Color("#2fe6e6") if sim.fio_ativo(f) and sim.aula == "" else Color("#4a535e")
		var pts: Array = f["p"]
		for i in pts.size() - 1:
			draw_line(_p(pts[i][0], pts[i][1]), _p(pts[i + 1][0], pts[i + 1][1]), cor, 3.0 * maxf(s, 0.7))
	var mut := Color("#8a96a3")
	for r in sim.db.get("rotulos", []):
		_texto(r["t"], _p(r["x"], r["y"]), int(12 * s + 2), Tema.TXT, false, r.get("fim", false))
	for c in sim.comps():
		var tag: String = c["tag"]
		var st: String = sim.est(tag)
		var oculto: bool = sim.aula != "" and st != "ok" and tag != c.get("sempre_visivel", "")
		var txt := "?" if oculto else sim.rotulo(tag)
		if oculto:
			st = "ok"
		var r := _rect(c)
		draw_rect(r, Color("#3a2226") if st == "trip" else Color("#252b33"))
		draw_rect(r, {"ok": Tema.VERDE, "open": mut, "trip": Tema.VERMELHO}[st], false, 1.5 * maxf(s, 0.8))
		if tag == sel:
			draw_rect(r.grow(2), Color("#ffd200"), false, 3.0)
		var ico := Icones.da(c, 64)
		var dx := 0.0
		if ico != null:
			var li := minf(r.size.y - 6.0, 34.0 * maxf(s, 0.8))
			draw_texture_rect(ico, Rect2(r.position + Vector2(4, (r.size.y - li) * 0.5), Vector2(li, li)), false, Color(1, 1, 1, 0.55 if oculto else 1.0))
			dx = li * 0.5 + 2.0
		_texto("-" + tag if not c.get("sem_traco", false) else tag, r.position + Vector2(r.size.x * 0.5 + dx, r.size.y * 0.42), int(12 * s + 3), Tema.TXT, true)
		_texto(txt, r.position + Vector2(r.size.x * 0.5 + dx, r.size.y * 0.8), int(11 * s + 2), mut, true)

func _gui_input(e: InputEvent) -> void:
	if sim != null and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for c in sim.comps():
			if _rect(c).has_point(e.position):
				clicou.emit(c["tag"])
				return
