class_name UnifilarEnergia
extends Control
# Diagrama da aba Energia por setor: icones dos componentes ligados na ordem do projeto eletrico E250905.AGV.001 R1V3,
# com fluxo de energia animado. DIDATICO: ordem, nomes, bornes e paginas seguem o esquema; os caminhos dos fios e as posicoes sao ilustrativos.
# Fluxo: so corre onde o trecho tem tensao na simulacao (EnergiaSim.calc()). Cores: laranja 48 V, azul 24 V, verde carga.
# Setores: visao geral e um por sub-rede de energia. Sub-redes de comunicacao (CAN, PROFINET) ficam fora desta aba.

signal clicou(tag: String)
signal setor_mudou(id: String)

const SETORES := [["geral", "Visão geral"], ["bateria", "Bateria e carga"], ["potencia", "Potência 48 V e drives"],
	["prot24", "24 V e proteção"], ["xd10", "24 V Entradas (XD10)"], ["xd11", "24 V Controle (XD11)"],
	["xd12", "24 V Acionamentos (XD12)"], ["xd13", "Hibernação (XD13)"]]
const LARG := 104.0
const ALT := 42.0
const IW := 300.0
const IH := 48.0
const COR_48 := Color("#ffb020")
const COR_24 := Color("#4aa8ff")
const COR_CARGA := Color("#3ddc84")
const COR_OFF := Color("#4a535e")
const VEL := 70.0
const ESPACO := 26.0

