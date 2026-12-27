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
var http_io: HTTPRequest
var http_cmd: HTTPRequest
var ligado := false                   # ponte alcancada (GET /painel)
var assumido := false                 # esta tela conectada ao PLC (/io4)
var soltando := false
var take_pend := true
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
var dist_c := 4.8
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
var mod_rot_t: Label3D
var mod_rot_d: Label3D
var msg_modelo := "procurando…"

var pagina: Control

# --- testes ---
var pasta_saida := ""
var captura := false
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

func conectar_plc() -> void:
	if assumido:
		desconectar_plc()
		return
	if not ligado:
		msg_ponte = "Ponte não alcançada em 127.0.0.1:8402. Rode bridge\\EXECUTAR-parte3.bat."
		return
	pid = "godot" + str(randi() % 1000000)
	amr.reset()
	trilha = []
	take_pend = true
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
	var mm := {"i": ib, "id": pid}
	if take_pend:
		mm["take"] = true
	io_busy = true
	if http_io.request(_base_url() + "/io4", ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify(mm)) != OK:
		io_busy = false

func _on_io(resultado: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	io_busy = false
	if resultado != HTTPRequest.RESULT_SUCCESS:
		return
	if codigo == 409:
		assumido = false
		msg_ponte = "Outra página assumiu a ponte e esta foi desconectada."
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

# ============================================================ 3D
func _novo_viewport(tam: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = tam
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.transparent_bg = false
	return vp

func _ambiente(vp: SubViewport, fundo: Color) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = fundo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.63, 0.67)
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, -35, 0)
	sol.light_energy = 1.2
	sol.shadow_enabled = true
	vp.add_child(sol)

func _montar_chassi() -> void:
	vp_chassi = _novo_viewport(Vector2i(800, 420))
	_ambiente(vp_chassi, Color("#0e141b"))
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(24, 24)
	piso.mesh = plano
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvoid fragment(){ vec2 p = UV*24.0; vec2 g = abs(fract(p-0.5)-0.5)/fwidth(p); float l = min(g.x,g.y); ALBEDO = mix(vec3(0.42,0.48,0.56), vec3(0.10,0.13,0.17), clamp(l,0.0,1.0)); ROUGHNESS=0.9; }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	piso.material_override = mat
	vp_chassi.add_child(piso)
	var caminho := "res://amr-leve.glb"
	var cena: PackedScene = load(caminho) if ResourceLoader.exists(caminho) else null
	if cena != null:
		var modelo := cena.instantiate() as Node3D
		modelo.scale = Vector3.ONE * ESCALA_MODELO
		vp_chassi.add_child(modelo)
		modelo_no = modelo
		tem_modelo = true
		var nomes_dir := ["ESA_Direcao_Frente", "ESA_Direcao_Tras"]
		var nomes_roda := ["ESA_Roda_Frente", "ESA_Roda_Tras"]
		for i in 2:
			dir_nos[i] = modelo.find_child(nomes_dir[i], true, false)
			roda_nos[i] = modelo.find_child(nomes_roda[i], true, false)
			if roda_nos[i]:
				roda_base[i] = (roda_nos[i] as Node3D).basis
		_coletar_corpo(modelo)
		msg_modelo = "carregado (res://amr-leve.glb). Frente = lado da chapa frontal do CAD; marca amarela na roda é só para ver a rolagem."
	else:
		msg_modelo = "não encontrado (amr-leve.glb não está no projeto; veja o README). Vista com modelo simplificado de caixas."
		_montar_chassi_simples()
	cam_c = Camera3D.new()
	cam_c.fov = 50
	cam_c.near = 0.05
	cam_c.far = 200
	vp_chassi.add_child(cam_c)
	_atualiza_cam(cam_c, yaw_c, pit_c, dist_c, Vector3(0, 0.4, 0))

func _coletar_corpo(no: Node) -> void:
	for f in no.get_children():
		if f.name.begins_with("ESA_Direcao") or f.name.begins_with("ESA_Roda"):
			continue
		if f is MeshInstance3D:
			corpo_meshes.append(f)
		_coletar_corpo(f)

func _montar_chassi_simples() -> void:
	chassi_simples = Node3D.new()
	var corpo := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(1.4, 0.35, 0.8)
	corpo.mesh = bx
	corpo.position = Vector3(0, 0.3, 0)
	var m1 := StandardMaterial3D.new()
	m1.albedo_color = Color("#e6c619")
	corpo.material_override = m1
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
		var m2 := StandardMaterial3D.new()
		m2.albedo_color = Tema.AZUL if i == 0 else Tema.ROXO
		roda.material_override = m2
		pivo.add_child(roda)
		chassi_simples.add_child(pivo)
		dir_nos[i] = pivo
		roda_nos[i] = roda
		roda_base[i] = roda.basis
	vp_chassi.add_child(chassi_simples)
	modelo_no = chassi_simples

