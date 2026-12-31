extends Control
# ESA em Godot 4.8: simulador do AMR (nucleo GDScript em nucleo/) + interface igual a da pagina web
# (interface/pagina.gd) + vistas 3D. Dois modos:
#  - LOCAL (SIMULADO): os 4 drives virtuais sao comandados pela tela.
#  - PONTE (botao "Conectar ao PLC"): faz o papel da pagina web (drives virtuais e encoders -> POST /io4) e
#    comanda o PLC de teste pelo painel (POST /cmd). So a instancia AMR_Test. O PLC continua no comando.
# Testes: godot --path . -- --captura=<pasta>  |  --auto-ponte --saida=<pasta>

const DT := 0.01
const HISTORICO_S := 12.0
const ESCALA_MODELO := 0.001          # GLB em mm -> metros
const SEQ_CW := [0x0006, 0x0007, 0x000f]

var url := "http://127.0.0.1:8402/painel"
var amr := AmrSim.new()
var sel := "TL1"
var drive: VirtualDrive
var vel_sim := 1
var sobra := 0.0
var historico: Array = []
var ult_amostra := 0.0
var trilha: Array = []
var ult_trilha := 0.0
var zoom_piso := 100.0
var modo_dir := "parallel"            # parallel | opposite | independent
var atalhos := {"qv": 0.0, "qa": 0.0, "qv2": 0.0, "qa2": 0.0}
var agenda: Array = []                # [{t, fn}] acoes com atraso (partida automatica etc.)

# --- ponte ---
var http: HTTPRequest
var rapido := HttpRapido.new()
var http_io: HTTPRequest
var http_cmd: HTTPRequest
var ligado := false                   # ponte alcancada (GET /painel)
var assumido := false                 # esta tela conectada ao PLC (/io4)
var soltando := false
var take_pend := false
# Injecao de falha de sensor (aula): bits de %IB57 (BG1..BG4 = bits 0..3) forcados a 0 (fim de curso acionado, NF).
var bg_forcado := 0
var outra := false                    # outra pagina esta usando a ponte
var pid := ""
var pedindo := false
var io_busy := false
var cmd_busy := false
var cmd_fila: Array = []
var t_poll := 0.0
var t_io := 0.0
var io_trocas := 0
var msg_ponte := ""
var msg_painel := "Conecte a página ao PLC para usar o painel."
var tls_plc: Array = []               # lista lida de /painel (null/vazia = sem PLC)
var veiculo_plc: Dictionary = {}
var ponte_ok_flag := false
var ult_q: Array = []
var ult_ib: Array = []
var plc_estado := ""
var plc_instancia := ""

# --- 3D ---
var vp_chassi: SubViewport
var vp_modulo: SubViewport
var cam_c: Camera3D
var cam_m: Camera3D
var yaw_c := 0.7
var pit_c := 0.5
var dist_c := 5.2
var dist_c_arg := 0.0   # --distc=<m>: so para capturas de teste
var yaw_m := 0.6
var pit_m := 0.35
var dist_m := 1.5
var modelo_no: Node3D
var dir_nos: Array = [null, null]
var roda_nos: Array = [null, null]
var roda_base: Array = [Basis.IDENTITY, Basis.IDENTITY]
var tem_modelo := false
var raiox := false
var corpo_meshes: Array = []
var chassi_simples: Node3D
var mod_engrenagem: Node3D
var mod_roda: Node3D
var msg_modelo := "procurando…"

var pagina: Control

# --- testes ---
var pasta_saida := ""
var captura := false
var cap_aba := 0
var com_raiox := false
var diag := ""
var io_rtt := 0
var io_t0 := 0
var diag_log: Array = []
var auto_ponte := false
var t_ap := 0.0
var ap_passo := 0
var t_amostra := 0.0
var linha_tempo: Array = []
var cmd_log: Array = []
var t_cap := 0.0
var cap_passo := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta_saida = a.substr(8)
		elif a.begins_with("--url="):
			url = a.substr(6)
		elif a.begins_with("--captura"):
			captura = true
		elif a.begins_with("--diag="):
			diag = a.substr(7)
			auto_ponte = true
		elif a.begins_with("--distc="):
			dist_c_arg = float(a.substr(8))
		elif a == "--raiox":
			com_raiox = true
		elif a == "--auto-ponte":
			auto_ponte = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drive = amr.drives[sel]
	_montar_chassi()
	_montar_modulo()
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
	theme = Tema.tema_global()
	var Pg: GDScript = load("res://interface/pagina.gd")
	pagina = Pg.new()
	pagina.set("m", self)
	add_child(pagina)
	selecionar(sel)
	if com_raiox:
		set_raiox(true)

# ============================================================ selecao e simulacao
func selecionar(chave: String) -> void:
	sel = chave
	drive = amr.drives[chave]
	historico = []
	ult_amostra = drive.time
	if pagina != null and pagina.has_method("ao_selecionar"):
		pagina.call("ao_selecionar")

func reiniciar_tudo() -> void:
	amr.reset()
	trilha = []
	agenda = []
	selecionar(sel)

func passo_sim() -> void:
	amr.step(DT)
	var t0: float = amr.modules[0].traction.time
	if t0 < ult_trilha:
		ult_trilha = 0.0
		trilha = []
	if t0 - ult_trilha >= 0.05:
		ult_trilha = t0
		trilha.append(Vector2(amr.pose["x"], amr.pose["y"]))
		if trilha.size() > 800:
			trilha.pop_front()
	if drive.time - ult_amostra >= 0.05:
		ult_amostra = drive.time
		var mx: float = drive.config["maxVelocity"]
		historico.append({"t": drive.time, "v": drive.velocity, "tv": clampf(float(drive.target_velocity), -mx, mx), "p": drive.position, "tp": drive.active_target_position})
	while historico.size() > 0 and drive.time - historico[0]["t"] > HISTORICO_S:
		historico.pop_front()

func agendar(atraso: float, fn: Callable) -> void:
	agenda.append({"t": atraso, "fn": fn})

# ============================================================ acoes (locais)
func set_cw(valor: int, d: VirtualDrive = null) -> void:
	var alvo := d if d != null else drive
	alvo.set_control({"controlWord": valor})

func partida(drives_alvo: Array) -> void:
	for k in SEQ_CW.size():
		var cw: int = SEQ_CW[k]
		agendar(k * 0.4 / vel_sim, func() -> void:
			for d in drives_alvo:
				d.set_control({"controlWord": cw}))

func aplicar_atalhos() -> void:
	var cpd: float = amr.config["steeringCountsPerDeg"]
	if modo_dir != "independent":
		atalhos["qv2"] = atalhos["qv"]
		atalhos["qa2"] = atalhos["qa"] if modo_dir == "parallel" else -atalhos["qa"]
	var ids := [["qv", "qa"], ["qv2", "qa2"]]
	for i in 2:
		var md: Object = amr.modules[i]
		md.traction.set_control({"modeOfOperation": 3, "targetVelocity": atalhos[ids[i][0]]})
		md.steering.set_control({"modeOfOperation": 1, "targetPosition": roundi(float(atalhos[ids[i][1]]) * cpd)})

# ----- painel de operacao: ponte (PLC) ou local (drives virtuais) -----
func pn_ligar() -> void:
	if assumido:
		_enviar_cmd("ligar")
	else:
		partida(amr.drives.values())
		msg_painel = "Modo local (SIMULADO): partida dos 4 drives."

func pn_parar() -> void:
	if assumido:
		_enviar_cmd("parar")
	else:
		for d: VirtualDrive in amr.drives.values():
			d.set_control({"targetVelocity": 0, "controlWord": 0})
		atalhos["qv"] = 0.0
		atalhos["qv2"] = 0.0
		msg_painel = "Modo local (SIMULADO): drives desligados."

func pn_reconhecer() -> void:
	if assumido:
		_enviar_cmd("reconhecer")
	else:
		for d: VirtualDrive in amr.drives.values():
			d.set_control({"controlWord": 0x0080})
		agendar(0.3, func() -> void:
			for d: VirtualDrive in amr.drives.values():
				d.set_control({"controlWord": 0}))
		msg_painel = "Modo local (SIMULADO): reset de falha enviado. Agora clique em Ligar."

