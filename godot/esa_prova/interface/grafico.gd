class_name Grafico
extends Control
# Grafico dos ultimos 12 s (porte de drawChart em ui/app.js): real (cheio) e desejado (tracejado).

var main: Node
var chave := "v"
var chave_alvo := "tv"
var cor := Tema.AZUL

func _init() -> void:
	custom_minimum_size = Vector2(300, 170)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _draw() -> void:
	var W := size.x
	var H := size.y
	draw_rect(Rect2(0, 0, W, H), Tema.CAMPO)
	draw_rect(Rect2(0, 0, W, H), Tema.LINHA, false, 1.0)
	if main == null:
		return
	var hist: Array = main.historico
	if hist.size() < 2:
		return
	var pad := 6.0
	var lo := 0.0
	var hi := 0.0
	for h in hist:
		lo = minf(lo, minf(float(h[chave]), float(h[chave_alvo])))
		hi = maxf(hi, maxf(float(h[chave]), float(h[chave_alvo])))
	if hi - lo < 10.0:
		hi += 5.0
		lo -= 5.0
	var t1: float = main.drive.time
	var t0: float = t1 - main.HISTORICO_S
	var fx := func(t: float) -> float: return pad + ((t - t0) / main.HISTORICO_S) * (W - 2 * pad)
	var fy := func(v: float) -> float: return H - pad - ((v - lo) / (hi - lo)) * (H - 2 * pad)
	draw_line(Vector2(pad, fy.call(0.0)), Vector2(W - pad, fy.call(0.0)), Tema.LINHA, 1.0)
	var pts_alvo := PackedVector2Array()
	var pts_real := PackedVector2Array()
	for h in hist:
		pts_alvo.append(Vector2(fx.call(h["t"]), fy.call(float(h[chave_alvo]))))
		pts_real.append(Vector2(fx.call(h["t"]), fy.call(float(h[chave]))))
	_tracejado(pts_alvo, Tema.MUT)
	draw_polyline(pts_real, cor, 2.0, true)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(pad + 2, 14), str(roundi(hi)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.MUT)
	draw_string(f, Vector2(pad + 2, H - 8), str(roundi(lo)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.MUT)

func _tracejado(pts: PackedVector2Array, c: Color) -> void:
	# 6 px traco, 4 px vazio, ao longo da polilinha
	var resta := 6.0
	var liga := true
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var d := a.distance_to(b)
		var p := 0.0
		while p < d:
			var passo := minf(resta, d - p)
			if liga:
				draw_line(a.lerp(b, p / d), a.lerp(b, (p + passo) / d), c, 2.0)
			p += passo
			resta -= passo
			if resta <= 0.0001:
				liga = not liga
				resta = 6.0 if liga else 4.0
