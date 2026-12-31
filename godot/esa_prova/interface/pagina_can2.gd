class_name PaginaCan2
extends Control
# Aba "Drive virtual · CAN 2 · -KF001.71 · Elevacao": 4 drives MOONS (TL5 a TL8) simulados. SOMENTE SIMULADA: nao escreve no PLC nem na ponte.
# Origem dos dados: docs/03, 06 e 10. O que e hipotese ou estimado aparece marcado na tela.

class Mesa extends Control:
	var sim: ElevacaoSim
	func _init() -> void:
		custom_minimum_size = Vector2(420, 170)
	func _draw() -> void:
		if sim == null:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color("#141a22"))
		var base_y := size.y - 24.0
		var esc := (size.y - 70.0) / ElevacaoSim.CURSO_MM
		var xe := size.x * 0.25
		var xd := size.x * 0.75
		var he: float = (sim.altura[0] + sim.altura[2]) * 0.5   # lado esquerdo (diant. esq. e tras. esq.)
		var hd: float = (sim.altura[1] + sim.altura[3]) * 0.5   # lado direito
		draw_rect(Rect2(xe - 90, base_y, (xd - xe) + 180, 10), Color("#3a4656"))
		for x in [xe, xd]:
			draw_rect(Rect2(x - 7, base_y - ElevacaoSim.CURSO_MM * esc, 14, ElevacaoSim.CURSO_MM * esc), Color("#232b36"))
		var pe := Vector2(xe, base_y - he * esc - 8)
		var pd := Vector2(xd, base_y - hd * esc - 8)
		draw_line(pe + Vector2(-70, 0), pd + Vector2(70, 0), Tema.AMBAR, 8.0)
		draw_circle(pe, 6, Tema.VERDE)
		draw_circle(pd, 6, Tema.VERDE)
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(10, 18), "Vista lateral esquemática (mesa) · altura média %.1f mm · diferença entre cantos %.1f mm" % [(he + hd) * 0.5, sim.inclinacao_mm()], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Tema.MUT)
		draw_string(f, Vector2(10, size.y - 6), "Curso (≈150 mm, pela distância entre os sensores do fuso no CAD), mm por volta e contagens: ESTIMADOS.", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.AMBAR)

# Grafico no tempo: um traco por drive (TL5 a TL8), ultimos 20 s.
class Graf extends Control:
	var hist: Array = []   # [t, [v0, v1, v2, v3]]
	var titulo := ""
	var unidade := ""
	const CORES := [Color("#4da3ff"), Color("#3ddc84"), Color("#f5b942"), Color("#b78bff")]
	func _init() -> void:
		custom_minimum_size = Vector2(300, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
	func _draw() -> void:
		var W := size.x
		var H := size.y
		draw_rect(Rect2(0, 0, W, H), Tema.CAMPO)
		draw_rect(Rect2(0, 0, W, H), Tema.LINHA, false, 1.0)
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(8, 14), "%s (%s)" % [titulo, unidade], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Tema.TXT)
		if hist.size() < 2:
			return
		var lo := 0.0
		var hi := 0.0
		for h in hist:
			for x in h[1]:
				lo = minf(lo, x)
				hi = maxf(hi, x)
		if hi - lo < 1.0:
			hi += 1.0
		var t1: float = hist[hist.size() - 1][0]
		var t0 := t1 - 20.0
		for k in 4:
			var pts := PackedVector2Array()
			for h in hist:
				pts.append(Vector2(8 + (h[0] - t0) / 20.0 * (W - 16), H - 18 - (h[1][k] - lo) / (hi - lo) * (H - 40)))
			draw_polyline(pts, CORES[k], 2.0, true)
			draw_string(f, Vector2(W - 150 + k * 36, 14), "TL%d" % (5 + k), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CORES[k])
		draw_string(f, Vector2(8, H - 4), "%.0f a %.0f" % [lo, hi], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Tema.MUT)