func pn_fim_curso() -> void:
	if assumido:
		_enviar_cmd("testarFimDeCurso")
	else:
		msg_painel = "O ensaio de fim de curso depende do programa do PLC: conecte ao PLC."

func pn_vel(rpm: float) -> void:
	if assumido:
		_enviar_cmd("velocidade", {"rpm": PainelTexto.limitar(rpm, -PainelTexto.RPM_MAX, PainelTexto.RPM_MAX)})
	else:
		for k in ["TL1", "TL3"]:
			amr.drives[k].set_control({"modeOfOperation": 3, "targetVelocity": rpm})

func pn_ang(frente: float, tras: float) -> void:
	var f := PainelTexto.limitar(frente, -PainelTexto.ANGULO_MAX, PainelTexto.ANGULO_MAX)
	var t := PainelTexto.limitar(tras, -PainelTexto.ANGULO_MAX, PainelTexto.ANGULO_MAX)
	if assumido:
		_enviar_cmd("angulo", {"frente": f, "tras": t})
	else:
		var cpd: float = amr.config["steeringCountsPerDeg"]
		amr.drives["TL2"].set_control({"modeOfOperation": 1, "targetPosition": roundi(f * cpd)})
		amr.drives["TL4"].set_control({"modeOfOperation": 1, "targetPosition": roundi(t * cpd)})

func pn_mover(x: float, y: float, a: float) -> void:
	if assumido:
		_enviar_cmd("mover", {"x": x, "y": y, "a": a})
	else:
		msg_painel = "Mover o AMR usa os blocos SIMOVE do PLC: conecte ao PLC (ou use o quadro \"AMR com dois módulos\")."

# ============================================================ ponte
func _base_url() -> String:
	return url.trim_suffix("/painel")

func conectar_plc(tomar := false) -> void:
	if assumido:
		desconectar_plc()
		return
	if not ligado:
		msg_ponte = "Ponte não alcançada em 127.0.0.1:8402. Rode bridge\\EXECUTAR-parte3.bat."
		return
	pid = "godot" + str(randi() % 1000000)
	amr.reset()
	trilha = []
	take_pend = tomar
	outra = false
	soltando = false
	io_trocas = 0
	assumido = true
	msg_ponte = ""

func desconectar_plc() -> void:
	if not assumido or soltando:
		return
	soltando = true
	_enviar_cmd("parar")

func _enviar_cmd(acao: String, extra := {}) -> void:
	var mm := {"id": pid, "acao": acao}
	mm.merge(extra, true)
	cmd_fila.append(mm)
	_proximo_cmd()

func _proximo_cmd() -> void:
	if cmd_busy or cmd_fila.is_empty():
		return
	var mm: Dictionary = cmd_fila.pop_front()
	cmd_busy = true
	if http_cmd.request(_base_url() + "/cmd", ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify(mm)) != OK:
		cmd_busy = false
		msg_painel = "Falha ao enviar o comando."
		return
	cmd_log.append({"enviado": mm})