# Componentes da cadeia principal: canto superior esquerdo no quadro dos setores bateria, potencia e prot24.
const POS := {
	"GB1": Vector2(20, 270), "QB1": Vector2(170, 270), "FC3": Vector2(320, 270),
	"FC1": Vector2(170, 40), "QA7": Vector2(320, 40), "FC2": Vector2(170, 110),
	"FC4": Vector2(400, 450), "TB1": Vector2(540, 450), "FC5": Vector2(680, 450), "QA4": Vector2(820, 450),
	"FC11": Vector2(540, 530), "SF3": Vector2(680, 575),
	"FC6": Vector2(720, 15), "FC7": Vector2(720, 65), "FC8": Vector2(720, 115), "FC9": Vector2(720, 165),
	"FC10": Vector2(720, 215), "FC12": Vector2(720, 265), "FC13": Vector2(720, 315), "FC14": Vector2(720, 365),
}
const SETOR_DE := {
	"GB1": "bateria", "QB1": "bateria", "FC1": "bateria", "QA7": "bateria", "FC2": "bateria",
	"FC3": "potencia", "FC6": "potencia", "FC7": "potencia", "FC8": "potencia", "FC9": "potencia",
	"FC10": "potencia", "FC12": "potencia", "FC13": "potencia", "FC14": "potencia",
	"FC4": "prot24", "TB1": "prot24", "FC5": "prot24", "QA4": "prot24", "FC11": "prot24",
}
const NOS := {
	"bateria": ["GB1", "QB1", "FC1", "QA7", "FC2"],
	"potencia": ["GB1", "QB1", "FC3", "FC6", "FC7", "FC8", "FC9", "FC10", "FC12", "FC13", "FC14"],
	"prot24": ["FC3", "FC4", "TB1", "FC5", "QA4", "FC11"],
}
# Rotulos dos drives, como nos titulos das folhas 99 a 113 do projeto eletrico.
const DRIVE_TXT := {
	"FC6": "TL1 tração dianteira", "FC7": "TL2 direção dianteira", "FC8": "TL3 tração traseira", "FC9": "TL4 direção traseira",
	"FC10": "TL5 elevação diant. esq.", "FC12": "TL6 elevação diant. dir.", "FC13": "TL7 elevação tras. esq.", "FC14": "TL8 elevação tras. dir.",
}
# Saidas 24 V do disjuntor eletronico FC5 e quem as alimenta (folha 81 e 82 do esquema).
const XD := {
	"xd10": {"nome": "-XD10", "saida": "2P1", "via": "depois do QA4", "chave": "qa"},
	"xd11": {"nome": "-XD11", "saida": "3P1", "via": "depois do QA4", "chave": "qa"},
	"xd12": {"nome": "-XD12", "saida": "4P1", "via": "depois do QA4", "chave": "qa"},
	"xd13": {"nome": "-XD13", "saida": "5P1", "via": "direto, sem QA4", "chave": "o"},
}
# Consumidores de 24 V. pag = pagina do PDF; borne = borne lido na folha. Funcao so onde o titulo da folha a diz.
const ITENS := [
	{"id": "i_sf", "xd": "xd10", "nome": "Botões e seletoras SF1 a SF6", "det": "folhas 88 e 89", "icone": "botao", "qtd": 6, "pag": "88, 89", "borne": "XD10.2.2, XD10.2.3"},
	{"id": "i_sz", "xd": "xd10", "nome": "Joystick SZ1", "det": "folha 90", "icone": "botao", "qtd": 1, "pag": "90", "borne": "XD10.2.4"},
	{"id": "i_di", "xd": "xd10", "nome": "Entradas digitais KF001.30 a .33", "det": "folhas 85 e 115 a 118", "icone": "clp", "qtd": 4, "pag": "85, 88, 115 a 118", "borne": "XD10.2.1, XD10.6.3"},
	{"id": "i_bg1", "xd": "xd10", "nome": "Sensores BG1 a BG4", "det": "folha 115 (fim de curso da direção)", "icone": "sensor", "qtd": 4, "pag": "115", "borne": "XD10.6.3"},
	{"id": "i_bg5", "xd": "xd10", "nome": "Sensores BG5 a BG9", "det": "folha 116 (ver título da folha)", "icone": "sensor", "qtd": 5, "pag": "116", "borne": "XD10.6.3"},
	{"id": "i_bg10", "xd": "xd10", "nome": "Sensores BG10 a BG14", "det": "folha 117 (elevação, carregamento externo)", "icone": "sensor", "qtd": 5, "pag": "117", "borne": "XD10.6.3"},
	{"id": "i_bg15", "xd": "xd10", "nome": "Sensores BG15 a BG18", "det": "folha 118 (elevação)", "icone": "sensor", "qtd": 4, "pag": "118", "borne": "XD10.6.3"},
	{"id": "i_dlog", "xd": "xd10", "nome": "Entradas e I/O dos drives TL1 a TL8", "det": "folhas 99 a 114", "icone": "drive", "qtd": 8, "pag": "99 a 114", "borne": "XD10.3.2 a XD10.6.2"},
	{"id": "i_cpu", "xd": "xd11", "nome": "CPU e F-DI (KF001, KF001.10)", "det": "folha 84", "icone": "clp", "qtd": 2, "pag": "84", "borne": "XD11.1.2, XD11.1.3"},
	{"id": "i_can", "xd": "xd11", "nome": "Módulos CAN KF001.70, .71, .72", "det": "folha 87", "icone": "clp", "qtd": 3, "pag": "87", "borne": "XD11.1.4, XD11.2.2, XD11.2.3"},
	{"id": "i_ihm", "xd": "xd11", "nome": "IHM PH1", "det": "folha 120", "icone": "ihm", "qtd": 1, "pag": "120", "borne": "XD11.1.5"},
	{"id": "i_xf1", "xd": "xd11", "nome": "Switch XF1", "det": "folha 122", "icone": "clp", "qtd": 1, "pag": "122", "borne": "XD11.2.1"},
	{"id": "i_fq", "xd": "xd12", "nome": "Scanners FQ1 e FQ2", "det": "folha 92", "icone": "scanner", "qtd": 2, "pag": "92", "borne": "XD12.1.3, XD12.1.4"},
	{"id": "i_do", "xd": "xd12", "nome": "Saídas digitais KF001.40 e .50", "det": "folha 86", "icone": "clp", "qtd": 2, "pag": "86", "borne": "XD12.1.2"},
	{"id": "i_pj", "xd": "xd12", "nome": "Sirene PJ1 e relés QA1 a QA3", "det": "folha 93 (acionados pelas saídas)", "icone": "sinaleiro", "qtd": 4, "pag": "93", "borne": "pelas saídas KF001.40"},
	{"id": "i_pf1", "xd": "xd12", "nome": "LEDs PF1 a PF4", "det": "folha 97", "icone": "sinaleiro", "qtd": 4, "pag": "97", "borne": "XD12.1.5"},
	{"id": "i_pf5", "xd": "xd12", "nome": "LEDs PF5 a PF14", "det": "folha 98", "icone": "sinaleiro", "qtd": 10, "pag": "98", "borne": "XD12.4.1"},
	{"id": "i_sto", "xd": "xd12", "nome": "STO dos drives TL1 a TL8", "det": "folhas 100 a 114", "icone": "drive", "qtd": 8, "pag": "100 a 114", "borne": "XD12.2.1 a XD12.3.3"},
	{"id": "i_pgv", "xd": "xd12", "nome": "PGV BY1 e BY2", "det": "folha 119 (fabricante a confirmar)", "icone": "pgv", "qtd": 2, "pag": "119", "borne": "XD12.3.4, XD12.3.5"},
	{"id": "i_bg20", "xd": "xd12", "nome": "Sensor BG20 (multifrequência)", "det": "folha 123", "icone": "sensor", "qtd": 1, "pag": "123", "borne": "XD12.4.2"},
	{"id": "i_bs", "xd": "xd12", "nome": "Encoders absolutos BS1 a BS6", "det": "folhas 124 e 125", "icone": "sensor", "qtd": 6, "pag": "124, 125", "borne": "XD12.4.3"},
	{"id": "i_cc", "xd": "xd12", "nome": "Células de carga BG21 a BG24", "det": "folha 126", "icone": "sensor", "qtd": 4, "pag": "126", "borne": "XD12.4.4"},
	{"id": "i_sf3", "xd": "xd13", "nome": "Chave seletora SF3", "det": "folha 88", "icone": "seletora", "qtd": 1, "pag": "88", "borne": "XD13.1.2"},
	{"id": "i_xf3", "xd": "xd13", "nome": "Scalance XF3", "det": "folha 121", "icone": "clp", "qtd": 1, "pag": "121", "borne": "XD13.1.3 a XD13.1.5"},
]

