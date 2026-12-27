class_name PainelTexto
extends RefCounted
# Porte de src/bridge/painel.js (somente textos e limites; sem rede). IHM do SIMULADOR, nao do AMR real.

const RPM_MAX := 2130
const ANGULO_MAX := 90
const VX_MAX := 0.5
const VY_MAX := 0.35
const A_MAX := 25

const FUNCAO_TL := {
	1: "TL1 · tração dianteira", 2: "TL2 · direção dianteira", 3: "TL3 · tração traseira", 4: "TL4 · direção traseira",
}

const ERROS := {
	1: ["Tempo esgotado ao ligar", "clique em Reconhecer falha e depois em Ligar"],
	2: ["Drive em falha", "clique em Reconhecer falha e depois em Ligar"],
	3: ["Sem resposta do drive", "confira se a página está conectada e o drive \"na rede\", depois Reconhecer falha e Ligar"],
	4: ["O drive saiu de operação", "clique em Reconhecer falha e depois em Ligar"],
	5: ["Ponte sem vida (a ponte parou)", "confirme a ponte rodando e a página conectada, depois Reconhecer falha e Ligar"],
	6: ["Fim de curso da direção (passou de 90°)", "clique em Reconhecer falha e depois em Ligar; a direção volta sozinha para 90°"],
}

static func limitar(v: Variant, lo: float, hi: float) -> float:
	var x := 0.0
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		x = float(v) if is_finite(float(v)) else 0.0
	elif typeof(v) == TYPE_STRING and String(v).is_valid_float():
		x = String(v).to_float()
	return minf(hi, maxf(lo, x))

# tls: Array de {estado, erro} (lidos do PLC) ou null; estados_drives: nomes de estado CiA 402 dos drives virtuais.
static func status_geral(tls: Variant, estados_drives: Array = []) -> Dictionary:
	if tls != null:
		for t in tls:
			if t["estado"] == 90:
				return {"texto": "Falha (erro %d%s)" % [t["erro"], ": fim de curso" if t["erro"] == 6 else ""], "nivel": "bad"}
		var todos := true
		var ligando := false
		for t in tls:
			if t["estado"] != 40: todos = false
			if t["estado"] >= 10 and t["estado"] <= 30: ligando = true
		if todos: return {"texto": "Operacional", "nivel": "ok"}
		if ligando: return {"texto": "Ligando…", "nivel": "warn"}
		return {"texto": "Parado", "nivel": "warn"}
	if estados_drives.has("FAULT"): return {"texto": "Falha", "nivel": "bad"}
	var tudo_op := estados_drives.size() > 0
	for e in estados_drives:
		if e != "OPERATION_ENABLED": tudo_op = false
	if tudo_op: return {"texto": "Operacional", "nivel": "ok"}
	return {"texto": "Parado", "nivel": "warn"}

static func describe_drive(estado: int, erro: int) -> Dictionary:
	if estado == 90:
		var par: Array = ERROS.get(erro, ["Erro %d" % erro, "clique em Reconhecer falha e depois em Ligar"])
		return {"texto": "Bloqueado por erro %d: %s" % [erro, par[0]], "acao": "Para sair: %s." % par[1], "nivel": "bad"}
	if estado == 40: return {"texto": "Em operação", "acao": "Pronto para receber velocidade e ângulo.", "nivel": "ok"}
	if estado == 10 or estado == 20 or estado == 30: return {"texto": "Ligando…", "acao": "Aguarde alguns segundos.", "nivel": "warn"}
	if estado == 0: return {"texto": "Parado (ligação bloqueada)", "acao": "Para sair: clique em Ligar.", "nivel": "warn"}
	return {"texto": "Estado %d desconhecido" % estado, "acao": "Clique em Reconhecer falha e depois em Ligar.", "nivel": "bad"}
