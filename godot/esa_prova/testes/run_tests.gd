extends SceneTree
# Testes do nucleo portado (equivalentes aos tests/*.test.js do repositorio esa-amr-simulator).
# Rodar: Godot_..._console.exe --headless --path . --script res://testes/run_tests.gd
# Nao abre rede e nao toca a ponte nem o PLC. Os testes de PlcLink (cliente da ponte) NAO foram portados.

const DT := 0.01
var falhas: Array = []
var total := 0
var aprovados := 0
var atual := ""

func _init() -> void:
	var testes: Array = []
	for m in get_method_list_of_self():
		if String(m).begins_with("t_"):
			testes.append(String(m))
	testes.sort()
	for nome in testes:
		atual = nome
		var antes := falhas.size()
		total += 1
		call(nome)
		if falhas.size() == antes:
			aprovados += 1
			print("PASSOU  ", nome)
		else:
			print("FALHOU  ", nome)
	print("-----")
	for f in falhas: print("  ", f)
	print("RESULTADO: %d/%d testes passaram" % [aprovados, total])
	quit(0 if falhas.is_empty() else 1)

func get_method_list_of_self() -> Array:
	var out: Array = []
	for d in get_script().get_script_method_list():
		out.append(d["name"])
	return out

# ---- asserts ----
func eq(a: Variant, b: Variant, msg := "") -> void:
	if a != b: falhas.append("%s: %s | esperado %s, veio %s" % [atual, msg, str(b), str(a)])
func ok(c: bool, msg := "") -> void:
	if not c: falhas.append("%s: %s" % [atual, msg])
func perto(a: float, b: float, tol: float, msg := "") -> void:
	if absf(a - b) > tol: falhas.append("%s: %s | esperado %s ± %s, veio %s" % [atual, msg, str(b), str(tol), str(a)])

# ---- ajudas ----
func run_d(d: VirtualDrive, s: float) -> void:
	for i in roundi(s / DT): d.step(DT)
func boot(d: VirtualDrive) -> void: d.step(DT)
func enable(d: VirtualDrive) -> void:
	for cw in [Cia402.CMD_SHUTDOWN, Cia402.CMD_SWITCH_ON, Cia402.CMD_ENABLE_OPERATION]:
		d.set_control({"controlWord": cw})
		d.step(DT)
func tracao() -> VirtualDrive: return VirtualDrive.new(DriveConfig.make("traction"), 1)
func direcao() -> VirtualDrive: return VirtualDrive.new(DriveConfig.make("steering"), 2)

# ================= cia402 =================
# ---- Fichas dos componentes e selecao por raio
func t_componentes_json_valido() -> void:
	var db := Componentes.carregar()
	ok(not db.is_empty(), "dados/componentes.json carrega")
	var vistos := {}
	for c in db.get("componentes", []):
		var id: String = c["id"]
		ok(not vistos.has(id), "id unico: " + id)
		vistos[id] = true
		for campo in c["campos"]:
			ok(Componentes.STATUS.has(campo["status"]), "status valido em " + id)
			if campo["status"] == "nao_identificado":
				ok(campo["valor"] == "não identificado", "ausente = não identificado em " + id)
		ok(c.has("identificacao_3d") and c["identificacao_3d"]["status"] == "hipotese", "identificação 3D marcada como hipótese: " + id)
	for cls in Componentes.IDS:
		for mod in 2:
			ok(not Componentes.por_id(db, Componentes.id_de(cls, mod)).is_empty(), "existe ficha de %s/%d" % [cls, mod])
	ok(vistos.size() == 10, "10 componentes")

func t_pick_raio_caixa() -> void:
	var lo := Vector3(-1, -1, -1)
	var hi := Vector3(1, 1, 1)
	ok(is_equal_approx(Pick3D.raio_caixa(Vector3(0, 0, 5), Vector3(0, 0, -1), lo, hi), 4.0), "acerta de frente a 4")
	ok(Pick3D.raio_caixa(Vector3(3, 0, 5), Vector3(0, 0, -1), lo, hi) < 0.0, "erra ao lado")
	ok(Pick3D.raio_caixa(Vector3(0, 0, 5), Vector3(0, 0, 1), lo, hi) < 0.0, "erra se a caixa esta atras")
	ok(Pick3D.raio_caixa(Vector3(0, 0, 0), Vector3(1, 0, 0), lo, hi) == 0.0, "origem dentro da caixa")

func t_cia_decode_command() -> void:
	eq(Cia402.decode_command(0x0006), "SHUTDOWN"); eq(Cia402.decode_command(0x0007), "SWITCH_ON")
	eq(Cia402.decode_command(0x000f), "ENABLE_OPERATION"); eq(Cia402.decode_command(0x0002), "QUICK_STOP")
	eq(Cia402.decode_command(0x0000), "DISABLE_VOLTAGE"); eq(Cia402.decode_command(0x001f), "ENABLE_OPERATION")

func t_cia_status_partida() -> void:
	eq(Cia402.STATUS_BASE["READY_TO_SWITCH_ON"], 0x0231); eq(Cia402.STATUS_BASE["SWITCHED_ON"], 0x0233)
	eq(Cia402.STATUS_BASE["OPERATION_ENABLED"], 0x0237); eq(Cia402.STATUS_BASE["SWITCH_ON_DISABLED"], 0x0250)

func t_cia_mascara() -> void:
	eq(0x0637 & Cia402.STATE_MASK, 0x0037 & Cia402.STATE_MASK); eq(0x0237 & Cia402.STATE_MASK, 0x0027)

