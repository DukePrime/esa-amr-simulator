class_name PaginaSistema
extends Control
# Aba de sistema generica (SIMULADA, sem PLC e sem escrita no PLC): arvore, diagrama, ficha, "o que o PLC le",
# "o que o PLC comanda", alarmes simulados e exercicio com medicao. Dados em dados/<sistema>.json (formato de componentes.json).

var sim: SistemaSim
var sel := ""
var diag: DiagramaSistema
var arvore: VBoxContainer
var msg: Label
var msg_box: PanelContainer
var grade_le: GridContainer
var grade_cmd: GridContainer
var lbl_le: Label
var lbl_cmd: Label
var alarmes_box: VBoxContainer
var ficha_box: VBoxContainer
var bt_resp: Button
var arq_pos := ""
var vista3d: Vista3DEnergia
var lbl_pos3d: Label

func _init(caminho := "") -> void:
	sim = SistemaSim.new(caminho)
	arq_pos = caminho.get_basename() + "_posicoes.json"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not sim.comps().is_empty():
		sel = sim.comps()[0]["tag"]
	var fundo := ColorRect.new()
	fundo.color = Tema.BG
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 10)
	add_child(h)
	h.add_child(_lateral(235, func(v: VBoxContainer) -> void: arvore = v))
	h.add_child(_centro())
	h.add_child(_lateral(340, func(v: VBoxContainer) -> void: ficha_box = v))
	atualizar()

func _lateral(larg: float, guardar: Callable) -> Control:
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

func _bt(t: String, cb: Callable, tipo: String) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(cb)
	if tipo != "":
		Tema.aplicar_tipo(b, tipo)
	return b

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
	v.add_child(barra)
	msg_box = PanelContainer.new()
	msg = _rot("")
	msg_box.add_child(msg)
	v.add_child(msg_box)
	_msg(String(sim.db.get("dica", "Clique em uma peça do diagrama ou da árvore. Na ficha, use os comandos simulados.")))
	if sim.db.has("aviso_topo"):
		var av := _rot(String(sim.db["aviso_topo"]), Tema.AMBAR, 12)
		v.add_child(av)
	diag = DiagramaSistema.new()
	diag.sim = sim
	diag.sel = sel
	diag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diag.custom_minimum_size = Vector2(700, 440)
	diag.clicou.connect(func(t: String) -> void:
		sel = t
		atualizar())
	v.add_child(diag)
	if arq_pos != "" and FileAccess.file_exists(arq_pos):
		v.add_child(_rot("Posição no AMR (3D, a partir do CAD) · arraste para girar, roda aproxima, clique numa caixa para selecionar", Tema.MUT, 12))
		vista3d = Vista3DEnergia.new()
		vista3d.caminho_json = arq_pos
		vista3d.clicou.connect(func(t: String) -> void:
			sel = t
			atualizar())
		v.add_child(vista3d)
		lbl_pos3d = _rot("", Tema.TXT, 12)
		v.add_child(lbl_pos3d)
		v.add_child(_rot("Cores: verde = peça identificada no CAD · âmbar = provável (conferir) · azul = peças do tipo achadas, qual é qual não identificado · cinza = função não identificada. Não é planta oficial: didático, não valida nada.", Tema.MUT, 10))
	lbl_le = _rot(String(sim.db.get("titulo_le", "O que o PLC lê (simulado)")), Tema.MUT, 12)
	v.add_child(lbl_le)
	grade_le = _grade()
	v.add_child(grade_le)
	lbl_cmd = _rot(String(sim.db.get("titulo_comanda", "O que o PLC comanda (simulado)")), Tema.MUT, 12)
	v.add_child(lbl_cmd)
	grade_cmd = _grade()
	v.add_child(grade_cmd)
	v.add_child(_rot("Alarmes simulados", Tema.MUT, 12))
	alarmes_box = VBoxContainer.new()
	v.add_child(alarmes_box)
	v.add_child(_rot(String(sim.db.get("aviso", "")), Tema.MUT, 11))
	return rol

func _grade() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 24)
	return g

func _msg(t: String, tipo := "") -> void:
	msg.text = t
	var cor := Color("#232a32")
	if tipo == "bom": cor = Color("#1d4d33")
	elif tipo == "ruim": cor = Color("#4d2327")
	msg_box.add_theme_stylebox_override("panel", Tema.caixa(cor, cor, 6, 8))

