class_name DriveConfig
extends RefCounted
# Porte de src/drive/config.js. TODOS os numeros sao ESTIMADOS (nao vem do manual MOONS nem do AMR real).
# Unidades: velocidade = rpm do eixo do motor; posicao = contagens do encoder; aceleracao = rpm/s.
# As chaves mantem os nomes em camelCase do JavaScript para rastrear a origem.

const ESTIMATED_NOTE := "Valores ESTIMADOS (não vêm do manual MOONS nem do AMR real). Trocar quando houver parâmetros reais."

static func _common() -> Dictionary:
	return {
		"estimated": true, "accel": 1000.0, "decel": 1000.0, "quickStopDecel": 5000.0, "coastDecel": 200.0,
		"countsPerRev": 10000.0, "velocityTolerance": 2.0, "positionWindow": 10.0, "positionStartMode": "immediate",
	}

static func preset(id: String) -> Dictionary:
	var c := _common()
	if id == "traction":
		c.merge({
			"id": "traction", "label": "Tração (TL1 / TL3)", "defaultMode": Cia402.MODE_PROFILE_VELOCITY,
			"maxVelocity": 3000.0, "profileVelocity": 1000.0, "accel": 1500.0, "decel": 1500.0,
			"positionMin": -2147483648.0, "positionMax": 2147483647.0,
		}, true)
	elif id == "steering":
		c.merge({
			"id": "steering", "label": "Direção (TL2 / TL4)", "defaultMode": Cia402.MODE_PROFILE_POSITION,
			"maxVelocity": 3000.0, "profileVelocity": 200.0, "accel": 400.0, "decel": 400.0,
			"positionMin": -350000.0, "positionMax": 350000.0,
		}, true)
	elif id == "lift":
		# Elevacao (TL5 a TL8, CAN 2): modo velocidade. Valores ESTIMADOS; o modo real nao foi identificado.
		c.merge({
			"id": "lift", "label": "Elevação (TL5 a TL8)", "defaultMode": Cia402.MODE_PROFILE_VELOCITY,
			"maxVelocity": 3000.0, "profileVelocity": 1000.0, "accel": 800.0, "decel": 800.0,
			"positionMin": -2147483648.0, "positionMax": 2147483647.0,
		}, true)
	else:
		push_error("Preset desconhecido: " + id)
	return c

static func make(id := "traction", overrides := {}) -> Dictionary:
	var c := preset(id)
	c.merge(overrides, true)
	return c
