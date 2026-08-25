extends Node
@export var dialog_scene: PackedScene
var dialog_box = null
var is_showing_dialog: bool = false
var canvas_layer: CanvasLayer = null

func start_dialog(texts: Array[String], ao_terminar: Callable = Callable()):
	if is_showing_dialog:
		return

	if dialog_scene:
		if not canvas_layer:
			canvas_layer = CanvasLayer.new()
			canvas_layer.layer = 10
			get_tree().current_scene.add_child(canvas_layer)

		dialog_box = dialog_scene.instantiate()
		canvas_layer.add_child(dialog_box)

		dialog_box.texts_to_display = texts

		dialog_box.show_text()
		is_showing_dialog = true

		var callback = ao_terminar
		dialog_box.dialog_finished.connect(func():
			_on_dialog_finished()
			if callback.is_valid():
				callback.call()
		)

func _on_dialog_finished():
	is_showing_dialog = false
	dialog_box = null