func _on_cmd(resultado: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	cmd_busy = false
	var txt := corpo.get_string_from_utf8()
	var j: Variant = JSON.parse_string(txt)
	if resultado != HTTPRequest.RESULT_SUCCESS:
		msg_painel = "Comando sem resposta da ponte."
	elif typeof(j) == TYPE_DICTIONARY:
		var ok_: bool = j.get("ok", true) != false
		msg_painel = str(j.get("msg", j.get("error", "Feito." if ok_ else "Não foi possível.")))
		if codigo == 409:
			assumido = false
			msg_ponte = "Outra página assumiu a ponte e esta foi desconectada."
	cmd_log.append({"codigo": codigo, "resposta": txt})
	if soltando and cmd_fila.is_empty():
		assumido = false
		soltando = false
		msg_painel = "Conecte a página ao PLC para usar o painel."
	_proximo_cmd()

func _pedir() -> void:
	if pedindo:
		return
	pedindo = true
	if http.request(url) != OK:
		pedindo = false
		ligado = false

func _on_resposta(resultado: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	pedindo = false
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo != 200:
		ligado = false
		tls_plc = []
		return
	var j: Variant = JSON.parse_string(corpo.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY:
		ligado = false
		return
	ligado = true
	ponte_ok_flag = bool(j.get("ponteOk", false))
	var v: Variant = j.get("veiculo", {})
	veiculo_plc = v if typeof(v) == TYPE_DICTIONARY else {}
	var lista: Variant = j.get("tl", [])
	tls_plc = lista if typeof(lista) == TYPE_ARRAY else []

func _trocar_io() -> void:
	if io_busy:
		return
	var ib: Array = []
	for n in 4:
		ib.append_array(AmrMap.pack_inputs(amr.drives["TL%d" % (n + 1)]))
	ib.append_array(AmrMap.pack_encoders(amr.steer_angle_deg(0), amr.steer_angle_deg(1)))
	ult_ib = ib
	var mm := {"i": ib, "id": pid, "ls": AmrMap.limit_switches(amr.steer_angle_deg(0), amr.steer_angle_deg(1)) & ~bg_forcado & 15}
	if take_pend:
		mm["take"] = true
	io_busy = true
	io_t0 = Time.get_ticks_msec()
	var hp := _base_url().trim_prefix("http://").split(":")
	if not rapido.enviar(hp[0], int(hp[1]) if hp.size() > 1 else 80, "/io4", JSON.stringify(mm)):
		io_busy = false

func _on_io(resultado: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	io_busy = false
	io_rtt = Time.get_ticks_msec() - io_t0
	if resultado != HTTPRequest.RESULT_SUCCESS:
		return
	if codigo == 409:
		assumido = false
		outra = true
		ult_q = []
		msg_ponte = "Outra página está usando a ponte. Clique em \"Usar esta página\" para assumir (a outra é desconectada)."
		return
	if codigo != 200:
		msg_ponte = "Ponte respondeu %d em /io4." % codigo
		return
	take_pend = false
	var j: Variant = JSON.parse_string(corpo.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY:
		return
	plc_estado = str(j.get("plc", ""))
	plc_instancia = str(j.get("instance", ""))
	var qv: Variant = j.get("q", [])
	if typeof(qv) == TYPE_DICTIONARY:
		qv = qv.get("value", [])
	if typeof(qv) != TYPE_ARRAY or qv.size() < AmrMap.Q_TOTAL:
		msg_ponte = "Resposta da ponte sem os 64 bytes de saída."
		return
	var q: Array = []
	for v in qv:
		q.append(int(v))
	ult_q = q
	for n in 4:
		AmrMap.apply_outputs(amr.drives["TL%d" % (n + 1)], AmrMap.parse_outputs(q, n))
	io_trocas += 1

# ============================================================ 3D (mesmas regras de ui/view3d.js)
const COR_AZUL := Color("#2f7dff")
const COR_LARANJA := Color("#ff8a1f")
const COR_AMARELO := Color("#f2c200")
var motor_no: Node3D                  # nó ESA_Motor do glb (quadro do módulo)
var motor_roda: Node3D
var motor_roda_base := Basis.IDENTITY
var dir_meshes: Array = []            # [{m, roda}] meshes que giram com a direção
var arestas_no: MeshInstance3D
var vidro_mat: StandardMaterial3D
var env_chassi: Environment
var bat_mat := StandardMaterial3D.new()
var mot_mat := StandardMaterial3D.new()
var elo_no: MeshInstance3D
var casca_no: MeshInstance3D
var trilha_mesh: ImmediateMesh
var piso_chassi: MeshInstance3D

func _novo_viewport(tam: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = tam
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.transparent_bg = false
	return vp

func _ambiente(vp: SubViewport, extra_luz := false) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0e141b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.0
	if extra_luz == false and vp == vp_chassi:
		env_chassi = env
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.transform = Transform3D(Basis.looking_at(-Vector3(2, 4, 3), Vector3.UP), Vector3.ZERO)
	sol.light_energy = 1.0
	vp.add_child(sol)
	if extra_luz:   # ilumina o lado dos fins de curso (como na página)
		var l2 := DirectionalLight3D.new()
		l2.transform = Transform3D(Basis.looking_at(-Vector3(-1, 2, -3), Vector3.UP), Vector3.ZERO)
		l2.light_energy = 0.5
		vp.add_child(l2)

func _mat(cor: Color, rug := 0.55, met := 0.4) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = cor
	s.roughness = rug
	s.metallic = met
	return s

func _montar_chassi() -> void:
	vp_chassi = _novo_viewport(Vector2i(800, 420))
	_ambiente(vp_chassi)
	piso_chassi = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(40, 40)
	piso_chassi.mesh = plano
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment(){ vec2 p = UV*40.0; vec2 g = abs(fract(p-0.5)-0.5)/fwidth(p); float l = 1.0-clamp(min(g.x,g.y),0.0,1.0); ALBEDO = mix(vec3(0.0044,0.0070,0.0110), vec3(0.0232,0.0370,0.0630), l); }"
	var mt := ShaderMaterial.new()
	mt.shader = sh
	piso_chassi.material_override = mt
	vp_chassi.add_child(piso_chassi)
	var tr := MeshInstance3D.new()
	trilha_mesh = ImmediateMesh.new()
	tr.mesh = trilha_mesh
	var mtr := StandardMaterial3D.new()
	mtr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mtr.albedo_color = Color("#3b8bff")
	tr.material_override = mtr
	tr.position.y = 0.005
	vp_chassi.add_child(tr)
	var caminho := "res://amr-leve.glb"
	var cena: PackedScene = load(caminho) if ResourceLoader.exists(caminho) else null
	if cena != null:
		var raiz := cena.instantiate() as Node3D
		motor_no = raiz.find_child("ESA_Motor", true, false) as Node3D
		if motor_no != null:
			motor_no.get_parent().remove_child(motor_no)
			motor_no.owner = null
			motor_no.scale = Vector3.ONE * ESCALA_MODELO
			var t_ini := Time.get_ticks_msec()
			for mm in motor_no.find_children("*", "MeshInstance3D", true, false):
				_suavizar(mm as MeshInstance3D)
			print("normais suaves do motor: %d ms" % (Time.get_ticks_msec() - t_ini))
			motor_roda = motor_no.find_child("ESA_Motor_Roda", true, false) as Node3D
			if motor_roda != null:
				motor_roda_base = motor_roda.basis
				var marca := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(32, 14, 67)
				marca.mesh = bm
				marca.material_override = _mat(Color("#1c2128"))
				marca.position = Vector3(87, 0, 0)
				motor_roda.add_child(marca)
		var feitos := {}
		_cores_como_web(raiz, feitos)
		if motor_no != null:
			_cores_como_web(motor_no, feitos)
		raiz.scale = Vector3.ONE * ESCALA_MODELO
		vp_chassi.add_child(raiz)
		modelo_no = raiz
		tem_modelo = true
		var nomes_dir := ["ESA_Direcao_Frente", "ESA_Direcao_Tras"]
		var nomes_roda := ["ESA_Roda_Frente", "ESA_Roda_Tras"]
		for i in 2:
			dir_nos[i] = raiz.find_child(nomes_dir[i], true, false)
			roda_nos[i] = raiz.find_child(nomes_roda[i], true, false)
			if roda_nos[i]:
				roda_base[i] = (roda_nos[i] as Node3D).basis
				var marca2 := MeshInstance3D.new()   # marca amarela (nao existe no CAD) para ver a rolagem
				var bm2 := BoxMesh.new()
				bm2.size = Vector3(45, 14, 64)
				marca2.mesh = bm2
				marca2.material_override = _mat(COR_AMARELO)
				marca2.position = Vector3(80, 0, 5.7)
				(roda_nos[i] as Node3D).add_child(marca2)
		_montar_arestas(raiz)
		_coletar_corpo(raiz)
		for i in 2:
			if dir_nos[i]:
				_coletar_dir(dir_nos[i], roda_nos[i])
		for d in dir_meshes:
			_suavizar(d["m"] as MeshInstance3D)
		msg_modelo = "carregado (res://amr-leve.glb). Frente = lado da chapa frontal do CAD; marca amarela na roda é só para ver a rolagem."
	else:
		msg_modelo = "não encontrado (amr-leve.glb não está no projeto; veja o README). Vista com modelo simplificado de caixas."
		_montar_chassi_simples()
	cam_c = Camera3D.new()
	cam_c.fov = 40
	cam_c.near = 0.05
	cam_c.far = 200
	vp_chassi.add_child(cam_c)
	yaw_c = 0.9
	pit_c = 0.35 if tem_modelo else 0.5
	dist_c = 3.4 if tem_modelo else 3.0
	if dist_c_arg > 0.0:
		dist_c = dist_c_arg
	_atualiza_cam(cam_c, yaw_c, pit_c, dist_c, Vector3(0, 0.3, 0))

# O glb leve so traz POSITION; o Godot gera normais por face (aspecto chapado). A pagina (three.js) usa
# normais suaves (computeVertexNormals); aqui soldamos os vertices por posicao e recalculamos.
func _suavizar(mi: MeshInstance3D) -> void:
	var am := mi.mesh as ArrayMesh
	if am == null:
		return
	var plano := ArrayMesh.new()   # sombreamento por face (flatShading do gabarito)
	for s0 in am.get_surface_count():
		var a0 := am.surface_get_arrays(s0)
		var v0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
		var i0: PackedInt32Array = a0[Mesh.ARRAY_INDEX] if a0[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if i0.is_empty():
			i0.resize(v0.size())
			for q in v0.size():
				i0[q] = q
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var t0 := 0
		while t0 + 2 < i0.size():
			var p1 := v0[i0[t0]]
			var p2 := v0[i0[t0 + 1]]
			var p3 := v0[i0[t0 + 2]]
			var fnn := -(p2 - p1).cross(p3 - p1).normalized()   # malha do Godot tem face frontal em sentido horario
			pv.append_array([p1, p2, p3])
			pn.append_array([fnn, fnn, fnn])
			t0 += 3
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = pv
		ar[Mesh.ARRAY_NORMAL] = pn
		plano.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		plano.surface_set_material(s0, am.surface_get_material(s0))
	if not mi.has_meta("mesh_flat"):
		mi.set_meta("mesh_flat", plano)
	var novo := ArrayMesh.new()
	for s in am.get_surface_count():
		var arr := am.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(v.size())
			for i in v.size():
				idx[i] = i
		var chave := {}
		var grupo := PackedInt32Array()
		grupo.resize(v.size())
		for i in v.size():
			var k := Vector3i((v[i] * 100.0).round())
			if not chave.has(k):
				chave[k] = chave.size()
			grupo[i] = chave[k]
		var soma := PackedVector3Array()
		soma.resize(chave.size())
		var t := 0
		while t + 2 < idx.size():
			var a := idx[t]
			var b := idx[t + 1]
			var c := idx[t + 2]
			var fn := -(v[b] - v[a]).cross(v[c] - v[a])
			soma[grupo[a]] += fn
			soma[grupo[b]] += fn
			soma[grupo[c]] += fn
			t += 3
		var nrm := PackedVector3Array()
		nrm.resize(v.size())
		for i in v.size():
			nrm[i] = soma[grupo[i]].normalized()
		arr[Mesh.ARRAY_NORMAL] = nrm
		novo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		novo.surface_set_material(s, am.surface_get_material(s))
	mi.mesh = novo

# A pagina usa as cores do glb como estao na tela (three.js sem gestao de cor); o Godot trata o fator como linear
# e clareia. Converte uma vez cada material para a mesma aparencia.
func _cores_como_web(raiz: Node, feitos: Dictionary) -> void:
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s) as StandardMaterial3D
			if mat != null and not feitos.has(mat.get_instance_id()):
				feitos[mat.get_instance_id()] = true
				mat.albedo_color = mat.albedo_color.srgb_to_linear()
				mat.metallic = minf(mat.metallic, 0.5)

# Contorno do chassi no estilo "vidro com arestas" (gerado por ferramentas/arestas_glb.js a partir do glb; fora do git).
func _montar_arestas(raiz: Node3D) -> void:
	arestas_no = _malha_arestas(raiz, "res://chassi_arestas.bin", Color(0.184, 0.902, 0.902, 0.4))
	casca_no = _malha_arestas(raiz, "res://chassi_arestas_casca.bin", Color(0.184, 0.902, 0.902, 0.8))

func _malha_arestas(raiz: Node3D, caminho: String, cor: Color) -> MeshInstance3D:
	if not FileAccess.file_exists(caminho):
		return null
	var f := FileAccess.open(caminho, FileAccess.READ)
	var bytes := f.get_buffer(f.get_length())
	f.close()
	var fl := bytes.to_float32_array()
	if fl.size() < 6:
		return null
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
	mt.no_depth_test = false
	mt.disable_receive_shadows = true
	no.material_override = mt
	no.visible = false
	raiz.add_child(no)
	return no

# linha luminosa tracejada ligando os dois modulos (ilustrativa, nao e cabo real); criada no primeiro uso
func _montar_elo() -> void:
	if modelo_no != null and dir_nos[0] != null and dir_nos[1] != null:
		var p0 := modelo_no.to_local((dir_nos[0] as Node3D).global_position)
		var p1 := modelo_no.to_local((dir_nos[1] as Node3D).global_position)
		p0.y += 90.0
		p1.y += 90.0
		var pts2 := PackedVector3Array()
		var n := 60
		for i in n:
			if i % 2 == 0:
				pts2.append(p0.lerp(p1, float(i) / n))
				pts2.append(p0.lerp(p1, float(i + 1) / n))
		var arr2 := []
		arr2.resize(Mesh.ARRAY_MAX)
		arr2[Mesh.ARRAY_VERTEX] = pts2
		var am2 := ArrayMesh.new()
		am2.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr2)
		elo_no = MeshInstance3D.new()
		elo_no.mesh = am2
		var m2 := StandardMaterial3D.new()
		m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m2.albedo_color = Color(1.0, 0.92, 0.35)
		elo_no.material_override = m2
		elo_no.visible = false
		modelo_no.add_child(elo_no)

# "bat" = bateria HC-48V...; "mot" = conjuntos TZDS-H1 (motor/macaco nos cantos, dedução pela posição); "" = demais
func _tipo_peca(n: Node) -> String:
	var p := n
	while p != null and p != modelo_no:
		var nm := String(p.name)
		if nm.begins_with("HC-48V"):
			return "bat"
		if nm.begins_with("TZDS-H1"):
			return "mot"
		p = p.get_parent()
	return ""

func _coletar_corpo(no: Node) -> void:
	for f in no.get_children():
		if f.name.begins_with("ESA_Direcao"):
			continue
		if f is MeshInstance3D and f != arestas_no and f != casca_no and not (f.name.begins_with("ESA_Roda")):
			corpo_meshes.append(f)
		_coletar_corpo(f)

func _coletar_dir(no: Node, roda: Node) -> void:
	if no is MeshInstance3D:
		dir_meshes.append({"m": no, "roda": no == roda or (roda != null and roda.is_ancestor_of(no))})
	for f in no.get_children():
		_coletar_dir(f, roda)

func _montar_chassi_simples() -> void:
	chassi_simples = Node3D.new()
	var corpo := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(1.4, 0.35, 0.8)
	corpo.mesh = bx
	corpo.position = Vector3(0, 0.3, 0)
	corpo.material_override = _mat(Color("#e6c619"))
	chassi_simples.add_child(corpo)
	corpo_meshes.append(corpo)
	for i in 2:
		var pivo := Node3D.new()
		pivo.position = Vector3(0.735 if i == 0 else -0.735, 0.1, 0)
		var roda := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.1
		cil.bottom_radius = 0.1
		cil.height = 0.075
		roda.mesh = cil
		roda.rotation_degrees = Vector3(90, 0, 0)
		roda.material_override = _mat(Tema.AZUL if i == 0 else Tema.ROXO)
		pivo.add_child(roda)
		chassi_simples.add_child(pivo)
		dir_nos[i] = pivo
		roda_nos[i] = roda
		roda_base[i] = roda.basis
	vp_chassi.add_child(chassi_simples)
	modelo_no = chassi_simples

func _montar_modulo() -> void:
	vp_modulo = _novo_viewport(Vector2i(800, 420))
	_ambiente(vp_modulo, true)
	var piso := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.75
	cil.bottom_radius = 0.75
	cil.height = 0.002
	piso.mesh = cil
	piso.material_override = _mat(Color("#232c38"), 1.0, 0.0)
	piso.position.y = -0.003
	vp_modulo.add_child(piso)
	if motor_no != null:
		vp_modulo.add_child(motor_no)
		mod_engrenagem = motor_no
		mod_roda = motor_roda
		yaw_m = 3.0
		pit_m = 0.14
		dist_m = 0.7
	else:
		_montar_modulo_simples()
	cam_m = Camera3D.new()
	cam_m.fov = 40
	cam_m.near = 0.02
	vp_modulo.add_child(cam_m)
	_atualiza_cam(cam_m, yaw_m, pit_m, dist_m, Vector3(0, 0.14 if motor_no else 0.2, 0))

func _montar_modulo_simples() -> void:
	# modelo simplificado (sem o glb): engrenagem que gira com a direcao e roda que rola
	mod_engrenagem = Node3D.new()
	mod_engrenagem.position = Vector3(0, 0.1, 0)
	var eng := MeshInstance3D.new()
	var ce := CylinderMesh.new()
	ce.top_radius = 0.15
	ce.bottom_radius = 0.15
	ce.height = 0.022
	eng.mesh = ce
	eng.position.y = 0.235
	eng.material_override = _mat(Color("#9aa7b5"))
	mod_engrenagem.add_child(eng)
	mod_roda = Node3D.new()
	var roda := MeshInstance3D.new()
	var cr := CylinderMesh.new()
	cr.top_radius = 0.1
	cr.bottom_radius = 0.1
	cr.height = 0.07
	roda.mesh = cr
	roda.rotation_degrees = Vector3(90, 0, 0)
	roda.material_override = _mat(Color("#3b424b"), 0.9, 0.0)
	mod_roda.add_child(roda)
	var mk := MeshInstance3D.new()
	var bk := BoxMesh.new()
	bk.size = Vector3(0.05, 0.012, 0.078)
	mk.mesh = bk
	mk.position = Vector3(0.035, 0, 0)
	mk.material_override = _mat(COR_AMARELO)
	mod_roda.add_child(mk)
	mod_engrenagem.add_child(mod_roda)
	vp_modulo.add_child(mod_engrenagem)
	yaw_m = 2.45
	pit_m = 0.33
	dist_m = 1.6

func _atualiza_cam(cam: Camera3D, yaw: float, pit: float, dist: float, alvo: Vector3) -> void:
	cam.look_at_from_position(alvo + Vector3(cos(pit) * sin(yaw), sin(pit), cos(pit) * cos(yaw)) * dist, alvo, Vector3.UP)

# ============================================================ Selecao de pecas (passar o mouse destaca, clicar abre a ficha)
# Volumes de selecao vem de modulo_detalhe.json (caixas por classe, em mm, referencial do no do modulo/roda).
# Identificacao da peca = leitura visual por posicao no CAD (hipotese), marcada na ficha.
var pick_caixas: Dictionary = {}
var comp_db: Dictionary = {}
var realce := {"chassi": null, "modulo": null}

func _carregar_pick() -> void:
	if not pick_caixas.is_empty():
		return
	if comp_db.is_empty():
		comp_db = Componentes.carregar()
	if not FileAccess.file_exists("res://modulo_detalhe.json"):
		return
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modulo_detalhe.json"))
	var cx: Dictionary = man.get("caixas", {})
	for cls in cx:
		var l: Array = []
		for b in cx[cls]:
			l.append(AABB(Vector3(b[0], b[1], b[2]) - Vector3.ONE * 3.0, Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2]) + Vector3.ONE * 6.0))
		pick_caixas[cls] = l

func _alvos_pick(qual: String) -> Array:
	var r: Array = []
	if qual == "chassi":
		for i in det_raizes.size():
			r.append({"no": det_raizes[i]["root"], "roda": det_raizes[i]["roda"], "modulo": i})
	elif motor_no != null:
		r.append({"no": motor_no, "roda": motor_roda, "modulo": clampi(_indice_modulo(), 0, 1)})
	return r

# Devolve {classe, modulo, id, no, caixa} da peca sob o ponto (px do quadro 3D) ou {} se nada.
func pick(qual: String, pos: Vector2) -> Dictionary:
	_carregar_pick()
	var cam := cam_c if qual == "chassi" else cam_m
	if pick_caixas.is_empty() or cam == null or not cam.is_inside_tree():
		return {}
	if qual == "chassi" and not raiox:
		return {}
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	var melhor := {}
	var vmin := INF   # entre as caixas atingidas vale a de menor volume (a mais especifica)
	for alvo in _alvos_pick(qual):
		for cls in pick_caixas:
			var no: Node3D = alvo["roda"] if cls == "roda" else alvo["no"]
			if no == null or not no.is_inside_tree():
				continue
			var inv := no.global_transform.affine_inverse()
			var ol: Vector3 = inv * o
			var dl: Vector3 = inv.basis * d
			for b in pick_caixas[cls]:
				var t := Pick3D.raio_caixa(ol, dl, (b as AABB).position, (b as AABB).end)
				if t >= 0.0 and (b as AABB).get_volume() < vmin:
					vmin = (b as AABB).get_volume()
					melhor = {"classe": cls, "modulo": alvo["modulo"], "id": Componentes.id_de(cls, alvo["modulo"]), "no": no, "caixa": b}
	return melhor

func set_realce(qual: String, hit: Dictionary) -> void:
	var mi: MeshInstance3D = realce[qual]
	if hit.is_empty():
		if mi != null and mi.get_parent() != null:
			mi.get_parent().remove_child(mi)
		return
	if mi == null:
		mi = MeshInstance3D.new()
		var vs := PackedVector3Array()
		for a in [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]:
			vs.append(a * 0.5)
		var arr := PackedVector3Array()
		for e in [[0, 1], [1, 2], [2, 3], [3, 0], [4, 5], [5, 6], [6, 7], [7, 4], [0, 4], [1, 5], [2, 6], [3, 7]]:
			arr.append(vs[e[0]])
			arr.append(vs[e[1]])
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = arr
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, ar)
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.no_depth_test = true
		mt.albedo_color = Color("#ffd24a")
		am.surface_set_material(0, mt)
		mi.mesh = am
		realce[qual] = mi
	var no: Node3D = hit["no"]
	if mi.get_parent() != no:
		if mi.get_parent() != null:
			mi.get_parent().remove_child(mi)
		no.add_child(mi)
	var b: AABB = hit["caixa"]
	mi.position = b.get_center()
	mi.scale = b.size

# Peca (maior caixa) de um componente por id, para abrir a ficha sem clique (captura/atalhos).
func hit_por_id(qual: String, id: String) -> Dictionary:
	_carregar_pick()
	for alvo in _alvos_pick(qual):
		for cls in pick_caixas:
			if Componentes.id_de(cls, alvo["modulo"]) != id:
				continue
			var maior: AABB = pick_caixas[cls][0]
			for b in pick_caixas[cls]:
				if (b as AABB).get_volume() > maior.get_volume():
					maior = b
			return {"classe": cls, "modulo": alvo["modulo"], "id": id, "no": alvo["roda"] if cls == "roda" else alvo["no"], "caixa": maior}
	return {}

# Autoteste (captura): aponta para o centro da maior caixa de cada classe e confere o que o clique acerta.
func _autoteste_pick() -> void:
	_carregar_pick()
	for qual in ["chassi", "modulo"]:
		var cam := cam_c if qual == "chassi" else cam_m
		for alvo in _alvos_pick(qual):
			for cls in pick_caixas:
				var no: Node3D = alvo["roda"] if cls == "roda" else alvo["no"]
				var maior: AABB = pick_caixas[cls][0]
				for b in pick_caixas[cls]:
					if (b as AABB).get_volume() > maior.get_volume():
						maior = b
				var p := cam.unproject_position(no.global_transform * maior.get_center())
				var h := pick(qual, p)
				print("PICK %s modulo %d alvo %s -> %s" % [qual, alvo["modulo"], cls, (str(h["classe"]) + " " + str(h["id"])) if not h.is_empty() else "nada"])

func orbitar(qual: String, rel: Vector2) -> void:
	if captura:
		return
	if qual == "chassi":
		yaw_c -= rel.x * 0.008
		pit_c = clampf(pit_c + rel.y * 0.006, -1.4 if tem_modelo else 0.08, 1.5)
	else:
		yaw_m -= rel.x * 0.008
		pit_m = clampf(pit_m + rel.y * 0.006, 0.08, 1.5)

func zoom3d(qual: String, f: float) -> void:
	if captura:
		return   # capturas de teste ignoram o mouse real
	var k := 1.0 + (0.1 if f > 1.0 else -0.1)
	if qual == "chassi":
		dist_c = clampf(dist_c * k, 1.5 if tem_modelo else 1.2, 14.0 if tem_modelo else 9.0)
	else:
		dist_m = clampf(dist_m * k, 0.45 if motor_no else 0.7, 3.0 if motor_no else 3.5)

# Vista "Corpo transparente" identica ao gabarito referencia/vista-aprovada.png (render-referencia.cjs):
# so arestas (casca 45 graus a 80%, pecas grandes 75 graus a 40%, aditivas), modulos TZ08 solidos, piso escuro com juntas,
# fundo/neblina #15181c, FOV 28 e camera em (0,85R; 1,05R; 1,25R) relativa a caixa do AMR olhando c.y-90 mm.
const RAIOX_R := 2.57646        # max(x,z) da caixa do AMR no glb (m)
const RAIOX_ALVO_Y := 0.20307   # centro y da caixa - 90 mm (m)
const RAIOX_ASPECTO := 1600.0 / 950.0
var cam_salva := Vector3.ZERO
var piso_juntas: MeshInstance3D
var mat_mod: StandardMaterial3D
var mat_roda: StandardMaterial3D

var det_raizes: Array = []     # [{root, roda}] os dois modulos detalhados da vista Corpo transparente
const DET_CLASSES := {   # paleta das fotos do modulo real (gabarito): preto, prata, freio zincado, roda amarela
	"quadro": [Color("#e2e6ea"), 0.3, 0.34], "preto": [Color("#3a3f47"), 0.3, 0.36], "topo": [Color("#363b43"), 0.35, 0.34],
	"tracao": [Color("#353a42"), 0.25, 0.4], "direcao": [Color("#353a42"), 0.25, 0.4], "mola": [Color("#23262b"), 0.4, 0.3],
	"encoder": [Color("#353a42"), 0.25, 0.4], "fc": [Color("#e0e4e8"), 0.35, 0.28], "freio": [Color("#c3ccb4"), 0.35, 0.3],
	"roda": [Color("#ffd200"), 0.05, 0.5]}

# Modulos detalhados (ESA_Motor) com cor por componente e arestas escuras, como referencia/render-referencia.cjs.
# Dados gerados por ferramentas/modulo_detalhe.js (modulo_detalhe.json/.bin, fora do git). Sem eles, ficam os TZ08 do chassi.
func _montar_detalhe() -> void:
	if not det_raizes.is_empty() or modelo_no == null:
		return
	if not (FileAccess.file_exists("res://modulo_detalhe.json") and FileAccess.file_exists("res://modulo_detalhe.bin")):
		return
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modulo_detalhe.json"))
	var fb := FileAccess.open("res://modulo_detalhe.bin", FileAccess.READ)
	var fl := fb.get_buffer(fb.get_length()).to_float32_array()
	fb.close()
	var matE := StandardMaterial3D.new()
	matE.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matE.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matE.albedo_color = Color(0.667, 0.706, 0.753, 0.38)
	var partes: Array = []
	for e in man["entradas"]:
		var tri_off := int(e["tri"][0])
		var tri_n := int(e["tri"][1])
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var k := tri_off
		while k + 8 < tri_off + tri_n:
			var a := Vector3(fl[k], fl[k + 1], fl[k + 2])
			var b := Vector3(fl[k + 3], fl[k + 4], fl[k + 5])
			var c := Vector3(fl[k + 6], fl[k + 7], fl[k + 8])
			var nn := (b - a).cross(c - a).normalized()   # normal externa (enrolamento glTF)
			pv.append(a)
			pv.append(c)
			pv.append(b)                                  # ordem invertida: face frontal horaria no Godot
			pn.append(nn)
			pn.append(nn)
			pn.append(nn)
			k += 9
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = pv
		ar[Mesh.ARRAY_NORMAL] = pn
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		var cfg: Array = DET_CLASSES[e["cls"]]
		var mt := StandardMaterial3D.new()
		mt.albedo_color = cfg[0]
		mt.metallic = cfg[1]
		mt.roughness = cfg[2]
		mt.emission_enabled = true
		mt.emission = (cfg[0] as Color) * 0.16
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		am.surface_set_material(0, mt)
		var ev := PackedVector3Array()
		var eo := int(e["edge"][0])
		var en := int(e["edge"][1])
		var q := eo
		while q + 2 < eo + en:
			ev.append(Vector3(fl[q], fl[q + 1], fl[q + 2]))
			q += 3
		var em: ArrayMesh = null
		if ev.size() >= 2:
			var ae := []
			ae.resize(Mesh.ARRAY_MAX)
			ae[Mesh.ARRAY_VERTEX] = ev
			em = ArrayMesh.new()
			em.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, ae)
			em.surface_set_material(0, matE)
		partes.append({"mesh": e["mesh"], "tri": am, "edge": em})
	var rp: Array = man["roda_pos"]
	for i in 2:
		var root := Node3D.new()
		root.position = Vector3(735.0 if i == 0 else -735.0, 3.5, 0.0)
		var roda := Node3D.new()
		roda.position = Vector3(rp[0], rp[1], rp[2])
		root.add_child(roda)
		for p in partes:
			var pai: Node3D = roda if p["mesh"] == "Roda" else root
			var mi := MeshInstance3D.new()
			mi.mesh = p["tri"]
			pai.add_child(mi)
			if p["edge"] != null:
				var me := MeshInstance3D.new()
				me.mesh = p["edge"]
				pai.add_child(me)
		var hb: Dictionary = man.get("hub", {})
		if not hb.is_empty():
			var c0: Array = hb["c0"]
			for par in [[float(hb["ro"]) + 1.0, float(hb["szz"]) * 0.82, Color("#d6dade")], [float(hb["ro"]) * 0.42, float(hb["szz"]) * 1.05, Color("#3a3f47")]]:
				var cm := CylinderMesh.new()
				cm.top_radius = par[0]
				cm.bottom_radius = par[0]
				cm.height = par[1]
				var hm := StandardMaterial3D.new()
				hm.albedo_color = par[2]
				hm.metallic = 0.35
				hm.roughness = 0.3
				hm.emission_enabled = true
				hm.emission = (par[2] as Color) * 0.16
				cm.material = hm
				var hi := MeshInstance3D.new()
				hi.mesh = cm
				hi.rotation.x = PI / 2.0   # eixo do cilindro em z
				hi.position = Vector3(c0[0], c0[1], c0[2])   # cubo ilustrativo, no referencial do no da roda (igual a vista do modulo)
				roda.add_child(hi)
		var faixa := MeshInstance3D.new()   # faixa escura na roda (igual a marca da vista do modulo) para ver o giro
		var fm := BoxMesh.new()
		fm.size = Vector3(32, 14, 67)
		faixa.mesh = fm
		faixa.material_override = _mat(Color("#1c2128"))
		faixa.position = Vector3(87, 0, 0)   # do cubo (r~71) ao raio externo (~100); passa das duas faces e da banda
		roda.add_child(faixa)
		root.visible = false
		modelo_no.add_child(root)
		det_raizes.append({"root": root, "roda": roda})

func _montar_piso_juntas() -> void:
	piso_juntas = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(40, 40)
	piso_juntas.mesh = plano
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nvarying vec3 wp;\nvoid vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }\nvoid fragment(){ float p = wp.z/0.52; float d = abs(fract(p+0.5)-0.5)*0.52; float l = 1.0-smoothstep(0.0035, 0.0035+fwidth(wp.z)*1.2, d); float f = clamp(length(wp.xz-CAMERA_POSITION_WORLD.xz)/9.0, 0.0, 1.0); vec3 c = mix(vec3(0.030,0.036,0.045), vec3(0.0040,0.0048,0.0060), l); ALBEDO = mix(c, vec3(0.0075,0.0090,0.0120), f*f); }"
	var mt := ShaderMaterial.new()
	mt.shader = sh
	piso_juntas.material_override = mt
	piso_juntas.position.y = -0.004
	piso_juntas.visible = false
	vp_chassi.add_child(piso_juntas)

