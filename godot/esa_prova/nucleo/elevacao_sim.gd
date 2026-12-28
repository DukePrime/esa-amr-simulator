class_name ElevacaoSim
extends RefCounted
# Elevacao do AMR: 4 drives MOONS MBDV-53SAC (TL5 a TL8) no CAN 2, modulo CM CAN -KF001.71. SOMENTE SIMULADA.
# CONFIRMADO (docs/03, 06, 10): drives, disjuntores FC10/FC12/FC13/FC14, freios QA12 a QA15 (so o retorno), STO, BG11 a BG14 (posicao inicial),
#   BG15 a BG18 (fim de curso baixo), enderecos %Q/%I 3000 em diante.
# HIPOTESE: qual encoder (BS2, BS3, BS5, BS6), freio e sensor pertence a qual canto (ordem dos enderecos); polaridade dos sensores;
#   regra do freio (abre com o drive habilitado); comando do freio nao identificado.
# CONFIRMADO no DB Parameters do AMR (membro Lift, so leitura, 27/12/2026): posicao minima 7,0 e maxima 168,0 (curso 161 mm na unidade do PLC),
#   PulsesPerRevolution 10000, Pitch 7,0 e GearRation 24,0, encoder TZBOT 12 bits x 1200 voltas, escala -175..175, preset 78,
#   InvertDirection e InvertScale nos cantos FL e RR. O sensor de home do sys - Spindle e o limite SUPERIOR (HomeSensor).
# HIPOTESE: mm por volta = Pitch / GearRation (7/24); sentido positivo do drive = subir nos cantos sem inversao; polaridade do home.
# Modo PLC (aba ligada a ponte): a elevacao so segue as saidas %QB3000..3063 do PLC e devolve estado, posicao e sensores. Nenhuma logica propria.

const CURSO_MM := 161.0        # CONFIRMADO (168 - 7), unidade do PLC
const POS_MIN_PLC := 7.0       # CONFIRMADO (Parameters, Lift.Position.MinMax.Min)
const POS_MAX_PLC := 168.0     # CONFIRMADO
const MM_POR_VOLTA := 7.0 / 24.0   # HIPOTESE: Pitch 7,0 / GearRation 24,0 (Parameters)
const CONTAGENS_VOLTA := 10000.0   # CONFIRMADO (PulsesPerRevolution)
const SENSOR_SUPERIOR_MM := 1.0    # ESTIMADO: home aciona a menos de 1 mm do topo; polaridade nao identificada
const ENC_BITS := 12
const ENC_VOLTAS := 1200
const ESC_MIN := -175.0
const ESC_MAX := 175.0
const ENC_PRESET := 78.0
const INVERTE := [true, false, false, true]   # CONFIRMADO: InvertDirection/InvertScale de FL, FR, RL, RR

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
var modo_plc := false           # true: segue o PLC (ponte); os comandos locais sao ignorados
var home_ativo_alto := false    # CONFIRMADO no codigo original (sys - Spindle net 14: contato NF em HomeSensor zera RPM>0 fora do homing): bit TRUE = livre, FALSE = no limite superior (NC)
var plc_cw: Array = [0, 0, 0, 0]
var plc_pps: Array = [0, 0, 0, 0]
var plc_modo: Array = [3, 3, 3, 3]
var plc_acc: Array = [0, 0, 0, 0]
var plc_dec: Array = [0, 0, 0, 0]
var plc_recebido := false
var _hb := 0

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
	if modo_plc:
		aviso = "Comando local ignorado: o PLC esta no comando."
		return
	for i in 4:
		quer_habilitar[i] = v
	if not v:
		alvo_rpm = 0.0

func mover(rpm: float) -> void:
	if modo_plc:
		aviso = "Comando local ignorado: o PLC esta no comando."
		return
	alvo_rpm = rpm
	alvo_mm = -1.0
	referenciando = false

func ir_para(mm: float) -> void:
	if modo_plc:
		aviso = "Comando local ignorado: o PLC esta no comando."
		return
	alvo_rpm = 0.0
	alvo_mm = clampf(mm, 0.0, CURSO_MM)
	referenciando = false

func referenciar() -> void:
	if modo_plc:
		aviso = "Comando local ignorado: o PLC esta no comando."
		return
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
	# home do sys - Spindle = limite SUPERIOR (CONFIRMADO no codigo do AMR); a posicao fisica do BG11..BG14 e a polaridade continuam hipoteses
	return altura[i] >= CURSO_MM - SENSOR_SUPERIOR_MM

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

# ---- Modo PLC: bytes em ordem S7 (big-endian), como o PLC copia o UDT direto dos %I/%Q do modulo (HIPOTESE: ordem real do CM CAN nao identificada) ----
static func _u16(b: PackedByteArray, o: int) -> int:
	return (int(b[o]) << 8) | int(b[o + 1])

