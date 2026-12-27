class_name Etiquetas3D
extends Control
# Legendas com linha e ponto sobre o quadro 3D do módulo (porta de createModuleView em ui/view3d.js).

var main: Control
var vpc: SubViewportContainer

const PONTOS := {
	"gear": Vector3(0.11, 0.265, 0), "motorDir": Vector3(-0.095, 0.15, -0.125), "bs": Vector3(-0.095, 0.185, 0.12),
	"wheel": Vector3(0.03, 0.012, 0.03), "bgE": Vector3(0.023, 0.21, -0.087), "bgD": Vector3(-0.023, 0.21, -0.087), "ma": Vector3(0, 0.1, 0.2),
}
const SLOTS := [
	["bgE", "BG: fim de curso esquerdo", "neutral"], ["motorDir", "Motor de direção", "steering"],
	["wheel", "Roda de tração", "neutral"], ["bgD", "BG: fim de curso direito", "neutral"],
	["gear", "Engrenagem de direção", "neutral"], ["bs", "BS: encoder de direção", "neutral"],
	["ma", "MA: motor de tração, encoder interno", "traction"],
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _giro(px: float, py: float, qx: float, qy: float, rx: float, ry: float) -> float:
	return (qx - px) * (ry - py) - (qy - py) * (rx - px)

func _posicionar(itens: Array, W: float, H: float, margem: float) -> Array:
	var por_x := itens.duplicate()
	por_x.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ax"] < b["ax"])
	var meio := ceili(por_x.size() / 2.0)
	var saida: Array = []
	for lado in ["left", "right"]:
		var lista: Array = por_x.slice(0, meio) if lado == "left" else por_x.slice(meio)
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ay"] < b["ay"])
		var col: Array = []
		for i in lista.size():
			var it: Dictionary = (lista[i] as Dictionary).duplicate()
			it["side"] = lado
			it["y"] = H * (0.1 + 0.8 * i / (lista.size() - 1) if lista.size() > 1 else 0.5)
			col.append(it)
		var xf := func(l: Dictionary) -> float: return margem + l["w"] if lado == "left" else W - margem - l["w"]
		var cruzam := func(a: Dictionary, b: Dictionary) -> bool:
			var xa: float = xf.call(a)
			var xb: float = xf.call(b)
			return _giro(xa, a["y"], a["ax"], a["ay"], xb, b["y"]) * _giro(xa, a["y"], a["ax"], a["ay"], b["ax"], b["ay"]) < 0 \
				and _giro(xb, b["y"], b["ax"], b["ay"], xa, a["y"]) * _giro(xb, b["y"], b["ax"], b["ay"], a["ax"], a["ay"]) < 0
		var volta := 0
		var mudou := true
		while mudou and volta < 20:
			mudou = false
			volta += 1
			for i in col.size():
				for j in range(i + 1, col.size()):
					if cruzam.call(col[i], col[j]):
						var t: float = col[i]["y"]
						col[i]["y"] = col[j]["y"]
						col[j]["y"] = t
						mudou = true
		saida.append_array(col)
	return saida

func _draw() -> void:
	if main == null or main.get("motor_no") == null or vpc == null:
		return
	var W := size.x
	var H := size.y
	var vp: SubViewport = main.vp_modulo
	var esc := Vector2(W / maxf(1.0, vp.size.x), H / maxf(1.0, vp.size.y))
	var cam: Camera3D = main.cam_m
	var idx: int = maxi(0, main._indice_modulo())
	var md: Object = main.amr.modules[idx]
	var cores := {"traction": main._cor_estado(md.traction.state), "steering": main._cor_estado(md.steering.state), "neutral": Color("#7fdcff")}
	var ang: float = main.amr.steer_angle_deg(idx)
	var rot: float = deg_to_rad(ang)
	var fonte := get_theme_default_font()
	var margem := 10.0
	var itens: Array = []
	for s in SLOTS:
		var chave: String = s[0]
		var texto: String = s[1]
		var acionado := (chave == "bgE" and ang > 90.5) or (chave == "bgD" and ang < -90.5)
		if acionado:
			texto += " (acionado)"
		var p3: Vector3 = (PONTOS[chave] as Vector3).rotated(Vector3.UP, rot)
		var p2 := cam.unproject_position(p3) * esc
		itens.append({"text": texto, "color": Color("#ff5c5c") if acionado else cores[s[2]], "ax": p2.x, "ay": p2.y, "w": fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 14.0})
	for l in _posicionar(itens, W, H, margem):
		var w: float = l["w"]
		var esq: bool = l["side"] == "left"
		var bx: float = margem if esq else W - margem - w
		var y: float = l["y"]
		var cor: Color = l["color"]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.043, 0.067, 0.094, 0.8)
		sb.border_color = cor
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(5)
		draw_style_box(sb, Rect2(bx, y - 11.0, w, 22.0))
		draw_string(fonte, Vector2(bx + 7.0, y + 4.5), l["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e6edf5"))
		var borda := bx + w if esq else bx
		draw_line(Vector2(borda, y), Vector2(l["ax"], l["ay"]), cor, 1.5, true)
		draw_circle(Vector2(l["ax"], l["ay"]), 3.5, cor)