func set_raiox(v: bool) -> void:
	var mudou := v != raiox
	raiox = v
	if arestas_no != null:
		arestas_no.visible = v
	if casca_no != null:
		casca_no.visible = v
	if piso_juntas == null:
		_montar_piso_juntas()
	piso_juntas.visible = v
	piso_chassi.visible = not v
	if env_chassi != null:
		env_chassi.background_color = Color("#15181c") if v else Color("#0e141b")
		env_chassi.ambient_light_energy = 0.8 if v else 1.0
		env_chassi.fog_enabled = v
		env_chassi.fog_mode = Environment.FOG_MODE_DEPTH
		env_chassi.fog_depth_begin = 3.8
		env_chassi.fog_depth_end = 9.0
		env_chassi.fog_light_color = Color("#15181c")
		env_chassi.glow_enabled = v
		env_chassi.glow_intensity = 0.35
		env_chassi.glow_strength = 1.0
		env_chassi.glow_bloom = 0.0
		env_chassi.glow_hdr_threshold = 0.9
		env_chassi.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	if mat_mod == null:
		mat_mod = StandardMaterial3D.new()
		mat_mod.albedo_color = Color(0.85, 0.88, 0.93)
		mat_mod.metallic = 0.35
		mat_mod.roughness = 0.38
		mat_mod.emission_enabled = true
		mat_mod.emission = Color("#2a3038")
		mat_roda = StandardMaterial3D.new()
		mat_roda.albedo_color = Color("#ffd21a")
		mat_roda.metallic = 0.2
		mat_roda.roughness = 0.55
		mat_roda.emission_enabled = true
		mat_roda.emission = Color("#3a2e00")
	for mi in corpo_meshes:
		(mi as Node3D).visible = not v   # transparente: corpo todo oculto (so arestas + modulos)
		(mi as GeometryInstance3D).material_override = null
	if v:
		_montar_detalhe()
	var tem_det := not det_raizes.is_empty()
	for d in dir_meshes:
		(d["m"] as Node3D).visible = not (v and tem_det)   # com o detalhe, os TZ08 do chassi saem
		(d["m"] as GeometryInstance3D).material_override = (mat_roda if d["roda"] else mat_mod) if (v and not tem_det) else null
	for r in det_raizes:
		(r["root"] as Node3D).visible = v
	if mudou and cam_c != null:
		if v:
			cam_salva = Vector3(yaw_c, pit_c, dist_c)
			var off := Vector3(0.85 * RAIOX_R, 1.05 * RAIOX_R + 0.09, 1.25 * RAIOX_R)
			yaw_c = atan2(off.x, off.z)
			pit_c = atan2(off.y, Vector2(off.x, off.z).length())
			dist_c = off.length()
			cam_c.fov = 28
		else:
			yaw_c = cam_salva.x
			pit_c = cam_salva.y
			dist_c = cam_salva.z
			cam_c.fov = 40
			var vc0 := vp_chassi.get_parent() as Control
			if vc0 != null:
				vc0.custom_minimum_size.y = 0

