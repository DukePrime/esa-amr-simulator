class_name Ficha
extends PanelContainer
# Ficha de um componente, aberta ao clicar na peca nas vistas 3D. Mostra cada campo com status e origem.

signal fechada

const NOMES := {"confirmado": "confirmado", "informado": "informado pelo usuário", "hipotese": "hipótese", "decisao": "decisão de projeto", "nao_validado": "não validado", "nao_identificado": "não identificado"}
var _corpo: VBoxContainer
var _titulo: Label
var _rolagem: ScrollContainer
var id_atual := ""

static func cor_status(s: String) -> Color:
	match s:
		"confirmado": return Tema.VERDE
		"informado": return Tema.AZUL
		"hipotese": return Tema.AMBAR
		"decisao": return Tema.ROXO
		"nao_validado": return Color("#ff9a3c")
		_: return Tema.MUT

func _init() -> void:
	add_theme_stylebox_override("panel", Tema.caixa(Color(0.055, 0.075, 0.1, 0.97), Tema.LINHA, 8, 10))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var topo := HBoxContainer.new()
	_titulo = Label.new()
	_titulo.add_theme_color_override("font_color", Tema.TXT)
	_titulo.add_theme_font_size_override("font_size", 15)
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_titulo)
	var bt := Button.new()
	bt.text = "Fechar"
	bt.pressed.connect(func() -> void:
		visible = false
		id_atual = ""
		fechada.emit())
	topo.add_child(bt)
	v.add_child(topo)
	_rolagem = ScrollContainer.new()
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_rolagem)
	_corpo = VBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 7)
	_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(_corpo)
	visible = false

func _txt(t: String, cor: Color, tam := 12) -> Label:
	var l := Label.new()
	l.text = t.replace("`", "")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, 0)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_font_size_override("font_size", tam)
	return l

func mostrar(c: Dictionary, db: Dictionary, tamanho: Vector2) -> void:
	for f in _corpo.get_children():
		f.queue_free()
	id_atual = c.get("id", "")
	_titulo.text = c.get("nome", id_atual)
	_corpo.add_child(_txt("ID: " + id_atual + "  ·  matriz em revisão", Tema.MUT, 11))
	var id3: Dictionary = c.get("identificacao_3d", {})
	if not id3.is_empty():
		_corpo.add_child(_bloco("Identificação no 3D · " + NOMES.get(id3.get("status", ""), "?"), id3.get("texto", ""), cor_status(id3.get("status", ""))))
	for campo in c.get("campos", []):
		var st: String = campo.get("status", "nao_identificado")
		var linha := VBoxContainer.new()
		linha.add_theme_constant_override("separation", 0)
		linha.add_child(_txt(campo.get("rotulo", ""), Tema.MUT, 11))
		linha.add_child(_txt(campo.get("valor", "não identificado"), Tema.TXT if st != "nao_identificado" else Tema.MUT, 13))
		var o := _txt("● " + NOMES.get(st, st) + ("  ·  " + campo.get("origem", "") if campo.get("origem", "") != "" else ""), cor_status(st), 10)
		linha.add_child(o)
		_corpo.add_child(linha)
	var divs: Array = c.get("divergencias", [])
	if not divs.is_empty():
		var tx := ""
		for d in divs:
			tx += "• " + String(d) + "\n"
		_corpo.add_child(_bloco("Divergências a conferir com a Selettra", tx.strip_edges(), Color("#ff9a3c")))
	_corpo.add_child(_txt(String(db.get("aviso", "")), Tema.MUT, 10))
	custom_minimum_size = tamanho
	size = tamanho
	_rolagem.scroll_vertical = 0
	visible = true

func _bloco(titulo: String, texto: String, cor: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Color(cor.r, cor.g, cor.b, 0.1), cor, 6, 6))
	var v := VBoxContainer.new()
	v.add_child(_txt(titulo, cor, 12))
	v.add_child(_txt(texto, Tema.TXT, 11))
	p.add_child(v)
	return p
