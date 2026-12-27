class_name PaginaEnergia
extends Control
# Aba Energia (SIMULADA por padrao; so escreve no PLC de teste AMR_Test se o usuario ligar a opcao): arvore, folhas do eletrico, ficha, "o que o PLC le",
# alimentacao 24 V, nivel de bateria simulado, ligar/desligar/desarmar e exercicio com medicao.
# Dados: dados/energia.json (mesmo formato de componentes.json). Referencia: referencia/demo-energia.html.

var sim := EnergiaSim.new()
var db := {}
var sel := "GB1"
var diag: UnifilarEnergia
var arvore: VBoxContainer
var msg: Label
var msg_box: PanelContainer
var grade_io: GridContainer
var grade_pot: GridContainer
var ficha_box: VBoxContainer
var slider: HSlider
var lbl_soc: Label
var bv := BateriaVirtual.new()
var lbl_bv: Label
var lbl_bytes: Label
var bt_resp: Button
# Ligacao opcional ao PLC de teste pela ponte (POST /bateria). DESLIGADA por padrao; so escreve %IB3999..4079 e le %QB4000..4007.
const PONTE_HOST := "127.0.0.1"
const PONTE_PORTA := 8402
const PONTE_PERIODO := 0.2
var ponte_ligada := false
var rapido := HttpRapido.new()
var t_envio := 0.0
var lbl_ponte: Label
var vista3d: Vista3DEnergia
var lbl_pos3d: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	db = EnergiaSim.carregar()
	var fundo := ColorRect.new()
	fundo.color = Tema.BG
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 10)
	add_child(h)
	h.add_child(_lateral(235, "Árvore de componentes", func(v: VBoxContainer) -> void: arvore = v))
	h.add_child(_centro())
	h.add_child(_lateral(340, "Ficha do componente", func(v: VBoxContainer) -> void: ficha_box = v))
	atualizar()

func _lateral(larg: float, titulo: String, guardar: Callable) -> Control:
	var pc := PanelContainer.new()
	pc.custom_minimum_size.x = larg
	pc.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARD, Tema.LINHA, 0, 12))
	var rol := ScrollContainer.new()
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pc.add_child(rol)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	rol.add_child(v)
	guardar.call(v)
	return pc

