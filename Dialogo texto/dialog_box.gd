extends MarginContainer

var _tamanho_fixo := Vector2(660, 130)
signal dialog_finished()
var texts_to_display: Array[String] = []
var current_index: int = 0
var typing_speed: float = 0.03
var is_typing: bool = false
var _pular: bool = false
var _fechando: bool = false

@onready var text_label: Label = $text_container/text_label
@onready var indicator: TextureRect = $indicator
@onready var tween: Tween = get_tree().create_tween()

const MARGEM_X := 26.0
const MARGEM_Y := 18.0

func _ready() -> void:
	custom_minimum_size = _tamanho_fixo
	if "custom_maximum_size" in self:
		set("custom_maximum_size", _tamanho_fixo)
	_aplicar_visual()
	# O texto precisa caber dentro da caixa
	var largura_texto := _tamanho_fixo.x - MARGEM_X * 2.0 - 8.0
	var container := $text_container
	container.custom_minimum_size = Vector2(largura_texto, 0)
	if "custom_maximum_size" in container:
		container.set("custom_maximum_size", Vector2(_tamanho_fixo.x, _tamanho_fixo.y))
	text_label.custom_minimum_size = Vector2(largura_texto, 0)
	if "custom_maximum_size" in text_label:
		text_label.set("custom_maximum_size", Vector2(largura_texto, _tamanho_fixo.y - MARGEM_Y * 2.0))
	text_label.add_theme_font_size_override("font_size", 16)
	# Presa embaixo da tela e crescendo para cima (nunca sai da tela)
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = -_tamanho_fixo.x / 2.0
	offset_right = _tamanho_fixo.x / 2.0
	offset_bottom = -26
	offset_top = offset_bottom - _tamanho_fixo.y

	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment = 0   # Esquerda
	text_label.vertical_alignment = 1     # Centro (na altura da caixa)

	pivot_offset = _tamanho_fixo / 2
	self.scale = Vector2.ZERO
	indicator.visible = false

	# Faz o tween ignorar a pausa do jogo, senão a entrada trava e o diálogo some
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)

	if texts_to_display.size() > 0:
		show_text()

# Mesmo visual das outras telas do jogo: painel escuro com borda dourada
func _aplicar_visual() -> void:
	var fundo_antigo := get_node_or_null("bg_dialog_box") as CanvasItem
	if fundo_antigo:
		fundo_antigo.visible = false   # era uma imagem preta

	var painel := Panel.new()
	painel.name = "Painel"
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.04, 0.04, 0.07, 0.92)
	estilo.border_color = UiTema.COR_BORDA
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(10)
	estilo.shadow_color = Color(0, 0, 0, 0.5)
	estilo.shadow_size = 8
	painel.add_theme_stylebox_override("panel", estilo)
	add_child(painel)
	move_child(painel, 0)   # fica atrás do texto

	var margens := $text_container as MarginContainer
	margens.add_theme_constant_override("margin_left", int(MARGEM_X))
	margens.add_theme_constant_override("margin_right", int(MARGEM_X))
	margens.add_theme_constant_override("margin_top", int(MARGEM_Y))
	margens.add_theme_constant_override("margin_bottom", int(MARGEM_Y))

	text_label.add_theme_color_override("font_color", Color.WHITE)
	text_label.add_theme_color_override("font_outline_color", Color.BLACK)
	text_label.add_theme_constant_override("outline_size", 4)
	text_label.add_theme_constant_override("line_spacing", 3)

	# Setinha dourada piscando quando dá para avançar
	var seta := Label.new()
	seta.text = "▼"
	seta.add_theme_font_size_override("font_size", 14)
	seta.add_theme_color_override("font_color", UiTema.COR_TITULO)
	seta.add_theme_color_override("font_outline_color", Color.BLACK)
	seta.add_theme_constant_override("outline_size", 4)
	seta.position = Vector2(-22, -24)
	indicator.offset_transform_enabled = false
	indicator.add_child(seta)
	var piscar := create_tween().set_loops().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	piscar.tween_property(seta, "modulate:a", 0.25, 0.45)
	piscar.tween_property(seta, "modulate:a", 1.0, 0.45)


func show_text():
	if current_index < texts_to_display.size():
		is_typing = true
		indicator.visible = false
		text_label.text = ""
		_type_text(texts_to_display[current_index])
	else:
		_close_dialog()

func _type_text(text: String):
	_pular = false
	for i in range(text.length()):
		if _pular:
			break
		text_label.text += text[i]
		await get_tree().create_timer(typing_speed).timeout
	text_label.text = text
	is_typing = false
	indicator.visible = true

func _close_dialog():
	_fechando = true
	is_typing = true
	tween = get_tree().create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # mesma correção aqui
	tween.tween_property(self, "scale", Vector2.ZERO, 0.3).set_trans(Tween.TRANS_BACK)
	await tween.finished
	get_tree().paused = false   # despausa depois que a animação de saída terminou
	dialog_finished.emit()
	queue_free()

func _unhandled_input(event):
	if _fechando or not event.is_action_pressed("ui_accept"):
		return
	get_viewport().set_input_as_handled()
	if is_typing:
		# Apertou durante a digitação: mostra o texto inteiro
		_pular = true
	elif current_index + 1 < texts_to_display.size():
		current_index += 1
		show_text()
	else:
		_close_dialog()