# Vista 3D da elevacao com PECAS DO CAD (amr-leve.glb): contorno ciano do chassi (como a vista do Drive virtual CAN 1),
# 4 conjuntos motor+macaco TZDS-H1, 8 sensores IME18 (BG11 a BG18), mesa e celulas de carga que sobem e descem.
# Posicoes lidas do CAD (mm, referencial do glb; frente = +x). Canto de cada TL e hipotese (docs/10).
class Vista3D extends SubViewportContainer:
	var sim: ElevacaoSim
	var cam: Camera3D
	var raiz: Node3D
	var vp: SubViewport
	var montado := false
	var msg := ""
	var pivo_mesa: Node3D
	var pivo_canto: Array = []
	var hastes: Array = []
	var sens: Array = [[null, null], [null, null], [null, null], [null, null]]   # [canto][0 = sensor alto, 1 = sensor baixo]
	var rotulos: Array = []
	var mat_on: StandardMaterial3D
	var mat_off: StandardMaterial3D
	var yaw := 0.95
	var pit := 0.5
	var dist := 2.35
	var _arr := false
	# canto -> posicao (x, z) do eixo do macaco, em mm (CAD)
	const EIXO := [Vector2(859, -307), Vector2(859, 307), Vector2(-859, -307), Vector2(-859, 307)]
	const TOPO_MACACO_MM := 491.0
	func _init() -> void:
		custom_minimum_size = Vector2(520, 560)
		stretch = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
	static func canto_de(x: float, z: float) -> int:
		return (0 if z < 0.0 else 1) + (0 if x > 0.0 else 2)
	func _mat(c: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		return m
	var _marca: MeshInstance3D
	func garantir_montado() -> void:
		if not montado:
			_montar()
	# Destaque didatico (pagina Sensores e E/S): esfera amarela sem teste de profundidade em volta do sensor; i < 0 remove.
	func destacar_sensor(i: int, alto: int) -> void:
		if _marca != null and is_instance_valid(_marca):
			if _marca.get_parent() != null:
				_marca.get_parent().remove_child(_marca)
		if i < 0 or not montado:
			return
		var s := sens[i][alto] as MeshInstance3D
		if s == null:
			return
		if _marca == null or not is_instance_valid(_marca):
			_marca = MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 1.0
			sp.height = 2.0
			_marca.mesh = sp
			var mt := StandardMaterial3D.new()
			mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mt.no_depth_test = true
			mt.albedo_color = Color(1.0, 0.82, 0.29, 0.45)
			mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_marca.material_override = mt
		var bb: AABB = s.get_aabb()
		s.add_child(_marca)
		_marca.position = bb.get_center()
		_marca.scale = Vector3.ONE * maxf(maxf(bb.size.x, bb.size.y), bb.size.z) * 1.4
	func _montar() -> void:
		montado = true
		vp = SubViewport.new()
		vp.size = Vector2i(1200, 640)
		vp.own_world_3d = true
		add_child(vp)
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("#10151c")
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("#b8c4d0")
		e.ambient_light_energy = 0.9
		env.environment = e
		vp.add_child(env)
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = Vector3(-55, 35, 0)
		vp.add_child(luz)
		var chao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(3.4, 2.2)
		chao.mesh = pm
		chao.material_override = _mat(Color("#1a212b"))
		chao.position.y = -0.002
		vp.add_child(chao)
		cam = Camera3D.new()
		cam.fov = 40
		cam.far = 40
		vp.add_child(cam)
		var cena: PackedScene = load("res://amr-leve.glb") if ResourceLoader.exists("res://amr-leve.glb") else null
		if cena == null:
			msg = "modelo CAD (amr-leve.glb) não encontrado; veja o README"
			return
		raiz = cena.instantiate() as Node3D
		raiz.scale = Vector3.ONE * 0.001
		vp.add_child(raiz)
		var mot := raiz.find_child("ESA_Motor", true, false)
		if mot != null:
			mot.get_parent().remove_child(mot)
			mot.queue_free()
		mat_on = _mat(Color("#3ddc84"))
		mat_on.emission_enabled = true
		mat_on.emission = Color("#3ddc84")
		mat_off = _mat(Color("#5b6573"))
		pivo_mesa = Node3D.new()
		raiz.add_child(pivo_mesa)
		for i in 4:
			var p := Node3D.new()
			raiz.add_child(p)
			pivo_canto.append(p)
		var feitos := {}
		var lista: Array = []
		for mi in raiz.find_children("*", "MeshInstance3D", true, false):
			lista.append(mi)
		var n_mesa := 0
		var n_canto := 0
		for mi in lista:
			var m := mi as MeshInstance3D
			var nm := String(m.name)
			var c := _centro_mm(m)
			var modulo := _sob(m, "ESA_Direcao")
			var destino := -2   # -2 esconde, -1 fixo, 0..3 canto, 10 mesa
			if modulo or nm.begins_with("TZDS-H1") or nm.begins_with("TZ08") or nm.begins_with("IME18") or nm.contains("ELEVAÇÃO") or nm.contains("CHAPA_BASE_SENSOR_DETEC"):
				destino = -1
			elif nm.begins_with("CELULA_DE_CARGA") or nm.contains("BASE_LADO") or nm.contains("FLANGE_SUPERIOR_CELULA") or nm.contains("FLANGE_ALOJ_CELULA") or nm.contains("BUCHA_LIGACAO_SUP") or nm.contains("ISO4762_M16x30"):
				destino = canto_de(c.x, c.z)
			elif nm.contains("ARO_MESA") or nm.contains("TUBO_TRAVESSA") or nm.contains("TAMPA_FRONTAL_MESA") or nm.contains("TAMPA_INTERMEDIARIA_MESA"):
				destino = 10
			if destino == -2:
				m.visible = false
				continue
			_cores_web(m, feitos)
			if destino == 10:
				if nm.contains("TAMPA_"):
					var mt := _mat(Color(0.95, 0.75, 0.2, 0.28))
					mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.material_override = mt
				m.reparent(pivo_mesa, true)
				n_mesa += 1
			elif destino >= 0:
				m.reparent(pivo_canto[destino], true)
				n_canto += 1
			elif nm.begins_with("IME18"):
				var k := canto_de(c.x, c.z)
				var alto := 0 if c.y > 160.0 else 1
				sens[k][alto] = m
				m.material_override = mat_off
		for i in 4:
			var h := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 20
			cm.bottom_radius = 20
			cm.height = 1
			h.mesh = cm
			h.material_override = _mat(Color("#f5b942"))
			raiz.add_child(h)
			hastes.append(h)
			var rt := Label3D.new()
			rt.text = "TL%d · MA%d" % [5 + i, 3 + i]
			rt.font_size = 42
			rt.pixel_size = 0.0011
			rt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			rt.no_depth_test = true
			rt.outline_size = 10
			rt.position = Vector3(EIXO[i].x * 0.001 * 0.92, 0.66, EIXO[i].y * 0.001 * 1.25)
			vp.add_child(rt)
			rotulos.append(rt)
		for caminho in [["res://chassi_arestas.bin", Color(0.184, 0.902, 0.902, 0.4)], ["res://chassi_arestas_casca.bin", Color(0.184, 0.902, 0.902, 0.8)]]:
			_contorno(caminho[0], caminho[1])
		msg = "CAD amr-leve.glb: %d peças da mesa e %d das células de carga animadas" % [n_mesa, n_canto]
	func _sob(no: Node, prefixo: String) -> bool:
		var p := no
		while p != null and p != raiz:
			if String(p.name).begins_with(prefixo):
				return true
			p = p.get_parent()
		return false
	func _centro_mm(mi: MeshInstance3D) -> Vector3:
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != raiz and p != null:
			if p is Node3D:
				t = (p as Node3D).transform * t
			p = p.get_parent()
		return t * mi.get_aabb().get_center()
	func _cores_web(no: MeshInstance3D, feitos: Dictionary) -> void:
		var m := no.mesh
		if m == null:
			return
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s) as StandardMaterial3D
			if mat != null and not feitos.has(mat.get_instance_id()):
				feitos[mat.get_instance_id()] = true
				mat.albedo_color = mat.albedo_color.srgb_to_linear()
				mat.metallic = minf(mat.metallic, 0.5)
	func _contorno(caminho: String, cor: Color) -> void:
		if not FileAccess.file_exists(caminho):
			return
		var f := FileAccess.open(caminho, FileAccess.READ)
		var fl := f.get_buffer(f.get_length()).to_float32_array()
		f.close()
		if fl.size() < 6:
			return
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
	func _process(_dt: float) -> void:
		if not montado:
			if is_visible_in_tree():
				_montar()
			return
		if sim == null or raiz == null:
			return
		var y: Array = []
		for i in 4:
			y.append(sim.altura[i])
			(pivo_canto[i] as Node3D).position.y = sim.altura[i]
			var h: MeshInstance3D = hastes[i]
			var alt: float = maxf(sim.altura[i], 0.5)
			(h.mesh as CylinderMesh).height = alt
			h.position = Vector3(EIXO[i].x, TOPO_MACACO_MM + alt * 0.5, EIXO[i].y)
			var rot := rotulos[i] as Label3D
			var d: VirtualDrive = sim.drives[i]
			rot.modulate = Color("#3ddc84") if (d.state == Cia402.OPERATION_ENABLED and sim.disjuntor[i]) else (Color("#ff6b6b") if (not sim.disjuntor[i] or d.state == Cia402.FAULT) else Color("#f5b942"))
			(sens[i][0] as MeshInstance3D).material_override = mat_on if sim.sensor_inicial(i) else mat_off
			(sens[i][1] as MeshInstance3D).material_override = mat_on if sim.sensor_baixo(i) else mat_off
		var media: float = (y[0] + y[1] + y[2] + y[3]) * 0.25
		var a: float = ((y[0] + y[1]) - (y[2] + y[3])) / (4.0 * 859.0)
		var b: float = ((y[1] + y[3]) - (y[0] + y[2])) / (4.0 * 307.0)
		pivo_mesa.transform = Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, -b), Vector3(0, media, 0))
		cam.position = Vector3(cos(yaw) * cos(pit), sin(pit), sin(yaw) * cos(pit)) * dist + Vector3(0, 0.28, 0)
		cam.look_at(Vector3(0, 0.28, 0))
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				_arr = ev.pressed
			elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
				dist = maxf(1.2, dist * 0.92)
			elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				dist = minf(7.0, dist * 1.08)
		elif ev is InputEventMouseMotion and _arr:
			yaw -= ev.relative.x * 0.01
			pit = clampf(pit + ev.relative.y * 0.01, 0.05, 1.45)

