extends Node3D
# ESA - prova de conceito em Godot 4.8
# - Carrega amr-leve.glb, gira ESA_Direcao_* e ESA_Roda_*.
# - Le a ponte http://127.0.0.1:8402/painel (SOMENTE GET; nenhum comando ao PLC).
# - Sem ponte: "sem ligacao" e teclado, marcado como SIMULADO.
# - Piso com uma estacao arrastavel com o mouse (botao esquerdo).
# Teste automatico: godot --path . -- --teste --saida=<pasta>

var url := "http://127.0.0.1:8402/painel"
const ESCALA_MODELO := 0.001          # GLB em mm -> metros
const FATOR_ROLAGEM := 0.1            # NAO VALIDADO: fator visual do rpm da tracao
const ALTURA_ESTACAO := 0.3
const FATOR_ROLAGEM_LOCAL := 1.0      # modo local: giro real da roda (diametro 0,2 m e reducao estimados)

var dir_nos: Array = [null, null]     # [frente, tras]
var roda_nos: Array = [null, null]
var roda_base: Array = [Basis.IDENTITY, Basis.IDENTITY]
var ang := [0.0, 0.0]                 # graus, direcao frente/tras
var rolagem := [0.0, 0.0]             # rad acumulado
var rpm := [0.0, 0.0, 0.0, 0.0]       # TL1..TL4
var estado := [0, 0, 0, 0]
var erro := [0, 0, 0, 0]
var ang_valido := [false, false]
var ligado := false
var ponte_ok_flag := false
var veiculo := {}
var tem_modelo := false

var http: HTTPRequest
var pedindo := false
var t_poll := 0.0
var camera: Camera3D
var yaw := 0.7
var pitch := 0.5
var dist := 4.8
var estacao: MeshInstance3D
var arrastando := false
var desloc := Vector3.ZERO
var hud: RichTextLabel
var fps_soma := 0.0
var fps_n := 0
var fps_min := 9999.0
var fps_max := 0.0

var rpm_teste := 0.0
var modo_teste := false
var pasta_saida := ""
var t_teste := 0.0
var teste_log: Array = []
var teste_passo := 0
var pos_estacao_antes := Vector3.ZERO

# ---- modo LOCAL (SIMULADO): nucleo portado (AmrSim) sem rede de comando ----
var amr := AmrSim.new()
var modelo_no: Node3D
var cmd_rpm := [0.0, 0.0]            # tracao dianteira / traseira (rpm do motor)
var cmd_ang := [0.0, 0.0]            # direcao dianteira / traseira (graus)
var seq_ligar := -1                  # -1 parado; 0..2 passos 0006/0007/000F
var seq_t := 0.0
var sl_rpm: Array = []
var sl_ang: Array = []
var lbl_local: RichTextLabel
var auto_local := false              # so teste: liga e comanda sozinho
var t_local := 0.0
const SEQ_CW := [0x0006, 0x0007, 0x000f]

# ---- modo PONTE BILATERAL (so AMR_Test): Godot faz o papel da pagina (drives virtuais + encoders) ----
var http_io: HTTPRequest
var http_cmd: HTTPRequest
var assumido := false
var soltando := false
var take_pend := true
var pid := ""
var io_busy := false
var cmd_busy := false
var cmd_fila: Array = []
var t_io := 0.0
var msg_ponte := ""
var vel_pps := [0, 0, 0, 0]
var io_trocas := 0
var auto_ponte := false
var t_ap := 0.0
var ap_passo := 0
var linha_tempo: Array = []
var cmd_log: Array = []
var t_amostra := 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--teste":
			modo_teste = true
		elif a.begins_with("--saida="):
			pasta_saida = a.substr(8)
		elif a.begins_with("--url="):
			url = a.substr(6)          # so para teste (ex.: porta fechada = sem ligacao)
		elif a.begins_with("--ang="):
			ang = [float(a.substr(6)), -float(a.substr(6))]   # so para teste, modo SIMULADO
		elif a == "--auto-ponte":
			auto_ponte = true
		elif a == "--auto-local":
			auto_local = true
		elif a.begins_with("--rpm="):
			rpm_teste = float(a.substr(6))
	_montar_cena()
	_montar_hud()
	_montar_painel_local()
	http = HTTPRequest.new()
	http.timeout = 1.5
	add_child(http)
	http.request_completed.connect(_on_resposta)
	http_io = HTTPRequest.new()
	http_io.timeout = 3.0
	add_child(http_io)
	http_io.request_completed.connect(_on_io)
	http_cmd = HTTPRequest.new()
	http_cmd.timeout = 8.0
	add_child(http_cmd)
	http_cmd.request_completed.connect(_on_cmd)

