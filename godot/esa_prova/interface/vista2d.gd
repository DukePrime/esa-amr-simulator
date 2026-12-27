class_name Vista2D
extends Control
# Desenhos 2D da pagina web (ui/vehicle-view.js): "top" = AMR visto de cima, "floor" = piso com rastro,
# "icone" = icones dos modos de direcao (Caranguejo, Curva, Livre).

const W_M := 2.576   # AMR_TOPO: tamanho da imagem em metros
const H_M := 0.966
const CX_M := 0.0
const CY_M := 0.0

var main: Node
var tipo := "top"
var modo := "parallel"     # so para "icone"
var cor := Tema.MUT        # so para "icone"
static var _tex: Texture2D
static var _tentou := false

static func topo() -> Texture2D:
	if not _tentou:
		_tentou = true
		var caminho := "res://amr_topo.webp"
		if FileAccess.file_exists(caminho):
			var img := Image.load_from_file(ProjectSettings.globalize_path(caminho))
			if img != null and not img.is_empty():
				_tex = ImageTexture.create_from_image(img)
	return _tex

func _init(p_tipo := "top") -> void:
	tipo = p_tipo
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE if p_tipo == "icone" else Control.MOUSE_FILTER_PASS

func _cor_estado(s: String) -> Color:
	if s == "OPERATION_ENABLED": return Tema.VERDE
	if s == "FAULT": return Tema.VERMELHO
	if s == "QUICK_STOP_ACTIVE": return Tema.AMBAR
	return Tema.MUT

