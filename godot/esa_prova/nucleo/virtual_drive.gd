class_name VirtualDrive
extends RefCounted
# Porte de src/drive/virtual-drive.js: drive virtual MOONS (comportamento CiA 402) visto pelo PLC.
# So a LOGICA do drive: recebe comandos, avanca com step(dt), devolve status/velocidade/posicao.

const FAULT_DRIVE_FAULT := "drive_fault"
const FAULT_NO_RESPONSE := "no_response"
const FAULT_WONT_ENABLE := "wont_enable"
const FAULT_LABEL_PT := {
	"drive_fault": "Drive em falha", "no_response": "Sem resposta na rede", "wont_enable": "Drive não habilita",
}
const ERROR_CODE_INJECTED := 0xff01   # codigo DIDATICO, nao e codigo real da MOONS

var config: Dictionary
var node_id := 1
var drive_name := "Drive"
var time := 0.0
var state: String = Cia402.NOT_READY
var control_word := 0
var mode_of_operation := 0
var mode_display := 0
var target_velocity := 0
var target_position := 0
var active_target_position := 0.0
var velocity := 0.0       # rpm
var position := 0.0       # contagens
var error_code := 0
var setpoint_ack := false
var faults := {"no_response": false, "wont_enable": false}
var _reset_pending := false
var _new_setpoint_pending := false
var registro: Array = []

func _init(cfg: Dictionary = {}, p_node_id := 1, p_name := "Drive") -> void:
	config = (cfg if not cfg.is_empty() else DriveConfig.make("traction")).duplicate()
	node_id = p_node_id
	drive_name = p_name
	reset()

func reset() -> void:
	time = 0.0
	state = Cia402.NOT_READY
	control_word = 0
	mode_of_operation = int(config["defaultMode"])
	mode_display = int(config["defaultMode"])
	target_velocity = 0
	target_position = 0
	active_target_position = 0.0
	velocity = 0.0
	position = 0.0
	error_code = 0
	setpoint_ack = false
	faults = {"no_response": false, "wont_enable": false}
	_reset_pending = false
	_new_setpoint_pending = false
	registro = []
	_note("Drive ligado (reset).")

func update_config(patch: Dictionary) -> void:
	config.merge(patch, true)

func inject_fault(kind: String) -> void:
	if kind == FAULT_DRIVE_FAULT:
		error_code = ERROR_CODE_INJECTED
		_enter(Cia402.FAULT, "Falha injetada (603F = 0x%X)." % ERROR_CODE_INJECTED)
	elif kind == FAULT_NO_RESPONSE or kind == FAULT_WONT_ENABLE:
		faults[kind] = true
		_note("Condição injetada: %s." % FAULT_LABEL_PT[kind])
	else:
		push_error("Falha desconhecida: " + kind)

func clear_conditions() -> void:
	faults["no_response"] = false
	faults["wont_enable"] = false
	_note("Condições de rede/habilitação removidas.")

func is_online() -> bool:
	return not faults["no_response"]

# Comandos vindos do PLC; chaves opcionais: controlWord, modeOfOperation, targetVelocity, targetPosition.
func set_control(p: Dictionary) -> bool:
	if not is_online():
		return false
	if p.has("controlWord"):
		var cw: int = int(p["controlWord"]) & 0xffff
		if Cia402.fault_reset_edge(control_word, cw): _reset_pending = true
		if ((control_word >> 4) & 1) == 0 and ((cw >> 4) & 1) == 1: _new_setpoint_pending = true
		control_word = cw
	if p.has("modeOfOperation"): mode_of_operation = int(p["modeOfOperation"])
	if p.has("targetVelocity"): target_velocity = _to_int32(float(p["targetVelocity"]))
	if p.has("targetPosition"): target_position = _to_int32(float(p["targetPosition"]))
	return true

