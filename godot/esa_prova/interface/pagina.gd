extends Control
# Pagina do ESA em Godot: replica a interface de ui/index.html (drive virtual MOONS), na mesma ordem:
# cabecalho; 3 colunas (Ligacao com o PLC | Resposta do drive | Comando do PLC); Painel de operacao + Falhas;
# AMR com dois modulos; Vista 3D; Graficos; Parametros; Registro de eventos.

const CONFIG_FIELDS := [
	["maxVelocity", "Velocidade máxima", "rpm", "Teto de velocidade. Pedidos acima disso são cortados."],
	["accel", "Aceleração", "rpm/s", "Quanto a velocidade sobe por segundo ao acelerar. Menor = rampa mais lenta."],
	["decel", "Desaceleração", "rpm/s", "Quanto a velocidade cai por segundo ao frear em operação."],
	["quickStopDecel", "Parada rápida / falha", "rpm/s", "Rampa de freio da parada rápida (0002) e da falha. Costuma ser mais forte que a normal."],
	["coastDecel", "Parada por inércia (sem habilitar)", "rpm/s", "Quando o drive não está habilitado, o eixo para por inércia, bem devagar."],
	["profileVelocity", "Velocidade do perfil (modo posição)", "rpm", "No modo posição, a velocidade de cruzeiro entre sair e chegar ao alvo."],
	["countsPerRev", "Contagens por volta", "cnt", "Quantas contagens do encoder valem uma volta do motor. Liga rpm a contagens."],
	["positionMin", "Limite de posição mínimo", "cnt", "Menor posição aceita. Na direção representa o fim de curso."],
	["positionMax", "Limite de posição máximo", "cnt", "Maior posição aceita. Na direção representa o fim de curso."],
]
const FIELDS_AMR := [
	["wheelDiameterM", "Diâmetro da roda", "m", "Diâmetro da roda de tração. Com a redução, converte rpm do motor em velocidade do veículo."],
	["tractionGearRatio", "Redução da tração", ":1", "Voltas do motor para uma volta da roda."],
	["steeringCountsPerDeg", "Contagens por grau (direção)", "cnt/°", "Quantas contagens do drive de direção valem 1° de giro da roda."],
	["moduleSpacingM", "Distância entre módulos", "m", "Distância entre os dois módulos de tração e direção. Define o raio das curvas."],
]
const COMANDOS := [
	[0x0006, "Pronto para ligar", "Shutdown: sai de Ligação bloqueada para Pronto para ligar. Primeiro passo da partida."],
	[0x0007, "Ligar", "Switch on: de Pronto para Ligado. Potência ligada, eixo ainda sem obedecer."],
	[0x000f, "Habilitar operação", "Enable operation: de Ligado para Operação habilitada. Só agora o eixo obedece velocidade e posição."],
	[0x0002, "Parada rápida", "Freia o eixo com a rampa de parada rápida e termina em Ligação bloqueada."],
	[0x0000, "Cortar tensão", "Disable voltage: corta a tensão e o eixo para por inércia, devagar."],
	[0x0080, "Reset de falha", "Só funciona na borda de subida do bit 7 e com o drive em falha. Depois refaça a partida."],
]

var m: Control
var w := {}                      # id -> widget
var rolagem: ScrollContainer
var energia: PaginaEnergia
var can2: PaginaCan2
var sensores: PaginaSensores
var diagrama: PaginaDiagrama
var paginas := {}                # id da aba -> Control (abas de sistema)
const SISTEMAS := [["seguranca", "Segurança"], ["elevacao", "Elevação"], ["navegacao", "Navegação"], ["ihm", "IHM"], ["automacao", "Automação e comunicação"]]
var _bt_abas := {}
var _t := 0.0
var _sync := false               # evita realimentar sliders alterados por codigo
var _cfg_box: VBoxContainer
var _log_ult := -1
var _timers := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Tema.BG
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var raiz := VBoxContainer.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 0)
	add_child(raiz)
	raiz.add_child(_cabecalho())
	raiz.add_child(_abas())
	rolagem = ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	raiz.add_child(rolagem)
	var mg := MarginContainer.new()
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		mg.add_theme_constant_override("margin_" + lado, 22)
	mg.add_theme_constant_override("margin_top", 16)
	mg.add_theme_constant_override("margin_bottom", 8)
	rolagem.add_child(mg)
	energia = PaginaEnergia.new()
	energia.size_flags_vertical = Control.SIZE_EXPAND_FILL
	energia.visible = false
	raiz.add_child(energia)
	can2 = PaginaCan2.new()
	can2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	can2.visible = false
	raiz.add_child(can2)
	sensores = PaginaSensores.new()
	sensores.m = self
	sensores.can2 = can2
	sensores.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sensores.visible = false
	raiz.add_child(sensores)
	diagrama = PaginaDiagrama.new()
	diagrama.m = self
	diagrama.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diagrama.visible = false
	raiz.add_child(diagrama)
	for s in SISTEMAS:
		var arq := "res://dados/%s.json" % s[0]
		if FileAccess.file_exists(arq):
			var pg := PaginaSistema.new(arq)
			pg.size_flags_vertical = Control.SIZE_EXPAND_FILL
			pg.visible = false
			raiz.add_child(pg)
			paginas[s[0]] = pg
	var pagina := VBoxContainer.new()
	pagina.add_theme_constant_override("separation", 14)
	pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.add_child(pagina)
	pagina.add_child(_faixa_can1())
	pagina.add_child(_linha([_card_ligacao(), _card_resposta(), _card_comando()], [1, 1, 1]))
	pagina.add_child(_linha([_card_painel(), _card_falhas()], [2, 1]))
	pagina.add_child(_card_veiculo())
	pagina.add_child(_card_3d())
	pagina.add_child(_card_graficos())
	pagina.add_child(_linha([_card_params(), _card_log(), Control.new()], [1, 1, 1]))
	var rodape := _par("ESA · material didático. Valores de statusword são típicos do CiA 402 e ainda não foram conferidos com o manual da MOONS.")
	pagina.add_child(rodape)
	ao_selecionar()

# Faixa que diz a rede CAN e o modulo desta aba (CAN 1, -KF001.70).
func _faixa_can1() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color("#16202c"), Tema.AZUL, 8, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(_rot("REDE CAN 1 · módulo CM CAN -KF001.70 (ET 200SP) · Tração e direção · %IB/%QB 1999 (gerenciamento) e 2000 em diante", Tema.AZUL, 14))
	v.add_child(_par("Nesta rede (projeto elétrico, folhas 72 e 73): drives TL1, TL2, TL3 e TL4; encoders BS1 e BS4 (%ID2048, %ID2052); sensor Götting BG20 (%I2056.0, %QW2064). Nós do TIA: M1 a M4, ENC1, ENC2 e ANT1 (desabilitado). A associação M1-M4 e ENC1/ENC2 aos drives e encoders é HIPÓTESE (pela ordem dos endereços); o node ID real não foi identificado.", Tema.MUT, 12))
	v.add_child(_par("Esta é a aba com a ligação opcional ao PLC de teste. A aba CAN 2 (elevação) é só simulada.", Tema.AMBAR, 12))
	return p

# Abas: Drive virtual (pagina original) e Energia (simulada, sem PLC).
func _abas() -> Control:
	var pc := PanelContainer.new()
	var sb := Tema.caixa(Color("#0e141b"), Tema.LINHA, 0, 6)
	sb.content_margin_left = 22
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	pc.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	pc.add_child(h)
	var abas: Array = [["drive", "Drive virtual · CAN 1"], ["can2", "Drive virtual · CAN 2"], ["energia", "Energia"], ["sensores", "Sensores e E/S"], ["diagrama", "Diagrama de blocos"]]
	for s in SISTEMAS:
		if FileAccess.file_exists("res://dados/%s.json" % s[0]):
			abas.append(s)
	for a in abas:
		var id: String = a[0]
		var b := _botao(a[1], func() -> void: mostrar_aba(id), "ghost")
		_bt_abas[id] = b
		h.add_child(b)
	h.add_child(_par("Abas de sistema: SIMULADAS, sem PLC e sem escrita no PLC. As demais abas virão uma por vez.", Tema.MUT, 12))
	mostrar_aba("drive")
	return pc