func t_cia_sequencia_partida() -> void:
	var s: String = Cia402.SWITCH_ON_DISABLED
	s = Cia402.next_state(s, Cia402.CMD_SHUTDOWN); eq(s, Cia402.READY_TO_SWITCH_ON)
	s = Cia402.next_state(s, Cia402.CMD_SWITCH_ON); eq(s, Cia402.SWITCHED_ON)
	s = Cia402.next_state(s, Cia402.CMD_ENABLE_OPERATION); eq(s, Cia402.OPERATION_ENABLED)

func t_cia_nao_pula_etapas() -> void:
	eq(Cia402.next_state(Cia402.READY_TO_SWITCH_ON, Cia402.CMD_ENABLE_OPERATION), Cia402.READY_TO_SWITCH_ON)
	eq(Cia402.next_state(Cia402.SWITCH_ON_DISABLED, Cia402.CMD_SWITCH_ON), Cia402.SWITCH_ON_DISABLED)

func t_cia_disable_voltage() -> void:
	for s in [Cia402.READY_TO_SWITCH_ON, Cia402.SWITCHED_ON, Cia402.OPERATION_ENABLED]:
		eq(Cia402.next_state(s, Cia402.CMD_DISABLE_VOLTAGE), Cia402.SWITCH_ON_DISABLED)

func t_cia_parada_rapida() -> void:
	eq(Cia402.next_state(Cia402.OPERATION_ENABLED, Cia402.CMD_QUICK_STOP), Cia402.QUICK_STOP_ACTIVE)
	eq(Cia402.next_state(Cia402.SWITCHED_ON, Cia402.CMD_QUICK_STOP), Cia402.SWITCH_ON_DISABLED)

func t_cia_falha_borda_reset() -> void:
	eq(Cia402.next_state(Cia402.FAULT, Cia402.CMD_SHUTDOWN), Cia402.FAULT)
	eq(Cia402.next_state(Cia402.FAULT, Cia402.CMD_FAULT_RESET, false), Cia402.FAULT)
	eq(Cia402.next_state(Cia402.FAULT, Cia402.CMD_FAULT_RESET, true), Cia402.SWITCH_ON_DISABLED)

func t_cia_nao_habilita() -> void:
	eq(Cia402.next_state(Cia402.SWITCHED_ON, Cia402.CMD_ENABLE_OPERATION, false, false), Cia402.SWITCHED_ON)

# ================= virtual-drive =================
func t_vd_liga_nao_pronto() -> void:
	var d := tracao()
	eq(d.state, Cia402.NOT_READY); boot(d)
	eq(d.state, Cia402.SWITCH_ON_DISABLED); eq(d.outputs()["statusWord"], 0x0250)

func t_vd_partida_status() -> void:
	var d := tracao(); boot(d)
	d.set_control({"controlWord": 0x0006}); d.step(DT); eq(d.outputs()["statusWord"], 0x0231)
	d.set_control({"controlWord": 0x0007}); d.step(DT); eq(d.outputs()["statusWord"], 0x0233)
	d.set_control({"controlWord": 0x000f}); d.step(DT)
	eq(d.outputs()["statusWord"] & Cia402.STATE_MASK, 0x0237 & Cia402.STATE_MASK)
	eq(d.outputs()["statusWord"], 0x0637)

func t_vd_tracao_rampa() -> void:
	var d := tracao(); boot(d); enable(d)
	d.set_control({"modeOfOperation": Cia402.MODE_PROFILE_VELOCITY, "targetVelocity": 1000})
	run_d(d, 0.2)
	perto(d.outputs()["velocityActual"], 300, 2, "vel")
	eq(d.snapshot()["targetReached"], false)
	run_d(d, 1)
	eq(d.outputs()["velocityActual"], 1000); eq(d.snapshot()["targetReached"], true)

func t_vd_tracao_desacelera() -> void:
	var d := tracao(); boot(d); enable(d)
	d.set_control({"targetVelocity": 600}); run_d(d, 1)
	var p1: int = d.outputs()["positionActual"]
	ok(p1 > 0, "posicao acumula")
	d.set_control({"targetVelocity": 0}); run_d(d, 0.2)
	ok(d.outputs()["velocityActual"] > 0 and d.outputs()["velocityActual"] < 600, "rampa de freio")
	run_d(d, 1)
	eq(d.outputs()["velocityActual"], 0); ok(d.outputs()["positionActual"] > p1, "posicao continua")

func t_vd_tracao_negativa_limite() -> void:
	var d := tracao(); boot(d); enable(d)
	d.set_control({"targetVelocity": -999999}); run_d(d, 5)
	eq(d.outputs()["velocityActual"], -int(d.config["maxVelocity"]))

func t_vd_sem_habilitar() -> void:
	var d := tracao(); boot(d)
	d.set_control({"targetVelocity": 1000}); run_d(d, 1)
	eq(d.outputs()["velocityActual"], 0); eq(d.outputs()["positionActual"], 0)

func t_vd_direcao_alvo() -> void:
	var d := direcao(); boot(d); enable(d)
	d.set_control({"targetPosition": 20000})
	var max_pos := 0.0
	for i in 2000:
		d.step(DT)
		max_pos = maxf(max_pos, d.position)
	ok(max_pos <= 20000.0 + 1e-6, "passou do alvo: %s" % max_pos)
	eq(d.outputs()["positionActual"], 20000); eq(d.outputs()["velocityActual"], 0); eq(d.snapshot()["targetReached"], true)

func t_vd_direcao_negativa_limite() -> void:
	var d := direcao(); boot(d); enable(d)
	d.set_control({"targetPosition": -10000}); run_d(d, 20)
	eq(d.outputs()["positionActual"], -10000)
	d.set_control({"targetPosition": 900000}); run_d(d, 60)
	eq(d.outputs()["positionActual"], int(d.config["positionMax"]))