var sim: EnergiaSim
var db := {}
var sel := "GB1"
var setor := "geral"
var sel_item := ""
var trechos: Array = []
var _pos := {}          # tag de componente -> canto
var _itens := {}        # id de item -> canto
var _textos: Array = []
var _blocos: Array = []
var _borne := Rect2()
var _caixa := Rect2()
var _t := 0.0
var _sel_antes := "GB1"

func _init() -> void:
	custom_minimum_size = Vector2(900, 560)
	mouse_filter = Control.MOUSE_FILTER_STOP
	db = JSON.parse_string(FileAccess.get_file_as_string("res://dados/energia.json"))
	abrir("geral")

func _centro(tag: String, lado: String) -> Vector2:
	var p: Vector2 = POS[tag]
	match lado:
		"d": return p + Vector2(LARG, ALT * 0.5)
		"e": return p + Vector2(0, ALT * 0.5)
		"b": return p + Vector2(LARG * 0.5, ALT)
		_: return p + Vector2(LARG * 0.5, 0)

func abrir(id: String) -> void:
	setor = id
	sel_item = ""
	_pos.clear()
	_itens.clear()
	_textos.clear()
	_blocos.clear()
	trechos = []
	if id == "geral":
		_montar_geral()
	elif id.begins_with("xd"):
		_montar_xd(id)
	else:
		_montar_base(id)
	setor_mudou.emit(id)
	queue_redraw()

func _itens_do(xd: String) -> Array:
	return ITENS.filter(func(i: Dictionary) -> bool: return i["xd"] == xd)

func total_cargas(xd: String) -> int:
	var n := 0
	for i in _itens_do(xd):
		n += int(i["qtd"])
	return n