func _atualizar_3d() -> void:
	for i in 2:
		var ang := amr.steer_angle_deg(i)
		if dir_nos[i]:
			(dir_nos[i] as Node3D).rotation.y = deg_to_rad(ang)
		if roda_nos[i]:
			(roda_nos[i] as Node3D).basis = (roda_base[i] as Basis) * Basis(Vector3(0, 0, 1), -amr.modules[i].roll_angle)
	for i in det_raizes.size():
		(det_raizes[i]["root"] as Node3D).rotation.y = deg_to_rad(amr.steer_angle_deg(i))
		(det_raizes[i]["roda"] as Node3D).basis = Basis(Vector3(0, 0, 1), -amr.modules[i].roll_angle)
	var cx: float = amr.pose["x"]
	var cy: float = amr.pose["y"]
	if modelo_no:
		modelo_no.position = Vector3(cx, 0.0, -cy)
		modelo_no.rotation.y = amr.pose["theta"]
	piso_chassi.position = Vector3(roundf(cx), 0, roundf(-cy))
	trilha_mesh.clear_surfaces()
	if trilha.size() > 1 and not raiox:
		trilha_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for p: Vector2 in trilha:
			trilha_mesh.surface_add_vertex(Vector3(p.x, 0, -p.y))
		trilha_mesh.surface_end()
	_atualiza_cam(cam_c, yaw_c, pit_c, dist_c, Vector3(cx, RAIOX_ALVO_Y if raiox else 0.3, -cy))
	var idx := maxi(0, _indice_modulo())
	var md: Object = amr.modules[idx]
	if motor_no != null:
		motor_no.rotation.y = deg_to_rad(amr.steer_angle_deg(idx))
		if motor_roda != null:
			motor_roda.basis = motor_roda_base * Basis(Vector3(0, 0, 1), -md.roll_angle)
	elif mod_engrenagem != null:
		mod_engrenagem.rotation.y = deg_to_rad(amr.steer_angle_deg(idx))
		mod_roda.basis = Basis(Vector3(0, 0, 1), -md.roll_angle)
	_atualiza_cam(cam_m, yaw_m, pit_m, dist_m, Vector3(0, 0.14 if motor_no else 0.2, 0))