func _rot(t: String, cor := Tema.TXT, tam := 13, quebra := true) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_size_override("font_size", tam)
	if quebra:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 40
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _centro() -> Control:
	var rol := ScrollContainer.new()
	rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var mg := MarginContainer.new()
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + lado, 8)
	rol.add_child(mg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.add_child(v)
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 8)
	barra.add_child(_bt("Iniciar exercício", _iniciar_aula, "primary"))
	bt_resp = _bt("É a peça selecionada", _responder, "")
	bt_resp.visible = false
	barra.add_child(bt_resp)
	barra.add_child(_bt("Restaurar tudo", _restaurar, "ghost"))
	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(esp)
	barra.add_child(_rot("Bateria (simulada)", Tema.MUT, 13, false))
	slider = HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.value = 80
	slider.custom_minimum_size.x = 150
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(x: float) -> void:
		sim.soc = int(x)
		atualizar())
	barra.add_child(slider)
	lbl_soc = _rot("80 %", Tema.TXT, 14, false)
	barra.add_child(lbl_soc)
	v.add_child(barra)
	msg_box = PanelContainer.new()
	msg = _rot("Clique em uma peça do diagrama ou da árvore. Na ficha, ligue, desligue ou desarme.")
	msg_box.add_child(msg)
	v.add_child(msg_box)
	_msg("Clique em uma peça do diagrama ou da árvore. Na ficha, ligue, desligue ou desarme.")
	var hs := HBoxContainer.new()
	hs.add_theme_constant_override("separation", 6)
	hs.add_child(_rot("Chave -SF3:", Tema.MUT, 13, false))
	for pos in ["off", "manual", "auto"]:
		var b := _bt(pos.to_upper(), func() -> void:
			sim.sf3 = pos
			atualizar(), "")
		b.name = "sf3_" + pos
		hs.add_child(b)
	v.add_child(hs)
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 6)
	fl.add_theme_constant_override("v_separation", 4)
	var bsetor := {}
	for st in UnifilarEnergia.SETORES:
		var b := Button.new()
		b.text = st[1]
		b.toggle_mode = true
		b.name = "setor_" + st[0]
		var sid: String = st[0]
		b.pressed.connect(func() -> void: diag.abrir(sid))
		bsetor[sid] = b
		fl.add_child(b)
	v.add_child(fl)
	diag = UnifilarEnergia.new()
	diag.sim = sim
	diag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diag.clicou.connect(_selecionar)
	diag.setor_mudou.connect(func(id: String) -> void:
		for k in bsetor:
			bsetor[k].set_pressed_no_signal(k == id))
	bsetor["geral"].set_pressed_no_signal(true)
	v.add_child(diag)
	v.add_child(_rot("Componentes na ordem do projeto elétrico E250905.AGV.001 R1V3 (folhas 77 a 113). Fluxo de energia: laranja 48 V, azul 24 V, verde carga; só corre onde há tensão. Caminhos dos fios ilustrativos; não validam segurança.", Tema.MUT, 10))
	v.add_child(_rot("Posição no AMR (3D) · arraste para girar, roda aproxima, clique numa caixa para selecionar", Tema.MUT, 12))
	vista3d = Vista3DEnergia.new()
	vista3d.clicou.connect(_selecionar)
	var hv := HBoxContainer.new()
	hv.add_theme_constant_override("separation", 8)
	hv.add_child(_bt("Vista 3D", func() -> void: vista3d.vista_de_cima(false), ""))
	hv.add_child(_bt("Vista de cima", func() -> void: vista3d.vista_de_cima(true), ""))
	v.add_child(hv)
	v.add_child(vista3d)
	lbl_pos3d = _rot("", Tema.TXT, 12)
	v.add_child(lbl_pos3d)
	var leg := GridContainer.new()
	leg.columns = 2
	leg.add_theme_constant_override("h_separation", 24)
	v.add_child(leg)
	for item in Vista3DEnergia.legenda():
		leg.add_child(_rot(item["texto"], item["cor"], 12, false))
	v.add_child(_rot("Sem * : posição tirada do modelo 3D. Com * : posição aproximada, lida do projeto elétrico (a caixa não é o formato da peça). Amarelo = bateria, laranja = proteção, verde = carregamento, azul = 24 V. Pontos correndo = há tensão no trecho (simulado); o trajeto é ilustrativo, não é a rota dos cabos. Em revisão: não é planta oficial.", Tema.MUT, 10))
	v.add_child(_rot("O que o PLC lê (simulado)", Tema.MUT, 12))
	grade_io = GridContainer.new()
	grade_io.columns = 3
	grade_io.add_theme_constant_override("h_separation", 24)
	v.add_child(grade_io)
	v.add_child(_rot("Alimentação 24 V", Tema.MUT, 12))
	grade_pot = GridContainer.new()
	grade_pot.columns = 2
	grade_pot.add_theme_constant_override("h_separation", 24)
	v.add_child(grade_pot)
	v.add_child(_rot("Bateria virtual (BMS CAN, -KF001.72) · SIMULADA, NÃO VALIDADA", Tema.AMBAR, 12))
	lbl_bv = _rot("", Tema.TXT, 13)
	v.add_child(lbl_bv)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.add_child(_rot("Falha simulada:", Tema.MUT, 12, false))
	var ob := OptionButton.new()
	ob.add_item("nenhuma")
	for c in BateriaVirtual.CATEGORIAS:
		ob.add_item(c)
	ob.item_selected.connect(func(i: int) -> void:
		for c in BateriaVirtual.CATEGORIAS:
			bv.definir_falha(c, 0)
		if i > 0:
			bv.definir_falha(BateriaVirtual.CATEGORIAS[i - 1], 1)
		atualizar())
	hb.add_child(ob)
	v.add_child(hb)
	lbl_bytes = _rot("", Tema.MUT, 11)
	v.add_child(lbl_bytes)
	v.add_child(_rot("Bytes montados como o PLC leria (%IB3999..%IB4079, escala do docs/08). Tensão por célula, 16 células e curva de SOC são decisão do ESA: não validado. %QB4000..4007: função não identificada.", Tema.MUT, 10))
	var cb := CheckButton.new()
	cb.text = "Ligar ao PLC de teste (ponte, instância AMR_Test)"
	cb.button_pressed = false
	cb.tooltip_text = "Desligada por padrão. Ligada, envia os 81 bytes da bateria virtual para %IB3999..4079 do PLC de teste e lê %QB4000..4007, pela ponte em 127.0.0.1:8402 (bridge\\EXECUTAR-parte3.bat). Só o PLC de teste; não valida segurança."
	cb.toggled.connect(_ligar_ponte)
	v.add_child(cb)
	lbl_ponte = _rot("PLC de teste: desligado (a aba só simula).", Tema.MUT, 12)
	v.add_child(lbl_ponte)
	v.add_child(_rot("ESA · material didático. Por padrão a aba é SIMULADA e não escreve no PLC; só escreve no PLC de teste (AMR_Test) se você ligar a opção acima. Não valida segurança. Valores da bateria (tensão, corrente) não validados: a escala do BMS ainda não foi lida.", Tema.MUT, 11))
	return rol

func _bt(t: String, cb: Callable, tipo: String) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(cb)
	if tipo != "":
		Tema.aplicar_tipo(b, tipo)
	return b

