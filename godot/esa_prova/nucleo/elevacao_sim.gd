class_name ElevacaoSim
extends RefCounted
# Elevacao do AMR: 4 drives MOONS MBDV-53SAC (TL5 a TL8) no CAN 2, modulo CM CAN -KF001.71. SOMENTE SIMULADA.
# CONFIRMADO (docs/03, 06, 10): drives, disjuntores FC10/FC12/FC13/FC14, freios QA12 a QA15 (so o retorno), STO, BG11 a BG14 (posicao inicial),
#   BG15 a BG18 (fim de curso baixo), enderecos %Q/%I 3000 em diante.
# HIPOTESE: qual encoder (BS2, BS3, BS5, BS6), freio e sensor pertence a qual canto (ordem dos enderecos); polaridade dos sensores;
#   regra do freio (abre com o drive habilitado); comando do freio nao identificado.
# ESTIMADO (decisao do ESA): curso, mm por volta, contagens do encoder.

const CURSO_MM := 120.0        # ESTIMADO
const MM_POR_VOLTA := 0.5      # ESTIMADO (motor -> fuso, com reducao)
const CONTAGENS_VOLTA := 10000.0   # ESTIMADO (igual aos demais drives do simulador)
const SENSOR_INICIAL_MM := 2.0     # ESTIMADO; polaridade nao identificada

# [drive, canto, disjuntor, freio, sensor posicao inicial, sensor fim de curso baixo, encoder, motor, %Q, %I]
const CANTOS := [
	{"tl": "TL5", "canto": "diant. esq.", "fc": "FC10", "qa": "QA12", "bg_i": "BG11", "bg_b": "BG15", "bs": "BS2", "ma": "MA3", "q": "%Q3000.0", "i": "%I3000.0", "enc": "%ID3048"},
	{"tl": "TL6", "canto": "diant. dir.", "fc": "FC12", "qa": "QA13", "bg_i": "BG12", "bg_b": "BG16", "bs": "BS3", "ma": "MA4", "q": "%Q3016.0", "i": "%I3012.0", "enc": "%ID3052"},
	{"tl": "TL7", "canto": "tras. esq.", "fc": "FC13", "qa": "QA14", "bg_i": "BG13", "bg_b": "BG17", "bs": "BS5", "ma": "MA5", "q": "%Q3032.0", "i": "%I3024.0", "enc": "%ID3056"},
	{"tl": "TL8", "canto": "tras. dir.", "fc": "FC14", "qa": "QA15", "bg_i": "BG14", "bg_b": "BG18", "bs": "BS6", "ma": "MA6", "q": "%Q3048.0", "i": "%I3036.0", "enc": "%ID3060"},
]
const STATE_ORDER := [Cia402.SWITCH_ON_DISABLED, Cia402.READY_TO_SWITCH_ON, Cia402.SWITCHED_ON]

var drives: Array = []          # VirtualDrive por canto
var altura: Array = [0.0, 0.0, 0.0, 0.0]   # mm, ESTIMADO
var disjuntor: Array = [true, true, true, true]
var sto_ok: Array = [true, true, true, true]
var quer_habilitar: Array = [false, false, false, false]
var alvo_rpm := 0.0
var vel_cmd := 600.0          # rpm usado por Subir, Descer, Ir para altura e Referenciar
var alvo_mm := -1.0           # >= 0: vai ate essa altura
var referenciando := false
var referenciado := false
var corrente: Array = [0.0, 0.0, 0.0, 0.0]   # A, SIMULADA e ESTIMADA (a corrente real nao e simulada pelo ESA)
var aviso := ""

func _init() -> void:
	for i in 4:
		drives.append(VirtualDrive.new(DriveConfig.make("lift"), 5 + i, CANTOS[i]["tl"]))   # no CANopen PROVISORIO
	reset()