func t_vd_direcao_velocidade_perfil() -> void:
	var d := direcao(); boot(d); enable(d)
	d.set_control({"targetPosition": 50000})
	var vmax := 0.0
	for i in 1500:
		d.step(DT)
		vmax = maxf(vmax, d.velocity)
	ok(vmax <= d.config["profileVelocity"] + 1e-6, "vmax %s" % vmax)
	ok(vmax > d.config["profileVelocity"] * 0.9, "vmax baixo %s" % vmax)

func t_vd_novo_setpoint_bit4() -> void:
	var d := VirtualDrive.new(DriveConfig.make("steering", {"positionStartMode": "newSetpoint"}))
	boot(d); enable(d)
	d.set_control({"targetPosition": 5000}); run_d(d, 2)
	eq(d.outputs()["positionActual"], 0)
	d.set_control({"controlWord": Cia402.CMD_NEW_SETPOINT}); d.step(DT)
	ok((d.outputs()["statusWord"] & 0x1000) != 0, "bit 12")
	d.set_control({"controlWord": Cia402.CMD_ENABLE_OPERATION}); run_d(d, 20)
	eq(d.outputs()["positionActual"], 5000); eq(d.outputs()["statusWord"] & 0x1000, 0)

func t_vd_parada_rapida() -> void:
	var d := tracao(); boot(d); enable(d)
	d.set_control({"targetVelocity": 1000}); run_d(d, 1)
	d.set_control({"controlWord": Cia402.CMD_QUICK_STOP}); d.step(DT)
	eq(d.state, Cia402.QUICK_STOP_ACTIVE); run_d(d, 1)
	eq(d.state, Cia402.SWITCH_ON_DISABLED); eq(d.outputs()["velocityActual"], 0)

func t_vd_falha_e_reset() -> void:
	var d := tracao(); boot(d); enable(d)
	d.set_control({"targetVelocity": 1000}); run_d(d, 1)
	d.inject_fault(VirtualDrive.FAULT_DRIVE_FAULT)
	eq(d.state, Cia402.FAULT); eq(d.outputs()["statusWord"] & 0x004f, 0x0008)
	ok(d.outputs()["errorCode"] != 0, "erro 603F"); run_d(d, 1)
	eq(d.outputs()["velocityActual"], 0)
	d.set_control({"controlWord": Cia402.CMD_SHUTDOWN}); d.step(DT)
	eq(d.state, Cia402.FAULT, "sem reset a falha permanece")
	d.set_control({"controlWord": Cia402.CMD_FAULT_RESET}); d.step(DT)
	eq(d.state, Cia402.SWITCH_ON_DISABLED); eq(d.outputs()["statusWord"], 0x0250); eq(d.outputs()["errorCode"], 0)

func t_vd_reset_mantido_sem_borda() -> void:
	var d := tracao(); boot(d)
	d.set_control({"controlWord": Cia402.CMD_FAULT_RESET}); d.step(DT)
	d.inject_fault(VirtualDrive.FAULT_DRIVE_FAULT); d.step(DT); d.step(DT)
	eq(d.state, Cia402.FAULT)

func t_vd_nao_habilita() -> void:
	var d := tracao(); boot(d)
	d.inject_fault(VirtualDrive.FAULT_WONT_ENABLE); enable(d)
	eq(d.state, Cia402.SWITCHED_ON)
	d.set_control({"targetVelocity": 500}); run_d(d, 1)
	eq(d.outputs()["velocityActual"], 0)
	d.clear_conditions(); d.step(DT)
	eq(d.state, Cia402.OPERATION_ENABLED)

func t_vd_sem_resposta() -> void:
	var d := tracao(); boot(d); enable(d)
	d.set_control({"targetVelocity": 500}); run_d(d, 1)
	d.inject_fault(VirtualDrive.FAULT_NO_RESPONSE)
	eq(d.outputs()["online"], false); eq(d.set_control({"targetVelocity": 0}), false)
	run_d(d, 1); eq(d.outputs()["velocityActual"], 500, "segue o ultimo alvo")
	d.clear_conditions(); eq(d.set_control({"targetVelocity": 0}), true)

func t_vd_rampas_configuraveis() -> void:
	var d := VirtualDrive.new(DriveConfig.make("traction", {"accel": 100.0})); boot(d); enable(d)
	d.set_control({"targetVelocity": 1000}); run_d(d, 1)
	perto(d.outputs()["velocityActual"], 100, 1)
	d.update_config({"accel": 5000.0}); run_d(d, 0.2)
	ok(d.outputs()["velocityActual"] > 900, "rampa nova")

func t_vd_inercia_sem_energia() -> void:
	var d := tracao(); boot(d); enable(d)
	d.set_control({"targetVelocity": 1000}); run_d(d, 1)
	d.set_control({"controlWord": Cia402.CMD_DISABLE_VOLTAGE}); run_d(d, 0.5)
	var v: int = d.outputs()["velocityActual"]
	ok(v > 0 and v < 1000, "v=%d" % v)

func t_vd_reset_drive() -> void:
	var d := tracao(); boot(d); enable(d)
	d.set_control({"targetVelocity": 500}); run_d(d, 1)
	d.reset()
	eq(d.state, Cia402.NOT_READY); eq(d.outputs()["positionActual"], 0)

# ================= amr =================
func amr_enable_all(a: AmrSim) -> void:
	a.step(DT)
	for cw in [Cia402.CMD_SHUTDOWN, Cia402.CMD_SWITCH_ON, Cia402.CMD_ENABLE_OPERATION]:
		for d in a.drives.values(): d.set_control({"controlWord": cw})
		a.step(DT)
func amr_run(a: AmrSim, s: float) -> void:
	for i in roundi(s / DT): a.step(DT)
