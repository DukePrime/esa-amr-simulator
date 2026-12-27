class_name Pick3D
extends RefCounted
# Selecao de pecas nas vistas 3D: raio contra caixas alinhadas aos eixos (slab method).
# Devolve a distancia t ao longo do raio (o + t*d) ou -1 se nao acerta. A caixa e o raio devem estar no mesmo referencial.

static func raio_caixa(o: Vector3, d: Vector3, lo: Vector3, hi: Vector3) -> float:
	var tmin := -INF
	var tmax := INF
	for k in 3:
		if absf(d[k]) < 1e-12:
			if o[k] < lo[k] or o[k] > hi[k]:
				return -1.0
		else:
			var t1: float = (lo[k] - o[k]) / d[k]
			var t2: float = (hi[k] - o[k]) / d[k]
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return -1.0
	if tmax < 0.0:
		return -1.0
	return maxf(tmin, 0.0)
