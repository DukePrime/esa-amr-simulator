class_name PaginaDiagrama
extends Control
# Aba "Diagrama de blocos" (EM REVISAO): o diagrama do TIA (tracao e direcao) com os blocos e ligacoes acendendo conforme o estado.
# Regra: estado so do que o ESA realmente tem. Com a ponte ligada (assumido) os drives seguem o PLC de teste; desligada, o mesmo
# simulador das abas CAN 1 comanda (origem mostrada como "simulado"). Bloco sem sinal fica apagado com selo H/N, sem valor inventado.
# Nada aqui valida seguranca. Selos: C confirmado (TIA/eletrico), H hipotese, N sem leitura no ESA.

var m: Control           # pagina.gd (acessa o main: amr, assumido, ligado, veiculo_plc, bg_forcado, plc_estado)
var _tela: Control
var _info: Label
var _origem: Label
var _sel := ""
var _t := 0.0
var _est := {}           # id do bloco -> {n: nivel, v: valor}
var _plc := false

# nivel: 0 parado/inativo, 1 ativo, 2 atencao/falha, 3 sem sinal no ESA
const W := 2420.0
const H := 1360.0
# id: [x, y, w, h, titulo, cor, linhas, tracejado, selo, fonte]
const BLOCOS := {
	"simove": [60, 60, 380, 165, "SIMOVE (LSimoveC)", "#9aa7b4", ["movimento do veículo", "velocidade e ângulo pedidos"], true, "H", "Comando do veículo: só se vê Habilitar e vNorm X/Y/A da DB de comando quando a ponte está ligada. A ligação dele com os blocos das rodas ainda não foi conferida no programa."],
	"wheel": [530, 150, 422, 176, "sys - Wheel", "#e0902a", ["agrupa sys - Train (tração)", "e sys - Steer (direção)", "RPM da roda"], false, "C", "Confirmado no export do TIA (cópia): sys - Wheel chama sys - Train e sys - Steer. Sem estado próprio lido pelo ESA."],
	"np": [60, 640, 380, 226, "NP_SteeringControl", "#4da3ff", ["FB141 · LSimoveC", "malha de ângulo P", "kP × desvio, limite, rampa"], true, "N", "Bloco fechado do LSimoveC: o ESA não lê o estado interno dele. Ligação tracejada = não conferida."],
	"steer": [530, 670, 422, 226, "sys - Steer (direção)", "#4da3ff", ["FB108 · Front/Rear.Steer", "lê o ângulo (°)", "zera o RPM no fim de curso"], false, "C", "Confirmado (L03): recebe RPM, lê o ângulo do encoder (sys - EncoderTZBOT) e zera o RPM do sentido bloqueado pelo fim de curso. Valor mostrado: RPM alvo que sai para o drive (%Q)."],
	"slaves": [1058, 40, 394, 200, "sys - canOpenSlaves", "#ff5c5c", ["FB122 · estado dos nós", "fora de Operational:", "falha e parada do grupo"], false, "N", "O estado dos nós (Operational) não chega pela ponte: o ESA não mostra este valor."],
	"moons": [1058, 360, 394, 226, "sys - MoonsBLDV", "#e6edf5", ["FB14 · um por drive", "alvo = RPM × 10000 / 60", "modo 3 (velocidade)"], false, "C", "Confirmado: instanciado dentro de sys - Train e sys - Steer (export do TIA). Valor: velocidade alvo do TL1 em pulsos/s, de %Q."],
	"cia": [1058, 640, 394, 196, "sys - CIA402", "#e6edf5", ["FB5 · partida do drive", "0x06 → 0x07 → 0x0F", "reset 0x80"], false, "C", "Confirmado: instanciado em sys - Train e sys - Steer. Valor: estado CiA 402 e controlword do TL1."],
	"q": [1557, 150, 378, 226, "Saídas %Q2000…2063", "#e6edf5", ["16 bytes por drive", "6040 controlword", "60FF velocidade alvo"], false, "C", "Mapa confirmado no TIA. Valor: controlword de cada drive (TL1 a TL4)."],
	"i": [1557, 640, 378, 226, "Entradas %I2000…2047", "#e6edf5", ["12 bytes por drive", "6041 statusword", "606C velocidade"], false, "C", "Mapa confirmado no TIA. Valor: statusword e código de erro de cada drive."],
	"cm": [2010, 210, 350, 196, "CM CAN -KF001.70", "#1fb5a6", ["RPDO/TPDO a cada SYNC", "CAN 1 · 1000 kbit/s"], false, "C", "Módulo CAN do PLC. Com a ponte ligada o valor mostra o estado do PLC de teste."],
	"drv": [2010, 640, 350, 166, "Drives TL1 a TL4", "#1fb5a6", ["nós 2 a 5", "tração e direção"], false, "C", "Drives virtuais do ESA (tração TL1/TL3, direção TL2/TL4). Valor: quantos estão com operação habilitada."],
	"enc": [1557, 1000, 378, 150, "Encoders BS1 e BS4", "#3ddc84", ["%ID2048 e %ID2052", "6004 posição (U32)"], false, "C", "Ângulo de direção lido do encoder (não do drive). No ESA os encoders são simulados por decisão de projeto; o endereço/nó reais são hipótese."],
	"bg": [2010, 1000, 350, 150, "BG1 a BG4", "#3ddc84", ["%I3.6 · %I3.7 · %I4.0 · %I4.1", "fins de curso da direção"], false, "C", "Ligação confirmada no FC - Read Inputs: BG1 = dianteiro direito, BG2 = dianteiro esquerdo, BG3 = traseiro direito, BG4 = traseiro esquerdo (o comentário das tags do TIA diverge; vale o programa). Ângulo de acionamento (92°): decisão de projeto."],
}
# id: [pontos..., bloco de origem]
const FIOS := {
	"w1": [[440, 140], [485, 140], [485, 232], [530, 232], "simove"],
	"w2": [[952, 232], [1005, 232], [1005, 470], [1058, 470], "wheel"],
	"w3": [[1452, 470], [1505, 470], [1505, 263], [1557, 263], "moons"],
	"w4": [[1935, 263], [2010, 263], "q"],
	"w5": [[2185, 406], [2185, 640], "cm"],
	"w6": [[1557, 753], [1452, 753], "i"],
	"w8": [[952, 783], [1005, 783], [1005, 540], [1058, 540], "steer"],
	"w9": [[440, 226], [440, 640], "simove"],
	"w10": [[440, 780], [530, 780], "np"],
	"w12": [[1747, 1000], [1747, 960], [740, 960], [740, 896], "enc"],
	"w13": [[2185, 1000], [2185, 1040], [600, 1040], [600, 896], "bg"],
	"w14": [[1255, 586], [1255, 640], "moons"],
	"w15": [[1452, 120], [2080, 120], [2080, 210], "slaves"],
	"w16": [[2010, 740], [1935, 740], "drv"],
}