func amr_drive(a: AmrSim, r1: float, r2 := NAN) -> void:
	a.drives["TL1"].set_control({"targetVelocity": r1})
	a.drives["TL3"].set_control({"targetVelocity": r1 if is_nan(r2) else r2})
func counts(a: AmrSim, deg: float) -> int: return roundi(deg * a.config["steeringCountsPerDeg"])
func amr_steer(a: AmrSim, d1: float, d2 := NAN) -> void:
	a.drives["TL2"].set_control({"targetPosition": counts(a, d1)})
	a.drives["TL4"].set_control({"targetPosition": counts(a, d1 if is_nan(d2) else d2)})

func t_amr_quatro_drives() -> void:
	var a := AmrSim.new()
	eq(a.drives.keys(), ["TL1", "TL2", "TL3", "TL4"])
	eq(a.drives["TL1"].config["id"], "traction"); eq(a.drives["TL3"].config["id"], "traction")
	eq(a.drives["TL2"].config["id"], "steering"); eq(a.drives["TL4"].config["id"], "steering")

func t_amr_sem_habilitar() -> void:
	var a := AmrSim.new(); a.step(DT); amr_drive(a, 1000); amr_run(a, 2)
	eq(a.pose["x"], 0.0)

func t_amr_reta() -> void:
	var a := AmrSim.new(); amr_enable_all(a); amr_drive(a, 2700); amr_run(a, 4)
	var v: float = (2700.0 / a.config["tractionGearRatio"]) * PI * a.config["wheelDiameterM"] / 60.0
	perto(a.velocity["vx"], v, 1e-3, "vx")
	ok(a.pose["x"] > 1.5 and absf(a.pose["y"]) < 1e-9 and absf(a.pose["theta"]) < 1e-9, "pose reta")
	ok(a.slip < 1e-6, "arraste")

func t_amr_re() -> void:
	var a := AmrSim.new(); amr_enable_all(a); amr_drive(a, -600); amr_run(a, 2)
	ok(a.pose["x"] < 0.0, "re")

func t_amr_caranguejo() -> void:
	var a := AmrSim.new(); amr_enable_all(a); amr_steer(a, 30); amr_run(a, 5); amr_drive(a, 600); amr_run(a, 4)
	ok(absf(a.steer_angle_deg(0) - 30.0) < 0.1 and absf(a.steer_angle_deg(1) - 30.0) < 0.1, "angulos")
	ok(absf(a.pose["theta"]) < 1e-9, "sem girar")
	var ang := atan2(a.velocity["vy"], a.velocity["vx"])
	ok(absf(ang - PI / 6.0) < 1e-3, "angulo de deslocamento %s" % ang)
	ok(a.slip < 1e-6, "arraste")

func t_amr_angulos_opostos() -> void:
	var a := AmrSim.new(); amr_enable_all(a); amr_steer(a, 30, -30); amr_run(a, 6); amr_drive(a, 600); amr_run(a, 2)
	var v := a.wheel_speed_mps(0)
	var esperado: float = (2.0 * v * sin(PI / 6.0)) / a.config["moduleSpacingM"]
	perto(a.velocity["omega"], esperado, 1e-3, "omega")
	ok(absf(a.velocity["vy"]) < 1e-9, "vy"); ok(a.slip < 1e-6, "arraste")

func t_amr_so_modulo1_esterca() -> void:
	var a := AmrSim.new(); amr_enable_all(a); amr_steer(a, 20, 0); amr_run(a, 5); amr_drive(a, 600); amr_run(a, 2)
	ok(a.velocity["omega"] > 0.0 and a.pose["y"] > 0.0, "curva de triciclo")

func t_amr_falha_um_drive() -> void:
	var a := AmrSim.new(); amr_enable_all(a); amr_drive(a, 2700); amr_run(a, 2)
	a.drives["TL3"].inject_fault(VirtualDrive.FAULT_DRIVE_FAULT); amr_run(a, 2)
	ok(a.slip > 0.1, "arraste=%s" % a.slip)
	ok(a.wheel_speed_mps(1) == 0.0 and a.wheel_speed_mps(0) > 0.5, "velocidades")

func t_amr_falha_dois_drives() -> void:
	var a := AmrSim.new(); amr_enable_all(a); amr_drive(a, 600); amr_run(a, 2)
	a.drives["TL1"].inject_fault(VirtualDrive.FAULT_DRIVE_FAULT); a.drives["TL3"].inject_fault(VirtualDrive.FAULT_DRIVE_FAULT)
	amr_run(a, 2)
	var x: float = a.pose["x"]; amr_run(a, 1)
	eq(a.pose["x"], x)

func t_amr_reset() -> void:
	var a := AmrSim.new(); amr_enable_all(a); amr_drive(a, 600); amr_run(a, 2); a.reset()
	eq(a.pose["x"], 0.0)
	for d in a.drives.values(): eq(d.outputs()["velocityActual"], 0)

# ================= pdo =================
func t_pdo_cob_id() -> void:
	eq(Pdo.cob_id("RPDO1", 2), 0x202); eq(Pdo.cob_id("TPDO1", 2), 0x182); eq(Pdo.cob_id("RPDO3", 4), 0x404)

func t_pdo_little_endian() -> void:
	eq(Pdo.encode_rpdo("RPDO1", {"controlWord": 0x000f}), [0x0f, 0x00])
	eq(Pdo.encode_rpdo("RPDO3", {"controlWord": 0x000f, "targetVelocity": 1000}), [0x0f, 0x00, 0xe8, 0x03, 0x00, 0x00])
	eq(Pdo.encode_rpdo("RPDO2", {"controlWord": 0x001f, "targetPosition": -1}), [0x1f, 0x00, 0xff, 0xff, 0xff, 0xff])