func _montar_modulo() -> void:
	vp_modulo = _novo_viewport(Vector2i(800, 420))
	_ambiente(vp_modulo, Color("#0e141b"))
	var base := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.7, 0.04, 0.7)
	base.mesh = bx
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color("#243146")
	base.material_override = mb
	base.position = Vector3(0, 0.45, 0)
	vp_modulo.add_child(base)
	mod_engrenagem = Node3D.new()
	mod_engrenagem.position = Vector3(0, 0.3, 0)
	var eng := MeshInstance3D.new()
	var ce := CylinderMesh.new()
	ce.top_radius = 0.22
	ce.bottom_radius = 0.22
	ce.height = 0.12
	eng.mesh = ce
	var me := StandardMaterial3D.new()
	me.albedo_color = Color("#8fa1b5")
	eng.material_override = me
	mod_engrenagem.add_child(eng)
	for k in 8:
		var dente := MeshInstance3D.new()
		var bd := BoxMesh.new()
		bd.size = Vector3(0.06, 0.12, 0.06)
		dente.mesh = bd
		dente.position = Vector3(cos(k * TAU / 8.0) * 0.24, 0, sin(k * TAU / 8.0) * 0.24)
		dente.material_override = me
		mod_engrenagem.add_child(dente)
	var seta := MeshInstance3D.new()
	var bs := BoxMesh.new()
	bs.size = Vector3(0.3, 0.02, 0.05)
	seta.mesh = bs
	seta.position = Vector3(0.2, 0.07, 0)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Tema.AMBAR
	seta.material_override = ms
	mod_engrenagem.add_child(seta)
	vp_modulo.add_child(mod_engrenagem)
	var garfo := MeshInstance3D.new()
	var bg := BoxMesh.new()
	bg.size = Vector3(0.05, 0.3, 0.3)
	garfo.mesh = bg
	garfo.position = Vector3(0, -0.18, 0)
	garfo.material_override = mb
	mod_engrenagem.add_child(garfo)
	mod_roda = Node3D.new()
	mod_roda.position = Vector3(0, -0.2, 0)
	var roda := MeshInstance3D.new()
	var cr := CylinderMesh.new()
	cr.top_radius = 0.16
	cr.bottom_radius = 0.16
	cr.height = 0.1
	roda.mesh = cr
	roda.rotation_degrees = Vector3(90, 0, 0)
	var mr := StandardMaterial3D.new()
	mr.albedo_color = Color("#33455f")
	roda.material_override = mr
	mod_roda.add_child(roda)
	var marca := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 0.11)
	marca.mesh = bm
	marca.position = Vector3(0.14, 0, 0)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Tema.AMBAR
	marca.material_override = mm
	mod_roda.add_child(marca)
	mod_engrenagem.add_child(mod_roda)
	mod_rot_d = Label3D.new()
	mod_rot_d.text = "TL2"
	mod_rot_d.font_size = 64
	mod_rot_d.pixel_size = 0.0014
	mod_rot_d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mod_rot_d.no_depth_test = true
	mod_rot_d.position = Vector3(0, 0.62, 0)
	vp_modulo.add_child(mod_rot_d)
	mod_rot_t = Label3D.new()
	mod_rot_t.text = "TL1"
	mod_rot_t.font_size = 64
	mod_rot_t.pixel_size = 0.0014
	mod_rot_t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mod_rot_t.no_depth_test = true
	mod_rot_t.position = Vector3(0.45, -0.1, 0)
	vp_modulo.add_child(mod_rot_t)
	cam_m = Camera3D.new()
	cam_m.fov = 45
	vp_modulo.add_child(cam_m)
	_atualiza_cam(cam_m, yaw_m, pit_m, dist_m, Vector3(0, 0.1, 0))

func _atualiza_cam(cam: Camera3D, yaw: float, pit: float, dist: float, alvo: Vector3) -> void:
	cam.look_at_from_position(alvo + Vector3(cos(pit) * sin(yaw), sin(pit), cos(pit) * cos(yaw)) * dist, alvo, Vector3.UP)

func orbitar(qual: String, rel: Vector2) -> void:
	if qual == "chassi":
		yaw_c -= rel.x * 0.006
		pit_c = clampf(pit_c + rel.y * 0.006, 0.05, 1.5)
	else:
		yaw_m -= rel.x * 0.006
		pit_m = clampf(pit_m + rel.y * 0.006, -0.3, 1.4)

