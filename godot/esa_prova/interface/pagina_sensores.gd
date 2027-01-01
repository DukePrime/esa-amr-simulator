class_name PaginaSensores
extends Control
# Pagina "Sensores e E/S" (modulo M3 da ESA Academy, EM REVISAO). Dois boxes empilhados, cada um com o seu objeto 3D ao lado da tabela:
#   1) Fins de curso da direcao BG1 a BG4 (sys - Steer)   2) Sensores da elevacao BG10, BG11 a BG18 (sys - Lift / sys - Spindle)
# Os 3D sao os mesmos viewports das abas CAN 1 e CAN 2 (mostrados por textura; para girar a camera use essas abas).
# Estado: o que o ESA simula ou o que o ESA devolve ao PLC de teste. Nada aqui valida seguranca.
# Selos: C confirmado (TIA/eletrico), H hipotese, N nao identificado.

var m: Control          # pagina.gd (acessa o main: vp_modulo, amr, bg_forcado, assumido, set_realce, hit_por_id)
var can2: Control       # PaginaCan2 (sim e vista 3D da elevacao)
var _estado := {}       # chave -> Label do estado
var _origem := {}       # chave -> Label da origem
var _linhas := {}       # chave -> Button da linha
var _sel := ""
var _tex_dir: TextureRect
var _tex_ele: TextureRect
var _msg_dir: Label
var _msg_ele: Label
var _t := 0.0
var _rol: ScrollContainer

# [chave, rotulo, posicao, endereco, polaridade, selo, bit (direcao) ou -1]
const LINHAS_DIR := [
	["BG1", "BG1", "dianteiro direito", "%I3.6", "NF", "C", 0],
	["BG2", "BG2", "dianteiro esquerdo", "%I3.7", "NF", "C", 1],
	["BG3", "BG3", "traseiro direito", "%I4.0", "NF", "C", 2],
	["BG4", "BG4", "traseiro esquerdo", "%I4.1", "NF", "C", 3],
]

func _lbl(txt: String, cor := Tema.TXT, tam := 13) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_size_override("font_size", tam)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _celula(txt: String, cor := Tema.TXT, tam := 13, larg := 0) -> Label:
	var l := _lbl(txt, cor, tam)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if larg > 0:
		l.custom_minimum_size = Vector2(larg, 0)
	return l

func _selo(txt: String, cor: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(cor, 0.16), cor, 9, 4))
	p.add_child(_celula(txt, cor, 11))
	return p

func _selo_c(sel: String, txt: String) -> PanelContainer:
	var cor := Tema.VERDE if sel == "C" else (Tema.AMBAR if sel == "H" else Tema.VERMELHO)
	return _selo(txt, cor)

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
	_rol = rol
	var mg := MarginContainer.new()
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		mg.add_theme_constant_override("margin_" + lado, 22)
	mg.add_theme_constant_override("margin_top", 16)
	mg.add_theme_constant_override("margin_bottom", 16)
	rol.add_child(mg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.add_child(v)
	v.add_child(_lbl("Sensores e E/S", Tema.TXT, 20))
	v.add_child(_lbl("Dois boxes, cada um com o seu objeto 3D e a tabela de sensores. Estado: o que o ESA simula e devolve ao PLC de teste (ponte, quando ligada). Em revisão. O ESA é didático e não valida segurança. Clique numa linha para destacar o ponto no 3D (para girar a câmera, use as abas CAN 1 e CAN 2).", Tema.MUT, 12))
	v.add_child(_box_direcao())
	v.add_child(_box_elevacao())
	v.add_child(_legenda())
	visibility_changed.connect(_ao_mudar_visibilidade)

func _caixa(titulo: String, sub: String) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARD, Tema.LINHA, 8, 12))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(_lbl(titulo, Tema.AMBAR, 16))
	v.add_child(_lbl(sub, Tema.MUT, 11))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	return [p, h]