func t_pdo_ida_e_volta() -> void:
	var v := {"controlWord": 0x0006, "targetPosition": -123456}
	eq(Pdo.decode_rpdo("RPDO2", Pdo.encode_rpdo("RPDO2", v)), v)

func t_pdo_tpdos() -> void:
	var d := tracao(); d.step(0.01)
	var t := Pdo.build_tpdos(d.outputs())
	eq(t["TPDO1"], [0x50, 0x02]); eq(t["TPDO4"].size(), 8)
	d.inject_fault(VirtualDrive.FAULT_NO_RESPONSE)
	ok(Pdo.build_tpdos(d.outputs()).is_empty(), "offline = nada")

func t_pdo_aplicar() -> void:
	var d := tracao(); d.step(0.01)
	Pdo.apply_rpdo(d, "RPDO1", [0x06, 0x00]); d.step(0.01)
	eq(d.outputs()["statusWord"], 0x0231)

# ================= painel (textos e limites) =================
func t_painel_textos() -> void:
	ok(PainelTexto.describe_drive(0, 0)["acao"].contains("Ligar"), "parado manda ligar")
	eq(PainelTexto.describe_drive(0, 0)["nivel"], "warn"); eq(PainelTexto.describe_drive(40, 0)["nivel"], "ok")
	for e in [1, 2, 3, 4, 5]:
		var d := PainelTexto.describe_drive(90, e)
		eq(d["nivel"], "bad"); ok(d["acao"].contains("Reconhecer falha"), "acao"); ok(d["texto"].contains("erro %d" % e), "texto")
	eq(PainelTexto.describe_drive(20, 0)["texto"], "Ligando…"); eq(PainelTexto.describe_drive(77, 0)["nivel"], "bad")

func t_painel_limites_funcoes() -> void:
	eq(PainelTexto.limitar(9999, -PainelTexto.RPM_MAX, PainelTexto.RPM_MAX), 2130.0)
	eq(PainelTexto.limitar(-999, -PainelTexto.ANGULO_MAX, PainelTexto.ANGULO_MAX), -90.0)
	eq(PainelTexto.limitar("abc", -5, 5), 0.0)
	ok(PainelTexto.FUNCAO_TL[2].contains("direção dianteira"), "TL2"); ok(PainelTexto.FUNCAO_TL[3].contains("tração traseira"), "TL3")

func t_painel_erro6() -> void:
	var d := PainelTexto.describe_drive(90, 6)
	ok(d["texto"].contains("Fim de curso"), "texto"); ok(d["acao"].contains("Reconhecer falha"), "acao")

func t_painel_status_geral() -> void:
	var t := func(a: int, b: int, c: int, d: int) -> Array:
		var r: Array = []
		for e in [a, b, c, d]: r.append({"estado": e, "erro": 6 if e == 90 else 0})
		return r
	eq(PainelTexto.status_geral(t.call(40, 40, 40, 40))["texto"], "Operacional")
	ok(PainelTexto.status_geral(t.call(40, 90, 40, 40))["texto"].contains("fim de curso"), "falha")
	eq(PainelTexto.status_geral(t.call(0, 0, 0, 0))["texto"], "Parado")
	eq(PainelTexto.status_geral(null, ["OPERATION_ENABLED", "FAULT"])["texto"], "Falha")

# ================= amr-map (partes sem rede) =================
func t_map_saida_16b() -> void:
	var b := AmrMap.pack_outputs({"controlWord": 0x000f, "targetVelocityPps": -1000, "mode": 3, "profileAccel": 5000, "profileDecel": 6000})
	eq(b.size(), 16); eq(b.slice(0, 2), [0x0f, 0x00]); eq(b.slice(2, 6), [0x18, 0xfc, 0xff, 0xff])
	eq(b[6], 3); eq(b[7], 3)
	var q: Array = BytesUtil.zeros(16) + b + BytesUtil.zeros(32)
	var p := AmrMap.parse_outputs(q, 1)
	eq([p["controlWord"], p["targetVelocityPps"], p["mode"], p["modeCopy"], p["profileAccel"], p["profileDecel"]], [0x0f, -1000, 3, 3, 5000, 6000])

func t_map_entrada_12b() -> void:
	var a := AmrSim.new(); var d: VirtualDrive = a.drives["TL1"]
	d.velocity = 600.0
	var b := AmrMap.pack_inputs(d)
	eq(b.size(), 12); eq(b[0] | (b[1] << 8), d.status_word())
	eq(BytesUtil.i32(b, 2), 100000)
	d.faults["no_response"] = true
	eq(AmrMap.pack_inputs(d), BytesUtil.zeros(12))

func t_map_aplicar() -> void:
	var a := AmrSim.new(); var d: VirtualDrive = a.drives["TL3"]; d.step(0.01)
	for cw in [0x06, 0x07, 0x0f]:
		AmrMap.apply_outputs(d, {"controlWord": cw, "targetVelocityPps": 50000, "mode": 3, "profileAccel": 0, "profileDecel": 0})
		d.step(0.01)
	eq(d.status_word() & 0x6f, 0x27); eq(d.target_velocity, 300)

func t_map_encoder() -> void:
	eq(AmrMap.encoder_raw(0), 0); eq(AmrMap.encoder_raw(90), 4096); eq(AmrMap.encoder_raw(-90), 65536 - 4096)
	ok(absf(AmrMap.encoder_angle(AmrMap.encoder_raw(37.5)) - 37.5) < 0.03, "ida e volta")
	eq(AmrMap.encoder_raw(5000), 32768); eq(AmrMap.encoder_raw(-5000), 32768)
	eq(AmrMap.pack_encoders(90, -90), [0x00, 0x10, 0, 0, 0x00, 0xF0, 0, 0])

