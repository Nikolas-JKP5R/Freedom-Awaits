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

func _ready() -> void:
	custom_minimum_size = _tamanho_fixo
	if "custom_maximum_size" in self:
		set("custom_maximum_size", _tamanho_fixo)
	# O texto precisa caber dentro da caixa (margens: 100 à esquerda, 41 à direita)
	var largura_texto := _tamanho_fixo.x - 100.0 - 41.0 - 8.0
	var container := $text_container
	container.custom_minimum_size = Vector2(largura_texto, 0)
	if "custom_maximum_size" in container:
		container.set("custom_maximum_size", Vector2(largura_texto + 141.0, _tamanho_fixo.y))
	text_label.custom_minimum_size = Vector2(largura_texto, 0)
	if "custom_maximum_size" in text_label:
		text_label.set("custom_maximum_size", Vector2(largura_texto, _tamanho_fixo.y - 50.0))
	text_label.add_theme_font_size_override("font_size", 15)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_top -= 30
	offset_bottom -= 30

	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment = 0   # Esquerda
	text_label.vertical_alignment = 0     # Topo

	pivot_offset = size / 2
	self.scale = Vector2.ZERO
	indicator.visible = false

	# Faz o tween ignorar a pausa do jogo, senão a entrada trava e o diálogo some
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)

	if texts_to_display.size() > 0:
		show_text()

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
