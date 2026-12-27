class_name AmrSim
extends RefCounted
# Porte de src/amr/amr.js: AMR com dois modulos (modulo 1 = TL1 tracao + TL2 direcao; modulo 2 = TL3 + TL4).
# Geometria, diametro da roda, reducao e relacao da direcao sao SUPOSICOES/ESTIMATIVAS (ver AMR_CONFIG).
# Cinematica: cada roda impoe uma velocidade ao ponto onde esta; corpo rigido com (vx, vy, omega),
# melhor ajuste de 4 equacoes; o que sobra e o "arrasto" (slip).

static func default_config() -> Dictionary:
	return {
		"estimated": true,
		"wheelDiameterM": 0.2,                       # AMR real: drivingWheelDiameter = 200.0 (provavel mm)
		"tractionGearRatio": 44.57,                  # AMR real: drivingGearRatio = 44.57 (sentido motor:roda assumido)
		"steeringCountsPerDeg": (10000.0 * 140.0) / 360.0,   # ~3888,9 cnt/° CALCULADO (nao medido)
		"moduleSpacingM": 1.47,                      # lida do CAD (placas-base a x = +-735 mm), a confirmar
		"bodyLengthM": 1.4, "bodyWidthM": 0.8,
		"nodeIds": {"TL1": 1, "TL2": 2, "TL3": 3, "TL4": 4},   # PROVISORIOS
	}

class WheelModule extends RefCounted:
	var index := 1
	var traction: VirtualDrive
	var steering: VirtualDrive
	var roll_angle := 0.0
	func _init(p_index: int, t_name: String, s_name: String, node_ids: Dictionary) -> void:
		index = p_index
		traction = VirtualDrive.new(DriveConfig.make("traction"), node_ids[t_name], t_name)
		steering = VirtualDrive.new(DriveConfig.make("steering"), node_ids[s_name], s_name)
	func reset() -> void:
		traction.reset()
		steering.reset()
		roll_angle = 0.0
	func steer_angle_deg(cfg: Dictionary) -> float:
		return float(steering.outputs()["positionActual"]) / cfg["steeringCountsPerDeg"]
	func wheel_speed_mps(cfg: Dictionary) -> float:
		return (float(traction.outputs()["velocityActual"]) / cfg["tractionGearRatio"]) * PI * cfg["wheelDiameterM"] / 60.0
	func step(dt: float, cfg: Dictionary) -> void:
		traction.step(dt)
		steering.step(dt)
		roll_angle += (wheel_speed_mps(cfg) / (cfg["wheelDiameterM"] / 2.0)) * dt

var config: Dictionary
var modules: Array = []
var drives := {}
var pose := {"x": 0.0, "y": 0.0, "theta": 0.0}
var velocity := {"vx": 0.0, "vy": 0.0, "omega": 0.0}
var slip := 0.0

func _init(cfg: Dictionary = {}) -> void:
	config = (cfg if not cfg.is_empty() else default_config()).duplicate(true)
	var ids: Dictionary = config["nodeIds"]
	modules = [WheelModule.new(1, "TL1", "TL2", ids), WheelModule.new(2, "TL3", "TL4", ids)]
	for m in modules:
		drives[m.traction.drive_name] = m.traction
		drives[m.steering.drive_name] = m.steering
	reset_pose()

func update_config(patch: Dictionary) -> void:
	config.merge(patch, true)

# Posicao do modulo i (0 ou 1) no eixo longitudinal: modulo 1 na frente (+x).
func module_x(i: int) -> float:
	var h: float = config["moduleSpacingM"] / 2.0
	return h if i == 0 else -h

func reset_pose() -> void:
	pose = {"x": 0.0, "y": 0.0, "theta": 0.0}
	velocity = {"vx": 0.0, "vy": 0.0, "omega": 0.0}
	slip = 0.0

func reset() -> void:
	for m in modules: m.reset()
	reset_pose()

func steer_angle_deg(i: int) -> float:
	return modules[i].steer_angle_deg(config)

func wheel_speed_mps(i: int) -> float:
	return modules[i].wheel_speed_mps(config)

func step(dt: float) -> void:
	for m in modules: m.step(dt, config)
	var w: Array = []
	for i in 2:
		var m = modules[i]
		var s: float = m.wheel_speed_mps(config)
		var d: float = deg_to_rad(m.steer_angle_deg(config))
		w.append({"x": module_x(i), "ux": s * cos(d), "uy": s * sin(d)})
	var f: Dictionary = w[0]
	var r: Dictionary = w[1]
	var dx: float = f["x"] - r["x"]
	var omega: float = (f["uy"] - r["uy"]) / dx
	var vy: float = (f["uy"] - omega * f["x"] + (r["uy"] - omega * r["x"])) / 2.0
	var vx: float = (f["ux"] + r["ux"]) / 2.0
	slip = absf(f["ux"] - r["ux"]) / 2.0 + absf((f["uy"] - omega * f["x"]) - (r["uy"] - omega * r["x"])) / 2.0
	velocity = {"vx": vx, "vy": vy, "omega": omega}
	var th: float = pose["theta"]
	pose["x"] += (vx * cos(th) - vy * sin(th)) * dt
	pose["y"] += (vx * sin(th) + vy * cos(th)) * dt
	pose["theta"] += omega * dt