func t_map_fins_de_curso() -> void:
	eq(AmrMap.limit_switches(0, 0), 15)
	eq(AmrMap.limit_switches(-90, 90), 15)
	eq(AmrMap.limit_switches(92.5, 0), 14)
	eq(AmrMap.limit_switches(-92.5, 0), 13)
	eq(AmrMap.limit_switches(0, 92.5), 11)
	eq(AmrMap.limit_switches(0, -92.5), 7)
	eq(AmrMap.limit_switches(-95, -95), 5)

# ---------- aba Energia (simulada) ----------
func t_energia_json_valido() -> void:
	var db := EnergiaSim.carregar()
	ok(not db.is_empty(), "dados/energia.json carrega")
	var vistos := {}
	for c in db.get("componentes", []):
		ok(not vistos.has(c["id"]), "id unico: " + c["id"])
		vistos[c["id"]] = true
		ok(EnergiaSim.TAGS.has(c["tag"]), "tag conhecida: " + c["tag"])
		for campo in c["campos"]:
			ok(Componentes.STATUS.has(campo["status"]), "status valido em " + c["id"])
			if campo["status"] == "nao_identificado":
				ok(campo["valor"] == "não identificado" or String(campo["valor"]).begins_with("não identificado"), "ausente = não identificado em " + c["id"])
			ok(String(campo.get("origem", "")) != "", "origem preenchida em " + c["id"])
	ok(vistos.size() == EnergiaSim.TAGS.size(), "um componente por tag de energia")

func t_energia_cadeia() -> void:
	var s := EnergiaSim.new()
	var c := s.calc()
	ok(c["qa"] and c["o"] and c["v"] and c["pw"], "tudo energizado por padrao")
	ok(not c["ch"], "QA7 aberto: sem carga")
	s.definir("FC4", "trip")
	c = s.calc()
	ok(c["pw"] and not c["a"] and not c["v"] and not c["qa"], "FC4 desarmado corta a fonte e o 24 V")
	ok(not s.entradas()[0][2], "sem 24 V o PLC le 0")
	s.restaurar()
	s.soc = 0
	ok(not s.calc()["bat"], "bateria 0 % sem tensao")

func t_energia_carga_e_entradas() -> void:
	var s := EnergiaSim.new()
	s.definir("QA7", "ok")
	ok(s.calc()["ch"], "FC1 e QA7 fechados carregam")
	ok(s.entradas()[3][2] and s.entradas()[0][2], "retornos I2.5 e I1.4 em 1")
	s.definir("FC1", "open")
	ok(not s.calc()["ch"] and not s.entradas()[0][2], "FC1 aberto: sem carga e I1.4 = 0")

func t_energia_chave_sf3() -> void:
	var s := EnergiaSim.new()
	s.definir("QA7", "ok")
	s.sf3 = "off"
	var c := s.calc()
	ok(c["o"] and not c["qa"] and not c["q7"] and not c["ch"], "SF3 em OFF: QA4 e QA7 abrem, hibernacao continua")
	s.sf3 = "auto"
	c = s.calc()
	ok(c["qa"] and c["aut"] and not c["man"], "SF3 em AUTO")

func t_energia_folhas() -> void:
	var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/folhas_energia.json"))
	var c := EnergiaSim.new().calc()
	for f in r["folhas"]:
		for v in f["vivos"]:
			ok(c.has(v["c"]), "condicao conhecida em %s: %s" % [f["id"], v["c"]])
		for p in f["pecas"]:
			ok(p["tag"] == "SF3" or EnergiaSim.TAGS.has(p["tag"]), "tag conhecida na folha: " + p["tag"])

func t_energia_setores() -> void:
	var ids := {}
	var c := EnergiaSim.new().calc()
	for i in UnifilarEnergia.ITENS:
		ok(not ids.has(i["id"]), "item unico: " + i["id"])
		ids[i["id"]] = true
		ok(UnifilarEnergia.XD.has(i["xd"]), "borne conhecida: " + i["id"])
		ok(i["qtd"] > 0 and String(i["pag"]) != "" and String(i["borne"]) != "", "item com origem: " + i["id"])
	for x in UnifilarEnergia.XD:
		ok(c.has(UnifilarEnergia.XD[x]["chave"]), "chave de tensao existe: " + x)
	var u := UnifilarEnergia.new()
	u.sim = EnergiaSim.new()
	for st in UnifilarEnergia.SETORES:
		u.abrir(st[0])
		ok(u.setor == st[0] and (st[0] == "geral" or u.trechos.size() > 0), "setor abre: " + st[0])
	u.free()

func t_elevacao_can2() -> void:
	var e := ElevacaoSim.new()
	ok(e.drives.size() == 4 and ElevacaoSim.CANTOS.size() == 4, "4 drives TL5 a TL8")
	e.habilitar_todos(true)
	for i in 200: e.step(0.02)
	for i in 4: eq(e.drives[i].state, Cia402.OPERATION_ENABLED)
	ok(e.freio_aberto(0), "freio abre com o drive habilitado (regra do ESA)")
	e.mover(600.0)
	for i in 100: e.step(0.02)
	ok(e.altura[0] > 1.0, "sobe")
	var h1: float = e.altura[1]
	e.disjuntor[1] = false
	for i in 50: e.step(0.02)
	ok(absf(e.altura[1] - h1) < 0.01 and e.altura[0] > h1, "disjuntor aberto para so aquele canto")
	e.sto_ok[2] = false
	for i in 5: e.step(0.02)
	ok(not e.freio_aberto(2), "STO fecha o freio")
	e.disjuntor[1] = true
	e.sto_ok[2] = true
	e.habilitar_todos(true)
	e.referenciar()
	for i in 3000: e.step(0.02)
	ok(e.referenciado and e.todos_baixo(), "referenciar leva os 4 ate o fim de curso baixo")
	e.ir_para(30.0)
	for i in 2000: e.step(0.02)
	ok(absf(e.altura[0] - 30.0) < 3.0, "vai ate a altura alvo")

