extends Area2D

@export var dialog_texts : Array[String] = []
@export var dialog_texts_com_item : Array[String] = []
@export var item_necessario : String = "chave"

var _tarefa_concluida : bool = false
var _dialogo_rodando : bool = false

# Barreira que BLOQUEIA a passagem — arraste no inspetor
@export var barreira_colisao: StaticBody2D

func _ready() -> void:
	if _tem_item():
		_tarefa_concluida = true
		if barreira_colisao:
			barreira_colisao.queue_free()
		queue_free()

func _tem_item() -> bool:
	return GameManager.itens_coletados.get(item_necessario, false)

# ✅ O próprio Area2D detecta — sem nós extras!
func _on_body_entered(body: Node2D) -> void:
	if not (body.name == "Player" or body.is_in_group("player")):
		return
	if _tarefa_concluida or _dialogo_rodando:
		return

	if not _tem_item():
		_dialogo_rodando = true
		DialogManager.start_dialog(dialog_texts, _quando_fechar_dialogo)
		return

	_dialogo_rodando = true
	DialogManager.start_dialog(dialog_texts_com_item, _quando_liberar)

func _quando_fechar_dialogo() -> void:
	_dialogo_rodando = false

func _quando_liberar() -> void:
	_dialogo_rodando = false
	_tarefa_concluida = true
	# Remove a barreira e libera passagem
	if barreira_colisao:
		barreira_colisao.queue_free()
	queue_free()
