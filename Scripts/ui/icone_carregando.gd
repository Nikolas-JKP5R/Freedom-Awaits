extends Control
# Ícone "Carregando..." que gira no canto inferior direito da tela.

var _angulo := 0.0
var _rotulo: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(190, 48)
	offset_left = -206
	offset_top = -62
	offset_right = -16
	offset_bottom = -14

	_rotulo = Label.new()
	_rotulo.text = "Carregando..."
	_rotulo.position = Vector2(48, 11)
	_rotulo.add_theme_font_size_override("font_size", 18)
	_rotulo.add_theme_color_override("font_color", UiTema.COR_TITULO)
	_rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	_rotulo.add_theme_constant_override("outline_size", 5)
	add_child(_rotulo)


func _process(delta: float) -> void:
	_angulo += delta * 6.0
	queue_redraw()


func _draw() -> void:
	var fundo := Rect2(Vector2.ZERO, size)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.04, 0.04, 0.07, 0.85)
	caixa.border_color = UiTema.COR_BORDA
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(8)
	draw_style_box(caixa, fundo)
	var centro := Vector2(25, size.y / 2.0)
	draw_arc(centro, 12, 0, TAU, 32, Color(1, 1, 1, 0.15), 4.0, true)
	draw_arc(centro, 12, _angulo, _angulo + PI * 1.3, 24, UiTema.COR_BORDA, 4.0, true)