func t_elevacao_plc() -> void:
	var e := ElevacaoSim.new()
	e.modo_plc = true
	ok(ElevacaoSim.CURSO_MM == 161.0, "curso 161 mm (Parameters: 168 - 7)")
	# saidas do PLC: TL5..TL8 com ControlWord 0x000F e 6000 pps (= 36 rpm), modo 3, big-endian (ordem S7)
	var q := PackedByteArray()
	q.resize(64)
	for i in 4:
		var o := i * 16
		q[o + 1] = 0x0F
		var v := 6000
		q[o + 2] = (v >> 24) & 0xff; q[o + 3] = (v >> 16) & 0xff; q[o + 4] = (v >> 8) & 0xff; q[o + 5] = v & 0xff
		q[o + 6] = 3
	e.aplicar_saidas_plc(q)
	ok(e.plc_recebido and e.plc_cw[2] == 0x000F and e.plc_pps[3] == 6000, "decodifica saidas %QB3000..3063")
	e.altura = [80.0, 80.0, 80.0, 80.0]
	for cwv in [0x06, 0x07, 0x0F]:   # partida CiA 402 feita pelo PLC
		for i in 4: q[i * 16 + 1] = cwv
		e.aplicar_saidas_plc(q)
		for i in 50: e.step(0.02)
	for i in 400: e.step(0.02)
	for i in 4: eq(e.drives[i].state, Cia402.OPERATION_ENABLED)
	ok(e.altura[1] > 80.0 and e.altura[0] < 80.0, "FR sobe e FL (inversao) desce com velocidade positiva")
	e.mover(600.0)
	ok(e.aviso.begins_with("Comando local ignorado"), "comando local ignorado no modo PLC")
	var b := e.montar_entradas_plc()
	ok(b.size() == 68 and b[67] > 0, "entradas %IB3000..3067 (68 B) com contador de vida")
	# encoder: inverso do sys - EncoderTZBOT (CenterMode, 12 bits x 1200 voltas, -175..175, preset 78)
	e.altura = [0.0, 0.0, 0.0, 0.0]
	var total := 4096 * 1200
	var raw := e.encoder_raw(1)
	var signed := raw - total if raw >= total / 2 else raw
	var n := (float(signed) + total / 2.0) / total
	ok(absf((-175.0 + n * 350.0 + 78.0) - 7.0) < 0.01, "encoder FR: escalado = posicao minima 7,0")
	var rawi := e.encoder_raw(0)
	var signi := rawi - total if rawi >= total / 2 else rawi
	var ni := 1.0 - (float(signi) + total / 2.0) / total
	ok(absf((-175.0 + ni * 350.0 + 78.0) - 7.0) < 0.01, "encoder FL invertido: escalado = 7,0")

func t_energia_faixas() -> void:
	var s := EnergiaSim.new()
	for p in [[100, "Cheio"], [75, "Cheio"], [74, "Normal"], [50, "Normal"], [49, "Baixo"], [30, "Baixo"], [29, "Crítico"]]:
		s.soc = p[0]
		eq(s.faixa(), p[1])

func t_energia_exercicio() -> void:
	var s := EnergiaSim.new()
	for i in EnergiaSim.DEFEITOS.size():
		var tag := s.iniciar_aula(i)
		eq(tag, EnergiaSim.DEFEITOS[i])
		ok(not s.calc()["qa"], "defeito em %s tira o 24 V de entradas" % tag)
		ok(not s.responder("GB1"), "peca errada nao acerta")
		var m := s.medir(tag)
		ok(m.size() >= 1 and m[0][1] == (m.size() == 1) or m.size() == 2, "medicao devolve entrada/saida em " + tag)
		if m.size() == 2:
			ok(m[0][1] and not m[1][1], "defeito: entrada com tensao e saida sem em " + tag)
		ok(s.responder(tag) and s.aula == "", "acertou " + tag)

# ---------- abas de sistema (SistemaSim) ----------
func _sist(nome: String) -> SistemaSim:
	return SistemaSim.new("res://dados/%s.json" % nome)

func _valida_sistema(nome: String, n_comp: int) -> void:
	var s := _sist(nome)
	ok(not s.db.is_empty(), "dados/%s.json carrega" % nome)
	var vistos := {}
	for c in s.comps():
		ok(not vistos.has(c["id"]) and not vistos.has(c["tag"]), "id e tag unicos: " + c["id"])
		vistos[c["id"]] = true
		vistos[c["tag"]] = true
		for campo in c["campos"]:
			ok(Componentes.STATUS.has(campo["status"]), "status valido em " + c["id"])
			ok(String(campo.get("origem", "")) != "", "origem preenchida em " + c["id"])
			if campo["status"] == "nao_identificado":
				ok(String(campo["valor"]).begins_with("não identificado"), "ausente = não identificado em " + c["id"])
	for f in s.db.get("fios", []):
		for t in f["quando"]:
			if t is String:
				ok(not s.por_tag(String(t).trim_prefix("!")).is_empty(), "fio cita tag existente " + String(t))
	for d in s.defeitos():
		ok(not s.por_tag(d["tag"]).is_empty() and s.db["medicao"].has(d["tag"]), "defeito com medicao: " + d["tag"])
	ok(s.comps().size() == n_comp, "%d componentes em %s" % [n_comp, nome])
	ok(String(s.db.get("aviso", "")) != "", "aviso presente em " + nome)