func mostrar_aba(id: String) -> void:
	if rolagem != null:
		rolagem.visible = id == "drive"
	if energia != null:
		energia.visible = id == "energia"
	if can2 != null:
		can2.visible = id == "can2"
	if sensores != null:
		sensores.visible = id == "sensores"
	if diagrama != null:
		diagrama.visible = id == "diagrama"
	for k in paginas:
		(paginas[k] as Control).visible = id == k
	var nomes := {"drive": "Drive virtual MOONS · CAN 1 · -KF001.70 · Tração e direção", "can2": "Drive virtual MOONS · CAN 2 · -KF001.71 · Elevação", "energia": "Energia", "sensores": "Sensores e E/S", "diagrama": "Diagrama de blocos · tração e direção", "seguranca": "Segurança", "elevacao": "Elevação", "navegacao": "Navegação", "ihm": "IHM", "automacao": "Automação e comunicação"}
	if w.has("cab_titulo"):
		(w["cab_titulo"] as Label).text = "ESA · " + String(nomes.get(id, id))
		(w["cab_sub"] as Control).visible = id == "drive"
		(w["cab_ctrl"] as Control).visible = id == "drive"
	for k in _bt_abas:
		Tema.aplicar_tipo(_bt_abas[k], "ativo" if k == id else "ghost")

func rolar(y: int) -> void:
	rolagem.scroll_vertical = y

# ============================================================ helpers de interface
func _linha(cards: Array, razoes: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in cards.size():
		var c: Control = cards[i]
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = razoes[i]
		c.size_flags_vertical = Control.SIZE_FILL
		h.add_child(c)
	return h

func _rot(txt: String, cor := Tema.MUT, tam := 13) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_size_override("font_size", tam)
	return l

func _par(txt: String, cor := Tema.MUT, tam := 12) -> Label:
	var l := _rot(txt, cor, tam)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 40
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _ajuda(txt: String) -> Control:
	var l := Label.new()
	l.text = "?"
	l.tooltip_text = txt
	l.custom_minimum_size = Vector2(16, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Tema.AZUL)
	var sb := Tema.caixa(Tema.BOTAO, Color("#3b4d66"), 8, 0)
	l.add_theme_stylebox_override("normal", sb)
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_HELP
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _pilula(txt: String, tipo: String) -> PanelContainer:
	var p := PanelContainer.new()
	var l := _rot(txt, Tema.AMBAR, 11)
	l.name = "t"
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pilula_tipo(p, tipo)
	return p

func _pilula_tipo(p: PanelContainer, tipo: String) -> void:
	var cor := Tema.AMBAR
	var borda := Color("#7a5a17")
	if tipo == "ok":
		cor = Tema.VERDE
		borda = Color("#1f6b45")
	elif tipo == "bad":
		cor = Tema.VERMELHO
		borda = Color("#7a2a2a")
	var sb := Tema.caixa(Color(0, 0, 0, 0), borda, 99, 0)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	(p.get_node("t") as Label).add_theme_color_override("font_color", cor)

func _card(titulo: String, sub := "", ajuda := "") -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARD, Tema.LINHA, 10, 14))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 6)
	var t := _rot(titulo, Tema.TXT, 15)
	t.add_theme_font_override("font", _negrito())
	h.add_child(t)
	if sub != "":
		h.add_child(_rot(sub, Tema.MUT, 13))
	if ajuda != "":
		h.add_child(_ajuda(ajuda))
	v.add_child(h)
	v.set_meta("card", pc)
	v.set_meta("cab", h)
	pc.set_meta("conteudo", v)
	return v

func _negrito() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe UI", "Arial"])
	f.font_weight = 700
	return f

func _cardroot(v: VBoxContainer) -> Control:
	return v.get_meta("card") as Control

func _botao(txt: String, cb: Callable, tipo := "", ajuda := "") -> Button:
	var b := Button.new()
	b.text = txt
	b.pressed.connect(cb)
	if tipo != "":
		Tema.aplicar_tipo(b, tipo)
	if ajuda != "":
		b.tooltip_text = ajuda
	return b

func _kv(rotulo: String, ajuda := "", mono := true) -> Dictionary:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, Tema.LINHA, 8, 9))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	pc.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var r := _rot(rotulo, Tema.MUT, 11)
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size.x = 30
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(r)
	if ajuda != "":
		h.add_child(_ajuda(ajuda))
	v.add_child(h)
	var val := _rot("—", Tema.TXT, 16)
	if mono:
		val.add_theme_font_override("font", Tema.mono())
	val.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	val.custom_minimum_size.x = 30
	v.add_child(val)
	return {"box": pc, "val": val}

func _grade(cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g

func _dica(txt: String) -> Label:
	return _par(txt, Tema.MUT, 12)

func _sub(titulo: String) -> Label:
	return _rot(titulo, Tema.MUT, 11)

func _titulo_sub(box: VBoxContainer, titulo: String, ajuda := "") -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.add_child(_rot(titulo, Tema.MUT, 12))
	if ajuda != "":
		h.add_child(_ajuda(ajuda))
	box.add_child(h)

# campo numerico com − e +: [rotulo ........][−][valor][+] unidade (?)
func _campo_num(id: String, rotulo: String, unidade: String, mn: float, mx: float, passo: float, cb: Callable, ajuda := "", inteiro := false, largura := 64.0, habilitado := true) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r := _par(rotulo, Tema.TXT, 13)
	h.add_child(r)
	var menos := Button.new()
	menos.text = "−"
	menos.custom_minimum_size = Vector2(30, 0)
	var ed := LineEdit.new()
	ed.text = "0"
	ed.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ed.custom_minimum_size = Vector2(largura, 0)
	var mais := Button.new()
	mais.text = "+"
	mais.custom_minimum_size = Vector2(30, 0)
	h.add_child(menos)
	h.add_child(ed)
	h.add_child(mais)
	h.add_child(_rot(unidade, Tema.MUT, 12))
	if ajuda != "":
		h.add_child(_ajuda(ajuda))
		r.tooltip_text = ajuda
	var aplicar := func(v: float) -> void:
		var vv := clampf(v, mn, mx)
		vv = roundf(vv) if inteiro else roundf(vv * 100.0) / 100.0
		ed.text = str(int(vv)) if inteiro or is_equal_approx(vv, roundf(vv)) else str(vv)
		cb.call(vv)
	menos.pressed.connect(func() -> void: aplicar.call(ed.text.to_float() - passo))
	mais.pressed.connect(func() -> void: aplicar.call(ed.text.to_float() + passo))
	ed.text_submitted.connect(func(t: String) -> void: aplicar.call(t.to_float()))
	ed.focus_exited.connect(func() -> void: aplicar.call(ed.text.to_float()))
	w[id] = ed
	w[id + "_menos"] = menos
	w[id + "_mais"] = mais
	return h

func _set_num(id: String, v: float) -> void:
	var ed: LineEdit = w[id]
	if ed.has_focus():
		return
	ed.text = str(int(v)) if is_equal_approx(v, roundf(v)) else str(snappedf(v, 0.01))

func _habilitar_num(id: String, hab: bool) -> void:
	(w[id] as LineEdit).editable = hab
	(w[id + "_menos"] as Button).disabled = not hab
	(w[id + "_mais"] as Button).disabled = not hab

func _opcao(rotulo: String, ajuda: String, itens: Array, cb: Callable, id: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.add_child(_rot(rotulo, Tema.MUT, 12))
	if ajuda != "":
		h.add_child(_ajuda(ajuda))
	v.add_child(h)
	var ob := OptionButton.new()
	for it in itens:
		ob.add_item(it)
	ob.item_selected.connect(cb)
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(ob)
	w[id] = ob
	return v

func _slider(id: String, rotulo: String, ajuda: String, mn: float, mx: float, passo: float, cb: Callable) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var h := HBoxContainer.new()
	h.add_child(_rot(rotulo, Tema.MUT, 12))
	h.add_child(_ajuda(ajuda))
	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(esp)
	v.add_child(h)
	var saida := _rot("0", Tema.TXT, 13)
	saida.add_theme_font_override("font", Tema.mono())
	v.add_child(saida)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = passo
	s.custom_minimum_size = Vector2(60, 22)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(vv: float) -> void:
		if not _sync:
			cb.call(vv))
	v.add_child(s)
	w[id] = s
	w[id + "_saida"] = saida
	return v

# ============================================================ cabecalho
func _cabecalho() -> Control:
	var pc := PanelContainer.new()
	var sb := Tema.caixa(Color("#131a23"), Tema.LINHA, 0, 14)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	pc.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	pc.add_child(h)
	var marca := VBoxContainer.new()
	marca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marca.add_theme_constant_override("separation", 2)
	var t := _rot("ESA · Drive virtual MOONS", Tema.TXT, 20)
	t.add_theme_font_override("font", _negrito())
	marca.add_child(t)
	w["cab_titulo"] = t
	var p := HBoxContainer.new()
	p.add_theme_constant_override("separation", 6)
	p.add_child(_rot("Comporta-se como um drive CANopen (CiA 402) visto pelo PLC.", Tema.MUT, 14))
	p.add_child(_pilula("Etapa 1: sem PLC, sem PLCSIM", "warn"))
	p.add_child(_ajuda("Nesta etapa só existe o drive e esta tela. Você faz o papel do PLC. A ligação com o PLCSIM Advanced vem na etapa 3."))
	marca.add_child(p)
	w["cab_sub"] = p
	h.add_child(marca)
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 12)
	tb.size_flags_vertical = Control.SIZE_SHRINK_END
	var itens: Array = []
	for k in ["TL1", "TL2", "TL3", "TL4"]:
		itens.append("%s · %s (módulo %d)" % [k, "Tração" if k in ["TL1", "TL3"] else "Direção", 1 if k in ["TL1", "TL2"] else 2])
	tb.add_child(_opcao("Drive", "Escolha qual dos quatro drives mostrar e comandar nas colunas 1 a 3. TL1 e TL3 são tração (modo velocidade); TL2 e TL4 são direção (modo posição).", itens, func(i: int) -> void: m.selecionar("TL%d" % (i + 1)), "preset"))
	var nv := VBoxContainer.new()
	var nh := HBoxContainer.new()
	nh.add_child(_rot("Nó CANopen", Tema.MUT, 12))
	nh.add_child(_ajuda("Endereço do drive na rede CANopen (1 a 127). PROVISÓRIO: o real vem do projeto TIA. Só muda os COB-IDs mostrados nos bytes de rede."))
	nv.add_child(nh)
	var ne := LineEdit.new()
	ne.text = "1"
	ne.custom_minimum_size = Vector2(90, 0)
	ne.text_submitted.connect(func(s: String) -> void: m.drive.node_id = clampi(s.to_int(), 1, 127))
	ne.focus_exited.connect(func() -> void: m.drive.node_id = clampi(ne.text.to_int(), 1, 127))
	nv.add_child(ne)
	w["nodeId"] = ne
	tb.add_child(nv)
	tb.add_child(_opcao("Velocidade da simulação", "Acelera o tempo da simulação para você não esperar as rampas.", ["1×", "2×", "5×"], func(i: int) -> void: m.vel_sim = [1, 2, 5][i], "speed"))
	var rb := _botao("Reiniciar drive", func() -> void: m.reiniciar_tudo(), "ghost", "Volta o drive ao estado inicial (posição zero, sem falhas).")
	tb.add_child(rb)
	h.add_child(tb)
	w["cab_ctrl"] = tb
	return pc

