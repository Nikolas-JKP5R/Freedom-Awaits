class_name UiTema
extends RefCounted
# Visual único para todos os menus (alto contraste, dourado no foco).

const COR_FUNDO := Color(0.04, 0.04, 0.07, 0.94)
const COR_BORDA := Color(1.0, 0.82, 0.25)
const COR_BOTAO := Color(0.12, 0.11, 0.16)
const COR_BOTAO_FOCO := Color(0.28, 0.2, 0.08)
const COR_TEXTO := Color(1, 1, 1)
const COR_TEXTO_SUAVE := Color(0.75, 0.75, 0.8)
const COR_TITULO := Color(1.0, 0.85, 0.35)

static var _tema: Theme = null


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font_size = 18

	var normal := _caixa(COR_BOTAO, Color(0.35, 0.33, 0.4), 2)
	var foco := _caixa(COR_BOTAO_FOCO, COR_BORDA, 3)
	var apertado := _caixa(Color(0.4, 0.3, 0.1), COR_BORDA, 3)
	var desligado := _caixa(Color(0.08, 0.08, 0.1), Color(0.2, 0.2, 0.22), 2)
	for tipo in ["Button", "CheckButton", "OptionButton"]:
		t.set_stylebox("normal", tipo, normal)
		t.set_stylebox("hover", tipo, foco)
		t.set_stylebox("focus", tipo, foco)
		t.set_stylebox("pressed", tipo, apertado)
		t.set_stylebox("hover_pressed", tipo, apertado)
		t.set_stylebox("disabled", tipo, desligado)
		t.set_color("font_color", tipo, COR_TEXTO)
		t.set_color("font_hover_color", tipo, COR_TITULO)
		t.set_color("font_focus_color", tipo, COR_TITULO)
		t.set_color("font_pressed_color", tipo, COR_TITULO)
		t.set_color("font_disabled_color", tipo, Color(0.4, 0.4, 0.45))
		t.set_color("font_outline_color", tipo, Color.BLACK)
		t.set_constant("outline_size", tipo, 4)
		t.set_font_size("font_size", tipo, 20)

	t.set_color("font_color", "Label", COR_TEXTO)
	t.set_color("font_outline_color", "Label", Color.BLACK)
	t.set_constant("outline_size", "Label", 4)

	t.set_stylebox("panel", "PanelContainer", _caixa(COR_FUNDO, COR_BORDA, 3, 10, 20))
	t.set_stylebox("panel", "Panel", _caixa(COR_FUNDO, COR_BORDA, 3, 10, 20))

	# Slider
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(0.2, 0.2, 0.25)
	trilho.content_margin_top = 4
	trilho.content_margin_bottom = 4
	trilho.set_corner_radius_all(4)
	var cheio := trilho.duplicate()
	cheio.bg_color = COR_BORDA
	t.set_stylebox("slider", "HSlider", trilho)
	t.set_stylebox("grabber_area", "HSlider", cheio)
	t.set_stylebox("grabber_area_highlight", "HSlider", cheio)

	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	_tema = t
	return t


static func _caixa(fundo: Color, borda: Color, largura: int, raio: int = 6, margem: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(raio)
	s.content_margin_left = margem + 4
	s.content_margin_right = margem + 4
	s.content_margin_top = margem * 0.6
	s.content_margin_bottom = margem * 0.6
	return s


static func titulo(texto: String, tamanho: int = 40) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", COR_TITULO)
	l.add_theme_constant_override("outline_size", 8)
	return l


static func texto(conteudo: String, tamanho: int = 16, cor: Color = COR_TEXTO) -> Label:
	var l := Label.new()
	l.text = conteudo
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


static func botao(texto_botao: String, acao: Callable, pai: Control = null) -> Button:
	var b := Button.new()
	b.text = texto_botao
	b.custom_minimum_size = Vector2(260, 44)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(acao)
	b.pressed.connect(func(): Som.clique())
	b.focus_entered.connect(func(): Som.foco())
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	if pai:
		pai.add_child(b)
	return b


# Liga a navegação de cima/baixo entre os botões (controle e teclado)
static func ligar_foco(botoes: Array) -> void:
	var ativos := botoes.filter(func(b): return b.visible and not b.disabled)
	for i in ativos.size():
		var b: Control = ativos[i]
		b.focus_neighbor_top = b.get_path_to(ativos[(i - 1 + ativos.size()) % ativos.size()])
		b.focus_neighbor_bottom = b.get_path_to(ativos[(i + 1) % ativos.size()])


static func fundo_escuro(alfa: float = 0.7) -> ColorRect:
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, alfa)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	return f