var sim := ElevacaoSim.new()
var _graf: Array = []
var _v3d: Vista3D
var _alvo_slider: HSlider
var vel_sim := 1.0
var _w := {}     # chave -> Label
var _bt_fc := []
var _bt_sto := []
var _mesa: Mesa
var _pulso := 0.0
const PONTE_HOST := "127.0.0.1"
const PONTE_PORTA := 8402
const PONTE_PERIODO := 0.05
const HttpRapidoThread := preload("res://nucleo/http_rapido_thread.gd")   # sem class_name: nao depende do cache de classes
var rapido = HttpRapidoThread.new()   # troca com a ponte em thread propria (independe do FPS)
var ponte_ligada := false
var t_envio := 0.0
var lbl_ponte: Label

func _ready() -> void:
	call_deferred("_auto_elev")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Tema.BG
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var rol := ScrollContainer.new()
	rol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rol)
	var mg := MarginContainer.new()
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		mg.add_theme_constant_override("margin_" + lado, 22)
	mg.add_theme_constant_override("margin_top", 16)
	mg.add_theme_constant_override("margin_bottom", 16)
	rol.add_child(mg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.add_child(v)
	v.add_child(_selos("REDE CAN 2", "Módulo CM CAN -KF001.71 (ET 200SP)", "Elevação · TL5 a TL8"))
	v.add_child(_aviso())
	v.add_child(_barra())
	v.add_child(_ponte_ui())
	_mesa = Mesa.new()
	_mesa.sim = sim
	v.add_child(_mesa)
	v.add_child(_lbl("Vista 3D com peças do CAD (conjuntos TZDS-H1, sensores IME18, mesa e células de carga); haste do macaco ESQUEMÁTICA (não existe separada no CAD); posição do eixo do CAD, canto de cada TL é hipótese · arraste para girar, roda aproxima · SIMULADA", Tema.MUT, 12))
	_v3d = Vista3D.new()
	_v3d.sim = sim
	v.add_child(_v3d)
	v.add_child(_lbl("Gráficos no tempo (um traço por drive, últimos 20 s) · posição e velocidade vêm da simulação; corrente é SIMULADA e ESTIMADA, não é a do drive real", Tema.MUT, 12))
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 10)
	for par in [["Altura", "mm, estimada"], ["Velocidade", "rpm"], ["Corrente", "A, simulada"]]:
		var g := Graf.new()
		g.titulo = par[0]
		g.unidade = par[1]
		_graf.append(g)
		gh.add_child(g)
	v.add_child(gh)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for i in 4:
		h.add_child(_cartao(i))
	v.add_child(h)
	v.add_child(_nota("Origem: docs/03, 06 e 10 (projeto elétrico E250905.AGV.001 R1V3 e cópia do PLC, só leitura). Confirmado: drives MBDV-53SAC 40 A, motores TZDS-H1-1500-24 (MA3 a MA6), disjuntores FC10/FC12/FC13/FC14, retorno dos freios QA12 a QA15, STO, sensores BG11 a BG18, endereços %Q/%I 3000 em diante. Hipótese: qual encoder (BS2, BS3, BS5, BS6), freio e sensor é de qual canto (ordem dos endereços) e os nós M1-M4/ENC do TIA. Não identificado: comando do freio, polaridade dos sensores, escala e quantidade da célula de carga (%IW9), node ID CANopen de TL5 a TL8. Estimado pelo ESA: curso, mm por volta, contagens."))
	v.add_child(_nota("ESA · material didático. Esta aba é SIMULADA e não valida segurança nem a lógica FB - Lift / sys - Spindle do projeto."))