# ============================================================ 1. Ligacao com o PLC
func _card_ligacao() -> Control:
	var v := _card("Ligação com o PLC", "ponte PLCSIM Advanced", "Liga o drive virtual a um PLC de verdade (simulado no PLCSIM Advanced) por meio da ponte, um programa do Windows que roda no seu PC. Aqui o Godot faz o papel da página web: alimenta os 4 drives virtuais e os encoders de direção (POST /io4) e comanda o PLC de teste pelo painel (POST /cmd). Só a instância AMR_Test.")
	var pill := _pilula("desligada", "warn")
	(v.get_meta("cab") as Control).add_child(pill)
	w["linkPill"] = pill
	var b := _botao("Conectar ao PLC", func() -> void: m.conectar_plc(), "primary", "Liga ou desliga a troca de dados com a ponte (127.0.0.1:8402). A ponte precisa estar rodando: bridge\\EXECUTAR-parte3.bat. ATENÇÃO: ao conectar, esta tela assume a ponte e a página web, se estiver conectada, é desconectada.")
	w["linkBtn"] = b
	v.add_child(b)
	var bu := _botao("Usar esta página", func() -> void: m.conectar_plc(true), "danger", "Outra página está conectada à ponte. Este botão assume a ponte e desconecta a outra.")
	bu.visible = false
	w["linkUse"] = bu
	v.add_child(bu)
	var g := _grade(2)
	var k1 := _kv("PLC → drive · 16 B", "Os 16 bytes de saída do drive selecionado (ControlWord, velocidade em pulsos/s, modo, cópia do modo, aceleração e desaceleração), na ordem CANopen. Vêm do PLC e são aplicados ao drive.")
	var k2 := _kv("drive → PLC · 12 B", "Os 12 bytes de entrada do drive selecionado (StatusWord, velocidade real em pulsos/s, erro, corrente, temperatura). Tudo 00 significa sem resposta.")
	g.add_child(k1["box"])
	g.add_child(k2["box"])
	w["lkQb"] = k1["val"]
	w["lkIb"] = k2["val"]
	for k in [k1, k2]:
		(k["val"] as Label).add_theme_font_size_override("font_size", 12)
	v.add_child(g)
	var msg := _dica("")
	w["linkMsg"] = msg
	v.add_child(msg)
	return _cardroot(v)

# ============================================================ 2. Resposta do drive
func _card_resposta() -> Control:
	var v := _card("Resposta do drive", "o que o PLC lê", "O que o PLC lê de volta do drive (TPDOs): status, velocidade, posição e erro.")
	var est := PanelContainer.new()
	w["estadoBox"] = est
	est.add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, Tema.LINHA, 8, 12))
	var eh := HBoxContainer.new()
	var en := _rot("—", Tema.TXT, 18)
	en.add_theme_font_override("font", _negrito())
	en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	en.tooltip_text = "Estado da máquina CiA 402. Caminho normal: Ligação bloqueada, Pronto para ligar, Ligado, Operação habilitada. Só em Operação habilitada o eixo se move."
	en.mouse_filter = Control.MOUSE_FILTER_STOP
	eh.add_child(en)
	var onl := _pilula("na rede", "ok")
	onl.tooltip_text = "Na rede = o drive responde. Sem resposta = drive fora da rede: o PLC não recebe nada e o drive ignora comandos novos."
	eh.add_child(onl)
	est.add_child(eh)
	w["stateName"] = en
	w["online"] = onl
	v.add_child(est)
	var g := _grade(2)
	var campos := [
		["sw", "Statusword (6041)", "Objeto 6041: resposta do drive em 16 bits. Compare no PLC com máscara 16#006F, não com igualdade, porque o bit 10 muda."],
		["vel", "Velocidade real (606C)", "Objeto 606C: velocidade real do eixo, em rpm. Sobe em rampa até a velocidade desejada."],
		["pos", "Posição real (6064)", "Objeto 6064: posição real em contagens do encoder. Na tração só acumula; na direção chega ao alvo."],
		["err", "Código de erro (603F)", "Objeto 603F: 0 = sem erro. FF01 é um código didático da falha injetada, não um código da MOONS."],
		["modeD", "Modo exibido (6061)", "Objeto 6061: modo que o drive aceitou. Se não bater com o pedido (6060), o modo não é suportado."],
		["reached", "Alvo atingido (bit 10)", "Bit 10 da statusword. Velocidade: real igual à desejada. Posição: eixo parado no alvo."],
	]
	for c in campos:
		var k := _kv(c[1], c[2], c[0] != "reached")
		g.add_child(k["box"])
		w[c[0]] = k["val"]
	v.add_child(g)
	var sh := _sub("Bits da statusword (verde = 1)")
	sh.tooltip_text = "b0 pronto para ligar, b1 ligado, b2 operação habilitada, b3 falha, b4 tensão presente, b5 parada rápida (1 = normal), b6 ligação bloqueada, b9 remoto, b10 alvo atingido, b12 setpoint reconhecido (modo posição)."
	sh.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(sh)
	var bits := HFlowContainer.new()
	bits.add_theme_constant_override("h_separation", 3)
	bits.add_theme_constant_override("v_separation", 3)
	for i in range(15, -1, -1):
		var pb := PanelContainer.new()
		pb.custom_minimum_size = Vector2(30, 0)
		var lb := _rot("b%d" % i, Tema.MUT, 10)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pb.add_child(lb)
		pb.add_theme_stylebox_override("panel", _caixa_bit(false))
		bits.add_child(pb)
		w["bit%d" % i] = pb
	v.add_child(bits)
	var sb2 := _sub("Bytes na rede")
	sb2.tooltip_text = "É o que trafegaria no CAN. COB-ID é o endereço da mensagem (base + nó). O byte menos significativo vai primeiro: controlword 000F e velocidade 1500 viram 0F 00 DC 05 00 00."
	sb2.mouse_filter = Control.MOUSE_FILTER_STOP
	v.add_child(sb2)
	var rp := _par("", Tema.TXT, 12)
	rp.add_theme_font_override("font", Tema.mono())
	var tp := _par("", Tema.TXT, 12)
	tp.add_theme_font_override("font", Tema.mono())
	v.add_child(_rot("PLC → drive", Tema.MUT, 12))
	v.add_child(rp)
	v.add_child(_rot("drive → PLC", Tema.MUT, 12))
	v.add_child(tp)
	w["rpdo"] = rp
	w["tpdo"] = tp
	return _cardroot(v)