func _msg(t: String, tipo := "") -> void:
	msg.text = t
	var cor := Color("#232a32")
	if tipo == "bom": cor = Color("#1d4d33")
	elif tipo == "ruim": cor = Color("#4d2327")
	msg_box.add_theme_stylebox_override("panel", Tema.caixa(cor, cor, 6, 8))

func _selecionar(tag: String) -> void:
	sel = tag
	atualizar()

func _definir(novo: String) -> void:
	sim.definir(sel, novo)
	atualizar()

func _iniciar_aula() -> void:
	sim.iniciar_aula()
	slider.set_value_no_signal(80)
	bt_resp.visible = true
	_msg("Há um defeito escondido. Veja o que o PLC lê, meça as peças clicando nelas e confirme a peça com defeito.")
	atualizar()

func _responder() -> void:
	var alvo := sim.aula
	if sim.responder(sel):
		bt_resp.visible = false
		_msg("Acertou: o defeito é em -%s." % alvo, "bom")
	else:
		_msg("Ainda não é -%s. Meça a entrada e a saída da peça." % sel, "ruim")
	atualizar()

func _restaurar() -> void:
	sim.restaurar()
	slider.set_value_no_signal(80)
	bt_resp.visible = false
	_msg("Tudo restaurado.")
	atualizar()

func atualizar() -> void:
	if diag == null:
		return
	diag.atualizar(sel)
	if vista3d != null:
		vista3d.selecionar(sel)
		vista3d.energizar(sim.calc(), sim.aula != "")
		lbl_pos3d.text = (vista3d.msg_falta + " " if vista3d.msg_falta != "" else "") + vista3d.info(sel)
	lbl_soc.text = "%d %%" % sim.soc
	_bateria()
	_arvore()
	_io()
	_ficha()