func _estilo(cor: Color, borda: Color) -> StyleBoxFlat:
	return Tema.caixa(cor, borda, 8, 10)

func _lbl(txt: String, cor := Tema.TXT, tam := 13) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_size_override("font_size", tam)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _rotulo(txt: String) -> Label:
	var l := _lbl(txt, Tema.MUT, 12)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _nota(txt: String) -> Label:
	var l := _lbl(txt, Tema.MUT, 11)
	l.custom_minimum_size = Vector2(600, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _selo(txt: String, cor: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(cor, 0.16), cor, 6, 6))
	var l := _lbl(txt, cor, 13)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(l)
	return p

func _selos(a: String, b: String, c: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(_selo(a, Tema.AZUL))
	h.add_child(_selo(b, Tema.ROXO))
	h.add_child(_selo(c, Tema.VERDE))
	return h

func _aviso() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _estilo(Color("#2a2415"), Tema.AMBAR))
	p.add_child(_lbl("SOMENTE SIMULADA: esta aba não escreve no PLC, não usa a ponte e não altera o PLC de teste. A ligação com o PLC de teste continua só na aba CAN 1.", Tema.AMBAR, 13))
	return p

func _bt(txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.pressed.connect(cb)
	return b

func _barra() -> Control:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(_bt("Habilitar os 4 drives", func() -> void: sim.habilitar_todos(true)))
	h.add_child(_bt("Subir", func() -> void: sim.mover(600.0)))
	h.add_child(_bt("Descer", func() -> void: sim.mover(-600.0)))
	h.add_child(_bt("Parar", func() -> void: sim.mover(0.0)))
	h.add_child(_bt("Desabilitar", func() -> void: sim.habilitar_todos(false)))
	h.add_child(_bt("Reiniciar", func() -> void: sim.reset(); _sincronizar_botoes()))
	h.add_child(_bt("Referenciar (descer até BG15 a BG18)", func() -> void: sim.habilitar_todos(true); sim.referenciar()))
	h.add_child(_bt("Reset de falha", func() -> void: sim.habilitar_todos(true)))
	h.add_child(_rotulo("Velocidade de comando:"))
	var vs := HSlider.new()
	vs.min_value = 100
	vs.max_value = 1500
	vs.step = 50
	vs.value = 600
	vs.custom_minimum_size = Vector2(110, 0)
	vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vs.value_changed.connect(func(x: float) -> void: sim.vel_cmd = x)
	h.add_child(vs)
	h.add_child(_rotulo("Altura alvo (mm):"))
	_alvo_slider = HSlider.new()
	_alvo_slider.min_value = 0
	_alvo_slider.max_value = ElevacaoSim.CURSO_MM
	_alvo_slider.value = 60
	_alvo_slider.custom_minimum_size = Vector2(110, 0)
	_alvo_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_alvo_slider)
	h.add_child(_bt("Ir para a altura", func() -> void: sim.habilitar_todos(true); sim.ir_para(_alvo_slider.value)))
	h.add_child(_rotulo("Velocidade da simulação:"))
	for k in [1.0, 2.0, 5.0]:
		var f: float = k
		h.add_child(_bt("%d×" % int(f), func() -> void: vel_sim = f))
	return h

