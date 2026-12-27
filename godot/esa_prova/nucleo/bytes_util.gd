class_name BytesUtil
extends RefCounted
# Leitura/escrita de inteiros little-endian (CANopen: byte menos significativo primeiro) em Array de int.

static func i32_wrap(x: int) -> int:
	return ((x + 0x80000000) & 0xFFFFFFFF) - 0x80000000

static func u16(b: Array, o: int) -> int:
	return (int(b[o]) & 0xff) | ((int(b[o + 1]) & 0xff) << 8)

static func i32(b: Array, o: int) -> int:
	var v := (int(b[o]) & 0xff) | ((int(b[o + 1]) & 0xff) << 8) | ((int(b[o + 2]) & 0xff) << 16) | ((int(b[o + 3]) & 0xff) << 24)
	return i32_wrap(v)

static func u32(b: Array, o: int) -> int:
	return i32(b, o) & 0xFFFFFFFF

static func put16(b: Array, o: int, v: int) -> void:
	b[o] = v & 0xff
	b[o + 1] = (v >> 8) & 0xff

static func put32(b: Array, o: int, v: int) -> void:
	b[o] = v & 0xff
	b[o + 1] = (v >> 8) & 0xff
	b[o + 2] = (v >> 16) & 0xff
	b[o + 3] = (v >> 24) & 0xff

static func zeros(n: int) -> Array:
	var a: Array = []
	a.resize(n)
	a.fill(0)
	return a