func _vista(tex_rot: String, legenda: String) -> Array:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 5.0
	var borda := PanelContainer.new()
	borda.add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, Tema.LINHA, 8, 1))
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(560, 300)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	borda.add_child(tr)
	col.add_child(borda)
	col.add_child(_lbl(legenda, Tema.MUT, 11))
	var msg := _lbl("", Tema.AMBAR, 11)
	col.add_child(msg)
	return [col, tr, msg]

func _cabecalho(g: GridContainer, cols: Array) -> void:
	for c in cols:
		g.add_child(_celula(c, Tema.MUT, 12))

func _linha(g: GridContainer, chave: String, rot: String, pos: String, end: String, pol: String, selo: String, origem_fixa: String) -> void:
	var b := Button.new()
	b.text = rot
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(96, 0)
	b.pressed.connect(func() -> void: _selecionar(chave))
	_linhas[chave] = b
	g.add_child(b)
	g.add_child(_celula(pos, Tema.TXT, 12))
	g.add_child(_celula(end, Tema.TXT, 12))
	var est := _celula("—", Tema.TXT, 12, 84)
	_estado[chave] = est
	g.add_child(est)
	g.add_child(_selo_c(selo, pol))
	var org := _celula(origem_fixa, Tema.AZUL, 11)
	_origem[chave] = org
	g.add_child(org)

func _box_direcao() -> Control:
	var par := _caixa("Fins de curso · direção (BG1 a BG4)", "Lição L03 (primeiro). Bloco original: sys - Steer. Polaridade normalmente fechada: FALSE = atuado. Endereços do PLC real (%I3.6 a %I4.1).")
	var vis := _vista("dir", "Módulo da roda (mesmo 3D da aba CAN 1). BG1 e BG2 formam uma peça só no CAD dianteiro; BG3 e BG4, no traseiro.")
	_tex_dir = vis[1]
	_msg_dir = vis[2]
	(par[1] as HBoxContainer).add_child(vis[0])
	var d := VBoxContainer.new()
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.size_flags_stretch_ratio = 7.0
	d.add_theme_constant_override("separation", 6)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 14)
	_cabecalho(g, ["Sensor", "Posição", "Endereço", "Estado", "Polaridade", "Origem"])
	for r in LINHAS_DIR:
		_linha(g, r[0], r[1], r[2], r[3], "NF · " + r[5], r[5], "simulado")
	d.add_child(g)
	d.add_child(_lbl("Efeito (C): RPM < 0 com o sensor direito atuado, ou RPM > 0 com o esquerdo atuado, zera o RPM antes do drive, salvo com o bypass de sensores ligado.", Tema.TXT, 12))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(_celula("Sentido físico de direito e esquerdo:", Tema.MUT, 12))
	h.add_child(_selo("H hipótese", Tema.AMBAR))
	d.add_child(h)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 8)
	h2.add_child(_celula("Original:", Tema.MUT, 12))
	h2.add_child(_selo("possível erro, não corrigido", Tema.VERMELHO))
	d.add_child(h2)
	d.add_child(_lbl("No sys - Steer a mensagem 02 (limite esquerdo) lê o sensor direito (conferido no XML exportado da cópia). O limite de RPM está certo.", Tema.MUT, 11))
	d.add_child(_lbl("O ângulo de acionamento (92°) é decisão de projeto: o ângulo real não foi identificado.", Tema.MUT, 11))
	(par[1] as HBoxContainer).add_child(d)
	return par[0]