class Tela extends Control:
	var pg
	func _draw() -> void:
		if pg != null:
			pg._desenhar(self)
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and pg != null:
			pg._clicar(ev.position, size.x / PaginaDiagrama.W)
	func _process(_dt: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

func _lbl(txt: String, cor := Tema.TXT, tam := 13) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_size_override("font_size", tam)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Tema.BG
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var rol := ScrollContainer.new()
	rol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rol)
	var mg := MarginContainer.new()
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		mg.add_theme_constant_override("margin_" + lado, 22)
	mg.add_theme_constant_override("margin_top", 16)
	mg.add_theme_constant_override("margin_bottom", 16)
	rol.add_child(mg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.add_child(v)
	v.add_child(_lbl("Diagrama de blocos · tração e direção (TIA)", Tema.TXT, 20))
	v.add_child(_lbl("Os blocos e as ligações acendem conforme o acionamento. Comande pela aba CAN 1 ou pelo TIA (com a ponte ligada): esta aba só mostra o estado. Em revisão; o ESA é didático e não valida segurança. Clique num bloco para ver selo, fonte e valor. Tracejado = ligação ainda não conferida no programa.", Tema.MUT, 12))
	_origem = _lbl("", Tema.AZUL, 13)
	v.add_child(_origem)
	_tela = Tela.new()
	_tela.pg = self
	_tela.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tela.custom_minimum_size = Vector2(900, 520)
	_tela.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(_tela)
	_info = _lbl("Clique num bloco para ver os detalhes.", Tema.TXT, 13)
	v.add_child(_info)
	v.add_child(_lbl("Sinais que chegam ao ESA: controlword, velocidade alvo, modo e rampas por drive (%Q); statusword, velocidade real e erro (%I); encoders de direção e BG1 a BG4; Habilitar e vNorm X/Y/A do comando (com a ponte). Sem leitura: estado interno de sys - Wheel, NP_SteeringControl e sys - canOpenSlaves (ficam apagados, selo N).", Tema.MUT, 11))
	v.add_child(_lbl("Fins de curso: no programa original (FC - Read Inputs), BG1 = dianteiro direito, BG2 = dianteiro esquerdo, BG3 = traseiro direito, BG4 = traseiro esquerdo. Sentido físico de direito e esquerdo: H hipótese.", Tema.MUT, 11))
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_atualizar())

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	if _t < 0.1:
		return
	_t = 0.0
	_atualizar()