# Setores bateria, potencia e prot24: cadeia principal nas posicoes de POS.
func _montar_base(id: String) -> void:
	for tag in NOS.get(id, []):
		_pos[tag] = POS[tag]
	var t: Array = []
	if id == "bateria":
		t.append(["bat", COR_48, [_centro("GB1", "d"), _centro("QB1", "e")]])
		var gx: float = _centro("GB1", "t").x
		t.append(["bat", COR_CARGA, [_centro("GB1", "t"), Vector2(gx, _centro("FC1", "e").y)]])
		t.append(["bat", COR_CARGA, [Vector2(gx, _centro("FC1", "e").y), _centro("FC1", "e")]])
		t.append(["bat", COR_CARGA, [Vector2(gx, _centro("FC2", "e").y), _centro("FC2", "e")]])
		t.append(["c1", COR_CARGA, [_centro("FC1", "d"), _centro("QA7", "e")]])
		t.append(["ch", COR_CARGA, [_centro("QA7", "d"), _centro("QA7", "d") + Vector2(10, 0)]])
		t.append(["c2", COR_CARGA, [_centro("FC2", "d"), _centro("FC2", "d") + Vector2(15, 0)]])
		t.append(["bus", COR_48, [_centro("QB1", "d"), _centro("QB1", "d") + Vector2(40, 0)]])
		_textos = [["Contatos de carga -AA1/-AA2", _centro("QA7", "d") + Vector2(16, 4), Tema.TXT],
			["Tomada de carga manual -XG2", _centro("FC2", "d") + Vector2(20, 4), Tema.TXT],
			["segue para a potência", _centro("QB1", "d") + Vector2(46, 4), Tema.MUT],
			["carga (FC1, FC2)", Vector2(20, 30), COR_CARGA], ["48 V", Vector2(20, 262), COR_48]]
	elif id == "potencia":
		t.append(["bat", COR_48, [_centro("GB1", "d"), _centro("QB1", "e")]])
		t.append(["bus", COR_48, [_centro("QB1", "d"), _centro("FC3", "e")]])
		var bx := 660.0
		var y0: float = _centro("FC3", "d").y
		t.append(["pw", COR_48, [_centro("FC3", "d"), Vector2(bx, y0)]])
		t.append(["pw", COR_48, [Vector2(bx, y0), Vector2(bx, _centro("FC6", "e").y)]])
		t.append(["pw", COR_48, [Vector2(bx, y0), Vector2(bx, _centro("FC14", "e").y)]])
		for tag in DRIVE_TXT:
			t.append(["d" + tag.substr(2), COR_48, [Vector2(bx, _centro(tag, "e").y), _centro(tag, "e")]])
			_textos.append([DRIVE_TXT[tag], POS[tag] + Vector2(LARG + 10, 26), Tema.MUT])
		_textos.append(["Potência: drives (XD3/XD4)", Vector2(430, 285), Tema.TXT])
		_textos.append(["48 V", Vector2(20, 262), COR_48])
	else:
		t.append(["pw", COR_48, [Vector2(_centro("FC3", "b").x, _centro("FC3", "b").y - 30), _centro("FC3", "b"), Vector2(_centro("FC3", "b").x, _centro("FC4", "e").y), _centro("FC4", "e")]])
		t.append(["a", COR_48, [_centro("FC4", "d"), _centro("TB1", "e")]])
		t.append(["v", COR_24, [_centro("TB1", "d"), _centro("FC5", "e")]])
		t.append(["v", COR_24, [_centro("TB1", "b"), _centro("FC11", "t")]])
		t.append(["br", COR_24, [_centro("FC11", "d"), _centro("FC11", "d") + Vector2(26, 0)]])
		t.append(["o", COR_24, [_centro("FC5", "d"), _centro("QA4", "e")]])
		t.append(["qa", COR_24, [_centro("QA4", "d"), _centro("QA4", "d") + Vector2(24, 0)]])
		t.append(["o", COR_24, [_centro("FC5", "b"), _centro("FC5", "b") + Vector2(0, 85)]])
		_pos["SF3"] = POS["SF3"]
		_textos = [["Freios", _centro("FC11", "d") + Vector2(32, 4), Tema.TXT],
			["2P1, 3P1, 4P1 → XD10, XD11, XD12", _centro("QA4", "d") + Vector2(30, 4), Tema.TXT],
			["Hibernação (5P1, direto) → XD13", _centro("SF3", "d") + Vector2(10, 4), Tema.TXT],
			["vem da potência (FC3)", Vector2(_centro("FC3", "b").x + 8, _centro("FC3", "b").y + 40), Tema.MUT],
			["24 V", Vector2(660, 440), COR_24]]
	trechos = t
	_ajustar()