func zoom3d(qual: String, f: float) -> void:
	if qual == "chassi":
		dist_c = clampf(dist_c * f, 1.5, 20.0)
	else:
		dist_m = clampf(dist_m * f, 0.6, 5.0)

func set_raiox(v: bool) -> void:
	raiox = v
	for mi in corpo_meshes:
		(mi as GeometryInstance3D).transparency = 0.82 if v else 0.0

func _atualizar_3d() -> void:
	for i in 2:
		var ang := amr.steer_angle_deg(i)
		if dir_nos[i]:
			(dir_nos[i] as Node3D).rotation.y = deg_to_rad(ang)
		if roda_nos[i]:
			(roda_nos[i] as Node3D).basis = (roda_base[i] as Basis) * Basis(Vector3(0, 0, 1), -amr.modules[i].roll_angle)
	if modelo_no:
		modelo_no.position = Vector3(amr.pose["x"], 0.0, -amr.pose["y"])
		modelo_no.rotation.y = amr.pose["theta"]
	_atualiza_cam(cam_c, yaw_c, pit_c, dist_c, Vector3(0, 0.4, 0) + Vector3(modelo_no.position.x if modelo_no else 0.0, 0, modelo_no.position.z if modelo_no else 0.0))
	var idx := maxi(0, _indice_modulo())
	var md: Object = amr.modules[idx]
	mod_engrenagem.rotation.y = deg_to_rad(amr.steer_angle_deg(idx))
	mod_roda.basis = Basis(Vector3(0, 0, 1), -md.roll_angle) * Basis(Vector3(1, 0, 0), 0.0)
	mod_rot_d.text = md.steering.drive_name
	mod_rot_t.text = md.traction.drive_name
	mod_rot_d.modulate = _cor_estado(md.steering.state)
	mod_rot_t.modulate = _cor_estado(md.traction.state)
	_atualiza_cam(cam_m, yaw_m, pit_m, dist_m, Vector3(0, 0.1, 0))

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
	t_poll += dt
	if t_poll >= (0.5 if assumido else 1.0):
		t_poll = 0.0
		_pedir()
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
	elif cap_passo == 7 and t_cap > 16.0:
		cap_passo = 8
		_salvar_tela("pagina_2.png")
	elif cap_passo == 8 and t_cap > 17.0:
		cap_passo = 9
		pagina.call("rolar", 2100)
	elif cap_passo == 9 and t_cap > 18.0:
		cap_passo = 10
		_salvar_tela("pagina_3.png")
	elif cap_passo == 10 and t_cap > 19.0:
		cap_passo = 11
		pagina.call("rolar", 99999)
	elif cap_passo == 11 and t_cap > 20.0:
		cap_passo = 12
		_salvar_tela("pagina_4.png")
	elif cap_passo == 12 and t_cap > 21.0:
		get_tree().quit()

func _rotina_ponte(dt: float) -> void:
	t_ap += dt
	t_amostra += dt
	if t_amostra >= 1.0:
		t_amostra = 0.0
		var est: Array = []
		var rp: Array = []
		var pps: Array = []
		for t in tls_plc:
			est.append(t.get("estado", 0))
			rp.append(t.get("rpm", 0))
			pps.append(t.get("velRealPps", 0))
		linha_tempo.append({"t": snappedf(t_ap, 0.1), "assumido": assumido, "estado": est, "rpm_db": rp, "velRealPps": pps, "pose": amr.pose.duplicate(), "trocas_io": io_trocas, "msg": msg_painel})
	if ap_passo == 0 and t_ap > 1.0:
		ap_passo = 1
		conectar_plc()
	elif ap_passo == 1 and t_ap > 3.0:
		ap_passo = 2
		pn_ligar()
	elif ap_passo == 2 and t_ap > 7.0:
		ap_passo = 3
		pn_vel(300.0)
	elif ap_passo == 3 and t_ap > 12.0:
		ap_passo = 4
		pn_ang(20.0, -20.0)
	elif ap_passo == 4 and t_ap > 17.0:
		ap_passo = 5
		_salvar_tela("tela_ponte.png")
		pn_parar()
	elif ap_passo == 5 and t_ap > 22.0:
		ap_passo = 6
		desconectar_plc()
	elif ap_passo == 6 and t_ap > 26.0:
		ap_passo = 7
		var txt := JSON.stringify({"linha_tempo": linha_tempo, "comandos": cmd_log, "assumido_no_fim": assumido, "trocas_io": io_trocas}, "  ")
		if pasta_saida != "":
			var f := FileAccess.open(pasta_saida + "/resultado_ponte.json", FileAccess.WRITE)
			f.store_string(txt)
			f.close()
		get_tree().quit()