func _montar_cena() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.08, 0.10)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.62)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -35, 0)
	sol.light_energy = 1.2
	sol.shadow_enabled = true
	add_child(sol)

	# piso com grade de 1 m
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(24, 24)
	piso.mesh = plano
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvoid fragment(){ vec2 p = UV*24.0; vec2 g = abs(fract(p-0.5)-0.5)/fwidth(p); float l = min(g.x,g.y); ALBEDO = mix(vec3(0.6,0.65,0.7), vec3(0.14,0.16,0.19), clamp(l,0.0,1.0)); ROUGHNESS=0.9; }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	piso.material_override = mat
	add_child(piso)

	# estacao arrastavel (caixa laranja)
	estacao = MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.6, 0.6, 0.6)
	estacao.mesh = caixa
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = Color(1.0, 0.54, 0.12)
	estacao.material_override = m2
	estacao.position = Vector3(2.5, ALTURA_ESTACAO, -1.5)
	add_child(estacao)

	# modelo do AMR
	var cena: PackedScene = load("res://amr-leve.glb")
	if cena:
		var modelo := cena.instantiate() as Node3D
		modelo.scale = Vector3.ONE * ESCALA_MODELO
		add_child(modelo)
		modelo_no = modelo
		tem_modelo = true
		var nomes_dir := ["ESA_Direcao_Frente", "ESA_Direcao_Tras"]
		var nomes_roda := ["ESA_Roda_Frente", "ESA_Roda_Tras"]
		for i in 2:
			dir_nos[i] = modelo.find_child(nomes_dir[i], true, false)
			roda_nos[i] = modelo.find_child(nomes_roda[i], true, false)
			if roda_nos[i]:
				roda_base[i] = (roda_nos[i] as Node3D).basis
	camera = Camera3D.new()
	camera.fov = 55
	camera.near = 0.05
	camera.far = 200
	add_child(camera)
	_atualiza_camera()

func _montar_hud() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var painel := Panel.new()
	painel.position = Vector2(8, 8)
	painel.size = Vector2(640, 520)
	painel.modulate = Color(1, 1, 1, 0.92)
	cl.add_child(painel)
	hud = RichTextLabel.new()
	hud.bbcode_enabled = true
	hud.position = Vector2(10, 8)
	hud.size = Vector2(620, 504)
	hud.scroll_active = false
	painel.add_child(hud)

