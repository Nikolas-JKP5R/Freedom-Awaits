extends Area2D
@export var dialog_texts : Array[String] = []

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		DialogManager.start_dialog(dialog_texts, _quando_dialogo_terminar)

func _quando_dialogo_terminar():
	queue_free()  # 🎉 Destrói ESTE objeto e TUDO que está dentro dele!
