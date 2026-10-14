extends Node2D

# Cada item: { "nome": String, "textura": Texture2D }
var itens: Array[Dictionary] = []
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
	if itens.is_empty():
		return
	indice = wrapi(indice + direcao, 0, itens.size())  # dá a volta na lista
	atualizar()


func adicionar_item(nome_item: String, textura: Texture2D) -> void:
	itens.append({"nome": nome_item, "textura": textura})
	atualizar()


func item_atual() -> Dictionary:
	if itens.is_empty():
		return {}
	return itens[indice]


func atualizar() -> void:
	if itens.is_empty():
		icone.texture = null
		nome.text = "Vazio"
		return
	icone.texture = itens[indice]["textura"]
	nome.text = itens[indice]["nome"]