func _montar_painel_local() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var pc := PanelContainer.new()
	pc.anchor_left = 1.0
	pc.anchor_right = 1.0
	pc.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pc.offset_left = -340
	pc.offset_right = -8
	pc.offset_top = 8
	pc.modulate = Color(1, 1, 1, 0.95)
	cl.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	pc.add_child(vb)
	var t := Label.new()
	t.text = "Painel de operação (local = SIMULADO · ponte = PLC AMR_Test)"
	vb.add_child(t)
	var linha := HBoxContainer.new()
	vb.add_child(linha)
	for par in [["Ligar", "_bt_ligar"], ["Parar", "_bt_parar"], ["Reconhecer falha", "_bt_reconhecer"], ["Reset", "_bt_reset"]]:
		var b := Button.new()
		b.text = par[0]
		b.pressed.connect(Callable(self, par[1]))
		linha.add_child(b)
	var lp := HBoxContainer.new()
	vb.add_child(lp)
	var ba := Button.new()
	ba.text = "Assumir ponte"
	ba.pressed.connect(_assumir_ponte)
	lp.add_child(ba)
	var bs := Button.new()
	bs.text = "Soltar ponte"
	bs.pressed.connect(_soltar_ponte)
	lp.add_child(bs)
	var av := Label.new()
	av.text = "Assumir: o Godot comanda o AMR_Test e a página web desconecta."
	av.add_theme_color_override("font_color", Color(1.0, 0.7, 0.2))
	vb.add_child(av)
	var f := Button.new()
	f.text = "Injetar falha no TL1 (aula)"
	f.pressed.connect(_bt_falha)
	vb.add_child(f)
	var rot_rpm := ["Tração dianteira TL1 (rpm)", "Tração traseira TL3 (rpm)"]
	var rot_ang := ["Direção dianteira TL2 (°)", "Direção traseira TL4 (°)"]
	for i in 2:
		var l := Label.new()
		l.text = rot_rpm[i]
		vb.add_child(l)
		var s := HSlider.new()
		s.min_value = -PainelTexto.RPM_MAX
		s.max_value = PainelTexto.RPM_MAX
		s.step = 10
		s.custom_minimum_size = Vector2(300, 18)
		s.value_changed.connect(func(v: float) -> void: cmd_rpm[i] = v)
		s.drag_ended.connect(func(_c: bool) -> void: _env_rpm(i))
		vb.add_child(s)
		sl_rpm.append(s)
	for i in 2:
		var l := Label.new()
		l.text = rot_ang[i]
		vb.add_child(l)
		var s := HSlider.new()
		s.min_value = -PainelTexto.ANGULO_MAX
		s.max_value = PainelTexto.ANGULO_MAX
		s.step = 1
		s.custom_minimum_size = Vector2(300, 18)
		s.value_changed.connect(func(v: float) -> void: cmd_ang[i] = v)
		s.drag_ended.connect(func(_c: bool) -> void: _env_ang())
		vb.add_child(s)
		sl_ang.append(s)
	lbl_local = RichTextLabel.new()
	lbl_local.bbcode_enabled = true
	lbl_local.fit_content = true
	lbl_local.scroll_active = false
	lbl_local.custom_minimum_size = Vector2(310, 150)
	vb.add_child(lbl_local)

func _base_url() -> String:
	return url.trim_suffix("/painel")

func _assumir_ponte() -> void:
	if assumido:
		return
	if not ligado:
		msg_ponte = "Ponte não encontrada em 127.0.0.1:8402."
		return
	pid = "godot" + str(randi() % 1000000)
	amr.reset()
	take_pend = true
	soltando = false
	io_trocas = 0
	assumido = true
	msg_ponte = "Assumindo a ponte do AMR_Test (a página web desconecta)..."

func _soltar_ponte() -> void:
	if not assumido or soltando:
		return
	soltando = true
	for s in sl_rpm: s.set_value_no_signal(0)
	cmd_rpm = [0.0, 0.0]
	_enviar_cmd("parar")

func _enviar_cmd(acao: String, extra := {}) -> void:
	var m := {"id": pid, "acao": acao}
	m.merge(extra, true)
	cmd_fila.append(m)
	_proximo_cmd()

func _proximo_cmd() -> void:
	if cmd_busy or cmd_fila.is_empty():
		return
	var m: Dictionary = cmd_fila.pop_front()
	cmd_busy = true
	var e := http_cmd.request(_base_url() + "/cmd", ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify(m))
	if e != OK:
		cmd_busy = false
		msg_ponte = "Falha ao enviar o comando."
		return
	cmd_log.append({"enviado": m})