func _linha(chave: String, rotulo: String, i: int, v: VBoxContainer, cor := Tema.TXT) -> void:
	var h := HBoxContainer.new()
	var a := _lbl(rotulo, Tema.MUT, 11)
	a.custom_minimum_size = Vector2(112, 0)
	h.add_child(a)
	var b := _lbl("", cor, 12)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(120, 0)
	h.add_child(b)
	_w["%s%d" % [chave, i]] = b
	v.add_child(h)

func _cartao(i: int) -> Control:
	var c: Dictionary = ElevacaoSim.CANTOS[i]
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _estilo(Tema.CARD, Tema.LINHA))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(_lbl("%s · %s" % [c["tl"], c["canto"]], Tema.TXT, 16))
	var sl := HBoxContainer.new()
	sl.add_theme_constant_override("separation", 4)
	sl.add_child(_selo("CAN 2", Tema.AZUL))
	sl.add_child(_selo("-KF001.71", Tema.ROXO))
	v.add_child(sl)
	v.add_child(_lbl("MBDV-53SAC 40 A · motor %s (modelo confirmado; canto por ordem: hipótese)" % c["ma"], Tema.MUT, 11))
	v.add_child(_lbl("PLC: %s saída · %s entrada" % [c["q"], c["i"]], Tema.MUT, 11))
	_linha("estado", "Estado CiA 402", i, v)
	_linha("cw", "Controlword", i, v)
	_linha("sw", "Statusword", i, v)
	_linha("rpm", "Velocidade", i, v)
	_linha("alt", "Altura (estimada)", i, v)
	_linha("enc", "Encoder " + c["bs"], i, v, Tema.AMBAR)
	_linha("fc", "Disjuntor " + c["fc"], i, v)
	_linha("freio", "Freio " + c["qa"], i, v)
	_linha("sto", "STO", i, v)
	_linha("bgi", "Sensor " + c["bg_i"], i, v)
	_linha("bgb", "Sensor " + c["bg_b"], i, v)
	var hb := HBoxContainer.new()
	hb.add_child(_bt("Injetar falha", func() -> void: sim.injetar_falha(i)))
	var bfc := _bt("Abrir/fechar " + c["fc"], func() -> void: sim.disjuntor[i] = not sim.disjuntor[i])
	var bsto := _bt("Acionar/soltar STO", func() -> void: sim.sto_ok[i] = not sim.sto_ok[i])
	_bt_fc.append(bfc)
	_bt_sto.append(bsto)
	hb.add_child(bfc)
	hb.add_child(bsto)
	v.add_child(hb)
	return p

