class_name Tema
extends RefCounted
# Cores e estilos iguais aos de ui/style.css da pagina web (drive virtual).

const BG := Color("#10151c")
const CARD := Color("#18202b")
const LINHA := Color("#2a3646")
const TXT := Color("#e6edf5")
const MUT := Color("#8fa1b5")
const AZUL := Color("#4da3ff")
const VERDE := Color("#3ddc84")
const AMBAR := Color("#f5b942")
const VERMELHO := Color("#ff5c5c")
const CAMPO := Color("#0e141b")
const BOTAO := Color("#243146")
const ROXO := Color("#b78bff")

static var _mono: SystemFont

static func mono() -> Font:
	if _mono == null:
		_mono = SystemFont.new()
		_mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New"])
	return _mono

static func caixa(cor: Color, borda: Color = LINHA, raio := 8, margem := 0, largura := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(raio)
	if margem > 0:
		s.set_content_margin_all(margem)
	return s

static func tema_global() -> Theme:
	var t := Theme.new()
	t.set_color("font_color", "Label", TXT)
	t.set_font_size("font_size", "Label", 14)
	t.set_color("font_color", "Button", TXT)
	t.set_color("font_hover_color", "Button", TXT)
	t.set_color("font_pressed_color", "Button", TXT)
	t.set_color("font_disabled_color", "Button", Color(MUT, 0.55))
	t.set_font_size("font_size", "Button", 14)
	t.set_stylebox("normal", "Button", _estilo_botao(BOTAO, LINHA))
	t.set_stylebox("hover", "Button", _estilo_botao(BOTAO, AZUL))
	t.set_stylebox("pressed", "Button", _estilo_botao(Color("#2e3f5a"), AZUL))
	t.set_stylebox("disabled", "Button", _estilo_botao(Color(BOTAO, 0.5), LINHA))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("normal", "LineEdit", caixa(CAMPO, LINHA, 6, 6))
	t.set_stylebox("focus", "LineEdit", caixa(CAMPO, AZUL, 6, 6))
	t.set_stylebox("read_only", "LineEdit", caixa(CAMPO, LINHA, 6, 6))
	t.set_color("font_color", "LineEdit", TXT)
	t.set_color("font_uneditable_color", "LineEdit", Color(MUT, 0.6))
	t.set_font_size("font_size", "LineEdit", 14)
	t.set_stylebox("normal", "OptionButton", _estilo_botao(CAMPO, LINHA))
	t.set_stylebox("hover", "OptionButton", _estilo_botao(CAMPO, AZUL))
	t.set_stylebox("pressed", "OptionButton", _estilo_botao(CAMPO, AZUL))
	t.set_stylebox("disabled", "OptionButton", _estilo_botao(Color(CAMPO, 0.5), LINHA))
	t.set_color("font_color", "OptionButton", TXT)
	t.set_color("font_hover_color", "OptionButton", TXT)
	t.set_color("font_pressed_color", "OptionButton", TXT)
	t.set_stylebox("panel", "PopupMenu", caixa(CAMPO, AZUL, 6, 4))
	t.set_stylebox("hover", "PopupMenu", caixa(BOTAO, BOTAO, 4, 2))
	t.set_color("font_color", "PopupMenu", TXT)
	t.set_color("font_hover_color", "PopupMenu", TXT)
	t.set_stylebox("panel", "TooltipPanel", caixa(Color("#0b1118"), AZUL, 8, 9))
	t.set_color("font_color", "TooltipLabel", TXT)
	t.set_font_size("font_size", "TooltipLabel", 13)
	t.set_stylebox("slider", "HSlider", caixa(CAMPO, LINHA, 3, 0))
	var preench := caixa(AZUL, AZUL, 3, 0)
	t.set_stylebox("grabber_area", "HSlider", preench)
	t.set_stylebox("grabber_area_highlight", "HSlider", preench)
	t.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new())
	t.set_color("default_color", "RichTextLabel", MUT)
	t.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())
	t.set_stylebox("normal", "CheckBox", StyleBoxEmpty.new())
	t.set_color("font_color", "CheckBox", MUT)
	t.set_color("font_hover_color", "CheckBox", TXT)
	t.set_color("font_pressed_color", "CheckBox", TXT)
	return t

static func _estilo_botao(bg: Color, borda: Color) -> StyleBoxFlat:
	var s := caixa(bg, borda, 6, 0)
	s.content_margin_left = 11
	s.content_margin_right = 11
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

static func estilo_tipo(tipo: String) -> Dictionary:
	# devolve {normal, hover, pressed, fonte} para botoes primary / danger / ghost / danger_on / ativo
	match tipo:
		"primary":
			return {"normal": _estilo_botao(AZUL, AZUL), "hover": _estilo_botao(Color("#6ab4ff"), AZUL), "pressed": _estilo_botao(Color("#3a8fe8"), AZUL), "fonte": Color("#06121f")}
		"danger":
			return {"normal": _estilo_botao(BOTAO, Color("#6b2a2a")), "hover": _estilo_botao(BOTAO, VERMELHO), "pressed": _estilo_botao(Color("#4a1d1d"), VERMELHO), "fonte": Color("#ffb3b3")}
		"danger_on":
			return {"normal": _estilo_botao(Color("#4a1d1d"), VERMELHO), "hover": _estilo_botao(Color("#4a1d1d"), VERMELHO), "pressed": _estilo_botao(Color("#4a1d1d"), VERMELHO), "fonte": Color("#ffb3b3")}
		"ghost":
			return {"normal": _estilo_botao(Color(0, 0, 0, 0), LINHA), "hover": _estilo_botao(Color(0, 0, 0, 0), AZUL), "pressed": _estilo_botao(Color("#2e3f5a"), AZUL), "fonte": TXT}
		"ativo":
			return {"normal": _estilo_botao(BOTAO, AZUL), "hover": _estilo_botao(BOTAO, AZUL), "pressed": _estilo_botao(BOTAO, AZUL), "fonte": AZUL}
	return {}

static func aplicar_tipo(b: Button, tipo: String) -> void:
	var e := estilo_tipo(tipo)
	if e.is_empty():
		return
	b.add_theme_stylebox_override("normal", e["normal"])
	b.add_theme_stylebox_override("hover", e["hover"])
	b.add_theme_stylebox_override("pressed", e["pressed"])
	b.add_theme_color_override("font_color", e["fonte"])
	b.add_theme_color_override("font_hover_color", e["fonte"])
	b.add_theme_color_override("font_pressed_color", e["fonte"])