func step(dt: float) -> void:
	if not (dt > 0.0):
		return
	time += dt
	var cfg := config
	if mode_of_operation == Cia402.MODE_PROFILE_POSITION or mode_of_operation == Cia402.MODE_PROFILE_VELOCITY:
		mode_display = mode_of_operation
	var before := state
	var nxt := Cia402.next_state(state, control_word, _reset_pending, not faults["wont_enable"])
	if nxt != before:
		if before == Cia402.FAULT: error_code = 0
		_enter(nxt)
	_reset_pending = false

	var pos_mode := mode_display == Cia402.MODE_PROFILE_POSITION
	if state == Cia402.OPERATION_ENABLED and pos_mode:
		if cfg["positionStartMode"] == "immediate":
			active_target_position = float(target_position)
		else:
			if _new_setpoint_pending:
				active_target_position = float(target_position)
				setpoint_ack = true
			if ((control_word >> 4) & 1) == 0:
				setpoint_ack = false
	else:
		setpoint_ack = false
	_new_setpoint_pending = false

	if state == Cia402.OPERATION_ENABLED:
		if pos_mode: _step_position(dt)
		else: _step_velocity(dt, float(target_velocity))
	elif state == Cia402.QUICK_STOP_ACTIVE:
		_ramp(dt, 0.0, cfg["quickStopDecel"])
		_integrate(dt)
		if velocity == 0.0: _enter(Cia402.SWITCH_ON_DISABLED, "Parada rápida concluída.")
	elif state == Cia402.FAULT:
		_ramp(dt, 0.0, cfg["quickStopDecel"])
		_integrate(dt)
	else:
		_ramp(dt, 0.0, cfg["coastDecel"])
		_integrate(dt)

func target_reached() -> bool:
	if state != Cia402.OPERATION_ENABLED:
		return false
	if mode_display == Cia402.MODE_PROFILE_POSITION:
		return absf(active_target_position - position) <= config["positionWindow"] and velocity == 0.0
	return absf(float(target_velocity) - velocity) <= config["velocityTolerance"]

func status_word() -> int:
	var sw: int = Cia402.STATUS_BASE[state]
	if target_reached(): sw |= Cia402.SW_TARGET_REACHED
	if setpoint_ack: sw |= Cia402.SW_SETPOINT_ACK
	return sw

# O que o PLC enxerga (TPDOs): status, erro, modo, velocidade e posicao reais.
func outputs() -> Dictionary:
	return {
		"online": is_online(), "statusWord": status_word(), "errorCode": error_code, "modeDisplay": mode_display,
		"velocityActual": _to_int32(velocity), "positionActual": _to_int32(position),
	}

func snapshot() -> Dictionary:
	var s := {
		"time": time, "state": state, "stateLabel": Cia402.STATE_LABEL_PT[state], "controlWord": control_word,
		"modeOfOperation": mode_of_operation, "targetVelocity": target_velocity, "targetPosition": target_position,
		"activeTargetPosition": active_target_position, "targetReached": target_reached(), "faults": faults.duplicate(),
	}
	s.merge(outputs(), true)
	return s

# ---- internos ----
func _step_velocity(dt: float, target: float) -> void:
	var cfg := config
	var t := clampf(target, -cfg["maxVelocity"], cfg["maxVelocity"])
	var speeding_up := absf(t) > absf(velocity) and (signf(t) == signf(velocity) or velocity == 0.0)
	_ramp(dt, t, cfg["accel"] if speeding_up else cfg["decel"])
	_integrate(dt)

func _step_position(dt: float) -> void:
	var cfg := config
	var target := clampf(active_target_position, cfg["positionMin"], cfg["positionMax"])
	var cps: float = cfg["countsPerRev"] / 60.0
	var dist := target - position
	if absf(dist) < 0.5 and absf(velocity) * cps * dt < 1.0:
		position = target
		velocity = 0.0
		return
	var decel_cps: float = cfg["decel"] * cps
	var v_safe := sqrt(2.0 * decel_cps * absf(dist)) / cps
	var desired := signf(dist) * minf(minf(cfg["profileVelocity"], cfg["maxVelocity"]), v_safe)
	var speeding_up := absf(desired) > absf(velocity) and (signf(desired) == signf(velocity) or velocity == 0.0)
	_ramp(dt, desired, cfg["accel"] if speeding_up else cfg["decel"])
	var prev := position
	_integrate(dt)
	if signf(target - prev) != 0.0 and signf(target - position) != signf(target - prev):
		position = target
		velocity = 0.0

func _ramp(dt: float, target: float, rate: float) -> void:
	var max_delta := rate * dt
	var delta := target - velocity
	velocity = target if absf(delta) <= max_delta else velocity + signf(delta) * max_delta

func _integrate(dt: float) -> void:
	position += velocity * (config["countsPerRev"] / 60.0) * dt

func _enter(new_state: String, text := "") -> void:
	var old := state
	state = new_state
	_note(text if text != "" else "%s → %s." % [Cia402.STATE_LABEL_PT[old], Cia402.STATE_LABEL_PT[new_state]])

func _note(text: String) -> void:
	registro.append({"t": time, "text": text})
	if registro.size() > 200: registro.pop_front()

static func _to_int32(x: float) -> int:
	return clampi(roundi(x), -2147483648, 2147483647)
