class_name Vista3DEnergia
extends SubViewportContainer
# Vista 3D da aba Energia: contorno do chassi (arestas do CAD) + caixas nas posicoes das pecas de energia.
# Posicoes: dados/energia_prancha.json (15 itens aprovados na previa). origem: "cad" = modelo 3D;
# "projeto" = posicao aproximada lida das folhas de layout do eletrico (rotulo com *). Didatico: nao valida nada.

signal clicou(tag: String)

const ESCALA := 0.001                       # mm -> m
const COR_CAT := {
	"bateria": Color(1.0, 0.77, 0.19),
	"protecao": Color(1.0, 0.42, 0.24),
	"carga": Color(0.22, 0.89, 0.49),
	"fonte": Color(0.30, 0.64, 1.0),
	"emergencia": Color(1.0, 0.30, 0.30),
	"scanner": Color(0.95, 0.85, 0.25),
	"seletora": Color(0.75, 0.55, 1.0),
}
var sel := ""
var caminho_json := "res://dados/energia_prancha.json"
var dados := {}
var itens: Array = []                       # {def, caixas: [{no, aabb}], mat}
var msg_falta := ""
var fluxo: FluxoEnergia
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
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho)) if FileAccess.file_exists(caminho) else null
	if typeof(j) != TYPE_DICTIONARY:
		msg_falta = "%s ausente ou inválido (fora do git: gere com ferramentas/posicoes_glb.js)." % caminho_json
		return
	dados = j
	if not ok_chassi:
		msg_falta = "Contorno do chassi não encontrado (chassi_arestas.bin fora do git); só as caixas das peças aparecem."
	for d in dados.get("itens", []):
		var cor: Color = COR_CAT.get(d["cat"], Color.WHITE)
		var aprox: bool = d["origem"] != "cad"
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = cor
		var caixas := []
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
			# arestas: claras quando a posicao e aproximada, escuras quando vem do CAD
			_linhas(_arestas_caixa(c, t), Color(1, 1, 1, 0.9) if aprox else Color(0.05, 0.05, 0.05, 0.9))
			caixas.append({"no": no, "aabb": AABB((c - t / 2.0) * ESCALA, t * ESCALA)})
			soma += c
		var centro := soma / float(d["pecas"].size())
		var lp := Vector3(d["rotulo_pos"][0], d["rotulo_pos"][1], d["rotulo_pos"][2])
		_linhas(PackedVector3Array([centro, lp]), Color(cor, 0.7)).sorting_offset = 1.0
		var rot := Label3D.new()
		rot.text = "%d  %s%s" % [int(d["n"]), d["rotulo"], " *" if aprox else ""]
		rot.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rot.no_depth_test = true
		rot.render_priority = 3
		rot.outline_render_priority = 2
		rot.pixel_size = 1.0
		rot.font_size = 38
		rot.outline_size = 14
		rot.modulate = cor
		rot.position = lp
		raiz.add_child(rot)
		itens.append({"def": d, "caixas": caixas, "mat": mt, "cor": cor, "centro": centro})
	if dados.has("fluxos"):
		var centros := {}
		for it in itens:
			centros[int(it["def"]["n"])] = it["centro"]
		fluxo = FluxoEnergia.new()
		raiz.add_child(fluxo)
		fluxo.montar(dados["fluxos"], centros)
		if not _calc.is_empty():
			fluxo.atualizar(_calc, _ocultar)
	_realcar()

# Le o arquivo direto: a aba monta a legenda antes de esta vista entrar na arvore.
static func legenda() -> Array:
	var r := []
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dados/energia_prancha.json"))
	if typeof(j) != TYPE_DICTIONARY:
		return r
	for d in j["itens"]:
		r.append({"texto": "%d  %s%s  %s" % [int(d["n"]), d["rotulo"], " *" if d["origem"] != "cad" else "", d["nome"]],
			"cor": COR_CAT.get(d["cat"], Color.WHITE)})
	return r

func vista_de_cima(cima: bool) -> void:
	yaw = 0.0 if cima else 0.75
	pit = 1.5 if cima else 0.85
	dist = 3.0 if cima else 2.5
	_atualiza_cam()

func _arestas_caixa(c: Vector3, t: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var h := t / 2.0
	for eixo in 3:
		var a := (eixo + 1) % 3
		var b := (eixo + 2) % 3
		for sa in [-1.0, 1.0]:
			for sb in [-1.0, 1.0]:
				var p := c
				p[a] += sa * h[a]
				p[b] += sb * h[b]
				var q := p
				p[eixo] -= h[eixo]
				q[eixo] += h[eixo]
				pts.append(p)
				pts.append(q)
	return pts

func _linhas(pts: PackedVector3Array, cor: Color) -> MeshInstance3D:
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
	mt.no_depth_test = true
	no.material_override = mt
	raiz.add_child(no)
	return no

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

var _calc := {}
var _ocultar := false

# Guarda o estado mesmo antes de a vista entrar na arvore.
func energizar(calc: Dictionary, ocultar: bool) -> void:
	_calc = calc
	_ocultar = ocultar
	if fluxo != null:
		fluxo.atualizar(calc, ocultar)

func selecionar(tag: String) -> void:
	sel = tag
	_realcar()

func _ativo(it: Dictionary) -> bool:
	return sel != "" and sel in it["def"].get("tags", [])

func _realcar() -> void:
	for it in itens:
		var cor: Color = it["cor"]
		var m := it["mat"] as StandardMaterial3D
		if sel == "" or not _ha_item(sel):
			m.albedo_color = cor
		else:
			m.albedo_color = cor.lightened(0.55) if _ativo(it) else cor.darkened(0.45)

func _ha_item(tag: String) -> bool:
	for it in itens:
		if tag in it["def"].get("tags", []):
			return true
	return false

# Texto sobre a posicao do componente selecionado.
func info(tag: String) -> String:
	var partes: Array[String] = []
	for it in itens:
		if tag in it["def"].get("tags", []):
			var d: Dictionary = it["def"]
			partes.append("-%s, %s: %s" % [tag, d["nome"], d["nota"]])
	if partes.is_empty():
		return "Posição 3D: -%s não está na vista." % tag
	return "  ·  ".join(partes)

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
			pit = clampf(pit + mm.relative.y * 0.008, -0.2, 1.5)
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