func t_sistema_seguranca_json() -> void:
	_valida_sistema("seguranca", 16)
	ok(String(_sist("seguranca").db["aviso"]).contains("não certifica"), "aviso didatico de seguranca")

func t_sistema_seguranca_regras() -> void:
	var s := _sist("seguranca")
	for i in 8:
		eq(s.est("STO_TL%d" % (i + 1)), "ok")
	s.definir("FN1", "trip")
	for i in 8:
		eq(s.est("STO_TL%d" % (i + 1)), "open")
	ok(s.alarmes().size() >= 1, "alarme de emergencia")
	s.restaurar()
	s.definir("FQ1", "trip")
	eq(s.est("STO_TL1"), "open")
	eq(s.est("STO_TL5"), "ok")
	s.definir("SF6", "open")
	eq(s.est("STO_TL1"), "ok")
	s.restaurar()
	s.definir("KF020", "trip")
	eq(s.est("STO_TL8"), "open")
	var cmd: Array = s.tabela("comanda")
	ok(not cmd[0][2], "Q5010.0 em 0 com F-DQ em falha")

func t_sistema_seguranca_exercicio() -> void:
	var s := _sist("seguranca")
	for i in s.defeitos().size():
		var tag := s.iniciar_aula(i)
		ok(s.est("STO_TL1") == "open", "defeito %s tira o STO" % tag)
		var m := s.medir(tag)
		ok(not m.is_empty() and not m[m.size() - 1][1], "saida ausente no defeito " + tag)
		ok(not s.responder("FN1" if tag != "FN1" else "FN2"), "peca errada nao acerta")
		ok(s.responder(tag), "acertou " + tag)

func t_sistema_elevacao_json() -> void:
	_valida_sistema("elevacao", 31)

func t_sistema_elevacao_regras() -> void:
	var s := _sist("elevacao")
	for m in ["MA3", "MA4", "MA5", "MA6"]:
		eq(s.est(m), "open")
	s.definir("SUBIR", "ok")
	for m in ["MA3", "MA4", "MA5", "MA6"]:
		eq(s.est(m), "ok")
	ok(s.alarmes().is_empty(), "sem alarme com tudo ok")
	s.definir("FC12", "trip")
	eq(s.est("MA4"), "open")
	eq(s.est("MA3"), "ok")
	var al := " ".join(s.alarmes())
	ok(al.contains("FC12") and al.contains("sincronismo"), "alarme de disjuntor e de sincronismo")
	s.restaurar()
	s.definir("SUBIR", "ok")
	s.definir("BG13", "open")
	eq(s.est("MA5"), "open")
	s.definir("SUBIR", "open")
	s.definir("DESCER", "ok")
	eq(s.est("MA5"), "ok")

func t_sistema_elevacao_exercicio() -> void:
	var s := _sist("elevacao")
	ok(s.defeitos().size() == 16, "16 defeitos possiveis")
	for i in s.defeitos().size():
		var tag := s.iniciar_aula(i)
		var parados := 0
		for m in ["MA3", "MA4", "MA5", "MA6"]:
			if s.est(m) != "ok":
				parados += 1
		eq(parados, 1)
		var m2 := s.medir(tag)
		ok(not m2.is_empty() and not m2[m2.size() - 1][1], "saida ausente no defeito " + tag)
		ok(s.responder(tag), "acertou " + tag)

func t_icones() -> void:
	for n in ["bateria", "botao", "botao_emergencia", "clp", "contator", "disjuntor", "drive", "fonte", "motor", "scanner", "seccionadora", "seletora", "sensor", "sinaleiro"]:
		ok(Icones.textura(n, 32) != null, "icone carrega: " + n)
	for sist in ["seguranca", "elevacao"]:
		for c in _sist(sist).comps():
			ok(Icones.da(c, 32) != null, "icone para " + c["tag"])
	var db: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dados/energia.json"))
	for c in db["componentes"]:
		ok(Icones.da(c, 32) != null, "icone para " + c["tag"])

# ---------- bateria virtual (BMS) ----------
func t_bateria_virtual_bytes() -> void:
	var bv := BateriaVirtual.new()
	bv.soc = 73.4
	bv.corrente = -12.3
	bv.temp_c = 31.0
	bv.carregador = true
	var e := bv.montar_entradas()
	eq(e.size(), 81)
	eq(e[0], 0)
	var d := BateriaVirtual.decodificar(e)
	ok(absf(d["soc_pct"] - 73.4) < 0.11, "SOC ida e volta")
	ok(absf(d["corrente_a"] - (-12.3)) < 0.11, "corrente com deslocamento 30000")
	ok(absf(d["tensao_v"] - bv.tensao()) < 0.11, "tensao 0,1 V/bit")
	eq(d["temp_c"], 31)
	eq(d["estado"], 1)
	ok(d["carregador"] and not d["carga"], "carregador detectado")
	ok(absi(d["cap_restante_mah"] - roundi(105000.0 * 73.4 / 100.0)) <= 1, "capacidade em mAh")
	ok(not d["ha_falha"], "sem falha")

func t_bateria_virtual_falhas_e_saidas() -> void:
	var bv := BateriaVirtual.new()
	bv.corrente = 20.0
	eq(bv.estado_texto(), "descarregando")
	bv.definir_falha("tensao", 0x04)
	ok(bv.falha_ativa(), "falha ativa")
	var e := bv.montar_entradas()
	eq(e[1 + BateriaVirtual.O_FALHAS], 0x04)
	ok(BateriaVirtual.decodificar(e)["ha_falha"], "falha decodificada")
	bv.interpretar_saidas(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9]))
	eq(bv.saida_bruta.size(), 8)
	eq(bv.saida_bruta[7], 8)
