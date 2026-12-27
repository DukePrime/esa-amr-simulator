class_name Pdo
extends RefCounted
# Porte de src/drive/pdo.js: PDOs CANopen padrao do EDS da MOONS. So bytes; nao abre rede.
# RPDO1 0x200+N (6040) | RPDO2 0x300+N (6040+607A) | RPDO3 0x400+N (6040+60FF)
# TPDO1 0x180+N (6041) | TPDO2 0x280+N (6064) | TPDO3 0x380+N (606C) | TPDO4 0x480+N (6064+606C)

const COB_BASE := {
	"RPDO1": 0x200, "RPDO2": 0x300, "RPDO3": 0x400,
	"TPDO1": 0x180, "TPDO2": 0x280, "TPDO3": 0x380, "TPDO4": 0x480,
}

static func cob_id(pdo: String, node_id: int) -> int:
	return int(COB_BASE[pdo]) + node_id

static func encode_rpdo(pdo: String, f := {}) -> Array:
	var cw: int = f.get("controlWord", 0)
	if pdo == "RPDO1":
		var b := BytesUtil.zeros(2)
		BytesUtil.put16(b, 0, cw)
		return b
	if pdo == "RPDO2":
		var b := BytesUtil.zeros(6)
		BytesUtil.put16(b, 0, cw)
		BytesUtil.put32(b, 2, int(f.get("targetPosition", 0)))
		return b
	if pdo == "RPDO3":
		var b := BytesUtil.zeros(6)
		BytesUtil.put16(b, 0, cw)
		BytesUtil.put32(b, 2, int(f.get("targetVelocity", 0)))
		return b
	push_error("RPDO desconhecido: " + pdo)
	return []

static func decode_rpdo(pdo: String, data: Array) -> Dictionary:
	if pdo == "RPDO1": return {"controlWord": BytesUtil.u16(data, 0)}
	if pdo == "RPDO2": return {"controlWord": BytesUtil.u16(data, 0), "targetPosition": BytesUtil.i32(data, 2)}
	if pdo == "RPDO3": return {"controlWord": BytesUtil.u16(data, 0), "targetVelocity": BytesUtil.i32(data, 2)}
	push_error("RPDO desconhecido: " + pdo)
	return {}

# Sem resposta na rede: devolve {} (o PLC nao recebe nada).
static func build_tpdos(o: Dictionary) -> Dictionary:
	if not o["online"]:
		return {}
	var t1 := BytesUtil.zeros(2)
	BytesUtil.put16(t1, 0, o["statusWord"])
	var t2 := BytesUtil.zeros(4)
	BytesUtil.put32(t2, 0, o["positionActual"])
	var t3 := BytesUtil.zeros(4)
	BytesUtil.put32(t3, 0, o["velocityActual"])
	var t4 := BytesUtil.zeros(8)
	BytesUtil.put32(t4, 0, o["positionActual"])
	BytesUtil.put32(t4, 4, o["velocityActual"])
	return {"TPDO1": t1, "TPDO2": t2, "TPDO3": t3, "TPDO4": t4}

static func apply_rpdo(drive: VirtualDrive, pdo: String, data: Array) -> bool:
	return drive.set_control(decode_rpdo(pdo, data))