# Setores XD: a borne a esquerda e os consumidores em uma ou duas colunas.
func _montar_xd(id: String) -> void:
	var its := _itens_do(id)
	var cor := COR_24
	var n := its.size()
	var cols := 2 if n > 5 else 1
	var linhas := int(ceil(float(n) / cols))
	var ymid := (linhas * 58.0 - 10.0) * 0.5
	_borne = Rect2(Vector2(0, ymid - 34), Vector2(160, 68))
	var bx := 190.0
	var t: Array = []
	var ch: String = XD[id]["chave"]
	var topo := -16.0
	if cols == 2:
		t.append([ch, cor, [Vector2(160, ymid), Vector2(bx, ymid), Vector2(bx, topo), Vector2(555, topo), Vector2(555, (linhas - 1) * 58.0 + IH * 0.5)]])
	var ult0 := (linhas - 1) * 58.0 + IH * 0.5
	t.append([ch, cor, [Vector2(160, ymid), Vector2(bx, ymid), Vector2(bx, IH * 0.5)]])
	t.append([ch, cor, [Vector2(bx, ymid), Vector2(bx, ult0)]])
	for i in n:
		var c := i % cols if cols == 2 else 0
		var r := i / cols if cols == 2 else i
		var p := Vector2(230 + c * 360, r * 58.0)
		_itens[its[i]["id"]] = p
		var xs := bx if c == 0 else 555.0
		t.append([ch, cor, [Vector2(xs, p.y + IH * 0.5), Vector2(p.x, p.y + IH * 0.5)]])
	trechos = t
	_ajustar()

func _ajustar() -> void:
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	for tag in _pos:
		mn = mn.min(_pos[tag])
		mx = mx.max(_pos[tag] + Vector2(LARG, ALT))
	for id in _itens:
		mn = mn.min(_itens[id])
		mx = mx.max(_itens[id] + Vector2(IW, IH))
	if setor.begins_with("xd"):
		mn = mn.min(_borne.position + Vector2(0, -30))
		mx = mx.max(_borne.end)
	for tx in _textos:
		mn = mn.min(tx[1] + Vector2(0, -16))
		mx = mx.max(tx[1] + Vector2(230, 6))
	_caixa = Rect2(mn - Vector2(24, 24), (mx - mn) + Vector2(48, 48))

func _montar_geral() -> void:
	_blocos = [
		{"id": "bateria", "nome": "Bateria e carga", "pos": Vector2(20, 230), "tam": Vector2(210, 100), "chave": "bat", "n": "5 componentes", "icone": "bateria", "cor": COR_48},
		{"id": "potencia", "nome": "Potência 48 V e drives", "pos": Vector2(320, 60), "tam": Vector2(250, 100), "chave": "pw", "n": "9 componentes", "icone": "drive", "cor": COR_48},
		{"id": "prot24", "nome": "24 V e proteção", "pos": Vector2(320, 400), "tam": Vector2(250, 100), "chave": "a", "n": "5 componentes + SF3", "icone": "fonte", "cor": COR_24},
		{"id": "xd10", "nome": "24 V Entradas (XD10)", "pos": Vector2(700, 30), "tam": Vector2(360, 100), "chave": "qa", "n": "%d cargas" % total_cargas("xd10"), "icone": "sensor", "cor": COR_24},
		{"id": "xd11", "nome": "24 V Controle (XD11)", "pos": Vector2(700, 150), "tam": Vector2(360, 100), "chave": "qa", "n": "%d cargas" % total_cargas("xd11"), "icone": "clp", "cor": COR_24},
		{"id": "xd12", "nome": "24 V Acionamentos (XD12)", "pos": Vector2(700, 270), "tam": Vector2(360, 100), "chave": "qa", "n": "%d cargas" % total_cargas("xd12"), "icone": "scanner", "cor": COR_24},
		{"id": "xd13", "nome": "Hibernação (XD13)", "pos": Vector2(700, 400), "tam": Vector2(360, 100), "chave": "o", "n": "%d cargas" % total_cargas("xd13"), "icone": "seletora", "cor": COR_24},
	]
	trechos = [
		["bus", COR_48, [Vector2(230, 280), Vector2(275, 280), Vector2(275, 110), Vector2(320, 110)]],
		["pw", COR_48, [Vector2(445, 160), Vector2(445, 400)]],
		["qa", COR_24, [Vector2(570, 450), Vector2(640, 450), Vector2(640, 80), Vector2(700, 80)]],
		["qa", COR_24, [Vector2(640, 200), Vector2(700, 200)]],
		["qa", COR_24, [Vector2(640, 320), Vector2(700, 320)]],
		["o", COR_24, [Vector2(570, 460), Vector2(700, 460)]],
	]
	_textos = [["via QB1", Vector2(240, 300), Tema.MUT], ["FC3 → FC4 → TB1", Vector2(455, 290), Tema.MUT],
		["via QA4", Vector2(578, 440), Tema.MUT], ["direto (5P1)", Vector2(578, 480), Tema.MUT]]
	_caixa = Rect2(Vector2(0, 0), Vector2(1100, 540))