func _box_elevacao() -> Control:
	var par := _caixa("Sensores de elevação (BG10, BG11 a BG18)", "Lição própria, depois. Blocos originais: sys - Lift e sys - Spindle. A posição física de cada sensor e a polaridade do BG15 a BG18 e do BG10 ainda estão sendo levantadas.")
	var vis := _vista("ele", "Mesa e quatro fusos (mesmo 3D da aba CAN 2). O sensor selecionado aparece ampliado. Qual BG é de qual canto: hipótese (pela ordem dos endereços).")
	_tex_ele = vis[1]
	_msg_ele = vis[2]
	(par[1] as HBoxContainer).add_child(vis[0])
	var d := VBoxContainer.new()
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.size_flags_stretch_ratio = 7.0
	d.add_theme_constant_override("separation", 6)
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 14)
	_cabecalho(g, ["Sensor", "Função / canto", "Endereço", "Estado", "Polaridade", "Origem"])
	for i in 4:
		var c: Dictionary = ElevacaoSim.CANTOS[i]
		var end_i := "%I6." + str(4 + i)
		_linha(g, "I%d" % i, c["bg_i"], "posição inicial (topo) · " + c["canto"], end_i, "NF · C", "C", "simulado")
	for i in 4:
		var c: Dictionary = ElevacaoSim.CANTOS[i]
		_linha(g, "B%d" % i, c["bg_b"], "sem leitura no TIA (não confirmado) · " + c["canto"], "%I7." + str(i), "não confirmado", "N", "simulado")
	_linha(g, "BG10", "BG10", "sem leitura no TIA (não confirmado)", "%I4.7", "não confirmado", "N", "—")
	d.add_child(g)
	d.add_child(_lbl("Efeito (C no original): a subida corta se o sensor de posição inicial perde o sinal (contato NF no HomeSensor do sys - Spindle); a descida corta abaixo do limite mínimo de posição.", Tema.TXT, 12))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(_celula("Posição física dos BG11 a BG14 no CAD:", Tema.MUT, 12))
	h.add_child(_selo("H hipótese", Tema.AMBAR))
	h.add_child(_celula("Topo a 168 mm:", Tema.MUT, 12))
	h.add_child(_selo("não validado", Tema.VERMELHO))
	d.add_child(h)
	d.add_child(_lbl("A mesa sobe e desce no 3D conforme o PLC de teste (aba CAN 2, com a ponte ligada). O BG10 não é simulado pelo ESA.", Tema.MUT, 11))
	(par[1] as HBoxContainer).add_child(d)
	return par[0]

func _legenda() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(_celula("Legenda:", Tema.MUT, 12))
	h.add_child(_selo("C confirmado no TIA ou no elétrico", Tema.VERDE))
	h.add_child(_selo("H hipótese", Tema.AMBAR))
	h.add_child(_selo("N não identificado", Tema.VERMELHO))
	h.add_child(_selo("simulado: vem do ESA", Tema.AZUL))
	h.add_child(_selo("PLC de teste: o ESA devolve ao PLC pela ponte", Tema.ROXO))
	return h

# ------------------------------------------------------------ vida
func _ao_mudar_visibilidade() -> void:
	var v3m = can2.get("_v3d") if can2 != null else null
	if v3m != null and is_visible_in_tree():
		v3m.call("garantir_montado")
	# os viewports 3D so desenham quando o container deles esta visivel; aqui forcamos enquanto esta pagina esta aberta
	var modo := SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_WHEN_VISIBLE
	var vd := _vp_dir()
	if vd != null:
		vd.render_target_update_mode = modo
	var ve := _vp_ele()
	if ve != null:
		ve.render_target_update_mode = modo
	if is_visible_in_tree():
		_ligar_texturas()
		_atualizar()
	else:
		_destacar("")

func _ao_mudar_visibilidade_leve() -> void:
	var vd := _vp_dir()
	if vd != null:
		vd.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ve := _vp_ele()
	if ve != null:
		ve.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if _tex_ele != null and _tex_ele.texture == null:
			_tex_ele.texture = ve.get_texture()

func _vp_dir() -> SubViewport:
	return m.m.vp_modulo if (m != null and m.get("m") != null) else null

func _vp_ele() -> SubViewport:
	if can2 == null:
		return null
	var v3 = can2.get("_v3d")
	if v3 == null:
		return null
	return v3.get("vp")

