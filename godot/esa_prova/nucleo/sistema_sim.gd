class_name SistemaSim
extends RefCounted
# Simulador generico das abas de sistema (Seguranca, Elevacao, Navegacao, IHM, Automacao): dados em dados/<sistema>.json.
# SIMULADO, sem PLC e sem escrita no PLC. Regras de ensino ficam marcadas como hipotese/decisao nos dados.

var db := {}
var estado := {}      # tag -> "ok" | "open" | "trip"
var aula := ""

func _init(caminho := "") -> void:
	if caminho != "":
		db = carregar(caminho)
	restaurar()

static func carregar(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	return r if r is Dictionary else {}

func comps() -> Array:
	return db.get("componentes", [])

func por_tag(tag: String) -> Dictionary:
	for c in comps():
		if (c as Dictionary).get("tag", "") == tag:
			return c
	return {}

func restaurar() -> void:
	estado.clear()
	for c in comps():
		estado[c["tag"]] = c.get("padrao", "ok")
	aula = ""

# "TAG" = peca em ok; "!TAG" = peca fora de ok.
func todos(lista: Array) -> bool:
	for t in lista:
		if t is Dictionary:
			var alguma := false
			for grupo in (t as Dictionary).get("ou", []):
				if todos(grupo):
					alguma = true
			if not alguma:
				return false
			continue
		var s := String(t)
		if s.begins_with("!"):
			if est(s.substr(1)) == "ok":
				return false
		elif est(s) != "ok":
			return false
	return true

# Estado efetivo: pecas derivadas (saidas da logica simulada) saem de "derivado"; as demais do estado definido.
func est(tag: String) -> String:
	var c := por_tag(tag)
	if c.has("derivado"):
		return "ok" if todos(c["derivado"]) else "open"
	return estado.get(tag, "")

func fio_ativo(f: Dictionary) -> bool:
	return todos(f.get("quando", []))

func tabela(chave: String) -> Array:
	var r: Array = []
	for s in db.get(chave, []):
		r.append([s["end"], s["nome"], todos(s.get("quando", []))])
	return r

func alarmes() -> Array:
	var r: Array = []
	for a in db.get("alarmes", []):
		if todos(a.get("quando", [])):
			r.append(a["texto"])
	return r

func definir(tag: String, novo: String) -> void:
	if estado.has(tag) and novo in ["ok", "open", "trip"]:
		estado[tag] = novo

func rotulo(tag: String) -> String:
	var c := por_tag(tag)
	var rot: Dictionary = c.get("rotulos", {})
	return String(rot.get(est(tag), {"ok": "ok", "open": "aberto", "trip": "falha"}.get(est(tag), "?")))

func defeitos() -> Array:
	return db.get("defeitos", [])

func iniciar_aula(idx := -1) -> String:
	restaurar()
	var d: Array = defeitos()
	if d.is_empty():
		return ""
	if idx < 0:
		idx = randi() % d.size()
	for k in db.get("preparo_aula", {}):
		estado[k] = db["preparo_aula"][k]
	aula = d[idx]["tag"]
	estado[aula] = d[idx].get("estado", "trip")
	return aula

# Medicao simulada: [[rotulo, presente], ...]; lista vazia em "entrada" = alimentacao sempre presente.
func medir(tag: String) -> Array:
	var m: Dictionary = db.get("medicao", {})
	if not m.has(tag):
		return []
	var r: Array = []
	var med: Dictionary = m[tag]
	if med.has("entrada"):
		r.append([med.get("rotulo_entrada", "Entrada"), todos(med["entrada"])])
	r.append([med.get("rotulo_saida", "Saída"), todos(med.get("saida", []))])
	return r

func responder(tag: String) -> bool:
	if aula != "" and tag == aula:
		aula = ""
		return true
	return false