func _roundrect(r: Rect2, raio: float, preench: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = preench
	sb.set_corner_radius_all(int(raio))
	draw_style_box(sb, r)

func _badge(x: float, y: float, txt: String, c: Color) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 14.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0b1118")
	sb.border_color = c
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	draw_style_box(sb, Rect2(x, y, w, 24))
	draw_string(f, Vector2(x + 7, y + 17), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)

func _tf(pos: Vector2, rot: float) -> Transform2D:
	return Transform2D(rot, pos)

# AMR visto de cima: origem = centro do veiculo, frente = +x (como desenhaAmr em vehicle-view.js)
func _desenha_amr(base: Transform2D, S: float, mods: Array, cfg: Dictionary, giro: float) -> void:
	draw_set_transform_matrix(base)
	var tex := topo()
	if tex != null:
		draw_texture_rect(tex, Rect2((CX_M - W_M / 2.0) * S, (-CY_M - H_M / 2.0) * S, W_M * S, H_M * S), false)
	else:
		var L: float = cfg["bodyLengthM"] * S
		var B: float = cfg["bodyWidthM"] * S
		_roundrect(Rect2(-L / 2, -B / 2, L, B), 8, Tema.BOTAO)
	var half: float = cfg["moduleSpacingM"] / 2.0
	var comp: float = cfg["wheelDiameterM"] * S
	var larg := 0.075 * S
	for i in mods.size():
		var m: Dictionary = mods[i]
		var x := (half if i == 0 else -half) * S
		var c := Tema.AZUL if i == 0 else Tema.ROXO
		var tm := base * _tf(Vector2(x, 0), 0.0)
		draw_set_transform_matrix(tm)
		draw_arc(Vector2.ZERO, comp * 0.72, 0, TAU, 40, c, 1.5, true)
		draw_set_transform_matrix(tm * _tf(Vector2.ZERO, -deg_to_rad(m["angleDeg"])))
		_roundrect(Rect2(-comp / 2, -larg / 2, comp, larg), larg / 3.0, c)
		draw_set_transform_matrix(tm * _tf(Vector2.ZERO, -giro))
		draw_string(ThemeDB.fallback_font, Vector2(-3, -comp * 0.72 - 5), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Tema.TXT)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw() -> void:
	if tipo == "icone":
		_draw_icone()
		return
	if main == null:
		return
	var W := size.x
	var H := size.y
	draw_rect(Rect2(0, 0, W, H), Tema.CAMPO)
	draw_rect(Rect2(0, 0, W, H), Tema.LINHA, false, 1.0)
	var amr: AmrSim = main.amr
	var cfg: Dictionary = amr.config
	var f := ThemeDB.fallback_font
	if tipo == "top":
		var S := (H - 100.0) / W_M
		var cy := (H - 100.0) / 2.0 + 24.0
		draw_string(f, Vector2(0, 16), "↑ frente do veículo", HORIZONTAL_ALIGNMENT_CENTER, W, 11, Tema.MUT)
		var base := _tf(Vector2(W / 2.0, cy), -PI / 2.0)
		var mods: Array = []
		for i in 2:
			mods.append({"angleDeg": amr.steer_angle_deg(i), "speedMps": amr.wheel_speed_mps(i), "state": amr.modules[i].traction.state})
		_desenha_amr(base, S, mods, cfg, -PI / 2.0)
		for i in 2:
			var v := clampf(mods[i]["speedMps"] / 0.5, -1.0, 1.0) * 62.0
			if absf(v) < 3.0:
				continue
			var tm := base * _tf(Vector2((1.0 if i == 0 else -1.0) * (cfg["moduleSpacingM"] / 2.0) * S, 0), -deg_to_rad(mods[i]["angleDeg"]))
			draw_set_transform_matrix(tm)
			var d := signf(v)
			draw_line(Vector2.ZERO, Vector2(v, 0), Tema.VERDE, 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(v - 9 * d, -7), Vector2(v + 3 * d, 0), Vector2(v - 9 * d, 7)]), Tema.VERDE)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		for i in 2:
			var m: Dictionary = mods[i]
			_badge(10, H - 64 + i * 30, "Módulo %d (%s): %.1f° · %.2f m/s" % [i + 1, "traseiro" if i else "dianteiro", m["angleDeg"], m["speedMps"]], _cor_estado(m["state"]))
	else:
		var S: float = main.zoom_piso
		var pose: Dictionary = amr.pose
		var cxw: float = pose["x"]
		var cyw: float = pose["y"]
		var gl := Color("#1d2836")
		var gx0 := floori(cxw - W / 2.0 / S)
		var gx1 := ceili(cxw + W / 2.0 / S)
		for gx in range(gx0, gx1 + 1):
			var X := W / 2.0 + (gx - cxw) * S
			draw_line(Vector2(X, 0), Vector2(X, H), gl, 1.0)
			if gx % 2 == 0:
				draw_string(f, Vector2(X + 2, H - 4), "%d m" % gx, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#51627a"))
		var gy0 := floori(cyw - H / 2.0 / S)
		var gy1 := ceili(cyw + H / 2.0 / S)
		for gy in range(gy0, gy1 + 1):
			var Y := H / 2.0 - (gy - cyw) * S
			draw_line(Vector2(0, Y), Vector2(W, Y), gl, 1.0)
		var tr: Array = main.trilha
		if tr.size() > 1:
			var pts := PackedVector2Array()
			for p in tr:
				pts.append(Vector2(W / 2.0 + (p.x - cxw) * S, H / 2.0 - (p.y - cyw) * S))
			draw_polyline(pts, Color("#3b5f8f"), 2.0, true)
		var mods: Array = []
		for i in 2:
			mods.append({"angleDeg": amr.steer_angle_deg(i)})
		var base := _tf(Vector2(W / 2.0, H / 2.0), -float(pose["theta"]))
		_desenha_amr(base, S, mods, cfg, 0.0)
		var frente := (CX_M + W_M / 2.0) * S
		draw_set_transform_matrix(base)
		draw_colored_polygon(PackedVector2Array([Vector2(frente + 14, 0), Vector2(frente + 2, -7), Vector2(frente + 2, 7)]), Tema.VERDE)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		draw_string(f, Vector2(10, 16), "x %.2f m · y %.2f m · rumo %d°" % [pose["x"], pose["y"], roundi(rad_to_deg(float(pose["theta"])))], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.MUT)
		if amr.slip > 0.05:
			draw_string(f, Vector2(10, 32), "arraste das rodas: %.2f m/s (as rodas discordam)" % amr.slip, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.AMBAR)

func _draw_icone() -> void:
	var k := minf(size.x / 56.0, size.y / 60.0)
	var off := Vector2((size.x - 56.0 * k) / 2.0, (size.y - 60.0 * k) / 2.0)
	var c := cor
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(c, 0.5)
	sb.set_border_width_all(maxi(1, roundi(2 * k)))
	sb.set_corner_radius_all(roundi(6 * k))
	draw_style_box(sb, Rect2(off + Vector2(14, 14) * k, Vector2(28, 44) * k))
	var a1 := 90.0
	var a2 := 90.0
	if modo == "opposite":
		a1 = 35.0
		a2 = -35.0
	elif modo == "independent":
		a1 = 0.0
		a2 = 60.0
	for par in [[Vector2(28, 25), a1], [Vector2(28, 47), a2]]:
		var tm := Transform2D(deg_to_rad(par[1]), off + par[0] * k)
		draw_set_transform_matrix(tm)
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = c
		rsb.set_corner_radius_all(roundi(2 * k))
		draw_style_box(rsb, Rect2(Vector2(-3.5, -8) * k, Vector2(7, 16) * k))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var w := 2.5 * k
	if modo == "parallel":
		draw_line(off + Vector2(14, 6) * k, off + Vector2(42, 6) * k, c, w, true)
		draw_polyline(PackedVector2Array([off + Vector2(35, 1) * k, off + Vector2(42, 6) * k, off + Vector2(35, 11) * k]), c, w, true)
	elif modo == "opposite":
		var pts := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			var p := Vector2(12, 11).lerp(Vector2(44, 8), t) + Vector2(0, -sin(t * PI) * 9.0)
			pts.append(off + p * k)
		draw_polyline(pts, c, w, true)
		draw_polyline(PackedVector2Array([off + Vector2(37, 9) * k, off + Vector2(45, 9) * k, off + Vector2(45, 1) * k]), c, w, true)
	else:
		draw_arc(off + Vector2(28, 25) * k, 10 * k, deg_to_rad(200), deg_to_rad(280), 10, c, w, true)
		draw_arc(off + Vector2(28, 47) * k, 10 * k, deg_to_rad(20), deg_to_rad(100), 10, c, w, true)