func _hex(x: int) -> String:
	return "0x%04X" % (x & 0xffff)

func _atualizar() -> void:
	var main = m.m if m != null else null
	if main == null or main.amr == null:
		return
	_plc = bool(main.assumido)
	_origem.text = "Estado: PLC de teste (ponte ligada)" if _plc else "Estado: simulado (ponte desligada; o simulador das abas CAN 1 comanda)"
	_origem.add_theme_color_override("font_color", Tema.ROXO if _plc else Tema.AZUL)
	var ds: Array = []
	for i in 4:
		ds.append(main.amr.drives["TL%d" % (i + 1)])
	var cpr := 10000.0
	var ativo := 0
	var erro := false
	var falha := false
	for d in ds:
		if d.is_online() and d.state == Cia402.OPERATION_ENABLED:
			ativo += 1
		if d.error_code != 0:
			erro = true
		if d.state == Cia402.FAULT:
			falha = true
	var pps := func(d) -> int: return roundi(float(d.target_velocity) * cpr / 60.0)
	var rpm_t := func(d) -> int: return roundi(float(d.target_velocity))
	var fr: float = main.amr.steer_angle_deg(0)
	var re: float = main.amr.steer_angle_deg(1)
	var ls: int = AmrMap.limit_switches(fr, re) & ~int(main.bg_forcado) & 15
	var bgs: Array = []
	for b in 4:
		if (ls & (1 << b)) == 0:
			bgs.append("BG%d" % (b + 1))
	_est.clear()
	# SIMOVE: so com ponte e a DB de comando (veiculo)
	var vei: Dictionary = main.veiculo_plc if main.ligado else {}
	if vei.is_empty():
		_est["simove"] = {"n": 3, "v": "sem sinal"}
	else:
		var hab := bool(vei.get("ativo", false))
		_est["simove"] = {"n": 1 if hab else 0, "v": "Habilitar %s" % ("sim" if hab else "não"), "x": "vNorm X %s · Y %s · A %s" % [str(vei.get("x", 0)), str(vei.get("y", 0)), str(vei.get("a", 0))]}
	var st: int = rpm_t.call(ds[1])
	var st2: int = rpm_t.call(ds[3])
	var p1: int = pps.call(ds[0])
	var p3: int = pps.call(ds[2])
	_est["wheel"] = {"n": 3, "v": "sem estado próprio"}
	_est["np"] = {"n": 3, "v": "sem leitura"}
	_est["steer"] = {"n": 2 if not bgs.is_empty() else (1 if (st != 0 or st2 != 0) else 0), "v": "F %d · T %d rpm" % [st, st2]}
	_est["slaves"] = {"n": 3, "v": "sem leitura"}
	_est["moons"] = {"n": 1 if p1 != 0 or p3 != 0 else 0, "v": "alvo TL1 %d pps" % p1}
	var d0: VirtualDrive = ds[0]
	_est["cia"] = {"n": 2 if falha else (1 if ativo > 0 else 0), "v": "%s · %s" % [String(Cia402.STATE_LABEL_PT.get(d0.state, d0.state)), _hex(d0.control_word)]}
	var cws: Array = []
	var sws: Array = []
	for d in ds:
		cws.append(_hex(d.control_word))
		sws.append(_hex(d.status_word()))
	_est["q"] = {"n": 1 if ativo > 0 else 0, "v": "cw " + " ".join(cws.slice(0, 2)), "x": "controlword TL1..TL4: " + " ".join(cws)}
	_est["i"] = {"n": 2 if erro else (1 if ativo > 0 else 0), "v": "sw " + " ".join(sws.slice(0, 2)), "x": "statusword TL1..TL4: " + " ".join(sws)}
	_est["cm"] = {"n": 1 if ativo > 0 else 0, "v": ("PLC: " + main.plc_estado) if (_plc and main.plc_estado != "") else "simulado"}
	_est["drv"] = {"n": 2 if (erro or falha) else (1 if ativo > 0 else 0), "v": "%d de 4 habilitados" % ativo}
	_est["enc"] = {"n": 1, "v": "F %.1f° · T %.1f°" % [fr, re]}
	_est["bg"] = {"n": 2 if not bgs.is_empty() else 0, "v": (" ".join(bgs) + " atuado") if not bgs.is_empty() else "livres"}
	if _sel != "":
		_mostrar(_sel)
	_tela.queue_redraw()

