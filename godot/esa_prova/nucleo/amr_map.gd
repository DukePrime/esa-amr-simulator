class_name AmrMap
extends RefCounted
# Porte de src/bridge/amr-map.js: mapa de bytes do CM CAN (4 drives, TL1-TL4 = M1-M4), formato REAL do AMR.
# Por drive: 16 B de saida (PLC -> drive) e 12 B de entrada (drive -> PLC). Inteiros little-endian.
#   Saida  +0 ControlWord U16 | +2 TargetVelocity I32 (pulsos/s) | +6 ModesOfOperation I8 | +7 Reserved I8 (copia do modo)
#          +8 ProfileAcceleration U32 | +12 ProfileDeceleration U32
#   Entrada +0 StatusWord U16 | +2 VelocityActualValue I32 (pulsos/s) | +6 ErrorCode U16 | +8 Current I16 | +10 Temperature U16
# Corrente e temperatura nao sao simuladas (vao como 0).
# Encoders de direcao simulados (decisao de projeto do simulador): %IB49..52 (TL2) e %IB53..56 (TL4), 6004 U32;
#   Confirmado no TIA (sys - EncoderTZBOT, CenterMode=TRUE, 12 bits x 16 voltas = 65536 contagens = 1440 graus): 0 grau = raw 0,
#   positivo = raw 1.., negativo = 65536 - |raw| (raw >= 32768 e lido como negativo). raw = graus x 65536 / 1440. NAO e o mapa real dos drives (endereco e node sao hipotese).

const DRIVES := 4
const OUT_BYTES := 16
const IN_BYTES := 12
const FIRST_BYTE := 1
const Q_TOTAL := 64
const I_TOTAL := 48
const ENC_BYTES := 8
const I_EXT_TOTAL := 56
const ENC_CENTER := 0
const ENC_RANGE_DEG := 1440

static func q_offset(i: int) -> int:
	return i * OUT_BYTES

static func i_offset(i: int) -> int:
	return i * IN_BYTES

static func _s8(v: int) -> int:
	var x := v & 0xff
	return x - 256 if x > 127 else x

static func parse_outputs(q: Array, i: int) -> Dictionary:
	var o := q_offset(i)
	return {
		"controlWord": BytesUtil.u16(q, o), "targetVelocityPps": BytesUtil.i32(q, o + 2),
		"mode": _s8(int(q[o + 6])), "modeCopy": _s8(int(q[o + 7])),
		"profileAccel": BytesUtil.u32(q, o + 8), "profileDecel": BytesUtil.u32(q, o + 12),
	}

static func pack_outputs(p := {}) -> Array:
	var b := BytesUtil.zeros(OUT_BYTES)
	var mode: int = p.get("mode", 0)
	BytesUtil.put16(b, 0, int(p.get("controlWord", 0)))
	BytesUtil.put32(b, 2, int(p.get("targetVelocityPps", 0)))
	b[6] = mode & 0xff
	b[7] = mode & 0xff
	BytesUtil.put32(b, 8, int(p.get("profileAccel", 0)))
	BytesUtil.put32(b, 12, int(p.get("profileDecel", 0)))
	return b

static func pack_inputs(drive: VirtualDrive) -> Array:
	var b := BytesUtil.zeros(IN_BYTES)
	var out := drive.outputs()
	if not out["online"]:
		return b
	var cpr: float = drive.config["countsPerRev"]
	BytesUtil.put16(b, 0, out["statusWord"])
	BytesUtil.put32(b, 2, roundi(float(out["velocityActual"]) * cpr / 60.0))
	BytesUtil.put16(b, 6, out["errorCode"])
	return b

static func apply_outputs(drive: VirtualDrive, p: Dictionary) -> bool:
	var cpr: float = drive.config["countsPerRev"]
	var rpm: float = float(p["targetVelocityPps"]) * 60.0 / cpr
	if p["profileAccel"] > 0: drive.config["accel"] = float(p["profileAccel"]) * 60.0 / cpr
	if p["profileDecel"] > 0: drive.config["decel"] = float(p["profileDecel"]) * 60.0 / cpr
	return drive.set_control({"controlWord": p["controlWord"], "modeOfOperation": p["mode"], "targetVelocity": rpm})

static func encoder_raw(angle_deg: float) -> int:
	var a := clampf(angle_deg, -ENC_RANGE_DEG / 2.0, ENC_RANGE_DEG / 2.0)
	var v := roundi(a * 65536.0 / ENC_RANGE_DEG)
	if v < 0: v += 65536
	return v & 0xffff

static func encoder_angle(raw: int) -> float:
	var r := raw & 0xffff
	var sgn := r - 65536 if r >= 32768 else r
	return float(sgn) * ENC_RANGE_DEG / 65536.0

# Fins de curso da direcao BG1..BG4 em %IB57 bits 0..3 (NF: bit 1 = livre, 0 = acionado).
# Ligacao confirmada no FC - Read Inputs do TIA original: BG1 = dianteira direita, BG2 = dianteira esquerda, BG3 = traseira direita, BG4 = traseira esquerda.
# Sinal do angulo confirmado no teste (Left = negativo). DECISAO DE PROJETO (usuario, 31/12/2026: "deixe em 92"): o angulo real de acionamento nao foi identificado no AMR; 92 graus = logo depois dos 90 do curso normal, valor didatico.
const LS_TRIP_DEG := 92.0

static func limit_switches(front_deg: float, rear_deg: float) -> int:
	var v := 15
	if front_deg >= LS_TRIP_DEG: v &= ~1
	if front_deg <= -LS_TRIP_DEG: v &= ~2
	if rear_deg >= LS_TRIP_DEG: v &= ~4
	if rear_deg <= -LS_TRIP_DEG: v &= ~8
	return v

static func pack_encoders(front_deg: float, rear_deg: float) -> Array:
	var b := BytesUtil.zeros(ENC_BYTES)
	BytesUtil.put32(b, 0, encoder_raw(front_deg))
	BytesUtil.put32(b, 4, encoder_raw(rear_deg))
	return b