func _cor_estado(s: String) -> Color:
	if s == "OPERATION_ENABLED": return Tema.VERDE
	if s == "FAULT": return Tema.VERMELHO
	if s == "QUICK_STOP_ACTIVE": return Tema.AMBAR
	return Tema.MUT

func _indice_modulo() -> int:
	for i in 2:
		if amr.modules[i].traction == drive or amr.modules[i].steering == drive:
			return i
	return 0

# status geral do AMR (quadro da vista 3D): lido do PLC quando conectado, senao dos drives virtuais
func status_geral() -> Dictionary:
	var tls: Variant = null
	if assumido and tls_plc.size() == 4:
		tls = tls_plc
	var est: Array = []
	for d: VirtualDrive in amr.drives.values():
		est.append(d.state)
	return PainelTexto.status_geral(tls, est)

# ============================================================ laco
func _process(dt: float) -> void:
	if raiox:
		var vc := vp_chassi.get_parent() as Control
		if vc != null and vc.size.x > 50.0:
			var h := roundf(vc.size.x / RAIOX_ASPECTO)
			if absf(vc.custom_minimum_size.y - h) > 1.0:
				vc.custom_minimum_size.y = h
	t_poll += dt
	if t_poll >= (0.5 if assumido else 1.0):
		t_poll = 0.0
		_pedir()
	if io_busy:
		var rr: Variant = rapido.poll()
		if rr != null:
			_on_io(HTTPRequest.RESULT_SUCCESS if rr["ok"] else HTTPRequest.RESULT_CANT_CONNECT, rr["codigo"], PackedStringArray(), rr["corpo"])
	if assumido:
		t_io += dt
		if t_io >= 0.05:
			t_io = 0.0
			_trocar_io()
	# agenda (partida automatica, resets)
	var resto: Array = []
	for a in agenda:
		a["t"] -= dt
		if a["t"] <= 0.0:
			(a["fn"] as Callable).call()
		else:
			resto.append(a)
	agenda = resto
	# simulacao em tempo real x multiplicador
	sobra += minf(dt, 0.25) * vel_sim
	var passos := mini(int(sobra / DT), 60)
	sobra -= int(sobra / DT) * DT
	for k in passos:
		passo_sim()
	_atualizar_3d()
	if auto_ponte:
		_rotina_ponte(dt)
	if captura:
		_rotina_captura(dt)