func _on_cmd(resultado: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	cmd_busy = false
	var txt := corpo.get_string_from_utf8()
	var j: Variant = JSON.parse_string(txt)
	if resultado != HTTPRequest.RESULT_SUCCESS:
		msg_ponte = "Comando sem resposta da ponte."
	elif typeof(j) == TYPE_DICTIONARY:
		msg_ponte = str(j.get("msg", j.get("error", "")))
		if codigo == 409:
			assumido = false
			msg_ponte = "Outra página assumiu a ponte; o Godot foi desconectado."
	cmd_log.append({"codigo": codigo, "resposta": txt})
	if soltando and cmd_fila.is_empty():
		assumido = false
		soltando = false
		msg_ponte = "Ponte solta: drives parados e conexão encerrada."
	_proximo_cmd()

func _env_rpm(i: int) -> void:
	if not assumido:
		return
	var r := PainelTexto.limitar(cmd_rpm[i], -PainelTexto.RPM_MAX, PainelTexto.RPM_MAX)
	cmd_rpm = [r, r]
	sl_rpm[1 - i].set_value_no_signal(r)
	_enviar_cmd("velocidade", {"rpm": r})

func _env_ang() -> void:
	if not assumido:
		return
	_enviar_cmd("angulo", {"frente": PainelTexto.limitar(cmd_ang[0], -PainelTexto.ANGULO_MAX, PainelTexto.ANGULO_MAX), "tras": PainelTexto.limitar(cmd_ang[1], -PainelTexto.ANGULO_MAX, PainelTexto.ANGULO_MAX)})

# a pagina real faz isto: manda os bytes de entrada dos 4 drives virtuais (+8 B dos encoders) e aplica os 64 B de saida do PLC
func _trocar_io() -> void:
	if io_busy:
		return
	var ib: Array = []
	for n in 4:
		ib.append_array(AmrMap.pack_inputs(amr.drives["TL%d" % (n + 1)]))
	ib.append_array(AmrMap.pack_encoders(amr.steer_angle_deg(0), amr.steer_angle_deg(1)))
	var m := {"i": ib, "id": pid}
	if take_pend:
		m["take"] = true
	io_busy = true
	if http_io.request(_base_url() + "/io4", ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify(m)) != OK:
		io_busy = false

func _on_io(resultado: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	io_busy = false
	if resultado != HTTPRequest.RESULT_SUCCESS:
		return
	if codigo == 409:
		assumido = false
		msg_ponte = "Outra página assumiu a ponte; o Godot foi desconectado."
		return
	if codigo != 200:
		msg_ponte = "Ponte respondeu %d em /io4." % codigo
		return
	take_pend = false
	var j: Variant = JSON.parse_string(corpo.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY:
		return
	var qv: Variant = j.get("q", [])
	if typeof(qv) == TYPE_DICTIONARY:
		qv = qv.get("value", [])
	if typeof(qv) != TYPE_ARRAY or qv.size() < AmrMap.Q_TOTAL:
		msg_ponte = "Resposta da ponte sem os 64 bytes de saída."
		return
	var q: Array = []
	for v in qv:
		q.append(int(v))
	for n in 4:
		AmrMap.apply_outputs(amr.drives["TL%d" % (n + 1)], AmrMap.parse_outputs(q, n))
	io_trocas += 1

func _passo_ponte(dt: float) -> void:
	t_io += dt
	if t_io >= 0.05:
		t_io = 0.0
		_trocar_io()
	var n := maxi(1, ceili(dt / 0.01))
	for k in n:
		amr.step(dt / n)
	for i in 2:
		if not ang_valido[i]:
			ang[i] = amr.steer_angle_deg(i)
	if modelo_no:
		modelo_no.position = Vector3(amr.pose["x"], 0.0, -amr.pose["y"])
		modelo_no.rotation.y = amr.pose["theta"]

func _texto_ponte() -> String:
	var s := "[color=#ff7a59][b]ASSUMIU A PONTE[/b][/color] · Godot comanda o AMR_Test (PLCSIM) · trocas /io4: %d\n" % io_trocas
	s += "[color=#35c46a][LIDO][/color] estado e erro vêm da DB_Drives_Real do PLC\n"
	for n in 4:
		var d := PainelTexto.describe_drive(estado[n], erro[n])
		s += "%s: %s\n" % [PainelTexto.FUNCAO_TL[n + 1], d["texto"]]
	s += "Veículo: vx %.2f m/s · giro %.1f °/s\n" % [amr.velocity["vx"], rad_to_deg(amr.velocity["omega"])]
	s += "Última resposta: %s" % msg_ponte
	return s

func _bt_ligar() -> void:
	if assumido:
		_enviar_cmd("ligar")
		return
	if ligado:
		msg_ponte = "Assuma a ponte antes de comandar o PLC."
		return
	seq_ligar = 0
	seq_t = 0.0

func _bt_parar() -> void:
	if assumido:
		_enviar_cmd("parar")
		return
	for s in sl_rpm: s.value = 0
	cmd_rpm = [0.0, 0.0]

func _bt_reconhecer() -> void:
	if assumido:
		_enviar_cmd("reconhecer")
		return
	if ligado:
		msg_ponte = "Assuma a ponte antes de comandar o PLC."
		return
	for d in amr.drives.values():
		d.set_control({"controlWord": 0x0080})
	seq_ligar = -1

func _bt_reset() -> void:
	if assumido or ligado:
		return
	amr.reset()
	seq_ligar = -1
	_bt_parar()
	for s in sl_ang: s.value = 0
	cmd_ang = [0.0, 0.0]

func _bt_falha() -> void:
	if assumido or ligado:
		return
	amr.drives["TL1"].inject_fault(VirtualDrive.FAULT_DRIVE_FAULT)

# estado "do PLC" equivalente (SIMULADO) para usar os textos do painel
func _estado_plc(d: VirtualDrive) -> int:
	match d.state:
		Cia402.OPERATION_ENABLED: return 40
		Cia402.FAULT: return 90
		Cia402.SWITCHED_ON, Cia402.READY_TO_SWITCH_ON: return 20
	return 0

func _passo_local(dt: float) -> void:
	# sequencia de partida 0006 -> 0007 -> 000F, um passo a cada 0,15 s (o PLC real faz algo parecido)
	if seq_ligar >= 0 and seq_ligar < 3:
		seq_t += dt
		if seq_t >= 0.15:
			seq_t = 0.0
			for d in amr.drives.values():
				d.set_control({"controlWord": SEQ_CW[seq_ligar]})
			seq_ligar += 1
	var cpd: float = amr.config["steeringCountsPerDeg"]
	var tl_tr := ["TL1", "TL3"]
	var tl_dir := ["TL2", "TL4"]
	for i in 2:
		amr.drives[tl_tr[i]].set_control({"targetVelocity": cmd_rpm[i]})
		amr.drives[tl_dir[i]].set_control({"targetPosition": roundi(PainelTexto.limitar(cmd_ang[i], -90, 90) * cpd)})
	var n := maxi(1, ceili(dt / 0.01))
	for k in n:
		amr.step(dt / n)
	for i in 2:
		ang[i] = amr.steer_angle_deg(i)
	for n2 in 4:
		var d: VirtualDrive = amr.drives["TL%d" % (n2 + 1)]
		estado[n2] = _estado_plc(d)
		erro[n2] = d.error_code
		rpm[n2] = d.velocity
	if modelo_no:
		modelo_no.position = Vector3(amr.pose["x"], 0.0, -amr.pose["y"])
		modelo_no.rotation.y = amr.pose["theta"]

func _texto_local() -> String:
	var g := PainelTexto.status_geral(null, amr.drives.values().map(func(d): return d.state))
	var s := "[b]Status:[/b] %s  [color=#f0b429][SIMULADO][/color]\n" % g["texto"]
	for n in 4:
		var d := PainelTexto.describe_drive(estado[n], erro[n])
		s += "%s: %s\n" % [PainelTexto.FUNCAO_TL[n + 1], d["texto"]]
	s += "Veículo: vx %.2f m/s · giro %.1f °/s · arraste %.2f\n" % [amr.velocity["vx"], rad_to_deg(amr.velocity["omega"]), amr.slip]
	s += "Posição: x %.2f m · y %.2f m · rumo %.0f°\n" % [amr.pose["x"], amr.pose["y"], rad_to_deg(amr.pose["theta"])]
	s += "[color=#ff7a59][NÃO VALIDADO][/color] parâmetros dos drives e geometria são estimados"
	return s

func _atualiza_camera() -> void:
	var alvo := Vector3(0, 0.4, 0)
	var p := Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw)) * dist
	camera.position = alvo + p
	camera.look_at(alvo, Vector3.UP)

# ---------- ponte (somente GET /painel) ----------
func _pedir() -> void:
	if pedindo:
		return
	pedindo = true
	var e := http.request(url)
	if e != OK:
		pedindo = false
		ligado = false

func _on_resposta(resultado: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	pedindo = false
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200:
		ligado = false
		return
	var j: Variant = JSON.parse_string(corpo.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY:
		ligado = false
		return
	ligado = true
	ponte_ok_flag = bool(j.get("ponteOk", false))
	veiculo = j.get("veiculo", {}) if typeof(j.get("veiculo", {})) == TYPE_DICTIONARY else {}
	for t in j.get("tl", []):
		var n: int = int(t.get("tl", 0)) - 1
		if n < 0 or n > 3:
			continue
		estado[n] = int(t.get("estado", 0))
		erro[n] = int(t.get("erro", 0))
		rpm[n] = float(t.get("rpm", 0))
		vel_pps[n] = int(t.get("velRealPps", 0))
		if t.has("angulo"):
			var a: float = float(t["angulo"])
			var i := 0 if n == 1 else 1
			# a ponte devolve -720 quando a pagina nao alimenta o encoder simulado
			ang_valido[i] = a > -719.0
			if ang_valido[i]:
				ang[i] = a

# ---------- entrada ----------
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			dist = max(1.5, dist * 0.92)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			dist = min(20.0, dist * 1.08)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var p: Variant = _ponto_no_piso(mb.position)
				if p != null and Vector2(p.x - estacao.position.x, p.z - estacao.position.z).length() < 0.5:
					arrastando = true
					desloc = estacao.position - p
			else:
				arrastando = false
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if mm.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			yaw -= mm.relative.x * 0.006
			pitch = clamp(pitch + mm.relative.y * 0.006, 0.05, 1.5)
		elif arrastando:
			var p: Variant = _ponto_no_piso(mm.position)
			if p != null:
				estacao.position = Vector3(p.x + desloc.x, ALTURA_ESTACAO, p.z + desloc.z)

func _ponto_no_piso(pos: Vector2) -> Variant:
	var o := camera.project_ray_origin(pos)
	var d := camera.project_ray_normal(pos)
	if abs(d.y) < 0.0001:
		return null
	var t := (ALTURA_ESTACAO - o.y) / d.y
	if t < 0:
		return null
	return o + d * t

# ---------- laco ----------
func _process(dt: float) -> void:
	t_poll += dt
	if t_poll >= 0.25:
		t_poll = 0.0
		_pedir()
	# sem ponte: modo LOCAL (SIMULADO). Teclado mexe nos controles do painel.
	if assumido:
		_passo_ponte(dt)
		lbl_local.text = _texto_ponte()
	elif not ligado:
		var v := 40.0 * dt
		if Input.is_key_pressed(KEY_LEFT): sl_ang[0].value = clamp(sl_ang[0].value + v, -90, 90)
		if Input.is_key_pressed(KEY_RIGHT): sl_ang[0].value = clamp(sl_ang[0].value - v, -90, 90)
		if Input.is_key_pressed(KEY_A): sl_ang[1].value = clamp(sl_ang[1].value + v, -90, 90)
		if Input.is_key_pressed(KEY_D): sl_ang[1].value = clamp(sl_ang[1].value - v, -90, 90)
		if Input.is_key_pressed(KEY_UP): sl_rpm[0].value = clamp(sl_rpm[0].value + 600 * dt, -2130, 2130); sl_rpm[1].value = sl_rpm[0].value
		if Input.is_key_pressed(KEY_DOWN): sl_rpm[0].value = clamp(sl_rpm[0].value - 600 * dt, -2130, 2130); sl_rpm[1].value = sl_rpm[0].value
		if rpm_teste != 0.0:
			cmd_rpm = [rpm_teste, rpm_teste]
		if auto_local:
			t_local += dt
			if t_local > 0.5 and seq_ligar < 0: _bt_ligar()
			if t_local > 1.5: cmd_rpm = [600.0, 600.0]; cmd_ang = [25.0, -25.0]
		_passo_local(dt)
		lbl_local.text = _texto_local()
	else:
		lbl_local.text = "[b]Ligado à ponte (somente leitura)[/b]: clique em Assumir ponte para o Godot comandar o AMR_Test.\n" + msg_ponte
	for i in 2:
		if dir_nos[i]:
			(dir_nos[i] as Node3D).rotation.y = deg_to_rad(ang[i])
		var tr: float = rpm[0] if i == 0 else rpm[2]
		if ligado and not assumido:
			rolagem[i] += tr * TAU / 60.0 * FATOR_ROLAGEM * dt
		else:
			rolagem[i] = amr.modules[i].roll_angle * FATOR_ROLAGEM_LOCAL
		if roda_nos[i]:
			(roda_nos[i] as Node3D).basis = (roda_base[i] as Basis) * Basis(Vector3(0, 0, 1), -rolagem[i])
	_atualiza_camera()
	var fps := Engine.get_frames_per_second()
	fps_soma += fps
	fps_n += 1
	if t_teste > 1.0:
		fps_min = min(fps_min, fps)
		fps_max = max(fps_max, fps)
	_atualiza_hud(fps)
	if modo_teste:
		_rotina_teste(dt)
	if auto_ponte:
		_rotina_ponte(dt)

func _cor(tag: String) -> String:
	match tag:
		"LIDO": return "#35c46a"
		"SIMULADO": return "#f0b429"
		_: return "#ff7a59"

func _t(tag: String) -> String:
	return "[color=%s][%s][/color]" % [_cor(tag), tag]

func _atualiza_hud(fps: float) -> void:
	var s := "[b]ESA · prova Godot 4.8[/b]    FPS: %d\n" % int(fps)
	if assumido:
		s += "Modo: [color=#ff7a59][b]PONTE ASSUMIDA (bilateral)[/b][/color] 127.0.0.1:8402 · PLC AMR_Test\n"
	elif ligado:
		s += "Modo: [color=#35c46a][b]LIGADO À PONTE[/b][/color] 127.0.0.1:8402 (somente leitura, PLC AMR_Test)\n"
	else:
		s += "Modo: [color=#ff5555][b]SEM LIGAÇÃO[/b][/color] com a ponte · teclado ativo [color=#f0b429][SIMULADO][/color]\n"
		s += "Modo LOCAL: núcleo GDScript (AmrSim) · use o painel à direita ou ←/→ A/D ↑/↓\n"
	s += "[i]Legenda:[/i] %s lido do PLC simulado · %s gerado aqui · %s suposição visual\n\n" % [_t("LIDO"), _t("SIMULADO"), _t("NÃO VALIDADO")]
	var fonte := "LIDO" if ligado else "SIMULADO"
	var nomes := ["TL1 tração diant.", "TL2 direção diant.", "TL3 tração tras.", "TL4 direção tras."]
	for n in 4:
		var linha := "%s  estado %d  erro %d  rpm %d" % [nomes[n], estado[n], erro[n], int(rpm[n])]
		if n == 1: linha += "  ângulo %.1f°" % ang[0] + ("" if (ang_valido[0] or not ligado) else " (sem leitura)")
		if n == 3: linha += "  ângulo %.1f°" % ang[1] + ("" if (ang_valido[1] or not ligado) else " (sem leitura)")
		s += "%s %s\n" % [_t(fonte), linha]
	if ligado:
		s += "Ponte_Ok do PLC: %s\n" % str(ponte_ok_flag)
		if (n_sem_angulo() > 0):
			s += "[color=#ff7a59]Ângulo -720 na ponte: nenhuma página alimenta o encoder simulado (só quem segura a conexão grava).[/color]\n"
	s += "\n%s rolagem da roda: rpm da tração × %.1f (relação de redução não validada)\n" % [_t("NÃO VALIDADO"), FATOR_ROLAGEM]
	s += "%s modelo CAD do AMR (amr-leve.glb), escala 0,001; fidelidade ao real não validada\n" % _t("NÃO VALIDADO")
	s += "%s piso e estação de teste (arraste a caixa laranja com o botão esquerdo)\n" % _t("SIMULADO")
	s += "Câmera: botão direito ou do meio gira · roda do mouse aproxima"
	if not tem_modelo:
		s += "\n[color=#ff5555]modelo não carregou[/color]"
	hud.text = s

func n_sem_angulo() -> int:
	return (0 if ang_valido[0] else 1) + (0 if ang_valido[1] else 1)

# ---------- teste automatico ----------
func _rotina_teste(dt: float) -> void:
	t_teste += dt
	if teste_passo == 0 and t_teste > 2.0:
		teste_passo = 1
		pos_estacao_antes = estacao.position
		var sp := camera.unproject_position(estacao.global_position)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = sp
		e.global_position = sp
		Input.parse_input_event(e)
	elif teste_passo == 1 and t_teste > 2.3:
		teste_passo = 2
		var sp := camera.unproject_position(pos_estacao_antes) + Vector2(120, 40)
		var m := InputEventMouseMotion.new()
		m.position = sp
		m.global_position = sp
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(m)
	elif teste_passo == 2 and t_teste > 2.6:
		teste_passo = 3
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = false
		e.position = Vector2.ZERO
		Input.parse_input_event(e)
	elif teste_passo == 3 and t_teste > 5.0:
		teste_passo = 4
		await RenderingServer.frame_post_draw
		if pasta_saida != "":
			get_viewport().get_texture().get_image().save_png(pasta_saida + "/tela.png")
	elif teste_passo == 4 and t_teste > 8.0:
		teste_passo = 5
		var r := {
			"godot": Engine.get_version_info().get("string", ""),
			"gpu": RenderingServer.get_video_adapter_name(),
			"modelo_carregado": tem_modelo,
			"nos_encontrados": {"dir": [dir_nos[0] != null, dir_nos[1] != null], "roda": [roda_nos[0] != null, roda_nos[1] != null]},
			"ponte_ligada": ligado,
			"dir_rot_y_graus": [rad_to_deg((dir_nos[0] as Node3D).rotation.y), rad_to_deg((dir_nos[1] as Node3D).rotation.y)],
			"roda_giro_acum_rad": rolagem,
			"roda_basis_mudou": [not (roda_nos[0] as Node3D).basis.is_equal_approx(roda_base[0]), not (roda_nos[1] as Node3D).basis.is_equal_approx(roda_base[1])],
			"angulos_lidos": ang, "angulo_valido": ang_valido, "rpm": rpm,
			"estacao_antes": [pos_estacao_antes.x, pos_estacao_antes.z],
			"estacao_depois": [estacao.position.x, estacao.position.z],
			"estacao_moveu": pos_estacao_antes.distance_to(estacao.position) > 0.05,
			"local": {"pose": amr.pose, "estados_plc": estado, "rpm": rpm, "slip": amr.slip, "ang": ang},
			"fps_medio": fps_soma / max(1, fps_n), "fps_min": fps_min, "fps_max": fps_max,
		}
		var txt := JSON.stringify(r, "  ")
		print(txt)
		if pasta_saida != "":
			var f := FileAccess.open(pasta_saida + "/resultado.json", FileAccess.WRITE)
			f.store_string(txt)
			f.close()
		get_tree().quit()

# ---------- teste automatico da ponte bilateral (so AMR_Test) ----------
func _rotina_ponte(dt: float) -> void:
	t_ap += dt
	t_amostra += dt
	if t_amostra >= 1.0:
		t_amostra = 0.0
		linha_tempo.append({"t": snappedf(t_ap, 0.1), "assumido": assumido, "estado": estado.duplicate(), "erro": erro.duplicate(), "rpm_db": rpm.duplicate(), "velRealPps": vel_pps.duplicate(), "angulo": ang.duplicate(), "angulo_valido": ang_valido.duplicate(), "pose": amr.pose.duplicate(), "trocas_io": io_trocas, "msg": msg_ponte})
	if ap_passo == 0 and t_ap > 1.0:
		ap_passo = 1
		_assumir_ponte()
	elif ap_passo == 1 and t_ap > 3.0:
		ap_passo = 2
		_bt_ligar()
	elif ap_passo == 2 and t_ap > 7.0:
		ap_passo = 3
		cmd_rpm = [300.0, 300.0]
		_env_rpm(0)
	elif ap_passo == 3 and t_ap > 12.0:
		ap_passo = 4
		cmd_ang = [20.0, -20.0]
		_env_ang()
	elif ap_passo == 4 and t_ap > 17.0:
		ap_passo = 5
		await RenderingServer.frame_post_draw
		if pasta_saida != "":
			get_viewport().get_texture().get_image().save_png(pasta_saida + "/tela_ponte.png")
		_bt_parar()
	elif ap_passo == 5 and t_ap > 21.0:
		ap_passo = 6
		cmd_ang = [0.0, 0.0]
		_env_ang()
	elif ap_passo == 6 and t_ap > 26.0:
		ap_passo = 7
		_soltar_ponte()
	elif ap_passo == 7 and t_ap > 29.0:
		ap_passo = 8
		var r := {"linha_tempo": linha_tempo, "comandos": cmd_log, "assumido_no_fim": assumido, "trocas_io": io_trocas}
		var txt := JSON.stringify(r, "  ")
		if pasta_saida != "":
			var f := FileAccess.open(pasta_saida + "/resultado_ponte.json", FileAccess.WRITE)
			f.store_string(txt)
			f.close()
		get_tree().quit()