func _definir(novo: String) -> void:
	sim.definir(sel, novo)
	atualizar()

func _iniciar_aula() -> void:
	if sim.iniciar_aula() == "":
		return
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
	bt_resp.visible = false
	_msg("Tudo restaurado.")
	atualizar()

func atualizar() -> void:
	if diag == null:
		return
	diag.sel = sel
	diag.queue_redraw()
	if vista3d != null:
		vista3d.selecionar(sel)
		lbl_pos3d.text = (vista3d.msg_falta + " " if vista3d.msg_falta != "" else "") + vista3d.info(sel)
	_arvore()
	_tabelas()
	_ficha()

func _arvore() -> void:
	for f in arvore.get_children():
		f.queue_free()
	var grupo := ""
	for c in sim.comps():
		if c.get("grupo", "") != grupo:
			grupo = c.get("grupo", "")
			arvore.add_child(_rot(grupo.to_upper(), Tema.MUT, 11))
		var b := Button.new()
		b.text = "%s  %s" % [c["tag"], String(c["nome"]).split(" (")[0]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.flat = true
		b.icon = Icones.da(c, 24)
		b.expand_icon = false
		var tag: String = c["tag"]
		if tag == sel:
			b.flat = false
			Tema.aplicar_tipo(b, "ativo")
		b.pressed.connect(func() -> void:
			sel = tag
			atualizar())
		arvore.add_child(b)
	arvore.add_child(_rot("OUTROS SISTEMAS: veja as abas acima.", Tema.MUT, 11))

func _tabelas() -> void:
	for g in [grade_le, grade_cmd]:
		for f in (g as Node).get_children():
			f.queue_free()
	for l in sim.tabela("le"):
		grade_le.add_child(_rot(l[0], Tema.TXT, 13, false))
		grade_le.add_child(_rot(l[1], Tema.TXT, 13, false))
		grade_le.add_child(_rot("1" if l[2] else "0", Tema.VERDE if l[2] else Tema.MUT, 13, false))
	for l in sim.tabela("comanda"):
		grade_cmd.add_child(_rot(l[0], Tema.TXT, 13, false))
		grade_cmd.add_child(_rot(l[1], Tema.TXT, 13, false))
		grade_cmd.add_child(_rot("1" if l[2] else "0", Tema.VERDE if l[2] else Tema.MUT, 13, false))
	lbl_cmd.visible = not sim.db.get("comanda", []).is_empty()
	grade_cmd.visible = lbl_cmd.visible
	for f in alarmes_box.get_children():
		f.queue_free()
	var al := sim.alarmes()
	if al.is_empty():
		alarmes_box.add_child(_rot("nenhum", Tema.MUT, 13, false))
	for a in al:
		alarmes_box.add_child(_rot("• " + a, Tema.AMBAR, 13))

func _ficha() -> void:
	for f in ficha_box.get_children():
		f.queue_free()
	var c := sim.por_tag(sel)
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
	ficha_box.add_child(_rot("%s · %s" % [sel, c["nome"]], Tema.TXT, 15))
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
		ficha_box.add_child(_rot("Medição (simulada)", Tema.AMBAR, 12))
		var m := sim.medir(sel)
		if m.is_empty():
			ficha_box.add_child(_rot("Fora deste exercício."))
		for r in m:
			ficha_box.add_child(_rot("%s: %s" % [r[0], "presente" if r[1] else "ausente"], Tema.VERDE if r[1] else Tema.VERMELHO, 13))
	elif c.has("derivado"):
		ficha_box.add_child(_rot("Resultado da lógica simulada: não é comandado aqui.", Tema.MUT, 12))
	else:
		ficha_box.add_child(_rot("Comandos da aula (simulados)", Tema.AMBAR, 12))
		var hb := HFlowContainer.new()
		var cmds: Array = c.get("cmds", [["ok", "Ligar"], ["open", "Desligar"], ["trip", "Falha"]])
		for cm in cmds:
			var est: String = cm[0]
			var b := _bt(cm[1], func() -> void: _definir(est), "")
			hb.add_child(b)
		ficha_box.add_child(hb)
	ficha_box.add_child(_rot(String(sim.db.get("aviso", "")), Tema.MUT, 10))
