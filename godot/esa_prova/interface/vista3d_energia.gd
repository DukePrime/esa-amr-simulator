class_name Vista3DEnergia
extends SubViewportContainer
# Vista 3D da aba Energia: contorno do chassi (arestas do CAD) + caixas nas posicoes das pecas de energia.
# Posicoes: dados/energia_posicoes.json (extraidas do CAD por ferramentas/posicoes_glb.js; fora do git).
# Cada item tem um nivel de evidencia: cad / provavel / zona / nao_identificado. SIMULADO/didatico: nao valida nada.

signal clicou(tag: String)

const ESCALA := 0.001                       # mm -> m
const COR_NIVEL := {
	"cad": Color(0.30, 0.90, 0.50),
	"provavel": Color(1.0, 0.75, 0.25),
	"zona": Color(0.45, 0.65, 1.0),
	"nao_identificado": Color(0.62, 0.66, 0.70),
}
var sel := ""
var caminho_json := "res://dados/energia_posicoes.json"
var dados := {}
var itens: Array = []                       # {def, caixas: [{no, aabb}], mat}
var msg_falta := ""
var vp: SubViewport
var cam: Camera3D
var raiz: Node3D
var yaw := 0.75
var pit := 0.85
var dist := 2.5
var alvo := Vector3(0.0, 0.22, 0.0)
var _press := Vector2.ZERO
var _moveu := false

func _ready() -> void:
	stretch = true
	custom_minimum_size = Vector2(700, 520)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#15191e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.9)
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.05
	cam.far = 30.0
	vp.add_child(cam)
	raiz = Node3D.new()
	raiz.scale = Vector3.ONE * ESCALA
	vp.add_child(raiz)
	_carregar()
	_atualiza_cam()
	gui_input.connect(_entrada)

func _carregar() -> void:
	var ok_chassi := false
	for par in [["res://chassi_arestas.bin", Color(0.184, 0.902, 0.902, 0.35)], ["res://chassi_arestas_casca.bin", Color(0.184, 0.902, 0.902, 0.7)]]:
		if _arestas(par[0], par[1]):
			ok_chassi = true
	var caminho := caminho_json
	if not FileAccess.file_exists(caminho):
		msg_falta = "Posições 3D não encontradas (%s fica fora do git: gere com ferramentas/posicoes_glb.js)." % caminho_json
		return
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if typeof(j) != TYPE_DICTIONARY:
		msg_falta = "%s inválido." % caminho_json
		return
	dados = j
	if not ok_chassi:
		msg_falta = "Contorno do chassi não encontrado (chassi_arestas.bin fora do git); só as caixas das peças aparecem."
	for d in dados.get("itens", []):
		var cor: Color = COR_NIVEL.get(d["nivel"], Color.WHITE)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.albedo_color = Color(cor, 0.45)
		var caixas := []
		var topo := Vector3(0, -1e9, 0)
		var soma := Vector3.ZERO
		for p in d["pecas"]:
			var c := Vector3(p["c"][0], p["c"][1], p["c"][2])
			var t := Vector3(p["t"][0], p["t"][1], p["t"][2])
			var bm := BoxMesh.new()
			bm.size = t
			var no := MeshInstance3D.new()
			no.mesh = bm
			no.material_override = mt
			no.position = c
			raiz.add_child(no)
			caixas.append({"no": no, "aabb": AABB((c - t / 2.0) * ESCALA, t * ESCALA)})
			soma += c
			topo.y = maxf(topo.y, c.y + t.y / 2.0)
		var rot := Label3D.new()
		rot.text = String(d["rotulo"])
		rot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rot.no_depth_test = true
		rot.pixel_size = 1.0
		rot.font_size = 40
		rot.outline_size = 10
		rot.modulate = cor
		var centro := soma / float(d["pecas"].size())
		rot.position = Vector3(centro.x, topo.y + 70.0, centro.z)
		raiz.add_child(rot)
		itens.append({"def": d, "caixas": caixas, "mat": mt, "cor": cor})
	_realcar()

func _arestas(caminho: String, cor: Color) -> bool:
	if not FileAccess.file_exists(caminho):
		return false
	var f := FileAccess.open(caminho, FileAccess.READ)
	var fl := f.get_buffer(f.get_length()).to_float32_array()
	f.close()
	if fl.size() < 6:
		return false
	var pts := PackedVector3Array()
	pts.resize(fl.size() / 3)
	for i in pts.size():
		pts[i] = Vector3(fl[i * 3], fl[i * 3 + 1], fl[i * 3 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	var no := MeshInstance3D.new()
	no.mesh = am
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = cor
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	no.material_override = mt
	raiz.add_child(no)
	return true

func selecionar(tag: String) -> void:
	sel = tag
	_realcar()

func _ativo(it: Dictionary) -> bool:
	return sel != "" and sel in it["def"].get("tags", [])

func _realcar() -> void:
	for it in itens:
		var cor: Color = it["cor"]
		(it["mat"] as StandardMaterial3D).albedo_color = Color(cor.lightened(0.35), 0.95) if _ativo(it) else Color(cor, 0.4)

# Texto sobre a posicao do componente selecionado (ou do item sob o mouse).
func info(tag: String) -> String:
	var partes: Array[String] = []
	for it in itens:
		if tag in it["def"].get("tags", []):
			var d: Dictionary = it["def"]
			partes.append("[%s] %s" % [d["nivel"], d["nota"]])
	if partes.is_empty():
		return "Posição 3D: não identificada no CAD para -%s." % tag
	return "Posição 3D " + "  ·  ".join(partes)

func _atualiza_cam() -> void:
	if cam == null:
		return
	cam.position = alvo + dist * Vector3(cos(pit) * sin(yaw), sin(pit), cos(pit) * cos(yaw))
	cam.look_at(alvo, Vector3.UP)

func _entrada(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			dist = clampf(dist * 0.9, 1.2, 8.0)
			_atualiza_cam()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			dist = clampf(dist / 0.9, 1.2, 8.0)
			_atualiza_cam()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press = mb.position
				_moveu = false
			elif not _moveu:
				_escolher(mb.position)
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if mm.button_mask != 0:
			if mm.position.distance_to(_press) > 4.0:
				_moveu = true
			yaw -= mm.relative.x * 0.008
			pit = clampf(pit + mm.relative.y * 0.008, -0.2, 1.45)
			_atualiza_cam()

func _escolher(pos: Vector2) -> void:
	var o := cam.project_ray_origin(pos)
	var n := cam.project_ray_normal(pos)
	var melhor := 1e9
	var tag := ""
	for it in itens:
		for cx in it["caixas"]:
			var h: Variant = (cx["aabb"] as AABB).intersects_ray(o, n)
			if h != null and o.distance_to(h) < melhor and not it["def"].get("tags", []).is_empty():
				melhor = o.distance_to(h)
				tag = String(it["def"]["tags"][0])
	if tag != "":
		clicou.emit(tag)