# ============================================================ testes automaticos
func _salvar_tela(nome: String) -> void:
	await RenderingServer.frame_post_draw
	if pasta_saida != "":
		get_viewport().get_texture().get_image().save_png(pasta_saida + "/" + nome)

# PNG da vista 3D do chassi sozinha (1920x1080, sem interface), para a documentacao
func _png_chassi() -> void:
	var cont := vp_chassi.get_parent() as SubViewportContainer
	if cont != null:
		cont.stretch = false
	vp_chassi.size = Vector2i(1600, 950)
	for i in 4:
		await RenderingServer.frame_post_draw
	if pasta_saida != "":
		vp_chassi.get_texture().get_image().save_png(pasta_saida + "/amr_3d_corpo_transparente.png")
	cap_passo = 14

func _rotina_captura(dt: float) -> void:
	t_cap += dt
	if cap_passo == 0 and t_cap > 1.5:
		cap_passo = 1
		partida(amr.drives.values())
	elif cap_passo == 1 and t_cap > 4.0:
		cap_passo = 2
		atalhos["qv"] = 900.0
		atalhos["qa"] = 20.0
		aplicar_atalhos()
	elif cap_passo == 2 and t_cap > 11.0:
		cap_passo = 3
		pagina.call("rolar", 0)
	elif cap_passo == 3 and t_cap > 12.0:
		cap_passo = 4
		_salvar_tela("pagina_0.png")
	elif cap_passo == 4 and t_cap > 13.0:
		cap_passo = 5
		pagina.call("rolar", 700)
	elif cap_passo == 5 and t_cap > 14.0:
		cap_passo = 6
		_salvar_tela("pagina_1.png")
	elif cap_passo == 6 and t_cap > 15.0:
		cap_passo = 7
		pagina.call("rolar", 1400)
	elif cap_passo == 7 and t_cap > 18.0:
		cap_passo = 8
		_salvar_tela("pagina_2.png")
	elif cap_passo == 8 and t_cap > 19.0:
		cap_passo = 9
		pagina.call("rolar", 2100)
	elif cap_passo == 9 and t_cap > 20.0:
		cap_passo = 10
		_salvar_tela("pagina_3.png")
	elif cap_passo == 10 and t_cap > 21.0:
		cap_passo = 11
		pagina.call("rolar", 99999)
	elif cap_passo == 11 and t_cap > 22.0:
		cap_passo = 12
		_salvar_tela("pagina_4.png")
	elif cap_passo == 12 and t_cap > 23.0:
		cap_passo = 20
		_autoteste_pick()
		pagina.call("rolar", 1400)
		pagina.call("abrir_ficha", "chassi", "TL1_MOTOR_TRACAO")
		pagina.call("abrir_ficha", "modulo", "TL2_MOTOR_DIRECAO")
	elif cap_passo == 20 and t_cap > 25.0:
		cap_passo = 21
		print("REALCE chassi=%s modulo=%s" % [realce["chassi"] != null and (realce["chassi"] as Node).get_parent() != null, realce["modulo"] != null and (realce["modulo"] as Node).get_parent() != null])
		_salvar_tela("pagina_ficha.png")
	elif cap_passo == 21 and t_cap > 26.0:
		cap_passo = 13
		pagina.call("fechar_fichas")
		_png_chassi()
	elif cap_passo == 14:
		cap_passo = 30
		t_cap = 0.0
		pagina.call("mostrar_aba", "energia")
	elif cap_passo == 30 and t_cap > 1.0:
		cap_passo = 31
		pagina.energia.sim.definir("QA7", "ok")
		pagina.energia._selecionar("QA7")
		_salvar_tela("energia_1.png")
	elif cap_passo == 31 and t_cap > 2.0:
		cap_passo = 32
		pagina.energia._iniciar_aula()
		pagina.energia._selecionar("TB1")
	elif cap_passo == 32 and t_cap > 3.0:
		cap_passo = 33
		_salvar_tela("energia_2.png")
	elif cap_passo == 33 and t_cap > 4.0:
		cap_passo = 40
		t_cap = 0.0
		pagina.call("mostrar_aba", "sensores")
	elif cap_passo == 40 and t_cap > 4.0:
		cap_passo = 41
		t_cap = 0.0
		_salvar_tela("sensores_1.png")
		pagina.sensores._selecionar("BG1")
	elif cap_passo == 41 and t_cap > 2.0:
		cap_passo = 42
		t_cap = 0.0
		_salvar_tela("sensores_2.png")
		pagina.sensores._selecionar("I1")
		pagina.sensores.rolar(600)
	elif cap_passo == 42 and t_cap > 2.0:
		_salvar_tela("sensores_3.png")
		cap_passo = 34
		t_cap = 0.0
		cap_aba = 0
	elif cap_passo == 34 and t_cap > 1.0:
		var ks: Array = pagina.paginas.keys()
		if cap_aba >= ks.size():
			get_tree().quit()
			return
		var k: String = ks[cap_aba]
		pagina.call("mostrar_aba", k)
		cap_passo = 35
		t_cap = 0.0
	elif cap_passo == 35 and t_cap > 0.8:
		var k2: String = pagina.paginas.keys()[cap_aba]
		_salvar_tela("aba_%s_1.png" % k2)
		cap_passo = 36
		t_cap = 0.0
	elif cap_passo == 36 and t_cap > 0.8:
		var pg: PaginaSistema = pagina.paginas.values()[cap_aba]
		pg.sim.iniciar_aula(0)
		pg.sel = pg.sim.comps()[3]['tag']
		pg.atualizar()
		cap_passo = 37
		t_cap = 0.0
	elif cap_passo == 37 and t_cap > 0.8:
		_salvar_tela("aba_%s_2.png" % pagina.paginas.keys()[cap_aba])
		cap_aba += 1
		cap_passo = 34
		t_cap = 0.0