func _caixa_bit(on: bool) -> StyleBoxFlat:
	var sb := Tema.caixa(Color("#173a2a") if on else Tema.CAMPO, Tema.VERDE if on else Tema.LINHA, 4, 0)
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb

# ============================================================ 3. Comando do PLC
func _card_comando() -> Control:
	var v := _card("Comando do PLC", "o que o programa do TIA enviaria", "Aqui você faz o papel do PLC: são as ordens que o seu programa no TIA escreveria nos endereços do drive.")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ch := HBoxContainer.new()
	ch.add_child(_rot("Controlword (6040), hex", Tema.MUT, 12))
	ch.add_child(_ajuda("Palavra de comando (objeto 6040): cada bit é uma ordem ao drive. A sequência 0006, 0007, 000F liga e habilita. Digite em hexadecimal e clique Enviar."))
	cv.add_child(ch)
	var cw := LineEdit.new()
	cw.text = "0000"
	cw.max_length = 4
	cw.text_submitted.connect(func(_s: String) -> void: _enviar_controle())
	cv.add_child(cw)
	w["cw"] = cw
	h.add_child(cv)
	var env := _botao("Enviar", func() -> void: _enviar_controle())
	env.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(env)
	v.add_child(h)
	var g := _grade(2)
	for c in COMANDOS:
		var val: int = c[0]
		var b := Button.new()
		b.text = "%04X  %s" % [val, c[1]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = c[2]
		b.add_theme_color_override("font_color", Tema.TXT)
		b.pressed.connect(func() -> void:
			m.set_cw(val)
			_sincronizar(true))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		g.add_child(b)
	v.add_child(g)
	v.add_child(_botao("Partida automática (0006 → 0007 → 000F)", func() -> void: m.partida([m.drive]), "primary", "Envia 0006, 0007 e 000F, um a cada 0,4 s, como faria o programa do PLC."))
	v.add_child(_opcao("Modo de operação (6060)", "Objeto 6060. 3 = velocidade (tração). 1 = posição (direção). O drive confirma o modo aceito no objeto 6061.", ["1 · Posição (perfil)", "3 · Velocidade (perfil)"], func(_i: int) -> void: _enviar_controle(), "mode"))
	v.add_child(_slider("tv", "Velocidade desejada (60FF)", "Objeto 60FF: velocidade pedida pelo PLC, em rpm. Só vale no modo 3 e com operação habilitada. Fica limitada à velocidade máxima.", -3000, 3000, 10, func(_x: float) -> void: _enviar_controle()))
	v.add_child(_slider("tp", "Posição desejada (607A)", "Objeto 607A: posição pedida pelo PLC, em contagens do encoder. Só vale no modo 1 e com operação habilitada. Fica limitada aos limites de curso.", -50000, 50000, 500, func(_x: float) -> void: _enviar_controle()))
	v.add_child(_dica("Dica: passe o mouse nos ícones ? para ver a explicação. Na tração use o modo velocidade; na direção, o modo posição."))
	return _cardroot(v)

func _enviar_controle() -> void:
	var d: VirtualDrive = m.drive
	var modo_txt: String = (w["mode"] as OptionButton).get_item_text((w["mode"] as OptionButton).selected)
	d.set_control({
		"controlWord": (w["cw"] as LineEdit).text.hex_to_int() & 0xffff if (w["cw"] as LineEdit).text != "" else 0,
		"modeOfOperation": modo_txt.to_int(),
		"targetVelocity": (w["tv"] as HSlider).value,
		"targetPosition": (w["tp"] as HSlider).value,
	})

func _sincronizar(forca: bool) -> void:
	var d: VirtualDrive = m.drive
	_sync = true
	var cw: LineEdit = w["cw"]
	if forca or not cw.has_focus():
		cw.text = "%04X" % d.control_word
	var mo: OptionButton = w["mode"]
	mo.select(0 if d.mode_of_operation == 1 else 1)
	var tv: HSlider = w["tv"]
	if forca or not tv.has_focus():
		tv.value = d.target_velocity
	var tp: HSlider = w["tp"]
	if forca or not tp.has_focus():
		tp.value = d.target_position
	_sync = false

# ============================================================ Painel de operacao
func _card_painel() -> Control:
	var v := _card("Painel de operação", "IHM do simulador, não do AMR real", "Painel para comandar os 4 drives pelo PLC de teste sem abrir o TIA nem rodar script. É uma IHM do SIMULADOR, não do AMR real: os botões escrevem comandos na DB_Drives_Real do PLCSIM e o programa do PLC continua no comando. Precisa da tela conectada ao PLC e do programa v4 baixado. Sem conexão, os botões Ligar/Parar/Reconhecer e os valores atuam nos drives virtuais locais (SIMULADO).")
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	# status
	var esq := _subcaixa("Status dos drives")
	var pil := VBoxContainer.new()
	pil.add_theme_constant_override("separation", 6)
	esq.add_child(pil)
	w["pnDrives"] = pil
	esq.set_meta("raiz", esq.get_parent())
	cols.add_child(esq.get_meta("raiz"))
	(esq.get_meta("raiz") as Control).size_flags_stretch_ratio = 2.0
	# comandos
	var dir_ := _subcaixa("Comandos")
	var g := _grade(2)
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	g.add_child(_botao("Ligar", func() -> void: m.pn_ligar(), "primary", "Liga os 4 drives (partida 0006, 0007, 000F). Não gira a direção: o ângulo pedido passa a ser o ângulo atual."))
	g.add_child(_botao("Parar", func() -> void: m.pn_parar(), "", "Zera as velocidades e desliga os 4 drives (controlword 0000)."))
	g.add_child(_botao("Reconhecer falha", func() -> void: m.pn_reconhecer(), "ghost", "Reconhece a falha (reset 0080) e tira o PLC do estado de erro. Depois, clique em Ligar."))
	g.add_child(_botao("Testar fim de curso", func() -> void: m.pn_fim_curso(), "ghost", "Ensaio didático: gira a direção dianteira (TL2) para a esquerda até passar de 90°. O PLC (programa v5) deve parar os 4 drives com erro 6. Leva cerca de 10 segundos."))
	var zero := _botao("Zerar movimento", func() -> void:
		for id in ["mvX", "mvY", "mvA"]:
			_set_num(id, 0.0)
		m.pn_mover(0.0, 0.0, 0.0))
	zero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(zero)
	dir_.add_child(g)
	var h3 := _rot("Valores por módulo", Tema.MUT, 13)
	dir_.add_child(h3)
	dir_.add_child(_campo_num("pnRpm", "Tração (TL1 e TL3)", "rpm", -2130, 2130, 50, func(x: float) -> void: m.pn_vel(x), "Velocidade das duas tração (TL1 e TL3), de −2130 a +2130 rpm do motor (cerca de 0,5 m/s). Só vale com os drives em operação."))
	dir_.add_child(_campo_num("pnAf", "Direção dianteira (TL2)", "°", -90, 90, 5, func(_x: float) -> void: _pn_ang(), "Ângulo pedido da roda dianteira (TL2), de −90° a +90°. O PLC leva a roda até lá pelo encoder simulado."))
	dir_.add_child(_campo_num("pnAt", "Direção traseira (TL4)", "°", -90, 90, 5, func(_x: float) -> void: _pn_ang(), "Ângulo pedido da roda traseira (TL4), de −90° a +90°."))
	var h4 := HBoxContainer.new()
	h4.add_child(_rot("Mover o AMR", Tema.MUT, 13))
	h4.add_child(_ajuda("Comando único do AMR: os blocos originais do SIMOVE (N-Pivot, modo manual) calculam ângulo e velocidade dos dois módulos no PLC. Reta: só Frente. Caranguejo: Lado. Curva: Frente e Giro."))
	dir_.add_child(h4)
	dir_.add_child(_campo_num("mvX", "Frente/trás", "m/s", -0.5, 0.5, 0.05, func(_x: float) -> void: _pn_mover()))
	dir_.add_child(_campo_num("mvY", "Lado (esquerda +)", "m/s", -0.35, 0.35, 0.05, func(_x: float) -> void: _pn_mover()))
	dir_.add_child(_campo_num("mvA", "Giro (esquerda +)", "°/s", -25, 25, 1, func(_x: float) -> void: _pn_mover()))
	cols.add_child(dir_.get_meta("raiz"))
	(dir_.get_meta("raiz") as Control).size_flags_stretch_ratio = 3.0
	v.add_child(cols)
	var msg := _dica("")
	w["pnMsg"] = msg
	v.add_child(msg)
	return _cardroot(v)

func _subcaixa(titulo: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", Tema.caixa(Color(0, 0, 0, 0), Tema.LINHA, 8, 10))
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	var t := _rot(titulo, Tema.MUT, 13)
	t.add_theme_font_override("font", _negrito())
	v.add_child(t)
	v.set_meta("raiz", pc)
	return v

func _pn_ang() -> void:
	m.pn_ang((w["pnAf"] as LineEdit).text.to_float(), (w["pnAt"] as LineEdit).text.to_float())

func _pn_mover() -> void:
	m.pn_mover((w["mvX"] as LineEdit).text.to_float(), (w["mvY"] as LineEdit).text.to_float(), (w["mvA"] as LineEdit).text.to_float())

# ============================================================ Falhas para a aula
func _card_falhas() -> Control:
	var v := _card("Falhas para a aula", "", "Criam problemas para o aluno diagnosticar no programa do PLC.")
	var b1 := _botao("Drive em falha", func() -> void: m.drive.inject_fault(VirtualDrive.FAULT_DRIVE_FAULT), "danger", "Coloca o drive em Falha (603F = FF01) e o eixo freia. Saia enviando 0080 e refaça a partida.")
	var b2 := _botao("Sem resposta na rede", func() -> void: m.drive.inject_fault(VirtualDrive.FAULT_NO_RESPONSE), "danger", "Simula drive fora da rede (cabo, nó desligado): os TPDOs somem e comandos novos são ignorados. O eixo segue o último alvo.")
	var b3 := _botao("Drive não habilita", func() -> void: m.drive.inject_fault(VirtualDrive.FAULT_WONT_ENABLE), "danger", "O drive aceita 0006 e 0007, mas não passa de Ligado para Operação habilitada. No PLC o status fica em 0233.")
	for b in [b1, b2, b3]:
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(b)
	w["fDrive"] = b1
	w["fNoResp"] = b2
	w["fNoEn"] = b3
	v.add_child(_botao("Remover condições de rede/habilitação", func() -> void: m.drive.clear_conditions(), "ghost", "Remove \"sem resposta\" e \"não habilita\". A falha do drive só sai com o reset 0080."))
	# Falha de sensor: fim de curso da direcao dianteira forcado a 0 (acionado; BG e NF), mesmo com o PLC no comando.
	for par in [["BG1 (dianteira direita)", 1], ["BG2 (dianteira esquerda)", 2]]:
		var bit: int = par[1]
		var nome: String = par[0]
		var bb := _botao("Fim de curso %s: acionar" % nome, func() -> void: pass, "danger", "Injeta falha de sensor: o fim de curso %s vai a 0 em %%IB57 (acionado), mesmo com a roda longe do limite. Um novo clique libera. Não muda a lógica do PLC." % nome)
		bb.pressed.connect(func() -> void:
			m.bg_forcado = m.bg_forcado ^ bit
			bb.text = "Fim de curso %s: %s" % [nome, "ACIONADO (clique para liberar)" if (m.bg_forcado & bit) != 0 else "acionar"])
		bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(bb)
	v.add_child(_dica("As falhas valem para o drive selecionado em \"Drive\" (no alto). A falha do drive só sai com o reset: envie 0080 (borda de subida do bit 7)."))
	return _cardroot(v)

# ============================================================ AMR com dois modulos
func _card_veiculo() -> Control:
	var v := _card("AMR com dois módulos de tração e direção", "vista de cima, a partir do CAD", "Vista de cima do módulo de tração e direção ligado aos dois drives virtuais. A roda esterça pela posição real do drive de direção (TL2) e gira pela velocidade real do drive de tração (TL1). Vista plana gerada do CAD reduzido; não é o 3D completo.")
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	# controles
	var vc := VBoxContainer.new()
	vc.custom_minimum_size.x = 270
	vc.add_theme_constant_override("separation", 6)
	vc.add_child(_botao("Partida dos quatro drives", func() -> void: m.partida(m.amr.drives.values()), "primary", "Envia 0006, 0007 e 000F aos QUATRO drives (TL1 a TL4), um passo a cada 0,4 s."))
	var mh := HBoxContainer.new()
	mh.add_child(_rot("Direção dos módulos", Tema.MUT, 12))
	mh.add_child(_ajuda("Como o módulo 2 acompanha o módulo 1. Paralelo: mesmo ângulo, o veículo anda de lado (caranguejo). Oposto: ângulos contrários, o veículo gira em curva fechada. Independente: você comanda cada módulo."))
	vc.add_child(mh)
	var modos := HBoxContainer.new()
	modos.add_theme_constant_override("separation", 6)
	for par in [["parallel", "Caranguejo", "Caranguejo: as duas rodas no mesmo ângulo (paralelo)"], ["opposite", "Curva", "Curva: ângulos opostos"], ["independent", "Livre", "Independente"]]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(80, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = par[2]
		var ic := Vista2D.new("icone")
		ic.modo = par[0]
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.offset_bottom = -18
		b.add_child(ic)
		var tl := _rot(par[1], Tema.MUT, 11)
		tl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		tl.offset_top = -20
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tl)
		var chave: String = par[0]
		b.pressed.connect(func() -> void:
			m.modo_dir = chave
			m.aplicar_atalhos())
		modos.add_child(b)
		w["modo_" + chave] = b
		w["modoic_" + chave] = ic
		w["modotl_" + chave] = tl
	vc.add_child(modos)
	var tr := _par("Ligado ao PLC: estes controles estão bloqueados. Use o Painel de operação.", Tema.MUT, 12)
	tr.visible = false
	w["travaAviso"] = tr
	vc.add_child(tr)
	var q := [
		["qv", "Velocidade · módulo 1 (TL1)", "rpm", -1500, 1500, 50, "Atalho que escreve a velocidade desejada (60FF) no drive de TRAÇÃO do módulo 1 (TL1), em rpm do motor. Fora do modo independente, o módulo 2 (TL3) recebe o mesmo valor."],
		["qa", "Ângulo · módulo 1 (TL2)", "°", -90, 90, 5, "Atalho que escreve a posição desejada (607A) no drive de DIREÇÃO do módulo 1 (TL2). O ângulo vira contagens pela relação estimada. Positivo = esquerda."],
		["qv2", "Velocidade · módulo 2 (TL3)", "rpm", -1500, 1500, 50, "Velocidade desejada do módulo 2 (TL3). Só editável no modo independente; nos outros modos segue o módulo 1."],
		["qa2", "Ângulo · módulo 2 (TL4)", "°", -90, 90, 5, "Ângulo desejado do módulo 2 (TL4). Só editável no modo independente; paralelo copia o módulo 1 e oposto inverte o sinal."],
	]
	for c in q:
		var id: String = c[0]
		var bx := VBoxContainer.new()
		bx.add_theme_constant_override("separation", 2)
		var lh := HBoxContainer.new()
		lh.add_child(_rot(c[1], Tema.MUT, 12))
		lh.add_child(_ajuda(c[6]))
		bx.add_child(lh)
		bx.add_child(_campo_num(id, "", c[2], c[3], c[4], c[5], func(x: float) -> void:
			m.atalhos[id] = x
			m.aplicar_atalhos(), "", true, 80))
		vc.add_child(bx)
	vc.add_child(_botao("Centralizar direções", func() -> void:
		m.atalhos["qa"] = 0.0
		m.atalhos["qa2"] = 0.0
		m.aplicar_atalhos(), "", "Volta as direções para 0° (rodas retas)."))
	vc.add_child(_botao("Parar tração", func() -> void:
		m.atalhos["qv"] = 0.0
		m.atalhos["qv2"] = 0.0
		m.aplicar_atalhos(), "", "Zera a velocidade desejada das trações. O veículo freia pelas rampas."))
	vc.add_child(_botao("Voltar à origem", func() -> void:
		m.amr.reset_pose()
		m.trilha = [], "ghost", "Leva o veículo de volta à origem do piso e apaga o rastro. Não mexe nos drives."))
	var vi := _dica("")
	w["vInfo"] = vi
	vc.add_child(vi)
	linha.add_child(vc)
	# vista de cima
	var f1 := VBoxContainer.new()
	f1.custom_minimum_size.x = 340
	var top := Vista2D.new("top")
	top.main = m
	top.custom_minimum_size = Vector2(340, 460)
	f1.add_child(top)
	f1.add_child(_par("AMR visto de cima (CAD, transparente): ângulo e sentido de cada roda, frente para cima"))
	w["vTop"] = top
	linha.add_child(f1)
	# piso
	var f2 := VBoxContainer.new()
	f2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pis := Vista2D.new("floor")
	pis.main = m
	pis.custom_minimum_size = Vector2(300, 330)
	pis.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var zoomh := HBoxContainer.new()
	zoomh.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	zoomh.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	zoomh.offset_top = 8
	zoomh.offset_right = -8
	zoomh.add_theme_constant_override("separation", 4)
	var zm := _botao("−", func() -> void: m.zoom_piso = maxf(35.0, m.zoom_piso / 1.25), "", "Afastar")
	var zp := _botao("+", func() -> void: m.zoom_piso = minf(280.0, m.zoom_piso * 1.25), "", "Aproximar")
	zm.custom_minimum_size = Vector2(34, 0)
	zp.custom_minimum_size = Vector2(34, 0)
	zoomh.add_child(zm)
	zoomh.add_child(zp)
	pis.add_child(zoomh)
	f2.add_child(pis)
	f2.add_child(_par("Piso: o veículo anda e curva conforme os drives (rastro em azul). Vista superior transparente gerada do CAD; rodas em destaque"))
	w["vFloor"] = pis
	linha.add_child(f2)
	v.add_child(linha)
	v.add_child(_dica("Módulo 1 = TL1 (tração) + TL2 (direção), módulo 2 = TL3 + TL4. A posição dos módulos (1 na frente, 2 atrás) é suposição. Comandos só valem com os drives em Operação habilitada. Se as rodas discordarem (um drive parado, por exemplo), aparece o arraste. Se o drive estiver em falha, sem resposta ou sem habilitar, a roda não obedece. Redução, diâmetro da roda, relação da direção são estimados; a distância entre módulos (1,47 m) foi lida do CAD."))
	return _cardroot(v)

# ============================================================ Vista 3D
func _card_3d() -> Control:
	var v := _card("Vista 3D", "arraste para girar, roda do mouse aproxima", "Vista 3D animada pelos mesmos drives. Arraste para girar a câmera e use a roda do mouse para aproximar. O chassi usa o CAD real reduzido quando amr-leve.glb está no projeto; sem ele, e no quadro do módulo, o desenho é simplificado. As cores são ilustrativas.")
	var cb := CheckBox.new()
	cb.text = "Corpo transparente (ver rodas e direção)"
	cb.toggled.connect(func(on: bool) -> void: m.set_raiox(on))
	v.add_child(cb)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	for qual in ["chassi", "modulo"]:
		var f := VBoxContainer.new()
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vpc := SubViewportContainer.new()
		vpc.stretch = true
		vpc.custom_minimum_size = Vector2(300, 420)
		vpc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vpc.mouse_filter = Control.MOUSE_FILTER_STOP
		vpc.clip_contents = true
		vpc.add_child(m.vp_chassi if qual == "chassi" else m.vp_modulo)
		var borda := PanelContainer.new()
		borda.add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, Tema.LINHA, 8, 1))
		borda.add_child(vpc)
		f.add_child(borda)
		w["vpc_" + qual] = vpc
		var ficha := Ficha.new()
		ficha.fechada.connect(func() -> void:
			m.set_realce(qual, {})
			if qual == "modulo" and w.has("etiq"):
				(w["etiq"] as Control).visible = true)
		vpc.add_child(ficha)
		w["ficha_" + qual] = ficha
		var press := {"pos": Vector2.ZERO, "arrasto": false}
		vpc.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseMotion and ((ev as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
				if (ev as InputEventMouseMotion).position.distance_to(press["pos"]) > 5.0:
					press["arrasto"] = true
				m.orbitar(qual, (ev as InputEventMouseMotion).relative)
			elif ev is InputEventMouseMotion:
				var h: Dictionary = m.pick(qual, (ev as InputEventMouseMotion).position)
				if not (w["ficha_" + qual] as Ficha).visible:
					m.set_realce(qual, h)
				vpc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not h.is_empty() else Control.CURSOR_ARROW
			elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				var mb := ev as InputEventMouseButton
				if mb.pressed:
					press["pos"] = mb.position
					press["arrasto"] = false
				elif not press["arrasto"]:
					var h: Dictionary = m.pick(qual, mb.position)   # clique sem arrasto
					if not h.is_empty():
						abrir_ficha(qual, h["id"], h)
			elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
				var bi := (ev as InputEventMouseButton).button_index
				if bi == MOUSE_BUTTON_WHEEL_UP:
					m.zoom3d(qual, 0.92)
					vpc.accept_event()
				elif bi == MOUSE_BUTTON_WHEEL_DOWN:
					m.zoom3d(qual, 1.08)
					vpc.accept_event())
		if qual == "chassi":
			var hud := PanelContainer.new()
			hud.add_theme_stylebox_override("panel", Tema.caixa(Color(0.043, 0.067, 0.094, 0.8), Tema.LINHA, 6, 8))
			hud.position = Vector2(10, 10)
			hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var hv := VBoxContainer.new()
			hv.add_theme_constant_override("separation", 0)
			hud.add_child(hv)
			var st := RichTextLabel.new()
			st.bbcode_enabled = true
			st.fit_content = true
			st.scroll_active = false
			st.custom_minimum_size = Vector2(200, 0)
			st.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hv.add_child(st)
			w["hudTxt"] = st
			vpc.add_child(hud)
			w["hud"] = hud
		else:
			var et := Etiquetas3D.new()
			et.main = m
			et.vpc = vpc
			vpc.add_child(et)
			w["etiq"] = et
		linha.add_child(f)
	v.add_child(linha)
	var mm := _dica("")
	w["v3modelo"] = mm
	mm.visible = false
	v.add_child(mm)
	#v.add_child(_dica("Sem PLC, comande pelo quadro \"AMR com dois módulos\"; ligado ao PLC, pelo Painel de operação. Cores dos rótulos dos motores: verde = Operação habilitada, vermelho = falha, cinza = desabilitado."))
	return _cardroot(v)

# Abre a ficha do componente na vista 3D (qual = "chassi" ou "modulo"). Fechar volta a vista como estava.
func abrir_ficha(qual: String, id: String, hit: Dictionary = {}) -> void:
	m.call("_carregar_pick")
	var c := Componentes.por_id(m.comp_db, id)
	if c.is_empty():
		return
	var vpc := w["vpc_" + qual] as Control
	var fi := w["ficha_" + qual] as Ficha
	var tam := Vector2(minf(370.0, vpc.size.x - 20.0), clampf(vpc.size.y - 20.0, 220.0, 560.0))
	fi.mostrar(c, m.comp_db, tam)
	if qual == "modulo" and w.has("etiq"):
		(w["etiq"] as Control).visible = false   # legendas do modulo saem enquanto a ficha esta aberta
	fi.position = Vector2(vpc.size.x - tam.x - 10.0, 10.0)
	if hit.is_empty():
		hit = m.hit_por_id(qual, id)
	if not hit.is_empty() and hit.has("no"):
		m.set_realce(qual, hit)

func fechar_fichas() -> void:
	for qual in ["chassi", "modulo"]:
		if w.has("ficha_" + qual):
			(w["ficha_" + qual] as Ficha).visible = false
			m.set_realce(qual, {})
	if w.has("etiq"):
		(w["etiq"] as Control).visible = true

# ============================================================ Graficos, parametros, registro
func hud_visivel(v: bool) -> void:
	if w.has("hud"):
		(w["hud"] as Control).visible = v

func _card_graficos() -> Control:
	var v := _card("Gráficos", "últimos 12 s", "Linha cheia = valor real do drive. Linha tracejada = valor desejado pelo PLC. Mostra os últimos 12 s.")
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	for par in [["v", "tv", Tema.AZUL, "Velocidade: real (azul) e desejada (tracejado), em rpm"], ["p", "tp", Tema.VERDE, "Posição: real (verde) e desejada (tracejado), em contagens"]]:
		var f := VBoxContainer.new()
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var g := Grafico.new()
		g.main = m
		g.chave = par[0]
		g.chave_alvo = par[1]
		g.cor = par[2]
		f.add_child(g)
		f.add_child(_par(par[3]))
		linha.add_child(f)
		w["graf_" + par[0]] = g
	v.add_child(linha)
	return _cardroot(v)

func _card_params() -> Control:
	var v := _card("Parâmetros", "", "Parâmetros do modelo. ESTIMADOS: ainda não vêm do manual da MOONS nem do AMR real. Mudanças valem na hora.")
	(v.get_meta("cab") as Control).add_child(_pilula("ESTIMADOS", "warn"))
	v.add_child(_dica("Rampas e limites ainda não vêm do AMR real. Edite aqui, ou em nucleo/drive_config.gd."))
	_cfg_box = VBoxContainer.new()
	_cfg_box.add_theme_constant_override("separation", 6)
	v.add_child(_cfg_box)
	return _cardroot(v)

func _montar_parametros() -> void:
	for c in _cfg_box.get_children():
		c.queue_free()
	for f in CONFIG_FIELDS:
		var key: String = f[0]
		_cfg_box.add_child(_linha_param("%s (%s)" % [f[1], f[2]], f[3], str(m.drive.config[key]), func(x: float) -> void: m.drive.update_config({key: x})))
	_cfg_box.add_child(_dica("AMR (veículo), também estimados:"))
	for f in FIELDS_AMR:
		var key: String = f[0]
		_cfg_box.add_child(_linha_param("%s (%s)" % [f[1], f[2]], f[3], str(m.amr.config[key]), func(x: float) -> void: m.amr.update_config({key: x})))

func _linha_param(rotulo: String, ajuda: String, valor: String, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := _par(rotulo, Tema.MUT, 13)
	h.add_child(l)
	h.add_child(_ajuda(ajuda))
	var ed := LineEdit.new()
	ed.text = valor
	ed.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ed.custom_minimum_size = Vector2(110, 0)
	ed.text_submitted.connect(func(t: String) -> void: cb.call(t.to_float()))
	ed.focus_exited.connect(func() -> void: cb.call(ed.text.to_float()))
	h.add_child(ed)
	return h

func _card_log() -> Control:
	var v := _card("Registro de eventos", "", "Cada mudança de estado do drive, com o tempo de simulação em segundos.")
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = false
	rt.custom_minimum_size = Vector2(0, 230)
	rt.scroll_active = true
	w["log"] = rt
	v.add_child(rt)
	return _cardroot(v)

# ============================================================ atualizacao
func ao_selecionar() -> void:
	if w.is_empty():
		return
	var d: VirtualDrive = m.drive
	var chave := "TL1"
	for k in m.amr.drives.keys():
		if m.amr.drives[k] == d:
			chave = k
	(w["preset"] as OptionButton).select(int(chave.substr(2)) - 1)
	(w["nodeId"] as LineEdit).text = str(d.node_id)
	var cfg: Dictionary = d.config
	(w["tv"] as HSlider).min_value = -cfg["maxVelocity"]
	(w["tv"] as HSlider).max_value = cfg["maxVelocity"]
	(w["tp"] as HSlider).min_value = maxf(cfg["positionMin"], -1000000.0)
	(w["tp"] as HSlider).max_value = minf(cfg["positionMax"], 1000000.0)
	_sincronizar(true)
	_montar_parametros()
	_log_ult = -1

func _process(dt: float) -> void:
	_t += dt
	if _t < 0.066:
		return
	_t = 0.0
	_atualizar()
	for k in ["vTop", "vFloor", "graf_v", "graf_p", "etiq"]:
		(w[k] as Control).queue_redraw()

func _hex(n: int, largura := 4) -> String:
	return "0x" + ("%X" % n).pad_zeros(largura)

func _hex_bytes(a: Array) -> String:
	var s: PackedStringArray = []
	for b in a:
		s.append("%02X" % int(b))
	return " ".join(s)

func _atualizar() -> void:
	var d: VirtualDrive = m.drive
	var s: Dictionary = d.snapshot()
	_sincronizar(false)
	# resposta do drive
	(w["stateName"] as Label).text = s["stateLabel"]
	var cor := Tema.TXT
	var borda := Tema.LINHA
	match s["state"]:
		"OPERATION_ENABLED":
			cor = Tema.VERDE
			borda = Tema.VERDE
		"FAULT":
			cor = Tema.VERMELHO
			borda = Tema.VERMELHO
		"QUICK_STOP_ACTIVE":
			cor = Tema.AMBAR
			borda = Tema.AMBAR
		"SWITCHED_ON", "READY_TO_SWITCH_ON":
			cor = Tema.AZUL
			borda = Tema.AZUL
	(w["stateName"] as Label).add_theme_color_override("font_color", cor)
	(w["estadoBox"] as PanelContainer).add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, borda, 8, 12))
	var onl := w["online"] as PanelContainer
	((onl.get_node("t")) as Label).text = "na rede" if s["online"] else "sem resposta"
	_pilula_tipo(onl, "ok" if s["online"] else "bad")
	(w["sw"] as Label).text = _hex(s["statusWord"])
	(w["vel"] as Label).text = "%d rpm" % s["velocityActual"]
	(w["pos"] as Label).text = "%d cnt" % s["positionActual"]
	(w["err"] as Label).text = _hex(s["errorCode"])
	(w["modeD"] as Label).text = "%d · %s" % [s["modeDisplay"], "Posição (perfil)" if s["modeDisplay"] == 1 else "Velocidade (perfil)"]
	(w["reached"] as Label).text = "sim" if s["targetReached"] else "não"
	for i in 16:
		var on := ((int(s["statusWord"]) >> i) & 1) == 1
		var pb: PanelContainer = w["bit%d" % i]
		pb.add_theme_stylebox_override("panel", _caixa_bit(on))
		(pb.get_child(0) as Label).add_theme_color_override("font_color", Tema.VERDE if on else Tema.MUT)
	(w["tv_saida"] as Label).text = "%d rpm" % int((w["tv"] as HSlider).value)
	(w["tp_saida"] as Label).text = "%d cnt" % int((w["tp"] as HSlider).value)
	# falhas
	Tema.aplicar_tipo(w["fNoResp"], "danger_on" if s["faults"]["no_response"] else "danger")
	Tema.aplicar_tipo(w["fNoEn"], "danger_on" if s["faults"]["wont_enable"] else "danger")
	Tema.aplicar_tipo(w["fDrive"], "danger_on" if s["state"] == "FAULT" else "danger")
	# bytes na rede
	var n := d.node_id
	var cmd_pdo := "RPDO2" if s["modeOfOperation"] == 1 else "RPDO3"
	var rp := Pdo.encode_rpdo(cmd_pdo, {"controlWord": s["controlWord"], "targetPosition": s["targetPosition"], "targetVelocity": s["targetVelocity"]})
	(w["rpdo"] as Label).text = "%s COB-ID %s · %s" % [cmd_pdo, _hex(Pdo.cob_id(cmd_pdo, n), 3), _hex_bytes(rp)]
	var t := Pdo.build_tpdos(d.outputs())
	(w["tpdo"] as Label).text = "TPDO1 COB-ID %s · %s" % [_hex(Pdo.cob_id("TPDO1", n), 3), _hex_bytes(t["TPDO1"])] if not t.is_empty() else "nada (drive sem resposta na rede)"
	_atualizar_ligacao()
	_atualizar_painel()
	_atualizar_veiculo()
	# registro
	if d.registro.size() != _log_ult:
		_log_ult = d.registro.size()
		var tx := ""
		var ult := d.registro.slice(maxi(0, d.registro.size() - 40))
		ult.reverse()
		var idx := ult.size()
		for e in ult:
			tx += "%d. %.2f s · [color=#e6edf5]%s[/color]\n" % [idx, e["t"], e["text"]]
			idx -= 1
		(w["log"] as RichTextLabel).text = tx.strip_edges()