func _nivel(id: String) -> int:
	return int((_est.get(id, {}) as Dictionary).get("n", 3))

func _cor_nivel(n: int, base: Color) -> Color:
	match n:
		1: return Tema.VERDE
		2: return Tema.VERMELHO
		3: return Color(base, 0.35)
	return base

func _desenhar(c: Control) -> void:
	var s: float = c.size.x / W
	c.custom_minimum_size.y = H * s
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var f: Font = ThemeDB.fallback_font
	var fase := fmod(Time.get_ticks_msec() / 1000.0 * 1.6, 1.0)
	# fios (atras dos blocos)
	for k in FIOS:
		var fio: Array = FIOS[k]
		var pts := PackedVector2Array()
		for i in fio.size() - 1:
			pts.append(Vector2(fio[i][0], fio[i][1]))
		var n := _nivel(String(fio[fio.size() - 1]))
		if n == 1:
			_tracejar(c, pts, Tema.VERDE, 7.0, fase)
		elif n == 2:
			c.draw_polyline(pts, Tema.VERMELHO, 7.0)
		else:
			c.draw_polyline(pts, Color(Tema.MUT, 0.45 if n == 0 else 0.22), 4.0)
	for id in BLOCOS:
		var b: Array = BLOCOS[id]
		var r := Rect2(b[0], b[1], b[2], b[3])
		var n := _nivel(id)
		var cor := Color(String(b[5]))
		var borda := _cor_nivel(n, cor)
		var fundo := Color(Tema.CARD, 1.0)
		if n == 1:
			fundo = Color(Tema.VERDE, 0.13)
		elif n == 2:
			fundo = Color(Tema.VERMELHO, 0.16)
		c.draw_rect(r, Tema.CARD, true)
		c.draw_rect(r, fundo, true)
		if bool(b[7]) or n == 3:
			_tracejar_rect(c, r, borda, 4.0)
		else:
			c.draw_rect(r, borda, false, 4.0)
		if id == _sel:
			c.draw_rect(r.grow(8), Tema.AMBAR, false, 3.0)
		var txtc := Tema.TXT if n != 3 else Tema.MUT
		c.draw_string(f, Vector2(r.position.x, r.position.y + 40), String(b[4]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30, _cor_nivel(n, cor) if n != 3 else Tema.MUT)
		var ls: Array = b[6]
		for i in ls.size():
			c.draw_string(f, Vector2(r.position.x, r.position.y + 76 + i * 28), String(ls[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 21, txtc)
		var e: Dictionary = _est.get(id, {})
		var v := String(e.get("v", ""))
		var vc := Tema.VERDE if n == 1 else (Tema.VERMELHO if n == 2 else (Tema.AMBAR if n == 0 else Tema.MUT))
		if v != "":
			c.draw_string(f, Vector2(r.position.x, r.end.y - 14), v, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, vc)
		# selo
		c.draw_string(f, Vector2(r.end.x - 26, r.position.y - 8), String(b[8]), HORIZONTAL_ALIGNMENT_LEFT, 30, 22, Tema.VERDE if b[8] == "C" else (Tema.AMBAR if b[8] == "H" else Tema.VERMELHO))
	c.draw_string(f, Vector2(60, 1300), "Sequência: comando → roda → MoonsBLDV / CIA402 → %Q → CM CAN → drive; o retorno volta por %I e o ângulo vem do encoder, não do drive.", HORIZONTAL_ALIGNMENT_LEFT, 2300, 22, Tema.MUT)
	c.draw_string(f, Vector2(60, 1334), "Legenda: verde = ativo · vermelho = atenção/falha · âmbar = parado · cinza tracejado = sem leitura no ESA · selo: C confirmado, H hipótese, N sem leitura.", HORIZONTAL_ALIGNMENT_LEFT, 2300, 22, Tema.MUT)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _tracejar(c: Control, pts: PackedVector2Array, cor: Color, larg: float, fase: float) -> void:
	var dash := 18.0
	var per := 28.0
	var off := fase * per
	var s0 := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var l := a.distance_to(b)
		if l <= 0.0:
			continue
		var dir := (b - a) / l
		var k := floori((s0 - off) / per) - 1
		while true:
			var u := k * per + off
			if u > s0 + l:
				break
			var u0 := maxf(u, s0)
			var u1 := minf(u + dash, s0 + l)
			if u1 > u0:
				c.draw_line(a + dir * (u0 - s0), a + dir * (u1 - s0), cor, larg)
			k += 1
		s0 += l

func _tracejar_rect(c: Control, r: Rect2, cor: Color, larg: float) -> void:
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	_tracejar(c, p, cor, larg, 0.0)

func _clicar(pos: Vector2, s: float) -> void:
	var p := pos / s
	for id in BLOCOS:
		var b: Array = BLOCOS[id]
		if Rect2(b[0], b[1], b[2], b[3]).has_point(p):
			_sel = "" if _sel == id else id
			_mostrar(_sel)
			_tela.queue_redraw()
			return

func _mostrar(id: String) -> void:
	if id == "":
		_info.text = "Clique num bloco para ver os detalhes."
		return
	var b: Array = BLOCOS[id]
	var e: Dictionary = _est.get(id, {})
	var orig := "sem leitura no ESA" if _nivel(id) == 3 else ("PLC de teste" if _plc else "simulado")
	var txt := "%s · selo %s · origem do valor: %s" % [String(b[4]), String(b[8]), orig]
	if String(e.get("v", "")) != "":
		txt += "\nValor: " + String(e["v"])
	if e.has("x"):
		txt += "\n" + String(e["x"])
	txt += "\n" + String(b[9])
	_info.text = txt
