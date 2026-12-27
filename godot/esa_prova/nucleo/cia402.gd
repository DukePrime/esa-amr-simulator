class_name Cia402
extends RefCounted
# Porte de src/drive/cia402.js (maquina de estados CiA 402).
# ORIGEM: valores tipicos do padrao CiA 402; NAO foram lidos do manual da MOONS (EM REVISAO).

const NOT_READY := "NOT_READY"
const SWITCH_ON_DISABLED := "SWITCH_ON_DISABLED"
const READY_TO_SWITCH_ON := "READY_TO_SWITCH_ON"
const SWITCHED_ON := "SWITCHED_ON"
const OPERATION_ENABLED := "OPERATION_ENABLED"
const QUICK_STOP_ACTIVE := "QUICK_STOP_ACTIVE"
const FAULT := "FAULT"

const STATE_LABEL_PT := {
	"NOT_READY": "Não pronto para ligar",
	"SWITCH_ON_DISABLED": "Ligação bloqueada",
	"READY_TO_SWITCH_ON": "Pronto para ligar",
	"SWITCHED_ON": "Ligado",
	"OPERATION_ENABLED": "Operação habilitada",
	"QUICK_STOP_ACTIVE": "Parada rápida ativa",
	"FAULT": "Falha",
}

const CMD_DISABLE_VOLTAGE := 0x0000
const CMD_SHUTDOWN := 0x0006
const CMD_SWITCH_ON := 0x0007
const CMD_QUICK_STOP := 0x0002
const CMD_ENABLE_OPERATION := 0x000f
const CMD_FAULT_RESET := 0x0080
const CMD_NEW_SETPOINT := 0x001f

const STATUS_BASE := {
	"NOT_READY": 0x0200,
	"SWITCH_ON_DISABLED": 0x0250,
	"READY_TO_SWITCH_ON": 0x0231,
	"SWITCHED_ON": 0x0233,
	"OPERATION_ENABLED": 0x0237,
	"QUICK_STOP_ACTIVE": 0x0217,
	"FAULT": 0x0218,
}

const SW_TARGET_REACHED := 0x0400
const SW_SETPOINT_ACK := 0x1000
const STATE_MASK := 0x006f

const MODE_PROFILE_POSITION := 1
const MODE_PROFILE_VELOCITY := 3

static func decode_command(cw: int) -> String:
	var w := cw & 0xffff
	if (w & 0x02) == 0: return "DISABLE_VOLTAGE"
	if (w & 0x06) == 0x02: return "QUICK_STOP"
	if (w & 0x0f) == 0x06: return "SHUTDOWN"
	if (w & 0x0f) == 0x07: return "SWITCH_ON"
	if (w & 0x0f) == 0x0f: return "ENABLE_OPERATION"
	return "NONE"

static func next_state(state: String, cw: int, reset_edge := false, can_enable := true) -> String:
	if state == FAULT:
		return SWITCH_ON_DISABLED if reset_edge else FAULT
	if state == NOT_READY:
		return SWITCH_ON_DISABLED
	var cmd := decode_command(cw)
	if cmd == "DISABLE_VOLTAGE":
		return SWITCH_ON_DISABLED
	if state == SWITCH_ON_DISABLED:
		return READY_TO_SWITCH_ON if cmd == "SHUTDOWN" else state
	elif state == READY_TO_SWITCH_ON:
		if cmd == "SWITCH_ON": return SWITCHED_ON
		if cmd == "QUICK_STOP": return SWITCH_ON_DISABLED
		return state
	elif state == SWITCHED_ON:
		if cmd == "SHUTDOWN": return READY_TO_SWITCH_ON
		if cmd == "ENABLE_OPERATION": return OPERATION_ENABLED if can_enable else state
		if cmd == "QUICK_STOP": return SWITCH_ON_DISABLED
		return state
	elif state == OPERATION_ENABLED:
		if cmd == "SHUTDOWN": return READY_TO_SWITCH_ON
		if cmd == "SWITCH_ON": return SWITCHED_ON
		if cmd == "QUICK_STOP": return QUICK_STOP_ACTIVE
		return state
	elif state == QUICK_STOP_ACTIVE:
		if cmd == "ENABLE_OPERATION": return OPERATION_ENABLED
		return state
	return state

static func fault_reset_edge(prev_cw: int, cw: int) -> bool:
	return ((prev_cw >> 7) & 1) == 0 and ((cw >> 7) & 1) == 1