func _atualizar_ligacao() -> void:
	var on: bool = m.assumido
	var pill := w["linkPill"] as PanelContainer
	var txt := "desligada"
	var tipo := "warn"
	if on:
		if m.ult_q.size() > 0:
			txt = "conectada · %s %s" % [m.plc_instancia if m.plc_instancia != "" else "PLC", m.plc_estado]
			tipo = "ok"
		else:
			txt = "sem ponte"
			tipo = "bad"
	(pill.get_node("t") as Label).text = txt
	_pilula_tipo(pill, tipo)
	(w["linkUse"] as Button).visible = m.outra and not on
	(w["linkBtn"] as Button).text = "Desconectar do PLC" if on else "Conectar ao PLC"
	var k := int(String(m.sel).substr(2)) - 1
	var hx := func(a: Array) -> String: return _hex_bytes(a)
	(w["lkQb"] as Label).text = "%s: %s" % [m.sel, hx.call(m.ult_q.slice(k * 16, k * 16 + 16))] if on and m.ult_q.size() >= 64 else "—"
	(w["lkIb"] as Label).text = "%s: %s" % [m.sel, hx.call(m.ult_ib.slice(k * 12, k * 12 + 12))] if on and m.ult_ib.size() >= 48 else "—"
	var msg := "Mapa real do AMR no módulo de teste: o PLC comanda os 4 drives (TL1–TL4 = M1–M4): controlword, velocidade em pulsos/s, modo e rampas; corrente e temperatura vão como 0 (não simulados)."
	if m.msg_ponte != "":
		msg = m.msg_ponte
	elif not on and m.ligado:
		msg = "Ponte encontrada em 127.0.0.1:8402 (AMR_Test). Conectar assume a ponte: se a página web estiver conectada, ela é desconectada. " + msg
	(w["linkMsg"] as Label).text = msg