static func _i32(b: PackedByteArray, o: int) -> int:
	var v := (int(b[o]) << 24) | (int(b[o + 1]) << 16) | (int(b[o + 2]) << 8) | int(b[o + 3])
	return v - 4294967296 if v >= 2147483648 else v

static func _p16(b: PackedByteArray, o: int, v: int) -> void:
	b[o] = (v >> 8) & 0xff
	b[o + 1] = v & 0xff

static func _p32(b: PackedByteArray, o: int, v: int) -> void:
	b[o] = (v >> 24) & 0xff
	b[o + 1] = (v >> 16) & 0xff
	b[o + 2] = (v >> 8) & 0xff
	b[o + 3] = v & 0xff

func aplicar_saidas_plc(q: PackedByteArray) -> void:
	# q = %QB3000..3063: 4 x 16 B (ControlWord U16, TargetVelocity I32 pps, Modo I8, Reservado I8, Acel U32, Desacel U32)
	if q.size() < 64:
		return
	for i in 4:
		var o := i * 16
		plc_cw[i] = _u16(q, o)
		plc_pps[i] = _i32(q, o + 2)
		var m := int(q[o + 6])
		plc_modo[i] = m - 256 if m > 127 else m
		plc_acc[i] = _i32(q, o + 8) & 0xFFFFFFFF
		plc_dec[i] = _i32(q, o + 12) & 0xFFFFFFFF
	plc_recebido = true

func encoder_raw(i: int) -> int:
	# inverso do sys - EncoderTZBOT (CenterMode): escalado = ESC_MIN + n x (ESC_MAX-ESC_MIN) + preset; n invertido se InvertScale
	var total := float((1 << ENC_BITS) * ENC_VOLTAS)
	var n_ef := clampf((altura[i] + POS_MIN_PLC - ENC_PRESET - ESC_MIN) / (ESC_MAX - ESC_MIN), 0.0, 1.0)
	var n := 1.0 - n_ef if INVERTE[i] else n_ef
	var s := roundi(n * total - total * 0.5)
	if s < 0:
		s += int(total)
	return clampi(s, 0, int(total) - 1)

func montar_entradas_plc() -> PackedByteArray:
	# %IB3000..3067: 4 x 12 B de drive (StatusWord, VelocityActual pps, ErrorCode, Corrente, Temperatura), 4 x U32 de encoder,
	# %IB3064 disjuntores (b0-3) e freios abertos (b4-7), %IB3065 STO ok (b0-3) e home (b4-7), %IB3066 fim baixo (b0-3), %IB3067 contador de vida.
	# Os bytes digitais 3064..3067 sao HIPOTESE do ESA (nao vem do AMR); so o home (%I3065.4..7) e lido pela chamada de teste.
	var b := PackedByteArray()
	b.resize(68)
	for i in 4:
		var d: VirtualDrive = drives[i]
		var out := d.outputs()
		var o := i * 12
		if out["online"]:
			_p16(b, o, int(out["statusWord"]))
			_p32(b, o + 2, roundi(float(out["velocityActual"]) * CONTAGENS_VOLTA / 60.0))
			_p16(b, o + 6, int(out["errorCode"]))
		_p32(b, 48 + i * 4, encoder_raw(i))
		if disjuntor[i]: b[64] |= 1 << i
		if freio_aberto(i): b[64] |= 1 << (4 + i)
		if sto_ok[i]: b[65] |= 1 << i
		if sensor_inicial(i) == home_ativo_alto: b[65] |= 1 << (4 + i)
		if sensor_baixo(i): b[66] |= 1 << i
	_hb = (_hb % 255) + 1
	b[67] = _hb
	return b

func _step_plc(dt: float) -> void:
	for i in 4:
		var d: VirtualDrive = drives[i]
		d.faults["no_response"] = not disjuntor[i]
		var cw: int = plc_cw[i] if sto_ok[i] else 0
		var rpm := float(plc_pps[i]) * 60.0 / CONTAGENS_VOLTA
		if plc_acc[i] > 0: d.config["accel"] = float(plc_acc[i]) * 60.0 / CONTAGENS_VOLTA
		if plc_dec[i] > 0: d.config["decel"] = float(plc_dec[i]) * 60.0 / CONTAGENS_VOLTA
		d.set_control({"controlWord": cw, "modeOfOperation": plc_modo[i], "targetVelocity": rpm})
		d.step(dt)
		if freio_aberto(i):
			var sinal := -1.0 if INVERTE[i] else 1.0   # HIPOTESE: positivo sobe nos cantos sem inversao
			altura[i] = clampf(altura[i] + sinal * d.velocity * MM_POR_VOLTA / 60.0 * dt, 0.0, CURSO_MM)
		corrente[i] = 0.0 if not d.is_online() else (0.6 if d.state == Cia402.OPERATION_ENABLED else 0.1) + absf(d.velocity) / 3000.0 * 6.0

func step(dt: float) -> void:
	if modo_plc:
		_step_plc(dt)
		return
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