func _arvore() -> void:
	for f in arvore.get_children():
		f.queue_free()
	var grupo := ""
	for c in db.get("componentes", []):
		if c["grupo"] != grupo:
			grupo = c["grupo"]
			var g := _rot(grupo.to_upper(), Tema.MUT, 11)
			g.add_theme_constant_override("line_spacing", 0)
			arvore.add_child(g)
		var b := Button.new()
		b.text = "-%s  %s" % [c["tag"], String(c["nome"]).split(" (")[0]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.flat = true
		b.icon = Icones.da(c, 24)
		b.expand_icon = false
		b.name = "arv_" + c["tag"]
		if c["tag"] == sel:
			b.flat = false
			Tema.aplicar_tipo(b, "ativo")
		var tag: String = c["tag"]
		b.pressed.connect(func() -> void: _selecionar(tag))
		arvore.add_child(b)
	arvore.add_child(_rot("OUTROS SISTEMAS", Tema.MUT, 11))
	for n in ["Direção e tração (aba Drive virtual)", "Segurança", "Navegação", "Automação", "IHM", "Elevação", "Comunicação"]:
		arvore.add_child(_rot("▸ " + n, Color("#697480"), 12))

func _io() -> void:
	for g in [grade_io, grade_pot]:
		for f in (g as Node).get_children():
			f.queue_free()
	for l in sim.entradas():
		grade_io.add_child(_rot(l[0], Tema.TXT, 13, false))
		grade_io.add_child(_rot(l[1], Tema.TXT, 13, false))
		grade_io.add_child(_rot("1" if l[2] else "0", Tema.VERDE if l[2] else Tema.MUT, 13, false))
	for l in sim.potenciais():
		grade_pot.add_child(_rot(l[0], Tema.TXT, 13, false))
		grade_pot.add_child(_rot("com 24 V" if l[1] else "sem 24 V", Tema.VERDE if l[1] else Tema.VERMELHO, 13, false))

func _ficha() -> void:
	for f in ficha_box.get_children():
		f.queue_free()
	var c := EnergiaSim.por_tag(db, sel)
	if c.is_empty():
		return
	var ti := Icones.da(c, 48)
	if ti != null:
		var tr := TextureRect.new()
		tr.texture = ti
		tr.custom_minimum_size = Vector2(48, 48)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		ficha_box.add_child(tr)
	var t := _rot("-%s · %s" % [sel, c["nome"]], Tema.TXT, 15)
	ficha_box.add_child(t)
	ficha_box.add_child(_rot("ID: " + String(c["id"]) + "  ·  em revisão", Tema.MUT, 11))
	for campo in c["campos"]:
		var st: String = campo.get("status", "nao_identificado")
		var l := VBoxContainer.new()
		l.add_theme_constant_override("separation", 0)
		l.add_child(_rot(campo["rotulo"], Tema.MUT, 11))
		l.add_child(_rot(campo["valor"], Tema.TXT if st != "nao_identificado" else Tema.MUT, 13))
		l.add_child(_rot("● %s  ·  %s" % [Ficha.NOMES.get(st, st), campo.get("origem", "")], Ficha.cor_status(st), 10))
		ficha_box.add_child(l)
	if sim.aula != "":
		ficha_box.add_child(_rot("Medição com multímetro (simulada)", Tema.AMBAR, 12))
		var m := sim.medir(sel)
		if m.is_empty():
			ficha_box.add_child(_rot("Fora deste exercício."))
		for r in m:
			ficha_box.add_child(_rot("%s: %s" % [r[0], "com tensão" if r[1] else "sem tensão"], Tema.VERDE if r[1] else Tema.VERMELHO, 13))
	elif c.get("tipo", "") == "bat":
		ficha_box.add_child(_rot("Use o controle de nível no topo.", Tema.MUT, 12))
	else:
		ficha_box.add_child(_rot("Comandos da aula (simulados)", Tema.AMBAR, 12))
		var hb := HBoxContainer.new()
		var ct: bool = c.get("tipo", "") == "ct"
		var b1 := _bt("Fechar" if ct else "Ligar", func() -> void: _definir("ok"), "")
		b1.name = "cmd_ok"
		hb.add_child(b1)
		var b2 := _bt("Abrir" if ct else "Desligar", func() -> void: _definir("open"), "")
		b2.name = "cmd_open"
		hb.add_child(b2)
		if not ct:
			var b3 := _bt("Desarmar", func() -> void: _definir("trip"), "")
			b3.name = "cmd_trip"
			hb.add_child(b3)
		ficha_box.add_child(hb)
	ficha_box.add_child(_rot("Origem do esquema: E250905.AGV.001 R1V3 (fora do git). Simulado; não valida segurança.", Tema.MUT, 10))

func _ligar_ponte(ligar: bool) -> void:
	ponte_ligada = ligar
	t_envio = PONTE_PERIODO
	if lbl_ponte != null:
		lbl_ponte.text = "PLC de teste: conectando à ponte…" if ligar else "PLC de teste: desligado (a ponte zera %IB3999..4079 em 3 s)."

func _process(dt: float) -> void:
	if not ponte_ligada:
		return
	var r: Variant = rapido.poll()
	if r != null:
		_resposta_ponte(r)
	t_envio += dt
	if not rapido.ocupado() and t_envio >= PONTE_PERIODO:
		t_envio = 0.0
		var corpo := JSON.stringify({"i": Array(bv.montar_entradas())})
		if not rapido.enviar(PONTE_HOST, PONTE_PORTA, "/bateria", corpo):
			lbl_ponte.text = "PLC de teste: não consegui abrir a conexão com a ponte."

func _resposta_ponte(r: Dictionary) -> void:
	var txt := (r["corpo"] as PackedByteArray).get_string_from_utf8()
	if not r["ok"] or r["codigo"] == 0:
		lbl_ponte.text = "PLC de teste: ponte não alcançada em %s:%d. Rode bridge\\EXECUTAR-parte3.bat." % [PONTE_HOST, PONTE_PORTA]
		return
	var j: Variant = JSON.parse_string(txt)
	if r["codigo"] != 200 or typeof(j) != TYPE_DICTIONARY:
		var e := str(j.get("error", txt)) if typeof(j) == TYPE_DICTIONARY else txt
		lbl_ponte.text = "PLC de teste: a ponte respondeu %d: %s" % [r["codigo"], e.left(160)]
		return
	var q := PackedByteArray()
	for x in j.get("q", []):
		q.append(int(x) & 0xFF)
	bv.interpretar_saidas(q)
	lbl_ponte.text = "PLC de teste: CONECTADO (%s, CPU %s). Enviando %%IB3999..4079. %%QB4000..4007 lidos: %s (função não identificada)." % [j.get("instance", "?"), j.get("plc", "?"), " ".join(Array(q).map(func(x: int) -> String: return "%02X" % x))]

func _bateria() -> void:
	if lbl_bv == null:
		return
	bv.soc = float(sim.soc)
	bv.carregador = sim.estado.get("QA7", "") == "ok"
	bv.carga = sim.estado.get("QA4", "") == "ok" and sim.estado.get("QB1", "") == "ok"
	bv.corrente = (-20.0 if bv.carregador else 0.0) + (15.0 if bv.carga else 0.0)
	var e := bv.montar_entradas()
	var d := BateriaVirtual.decodificar(e)
	lbl_bv.text = "SOC %.1f %%   Tensão %.1f V   Corrente %.1f A (%s)   Temp %d °C   Falha: %s" % [d["soc_pct"], d["tensao_v"], d["corrente_a"], bv.estado_texto(), d["temp_c"], "SIM" if d["ha_falha"] else "não"]
	lbl_bytes.text = "%IB4000..: " + " ".join(Array(e.slice(1, 17)).map(func(x: int) -> String: return "%02X" % x)) + " …"