func _ponte_ui() -> Control:
	var b := VBoxContainer.new()
	var cb := CheckButton.new()
	cb.text = "Ligar ao PLC de teste (ponte, FB - Lift original do AMR)"
	cb.button_pressed = false
	cb.tooltip_text = "Desligada por padrão (aba só simulada). Ligada, o ESA para de comandar: segue as saídas %QB3000..3063 do PLC de teste (TL5 a TL8) e devolve estado dos drives, encoders e sensores em %IB3000..3067, pela ponte 127.0.0.1:8402 (rota /elevacao). Só o PLC de teste; não valida segurança."
	cb.toggled.connect(_ligar_ponte)
	b.add_child(cb)
	lbl_ponte = _lbl("PLC de teste: desligado (a ponte zera %IB3000..3067 em 3 s). Aba só simulada.", Tema.MUT, 12)
	b.add_child(lbl_ponte)
	b.add_child(_nota("Modo PLC: a lógica é a do TIA original (FB - Lift copiado do AMR). O ESA só faz o papel dos drives, encoders e sensores. Ordem dos bytes (S7), bytes digitais %IB3064..3067 e polaridade do home são HIPÓTESE; a confirmar no PLCSIM."))
	return b

# Teste automatico: godot --path . -- --auto-elev --saida=<arquivo.jsonl>  (liga ao PLC de teste e grava o estado a cada 0,25 s)
var _auto_arq: FileAccess
var _auto_t := 0.0
func _auto_elev() -> void:
	var saida := ""
	var auto := false
	for a in OS.get_cmdline_user_args():
		if a == "--auto-elev":
			auto = true
		elif a.begins_with("--saida="):
			saida = a.substr(8)
	if not auto:
		return
	var n: Node = self
	while n != null and not n.has_method("mostrar_aba"):
		n = n.get_parent()
	if n != null:
		n.call("mostrar_aba", "can2")
	else:
		visible = true
	_ligar_ponte(true)
	if saida != "":
		_auto_arq = FileAccess.open(saida, FileAccess.WRITE)
	var t := Timer.new()
	t.wait_time = 0.25
	t.timeout.connect(_auto_log)
	add_child(t)
	t.start()

