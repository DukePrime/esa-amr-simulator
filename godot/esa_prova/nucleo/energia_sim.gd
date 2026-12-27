class_name EnergiaSim
extends RefCounted
# Aba Energia: cadeia bateria -> seccionadora -> disjuntores -> fonte 24 V -> contator, SIMULADA (sem PLC, sem escrita no PLC).
# Topologia e enderecos vem de docs/08-matriz-energia.md. Nao valida seguranca; valores nao validados.

const CAMINHO := "res://dados/energia.json"
const TAGS := ["GB1", "QB1", "FC3", "FC4", "TB1", "FC5", "QA4", "FC1", "QA7", "FC2"]
const DEFEITOS := ["QB1", "FC3", "FC4", "TB1", "FC5", "QA4"]   # pecas que o exercicio pode defeituar

var estado := {}      # tag -> "ok" | "open" | "trip"
var soc := 80         # nivel simulado da bateria, 0 a 100
var aula := ""        # tag com defeito escondido ("" = sem exercicio)

func _init() -> void:
	restaurar()

func restaurar() -> void:
	estado.clear()
	for t in TAGS:
		estado[t] = "open" if t == "QA7" else "ok"
	soc = 80
	aula = ""

static func carregar() -> Dictionary:
	if not FileAccess.file_exists(CAMINHO):
		return {}
	var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
	return r if r is Dictionary else {}

static func por_tag(db: Dictionary, tag: String) -> Dictionary:
	for c in db.get("componentes", []):
		if (c as Dictionary).get("tag", "") == tag:
			return c
	return {}

func _on(t: String) -> bool:
	return estado.get(t, "") == "ok"

# Quem tem tensao, em ordem da cadeia.
func calc() -> Dictionary:
	var bat: bool = _on("GB1") and soc > 0
	var bus: bool = bat and _on("QB1")
	var pw: bool = bus and _on("FC3")
	var a: bool = pw and _on("FC4")
	var v: bool = a and _on("TB1")
	var o: bool = v and _on("FC5")
	return {"bat": bat, "bus": bus, "pw": pw, "a": a, "v": v, "o": o,
		"qa": o and _on("QA4"), "c1": bat and _on("FC1"), "c2": bat and _on("FC2"),
		"ch": bat and _on("FC1") and _on("QA7")}

# Faixa de nivel igual a logica do FB - Battery (cheio 100-75, normal 75-50, baixo 50-30, critico <30).
func faixa() -> String:
	if soc >= 75: return "Cheio"
	if soc >= 50: return "Normal"
	if soc >= 30: return "Baixo"
	return "Crítico"

# O que o PLC le (so quando o 24 V de entradas esta presente; senao tudo 0).
func entradas() -> Array:
	var c := calc()
	var q: bool = c["qa"]
	return [
		["I1.4", "Retorno disjuntor FC1", q and _on("FC1")],
		["I1.5", "Retorno disjuntor FC2", q and _on("FC2")],
		["I1.6", "Retorno disjuntor eletrônico FC5", q and _on("FC5")],
		["I2.5", "Retorno contator QA7", q and _on("QA7")],
	]

func potenciais() -> Array:
	var c := calc()
	return [["Entradas (2P1)", c["qa"]], ["Controle (3P1)", c["qa"]], ["Acionamentos (4P1)", c["qa"]], ["Hibernação (5P1)", c["o"]]]

func definir(tag: String, novo: String) -> void:
	if estado.has(tag) and novo in ["ok", "open", "trip"]:
		estado[tag] = novo

# Exercicio: esconde um defeito. idx < 0 sorteia.
func iniciar_aula(idx := -1) -> String:
	restaurar()
	if idx < 0:
		idx = randi() % DEFEITOS.size()
	aula = DEFEITOS[idx]
	estado[aula] = "open" if aula == "QA4" else "trip"
	return aula

# Medicao simulada na peca: [[rotulo, tem tensao], ...] (entrada e saida).
func medir(tag: String) -> Array:
	var c := calc()
	var m := {"GB1": [null, c["bat"]], "QB1": [c["bat"], c["bus"]], "FC3": [c["bus"], c["pw"]], "FC4": [c["pw"], c["a"]],
		"TB1": [c["a"], c["v"]], "FC5": [c["v"], c["o"]], "QA4": [c["o"], c["qa"]]}
	if not m.has(tag):
		return []
	var r: Array = []
	if m[tag][0] != null:
		r.append(["Entrada", m[tag][0]])
	r.append(["Saída", m[tag][1]])
	return r

# Confirma a peca com defeito. Retorna true se acertou (e encerra o exercicio).
func responder(tag: String) -> bool:
	if aula != "" and tag == aula:
		aula = ""
		return true
	return false