func _rotina_ponte(dt: float) -> void:
	if not ligado and ap_passo == 0:
		return
	t_ap += dt
	t_amostra += dt
	if t_amostra >= 1.0:
		t_amostra = 0.0
		var est: Array = []
		var rp: Array = []
		var er: Array = []
		var ang: Array = []
		for t in tls_plc:
			est.append(t.get("estado", 0))
			rp.append(t.get("rpm", 0))
			er.append(t.get("erro", 0))
			ang.append(t.get("angulo", null))
		linha_tempo.append({"t": snappedf(t_ap, 0.1), "assumido": assumido, "estado": est, "erro": er, "rpm_db": rp, "angulo": ang, "pose": amr.pose.duplicate(), "msg": msg_painel, "plc": plc_estado})
	if diag != "":
		diag_log.append({"t": snappedf(t_ap, 0.01), "fps": Engine.get_frames_per_second(), "rtt": io_rtt, "cw": ((ult_q[1] << 8) | ult_q[0]) if ult_q.size() >= 2 else -1, "s1": amr.drives["TL1"].state, "cw1": amr.drives["TL1"].control_word, "ang": [snappedf(amr.steer_angle_deg(0), 0.1), snappedf(amr.steer_angle_deg(1), 0.1)], "tgt": [amr.drives["TL2"].target_position, amr.drives["TL4"].target_position], "rpm": [snappedf(amr.drives["TL2"].velocity, 0.1), snappedf(amr.drives["TL4"].velocity, 0.1)]})
	var rot: Array = _rot_diag() if diag != "" else [
		[1.0, "conectar", func() -> void: conectar_plc(true)],
		[3.0, "reconhecer inicial", func() -> void: pn_reconhecer()],
		[6.0, "ligar", func() -> void: pn_ligar()],
		[10.0, "fim de curso", func() -> void: pn_fim_curso()],
		[28.0, "tela_fimcurso", func() -> void: _salvar_tela("tela_fimcurso.png")],
		[28.5, "reconhecer", func() -> void: pn_reconhecer()],
		[32.0, "ligar2", func() -> void: pn_ligar()],
		[36.0, "falha drive TL1", func() -> void: amr.drives["TL1"].inject_fault(VirtualDrive.FAULT_DRIVE_FAULT)],
		[40.0, "tela_falha", func() -> void: _salvar_tela("tela_falha.png")],
		[40.5, "reconhecer2", func() -> void: pn_reconhecer()],
		[44.0, "ligar3", func() -> void: pn_ligar()],
		[48.0, "sem resposta TL3", func() -> void: amr.drives["TL3"].inject_fault(VirtualDrive.FAULT_NO_RESPONSE)],
		[53.0, "remover condicoes", func() -> void: amr.drives["TL3"].clear_conditions()],
		[57.0, "nao habilita TL4", func() -> void: amr.drives["TL4"].inject_fault(VirtualDrive.FAULT_WONT_ENABLE)],
		[62.0, "remover condicoes 2", func() -> void: amr.drives["TL4"].clear_conditions()],
		[66.0, "parar_final", func() -> void: pn_parar()],
		[70.0, "soltar", func() -> void: desconectar_plc()],
	]
	while ap_passo < rot.size() and t_ap >= rot[ap_passo][0]:
		cmd_log.append({"t": snappedf(t_ap, 0.1), "passo": rot[ap_passo][1]})
		(rot[ap_passo][2] as Callable).call()
		ap_passo += 1
	if ap_passo >= rot.size() and t_ap > 75.0:
		var txt := JSON.stringify({"diag": diag_log, "linha_tempo": linha_tempo, "comandos": cmd_log, "assumido_no_fim": assumido, "trocas_io": io_trocas}, "  ")
		if pasta_saida != "":
			var f := FileAccess.open(pasta_saida + "/resultado_ponte.json", FileAccess.WRITE)
			f.store_string(txt)
			f.close()
		get_tree().quit()

func _rot_diag() -> Array:
	if diag == "falha":
		return [
			[1.0, "conectar", func() -> void: conectar_plc(true)],
			[3.0, "reconhecer inicial", func() -> void: pn_reconhecer()],
			[6.0, "ligar", func() -> void: pn_ligar()],
			[10.0, "falha TL1", func() -> void: amr.drives["TL1"].inject_fault(VirtualDrive.FAULT_DRIVE_FAULT)],
			[14.0, "reconhecer", func() -> void: pn_reconhecer()],
			[17.0, "reset 0080 local TL1", func() -> void: set_cw(0x80, amr.drives["TL1"])],
			[20.0, "ligar", func() -> void: pn_ligar()],
			[26.0, "reconhecer final", func() -> void: pn_reconhecer()],
			[29.0, "parar", func() -> void: pn_parar()],
			[31.0, "soltar", func() -> void: desconectar_plc()],
			[34.0, "fim", func() -> void: t_ap = 9999.0],
		]
	return [
		[1.0, "conectar", func() -> void: conectar_plc(true)],
		[3.0, "reconhecer inicial", func() -> void: pn_reconhecer()],
		[6.0, "ligar", func() -> void: pn_ligar()],
		[10.0, "lado 0.15", func() -> void: pn_mover(0.0, 0.15, 0.0)],
		[22.0, "zerar", func() -> void: pn_mover(0.0, 0.0, 0.0)],
		[26.0, "reconhecer final", func() -> void: pn_reconhecer()],
		[29.0, "parar", func() -> void: pn_parar()],
		[31.0, "soltar", func() -> void: desconectar_plc()],
		[34.0, "fim", func() -> void: t_ap = 9999.0],
	]