func _fim(chave: String) -> bool:
	return sim != null and sim.aula == "" and sim.calc().get(chave, false)

func _escala() -> float:
	var area := Vector2(size.x, size.y - 150)
	return clampf(minf(area.x / _caixa.size.x, area.y / _caixa.size.y), 0.3, 1.5)

func _orig(esc: float) -> Vector2:
	var area := Vector2(size.x, size.y - 150)
	return Vector2(40, 44) + (area - _caixa.size * esc) * 0.5 - _caixa.position * esc + Vector2(-40, 0) * 0.0

func _p(v: Vector2) -> Vector2:
	var e := _escala()
	return _orig(e) + v * e

func atualizar(tag: String) -> void:
	sel = tag
	if tag != _sel_antes:
		_sel_antes = tag
		if SETOR_DE.has(tag) and SETOR_DE[tag] != setor:
			abrir(SETOR_DE[tag])
	queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	queue_redraw()

func _texto(txt: String, pos: Vector2, tam: int, cor: Color, centro := false) -> void:
	var f := ThemeDB.fallback_font
	var larg := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(f, Vector2(pos.x - (larg * 0.5 if centro else 0.0), pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _ponto(pts: Array, d: float) -> Vector2:
	for i in pts.size() - 1:
		var seg: float = pts[i].distance_to(pts[i + 1])
		if d <= seg:
			return pts[i].lerp(pts[i + 1], d / maxf(seg, 0.001))
		d -= seg
	return pts[pts.size() - 1]

func _comprimento(pts: Array) -> float:
	var c := 0.0
	for i in pts.size() - 1:
		c += pts[i].distance_to(pts[i + 1])
	return c

func _fios(c: Dictionary, s: float) -> void:
	var vivo_ok: bool = sim.aula == ""
	for tr in trechos:
		var pts: Array = tr[2]
		var vivo: bool = vivo_ok and c.get(tr[0], false)
		var cor: Color = tr[1] if vivo else COR_OFF
		for i in pts.size() - 1:
			draw_line(_p(pts[i]), _p(pts[i + 1]), Color(cor, 0.55 if vivo else 1.0), 3.0 * maxf(s, 0.7))
		if vivo:
			var comp := _comprimento(pts)
			for k in int(comp / ESPACO) + 1:
				var d := fposmod(_t * VEL + k * ESPACO, maxf(comp, ESPACO))
				if d <= comp:
					draw_circle(_p(_ponto(pts, d)), 3.6 * maxf(s, 0.8), cor.lightened(0.45))

func _caminho(c: Dictionary) -> void:
	var cad := {"bateria": ["GB1"], "potencia": ["GB1", "QB1", "FC3"], "prot24": ["GB1", "QB1", "FC3", "FC4", "TB1", "FC5", "QA4"],
		"xd10": ["GB1", "QB1", "FC3", "FC4", "TB1", "FC5", "QA4", "XD10"], "xd11": ["GB1", "QB1", "FC3", "FC4", "TB1", "FC5", "QA4", "XD11"],
		"xd12": ["GB1", "QB1", "FC3", "FC4", "TB1", "FC5", "QA4", "XD12"], "xd13": ["GB1", "QB1", "FC3", "FC4", "TB1", "FC5", "XD13"]}
	var flag := {"GB1": "bat", "QB1": "bus", "FC3": "pw", "FC4": "a", "TB1": "v", "FC5": "o", "QA4": "qa", "XD10": "qa", "XD11": "qa", "XD12": "qa", "XD13": "o"}
	if not cad.has(setor):
		return
	var x := 12.0
	_texto("Caminho desde a bateria:", Vector2(x, 20), 12, Tema.MUT)
	x += 158
	var lista: Array = cad[setor]
	for i in lista.size():
		var tag: String = lista[i]
		var on: bool = sim.aula == "" and c.get(flag[tag], false)
		var txt := "-" + tag
		_texto(txt, Vector2(x, 20), 13, Tema.VERDE if on else Tema.MUT)
		x += ThemeDB.fallback_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 6
		if i < lista.size() - 1:
			_texto("›", Vector2(x, 20), 13, Tema.MUT)
			x += 14

func _desenhar_comp(comp: Dictionary, r: Rect2, s: float) -> void:
	var tag: String = comp["tag"]
	var mut := Color("#8a96a3")
	var st: String = sim.estado.get(tag, "ok")
	var ct: bool = comp.get("tipo", "") == "ct"
	var bat: bool = comp.get("tipo", "") == "bat"
	if tag == "GB1" and sim.soc == 0:
		st = "trip"
	var oculto: bool = sim.aula != "" and st != "ok" and tag != "QA7"
	var rotulo: String
	match st:
		"ok": rotulo = "fechado" if ct else (str(sim.soc) + " %" if bat else "ligado")
		"open": rotulo = "aberto" if ct else "desligado"
		_: rotulo = "sem carga" if bat else "DESARMADO"
	if oculto:
		rotulo = "?"
		st = "ok"
	var fundo := Color("#3a2226") if st == "trip" else Color("#252b33")
	var borda := COR_OFF
	match st:
		"ok": borda = Tema.VERDE
		"open": borda = mut
		"trip": borda = Tema.VERMELHO
	draw_rect(r, fundo)
	draw_rect(r, borda, false, 1.5 * maxf(s, 0.8))
	if tag == sel:
		draw_rect(r.grow(2), Color("#ffd200"), false, 3.0)
	var ico := Icones.da(comp, 64)
	var dx := 0.0
	if ico != null:
		var li := minf(r.size.y - 6.0, 36.0 * maxf(s, 0.8))
		draw_texture_rect(ico, Rect2(r.position + Vector2(4, (r.size.y - li) * 0.5), Vector2(li, li)), false, Color(1, 1, 1, 0.55 if oculto else 1.0))
		dx = li * 0.5 + 2.0
	_texto("-" + tag, r.position + Vector2(r.size.x * 0.5 + dx, r.size.y * 0.42), int(12 * s + 3), Tema.TXT, true)
	_texto(rotulo, r.position + Vector2(r.size.x * 0.5 + dx, r.size.y * 0.8), int(11 * s + 2), mut, true)

func _caixa_icone(nome: String, r: Rect2, tit: String, sub: String, vivo: bool, destaque: bool, s: float) -> void:
	draw_rect(r, Color("#252b33"))
	draw_rect(r, Tema.VERDE if vivo else COR_OFF, false, 1.5 * maxf(s, 0.8))
	if destaque:
		draw_rect(r.grow(2), Color("#ffd200"), false, 3.0)
	var ico := Icones.textura(nome, 64)
	var li := minf(r.size.y - 8.0, 40.0 * maxf(s, 0.8))
	if ico != null:
		draw_texture_rect(ico, Rect2(r.position + Vector2(6, (r.size.y - li) * 0.5), Vector2(li, li)), false, Color(1, 1, 1, 1.0 if vivo else 0.6))
	var x := r.position.x + li + 14
	_texto(tit, Vector2(x, r.position.y + r.size.y * 0.42), int(12 * s + 3), Tema.TXT)
	_texto(sub, Vector2(x, r.position.y + r.size.y * 0.78), int(10 * s + 2), Tema.MUT)

func _draw() -> void:
	if sim == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1a1e23"))
	var c := sim.calc()
	var s := _escala()
	_caminho(c)
	_fios(c, s)
	var fs := int(12 * s + 2)
	for tx in _textos:
		_texto(tx[0], _p(tx[1]), fs, tx[2])
	if setor == "geral":
		for b in _blocos:
			var vivo := _fim(b["chave"])
			var r := Rect2(_p(b["pos"]), b["tam"] * s)
			draw_rect(r, Color("#252b33"))
			draw_rect(r, b["cor"] if vivo else COR_OFF, false, 2.0)
			var ico := Icones.textura(b["icone"], 64)
			if ico != null:
				draw_texture_rect(ico, Rect2(r.position + Vector2(10, 10) * s, Vector2(46, 46) * s), false, Color(1, 1, 1, 1.0 if vivo else 0.6))
			_texto(b["nome"], r.position + Vector2(66, 30) * s, int(14 * s + 3), Tema.TXT)
			_texto(b["n"], r.position + Vector2(66, 52) * s, int(11 * s + 2), Tema.MUT)
			_texto("energizado" if vivo else "sem tensão", r.position + Vector2(66, 76) * s, int(11 * s + 2), Tema.VERDE if vivo else Tema.MUT)
			_texto("clique para abrir", r.position + Vector2(r.size.x - 110 * s, r.size.y - 8 * s), int(9 * s + 2), Tema.MUT)
	elif setor.begins_with("xd"):
		var x: Dictionary = XD[setor]
		var vivo := _fim(x["chave"])
		var br := Rect2(_p(_borne.position), _borne.size * s)
		draw_rect(br, Color("#252b33"))
		draw_rect(br, COR_24 if vivo else COR_OFF, false, 2.0)
		_texto(x["nome"] + " · " + x["saida"], br.position + Vector2(br.size.x * 0.5, br.size.y * 0.42), int(13 * s + 3), Tema.TXT, true)
		_texto(x["via"], br.position + Vector2(br.size.x * 0.5, br.size.y * 0.78), int(10 * s + 2), Tema.MUT, true)
		for it in _itens_do(setor):
			var r := Rect2(_p(_itens[it["id"]]), Vector2(IW, IH) * s)
			_caixa_icone(it["icone"], r, "%s  ×%d" % [it["nome"], it["qtd"]], it["det"], vivo, it["id"] == sel_item, s)
	else:
		for tag in _pos:
			var r := Rect2(_p(_pos[tag]), Vector2(LARG, ALT) * s)
			if tag == "SF3":
				_caixa_icone("seletora", r, "-SF3", sim.sf3, _fim("o"), sel_item == "i_sf3", s)
				continue
			for comp in db.get("componentes", []):
				if comp["tag"] == tag:
					_desenhar_comp(comp, r, s)
	_ficha_item()

func _ficha_item() -> void:
	var y := size.y - 118
	draw_rect(Rect2(8, y, size.x - 16, 110), Color("#20262d"))
	var it := {}
	for i in ITENS:
		if i["id"] == sel_item:
			it = i
	if it.is_empty():
		var dica := "Clique em um bloco para abrir o setor." if setor == "geral" else "Clique em um item para ver a origem no projeto elétrico, ou em uma peça para usar a ficha ao lado."
		_texto(dica, Vector2(18, y + 28), 13, Tema.MUT)
		_texto("Ordem, nomes, bornes e páginas seguem o projeto elétrico; os caminhos dos fios são ilustrativos. Simulado, não valida segurança.", Vector2(18, y + 54), 11, Tema.MUT)
		return
	_texto("%s  ×%d" % [it["nome"], it["qtd"]], Vector2(18, y + 24), 15, Tema.TXT)
	_texto("Alimentação: %s (%s) · bornes %s" % [XD[it["xd"]]["nome"], XD[it["xd"]]["saida"], it["borne"]], Vector2(18, y + 48), 12, Tema.TXT)
	_texto("Origem: projeto elétrico E250905.AGV.001 R1V3, folha(s) %s · tags e borne lidos no esquema (confirmado); função só onde o título da folha diz." % it["pag"], Vector2(18, y + 72), 11, Tema.MUT)
	_texto("Estado: " + ("energizado" if _fim(XD[it["xd"]]["chave"]) else "sem tensão") + " (simulado)", Vector2(18, y + 96), 12, Tema.VERDE if _fim(XD[it["xd"]]["chave"]) else Tema.MUT)

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var s := _escala()
	if setor == "geral":
		for b in _blocos:
			if Rect2(_p(b["pos"]), b["tam"] * s).has_point(e.position):
				abrir(b["id"])
				return
		return
	for tag in _pos:
		if Rect2(_p(_pos[tag]), Vector2(LARG, ALT) * s).has_point(e.position):
			if tag == "SF3":
				sel_item = "i_sf3"
				queue_redraw()
			else:
				clicou.emit(tag)
			return
	for id in _itens:
		if Rect2(_p(_itens[id]), Vector2(IW, IH) * s).has_point(e.position):
			sel_item = id
			queue_redraw()
			return