func _auto_log() -> void:
	if _auto_arq == null:
		return
	_auto_arq.store_line(JSON.stringify({"t": Time.get_ticks_msec(), "alt": sim.altura, "cw": sim.plc_cw, "pps": sim.plc_pps, "rx": sim.plc_recebido, "lbl": lbl_ponte.text if lbl_ponte != null else ""}))
	_auto_arq.flush()

func _ligar_ponte(ligar: bool) -> void:
	ponte_ligada = ligar
	sim.modo_plc = ligar
	sim.plc_recebido = false
	t_envio = PONTE_PERIODO
	if ligar:
		rapido.iniciar(PONTE_HOST, PONTE_PORTA, "/elevacao")
		sim.reset()
		sim.altura = [ElevacaoSim.CURSO_MM * 0.5, ElevacaoSim.CURSO_MM * 0.5, ElevacaoSim.CURSO_MM * 0.5, ElevacaoSim.CURSO_MM * 0.5]
	else:
		rapido.parar()
	if lbl_ponte != null:
		lbl_ponte.text = "PLC de teste: conectando à ponte…" if ligar else "PLC de teste: desligado (a ponte zera %IB3000..3067 em 3 s). Aba só simulada."

func _enviar_ponte(dt: float) -> void:
	if not ponte_ligada:
		return
	var r: Variant = rapido.ultima()
	if r != null:
		_resposta_ponte(r)
	rapido.definir_corpo(JSON.stringify({"i": Array(sim.montar_entradas_plc())}))