func _atualizar_painel() -> void:
	var box := w["pnDrives"] as VBoxContainer
	var tls: Array = m.tls_plc if m.assumido else []
	var itens: Array = []
	if tls.size() == 4:
		for t in tls:
			var dd := PainelTexto.describe_drive(int(t["estado"]), int(t["erro"]))
			var extra := " Ângulo %s° (pedido %s°)." % [t["angulo"], t["alvo"]] if t.has("angulo") else " %s rpm." % t["rpm"]
			itens.append([PainelTexto.FUNCAO_TL[int(t["tl"])], dd["texto"], dd["acao"] + extra])
	else:
		for n in [1, 2, 3, 4]:
			itens.append([PainelTexto.FUNCAO_TL[n], "Sem conexão", ""])
	# reutiliza os quadros
	while box.get_child_count() < 4:
		var k := _kv("", "", false)
		var pc: Control = k["box"]
		pc.set_meta("val", k["val"])
		var peq := _par("", Tema.MUT, 11)
		(pc.get_child(0) as VBoxContainer).add_child(peq)
		pc.set_meta("peq", peq)
		box.add_child(pc)
	for i in 4:
		var pc2 := box.get_child(i)
		((pc2.get_child(0) as VBoxContainer).get_child(0).get_child(0) as Label).text = itens[i][0]
		(pc2.get_meta("val") as Label).text = itens[i][1]
		(pc2.get_meta("val") as Label).add_theme_font_size_override("font_size", 14)
		(pc2.get_meta("peq") as Label).text = itens[i][2]
		(pc2.get_meta("peq") as Label).visible = itens[i][2] != ""
	# campos refletem o pedido no PLC quando conectado
	if m.assumido and tls.size() == 4:
		var vc: Dictionary = m.veiculo_plc
		if not vc.is_empty():
			_set_num("mvX", snappedf(float(vc.get("x", 0)) * PainelTexto.VX_MAX, 0.01))
			_set_num("mvY", snappedf(float(vc.get("y", 0)) * PainelTexto.VY_MAX, 0.01))
			_set_num("mvA", snappedf(float(vc.get("a", 0)) * PainelTexto.A_MAX, 0.01))
		_set_num("pnRpm", float(tls[0].get("rpm", 0)))
		_set_num("pnAf", float(tls[1].get("alvo", 0)))
		_set_num("pnAt", float(tls[3].get("alvo", 0)))
	(w["pnMsg"] as Label).text = m.msg_painel

