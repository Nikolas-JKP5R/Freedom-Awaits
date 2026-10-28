extends Node2D

var indice: int = 0

@onready var icone: TextureRect = $Fundo/Icone
@onready var nome: Label = $Fundo/Nome


func _ready() -> void:
	visible = false
	atualizar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario"):
		visible = not visible
		atualizar()
	elif visible:
		if event.is_action_pressed("ui_right"):
			mudar_item(1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_left"):
			mudar_item(-1)
			get_viewport().set_input_as_handled()


func mudar_item(direcao: int) -> void:
	if GameManager.inventario.is_empty():
		return
	indice = wrapi(indice + direcao, 0, GameManager.inventario.size())
	atualizar()


func item_atual() -> Dictionary:
	if GameManager.inventario.is_empty():
		return {}
	return GameManager.inventario[indice]


func atualizar() -> void:
	var itens = GameManager.inventario
	if itens.is_empty():
		icone.texture = null
		nome.text = "Vazio"
		return
	indice = clampi(indice, 0, itens.size() - 1)
	icone.texture = itens[indice]["textura"]
	nome.text = itens[indice]["nome"]