func _resposta_ponte(r: Dictionary) -> void:
	var txt := (r["corpo"] as PackedByteArray).get_string_from_utf8()
	if not r["ok"] or r["codigo"] == 0:
		lbl_ponte.text = "PLC de teste: ponte não alcançada em %s:%d. Rode 04_Automacao\\Ponte_PLC_real\\EXECUTAR-parte3.bat." % [PONTE_HOST, PONTE_PORTA]
		return
	var j: Variant = JSON.parse_string(txt)
	if r["codigo"] != 200 or typeof(j) != TYPE_DICTIONARY:
		var e := str(j.get("error", txt)) if typeof(j) == TYPE_DICTIONARY else txt
		lbl_ponte.text = "PLC de teste: a ponte respondeu %d: %s" % [r["codigo"], e.left(160)]
		return
	var q := PackedByteArray()
	for x in j.get("q", []):
		q.append(int(x) & 0xFF)
	sim.aplicar_saidas_plc(q)
	lbl_ponte.text = "PLC de teste: CONECTADO (%s, CPU %s). TL5 cw=0x%04X vel=%d pps · TL6 cw=0x%04X · TL7 cw=0x%04X · TL8 cw=0x%04X." % [j.get("instance", "?"), j.get("plc", "?"), sim.plc_cw[0], sim.plc_pps[0], sim.plc_cw[1], sim.plc_cw[2], sim.plc_cw[3]]

func _sincronizar_botoes() -> void:
	for g in _graf:
		g.hist.clear()

func _amostrar() -> void:
	var t: float = sim.drives[0].time
	var vals := [sim.altura.duplicate(), [], sim.corrente.duplicate()]
	for d in sim.drives:
		vals[1].append(d.velocity)
	for k in 3:
		var g: Graf = _graf[k]
		g.hist.append([t, vals[k]])
		while g.hist.size() > 2 and g.hist[g.hist.size() - 1][0] - g.hist[0][0] > 20.0:
			g.hist.pop_front()
		g.queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_enviar_ponte(dt)
	sim.step(minf(dt, 0.1) * (1.0 if ponte_ligada else vel_sim))
	_pulso += dt
	_amostrar()
	_mesa.queue_redraw()
	for i in 4:
		var d: VirtualDrive = sim.drives[i]
		var c: Dictionary = ElevacaoSim.CANTOS[i]
		(_w["estado%d" % i] as Label).text = Cia402.STATE_LABEL_PT[d.state] if d.is_online() else "sem resposta (disjuntor aberto)"
		(_w["cw%d" % i] as Label).text = "0x%04X" % d.control_word
		(_w["sw%d" % i] as Label).text = "0x%04X" % d.status_word()
		(_w["rpm%d" % i] as Label).text = "%.0f rpm" % d.velocity
		(_w["alt%d" % i] as Label).text = "%.1f mm" % sim.altura[i]
		(_w["enc%d" % i] as Label).text = "%d cnt (%s, estimado; canto: hipótese)" % [sim.contagens(i), c["enc"]]
		(_w["fc%d" % i] as Label).text = "ligado" if sim.disjuntor[i] else "ABERTO"
		(_w["freio%d" % i] as Label).text = ("aberto" if sim.freio_aberto(i) else "fechado") + " (regra do ESA; comando não identificado)"
		(_w["sto%d" % i] as Label).text = "ok" if sim.sto_ok[i] else "ACIONADO (drive sem torque)"
		(_w["bgi%d" % i] as Label).text = ("acionado" if sim.sensor_inicial(i) else "livre") + " (polaridade não identificada)"
		(_w["bgb%d" % i] as Label).text = ("acionado" if sim.sensor_baixo(i) else "livre") + " (polaridade não identificada)"

func _exit_tree() -> void:
	rapido.parar()
