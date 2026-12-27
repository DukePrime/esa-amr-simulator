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
		draw_string(f, Vector2(10, size.y - 6), "Altura, curso e mm por volta: ESTIMADOS (decisão do ESA).", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Tema.AMBAR)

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

# Vista 3D ESQUEMATICA da mesa (4 colunas e plataforma). Nao e o CAD do AMR.
class Vista3D extends SubViewportContainer:
	var sim: ElevacaoSim
	var cols: Array = []
	var plat: MeshInstance3D
	var cam: Camera3D
	var yaw := 0.7
	var pit := 0.45
	var dist := 1.7
	var _arr := false
	func _init() -> void:
		custom_minimum_size = Vector2(420, 260)
		stretch = true
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
	func _ready() -> void:
		var vp := SubViewport.new()
		vp.size = Vector2i(800, 400)
		vp.own_world_3d = true
		add_child(vp)
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("#10151c")
		e.ambient_light_color = Color("#aab4c0")
		e.ambient_light_energy = 0.8
		env.environment = e
		vp.add_child(env)
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = Vector3(-50, 30, 0)
		vp.add_child(luz)
		cam = Camera3D.new()
		vp.add_child(cam)
		var base := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.6, 0.05, 1.0)
		base.mesh = bm
		base.position.y = -0.025
		base.material_override = _mat(Color("#3a4656"))
		vp.add_child(base)
		for i in 4:
			var c := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.09, 1.0, 0.09)
			c.mesh = cm
			c.material_override = _mat(Color("#4da3ff") if i % 2 == 0 else Color("#3ddc84"))
			vp.add_child(c)
			cols.append(c)
		plat = MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.4, 0.05, 0.8)
		plat.mesh = pm
		plat.material_override = _mat(Color("#f5b942"))
		vp.add_child(plat)
	func _mat(c: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		return m
	# Cantos: 0 diant. esq., 1 diant. dir., 2 tras. esq., 3 tras. dir. (x para a frente, z para a direita)
	func _process(_dt: float) -> void:
		if sim == null or cam == null:
			return
		var xs := [0.65, 0.65, -0.65, -0.65]
		var zs := [-0.35, 0.35, -0.35, 0.35]
		var esc := 0.5 / ElevacaoSim.CURSO_MM
		var y: Array = []
		for i in 4:
			var h: float = 0.08 + sim.altura[i] * esc * 1.0
			y.append(h)
			var c: MeshInstance3D = cols[i]
			(c.mesh as BoxMesh).size.y = h
			c.position = Vector3(xs[i], h * 0.5, zs[i])
		var ym: float = (y[0] + y[1] + y[2] + y[3]) * 0.25
		plat.position = Vector3(0, ym + 0.025, 0)
		var inc_x: float = ((y[0] + y[1]) - (y[2] + y[3])) * 0.5 / 1.3
		var inc_z: float = ((y[1] + y[3]) - (y[0] + y[2])) * 0.5 / 0.7
		plat.rotation = Vector3(-inc_z * 0.5, 0, inc_x * 0.5)
		cam.position = Vector3(cos(yaw) * cos(pit), sin(pit), sin(yaw) * cos(pit)) * dist + Vector3(0, 0.3, 0)
		cam.look_at(Vector3(0, 0.3, 0))
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				_arr = ev.pressed
			elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
				dist = maxf(1.5, dist * 0.92)
			elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				dist = minf(8.0, dist * 1.08)
		elif ev is InputEventMouseMotion and _arr:
			yaw -= ev.relative.x * 0.01
			pit = clampf(pit + ev.relative.y * 0.01, 0.1, 1.4)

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

func _ready() -> void:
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
	_mesa = Mesa.new()
	_mesa.sim = sim
	v.add_child(_mesa)
	v.add_child(_lbl("Vista 3D animada (ESQUEMÁTICA, não é o CAD; altura em escala ilustrativa) · arraste para girar, roda aproxima · SIMULADA", Tema.MUT, 12))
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
	sim.step(minf(dt, 0.1) * vel_sim)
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