func _ligar_texturas() -> void:
	var vd := _vp_dir()
	if vd != null and _tex_dir != null:
		_tex_dir.texture = vd.get_texture()
	var ve := _vp_ele()
	if ve != null and _tex_ele != null:
		_tex_ele.texture = ve.get_texture()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	if _t < 0.15:
		return
	_t = 0.0
	_ao_mudar_visibilidade_leve()
	_atualizar()

func _set_estado(chave: String, ativo: bool, nome_ativo := "acionado") -> void:
	var l: Label = _estado[chave]
	l.text = ("● " + nome_ativo) if ativo else "● livre"
	l.add_theme_color_override("font_color", Tema.AMBAR if ativo else Tema.VERDE)

func _atualizar() -> void:
	var main = m.m if m != null else null
	if main != null:
		var ls: int = AmrMap.limit_switches(main.amr.steer_angle_deg(0), main.amr.steer_angle_deg(1)) & ~int(main.bg_forcado) & 15
		for r in LINHAS_DIR:
			_set_estado(r[0], (ls & (1 << int(r[6]))) == 0)
			(_origem[r[0]] as Label).text = "PLC de teste" if main.assumido else "simulado"
			(_origem[r[0]] as Label).add_theme_color_override("font_color", Tema.ROXO if main.assumido else Tema.AZUL)
	var sim = can2.get("sim") if can2 != null else null
	if sim != null:
		var plc: bool = bool(can2.get("ponte_ligada"))
		for i in 4:
			_set_estado("I%d" % i, sim.sensor_inicial(i))
			_set_estado("B%d" % i, sim.sensor_baixo(i))
			for k in ["I%d" % i, "B%d" % i]:
				(_origem[k] as Label).text = "PLC de teste" if plc else "simulado"
				(_origem[k] as Label).add_theme_color_override("font_color", Tema.ROXO if plc else Tema.AZUL)
	var l: Label = _estado["BG10"]
	l.text = "— não simulado"
	l.add_theme_color_override("font_color", Tema.MUT)

# ------------------------------------------------------------ destaque no 3D
func _selecionar(chave: String) -> void:
	_sel = "" if _sel == chave else chave
	_destacar(_sel)

func _destacar(chave: String) -> void:
	for k in _linhas:
		(_linhas[k] as Button).add_theme_color_override("font_color", Tema.AMBAR if k == chave else Tema.TXT)
	_msg_dir.text = ""
	_msg_ele.text = ""
	var main = m.m if m != null else null
	if main != null:
		main.set_realce("modulo", {})
	var v3 = can2.get("_v3d") if can2 != null else null
	if v3 != null and v3.has_method("destacar_sensor"):
		v3.call("destacar_sensor", -1, 0)
	if chave == "":
		return
	if chave.begins_with("BG") and chave.length() == 3 and chave != "BG10":
		var n := int(chave.substr(2))
		if main != null:
			var id := "BG1_BG2_FIM_CURSO_FRENTE" if n <= 2 else "BG3_BG4_FIM_CURSO_TRAS"
			var hit: Dictionary = main.hit_por_id("modulo", id)
			if hit.is_empty():
				_msg_dir.text = "Esta peça não aparece no módulo mostrado (o 3D da direção mostra um módulo por vez); ponto no CAD: hipótese."
			else:
				main.set_realce("modulo", hit)
				_msg_dir.text = "Destaque: peça %s do CAD (BG1 e BG2 são uma peça só; BG3 e BG4 também). Posição exata de cada BG nela: hipótese." % ("dianteira" if n <= 2 else "traseira")
	elif chave == "BG10":
		_msg_ele.text = "BG10 (presença de carga) não tem peça identificada no CAD: não identificado."
	elif v3 != null and v3.has_method("destacar_sensor"):
		var i := int(chave.substr(1))
		v3.call("destacar_sensor", i, 0 if chave.begins_with("I") else 1)
		_msg_ele.text = "Sensor ampliado no canto %s do 3D. Qual BG é de qual canto: hipótese." % String(ElevacaoSim.CANTOS[i]["canto"])

func rolar(y: int) -> void:
	if _rol != null:
		_rol.scroll_vertical = y