func reset() -> void:
	for i in 4:
		drives[i].reset()
		altura[i] = 0.0
		disjuntor[i] = true
		sto_ok[i] = true
		quer_habilitar[i] = false
	alvo_rpm = 0.0
	alvo_mm = -1.0
	referenciando = false
	referenciado = false
	corrente = [0.0, 0.0, 0.0, 0.0]
	aviso = ""

func habilitar_todos(v: bool) -> void:
	for i in 4:
		quer_habilitar[i] = v
	if not v:
		alvo_rpm = 0.0

func mover(rpm: float) -> void:
	alvo_rpm = rpm
	alvo_mm = -1.0
	referenciando = false

func ir_para(mm: float) -> void:
	alvo_rpm = 0.0
	alvo_mm = clampf(mm, 0.0, CURSO_MM)
	referenciando = false

func referenciar() -> void:
	alvo_rpm = 0.0
	referenciando = true
	alvo_mm = -1.0

func injetar_falha(i: int) -> void:
	drives[i].inject_fault(VirtualDrive.FAULT_DRIVE_FAULT)

func todos_baixo() -> bool:
	for i in 4:
		if not sensor_baixo(i):
			return false
	return true

func freio_aberto(i: int) -> bool:
	return disjuntor[i] and sto_ok[i] and drives[i].state == Cia402.OPERATION_ENABLED

func sensor_inicial(i: int) -> bool:
	return altura[i] <= SENSOR_INICIAL_MM

func sensor_baixo(i: int) -> bool:
	return altura[i] <= 0.0

func contagens(i: int) -> int:
	return roundi(altura[i] / MM_POR_VOLTA * CONTAGENS_VOLTA)

func inclinacao_mm() -> float:
	var mx: float = altura.max()
	var mn: float = altura.min()
	return mx - mn

func _controle(i: int) -> int:
	var d: VirtualDrive = drives[i]
	if not quer_habilitar[i] or not sto_ok[i]:
		return 0x0000
	match d.state:
		Cia402.FAULT: return Cia402.CMD_FAULT_RESET
		Cia402.SWITCH_ON_DISABLED, Cia402.NOT_READY: return Cia402.CMD_SHUTDOWN
		Cia402.READY_TO_SWITCH_ON: return Cia402.CMD_SWITCH_ON
		_: return Cia402.CMD_ENABLE_OPERATION

func _rpm_comandado() -> float:
	if referenciando:
		if todos_baixo():
			referenciando = false
			referenciado = true
			return 0.0
		return -vel_cmd
	if alvo_mm >= 0.0:
		var media: float = (altura[0] + altura[1] + altura[2] + altura[3]) * 0.25
		if absf(alvo_mm - media) < 0.5:
			alvo_mm = -1.0
			return 0.0
		return vel_cmd if alvo_mm > media else -vel_cmd
	return alvo_rpm

func step(dt: float) -> void:
	aviso = ""
	var comando := _rpm_comandado()
	for i in 4:
		var d: VirtualDrive = drives[i]
		d.faults["no_response"] = not disjuntor[i]
		var rpm := comando
		var h: float = altura[i]
		if (rpm > 0.0 and h >= CURSO_MM) or (rpm < 0.0 and h <= 0.0):
			rpm = 0.0
			aviso = "Limite de curso (estimado) atingido em %s." % CANTOS[i]["tl"]
		d.set_control({"controlWord": _controle(i), "modeOfOperation": Cia402.MODE_PROFILE_VELOCITY, "targetVelocity": int(rpm)})
		d.step(dt)
		if freio_aberto(i):
			altura[i] = clampf(h + d.velocity * MM_POR_VOLTA / 60.0 * dt, 0.0, CURSO_MM)
		corrente[i] = 0.0 if not d.is_online() else (0.6 if d.state == Cia402.OPERATION_ENABLED else 0.1) + absf(d.velocity) / 3000.0 * 6.0 + (2.5 if d.velocity > 1.0 else 0.0)