func _atualizar_veiculo() -> void:
	var travado: bool = m.assumido
	var indep: bool = m.modo_dir == "independent"
	for id in ["qv", "qa"]:
		_habilitar_num(id, not travado)
	for id in ["qv2", "qa2"]:
		_habilitar_num(id, not travado and indep)
	for k in ["parallel", "opposite", "independent"]:
		var ativo: bool = m.modo_dir == k
		var b := w["modo_" + k] as Button
		b.disabled = travado
		Tema.aplicar_tipo(b, "ativo" if ativo else "")
		if not ativo:
			for e in ["normal", "hover", "pressed"]:
				b.remove_theme_stylebox_override(e)
		(w["modoic_" + k] as Vista2D).cor = Tema.AZUL if ativo else Tema.MUT
		(w["modoic_" + k] as Vista2D).queue_redraw()
		(w["modotl_" + k] as Label).add_theme_color_override("font_color", Tema.AZUL if ativo else Tema.MUT)
	(w["travaAviso"] as Label).visible = travado
	for id in ["qv", "qa", "qv2", "qa2"]:
		_set_num(id, float(m.atalhos[id]))
	var amr: AmrSim = m.amr
	(w["vInfo"] as Label).text = "Módulo 1: %.1f° · %.2f m/s\nMódulo 2: %.1f° · %.2f m/s\nArraste: %.2f m/s" % [amr.steer_angle_deg(0), amr.wheel_speed_mps(0), amr.steer_angle_deg(1), amr.wheel_speed_mps(1), amr.slip]
	# quadro de status da vista 3D
	var g: Dictionary = m.status_geral()
	var cor := "#3ddc84" if g["nivel"] == "ok" else ("#f5b942" if g["nivel"] == "warn" else "#ff5c5c")
	var hud := "Status: [color=%s][b]%s[/b][/color]\n[color=#8fa1b5][font_size=11]Velocidade e ângulo[/font_size][/color]\n" % [cor, g["texto"]]
	for i in 2:
		hud += "%s  %s m/s  %s°\n" % ["Traseiro " if i else "Dianteiro", ("%.2f" % amr.wheel_speed_mps(i)).replace(".", ","), ("%.1f" % amr.steer_angle_deg(i)).replace(".", ",")]
	(w["hudTxt"] as RichTextLabel).text = hud.strip_edges()
	(w["v3modelo"] as Label).text = "Modelo real do AMR (CAD simplificado, em revisão): " + m.msg_modelo
