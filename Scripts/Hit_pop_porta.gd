extends Area2D
@export var dialog_texts : Array[String] = []
@export var dialog_texts_com_item : Array[String] = []
@export var item_necessario : String = "chave"

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		var textos := dialog_texts
		if _tem_item():
			textos = dialog_texts_com_item
		DialogManager.start_dialog(textos, _quando_dialogo_terminar)

func _quando_dialogo_terminar() -> void:
	if _tem_item():
		queue_free()

func _tem_item() -> bool:
	return GameManager.itens_coletados.get(item_necessario, false)
