class_name FluxoEnergia
extends Node3D
# Efeito de fluxo de energia na vista 3D: pontos que correm do item de origem ao de destino quando ha tensao.
# A tensao vem de EnergiaSim.calc() (SIMULADO). O trajeto e ilustrativo: nao e a rota real dos cabos.

const VEL_FRENTE := 1400.0    # mm/s: avanco da energia ao ligar
const VEL_PONTO := 320.0      # mm/s: movimento dos pontos
const PASSO := 90.0           # mm entre pontos
const COR_FLUXO := {"48": Color(1.0, 0.86, 0.25), "24": Color(0.35, 0.72, 1.0), "carga": Color(0.30, 1.0, 0.55)}
const COR_APAGADO := Color(0.45, 0.50, 0.56, 0.55)

var trechos: Array = []       # {id, cond, apos, pts, comp, frente, vivo, pontos, linha_mat, cor}
var tempo := 0.0

# fluxos: lista do json; centros: numero do item -> centro (mm).
func montar(fluxos: Array, centros: Dictionary) -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 11.0
	esfera.height = 22.0
	esfera.radial_segments = 8
	esfera.rings = 4
	for f in fluxos:
		var de := int(f["de"])
		var para := int(f["para"])
		if not (centros.has(de) and centros.has(para)):
			continue
		var a: Vector3 = centros[de]
		var b: Vector3 = centros[para]
		var h := float(f["altura"])
		var pts: Array[Vector3] = [a, Vector3(a.x, h, a.z), Vector3(b.x, h, a.z), Vector3(b.x, h, b.z), b]
		var comp := 0.0
		for i in pts.size() - 1:
			comp += pts[i].distance_to(pts[i + 1])
		var cor: Color = COR_FLUXO.get(String(f["tipo"]), Color.WHITE)
		var lm := _material(COR_APAGADO)
		var seg := PackedVector3Array()
		for i in pts.size() - 1:
			seg.append(pts[i])
			seg.append(pts[i + 1])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = seg
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
		var linha := MeshInstance3D.new()
		linha.mesh = am
		linha.material_override = lm
		add_child(linha)
		var pm := _material(cor)
		var pontos: Array[MeshInstance3D] = []
		for i in int(comp / PASSO) + 1:
			var p := MeshInstance3D.new()
			p.mesh = esfera
			p.material_override = pm
			p.visible = false
			add_child(p)
			pontos.append(p)
		trechos.append({"de": de, "para": para, "cond": String(f["cond"]), "pts": pts, "comp": comp, "frente": 0.0,
			"vivo": false, "pontos": pontos, "linha_mat": lm, "cor": cor})

func _material(cor: Color) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = cor
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.no_depth_test = true
	mt.render_priority = 1
	return mt

# calc: retorno de EnergiaSim.calc(). ocultar = true durante o exercicio, para nao entregar o defeito.
func atualizar(calc: Dictionary, ocultar: bool) -> void:
	for t in trechos:
		t["vivo"] = not ocultar and bool(calc.get(t["cond"], false))
		if not t["vivo"]:
			t["frente"] = 0.0
		var cor: Color = t["cor"]
		(t["linha_mat"] as StandardMaterial3D).albedo_color = Color(cor, 0.85) if t["vivo"] else COR_APAGADO
	_posicionar()

# A energia so avanca num trecho depois de chegar ao item de onde ele sai.
func _chegou(item: int) -> bool:
	for t in trechos:
		if t["para"] == item:
			return t["vivo"] and t["frente"] >= t["comp"]
	return true

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	tempo += dt
	for t in trechos:
		if t["vivo"] and _chegou(t["de"]):
			t["frente"] = minf(t["frente"] + VEL_FRENTE * dt, t["comp"])
	_posicionar()

func _posicionar() -> void:
	var desl := fmod(tempo * VEL_PONTO, PASSO)
	for t in trechos:
		var lista: Array = t["pontos"]
		for i in lista.size():
			var s := desl + i * PASSO
			var p: MeshInstance3D = lista[i]
			p.visible = t["vivo"] and s <= t["frente"]
			if p.visible:
				p.position = _em(t["pts"], s)

static func _em(pts: Array, s: float) -> Vector3:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := a.distance_to(b)
		if s <= d and d > 0.0:
			return a.lerp(b, s / d)
		s -= d
	return pts[pts.size() - 1]
