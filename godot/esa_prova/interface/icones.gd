class_name Icones
extends RefCounted
# Miniaturas esquematicas (SVG proprios do ESA, sem fotos de fornecedor). O estado da peca continua
# visivel por borda/cor e texto; o icone so ajuda a reconhecer o tipo.

static var _cache := {}

static func nome_de(c: Dictionary) -> String:
	if c.has("icone"):
		return String(c["icone"])
	var t := String(c.get("tag", ""))
	var tipo := String(c.get("tipo", ""))
	if tipo == "bat": return "bateria"
	if tipo == "ct": return "contator"
	if tipo == "disj": return "seccionadora" if t.begins_with("QB") else "disjuntor"
	if tipo == "fonte": return "fonte"
	if t.begins_with("FN"): return "botao_emergencia"
	if t == "SF6": return "seletora"
	if t.begins_with("SF") or t in ["SUBIR", "DESCER"]: return "botao"
	if t.begins_with("FQ"): return "scanner"
	if t.begins_with("KF") or t == "SFT": return "clp"
	if t.begins_with("STO"): return "sinaleiro"
	if t.begins_with("TL"): return "drive"
	if t.begins_with("MA"): return "motor"
	if t.begins_with("BG") or t == "CE": return "sensor"
	if t.begins_with("FC"): return "disjuntor"
	if t.begins_with("QA"): return "contator"
	if t.begins_with("QB"): return "seccionadora"
	if t.begins_with("GB"): return "bateria"
	if t.begins_with("TB"): return "fonte"
	if t.begins_with("PGV"): return "pgv"
	if t.begins_with("HMI"): return "ihm"
	return ""

static func textura(nome: String, px: int = 64) -> Texture2D:
	if nome == "":
		return null
	var k := "%s@%d" % [nome, px]
	if _cache.has(k):
		return _cache[k]
	var tex: Texture2D = null
	var f := FileAccess.open("res://icones/%s.svg" % nome, FileAccess.READ)
	if f != null:
		var img := Image.new()
		if img.load_svg_from_string(f.get_as_text(), float(px) / 64.0) == OK:
			tex = ImageTexture.create_from_image(img)
	_cache[k] = tex
	return tex

static func da(c: Dictionary, px: int = 64) -> Texture2D:
	return textura(nome_de(c), px)
