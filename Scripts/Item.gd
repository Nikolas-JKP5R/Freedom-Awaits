extends Area2D

@export var item_id: String = ""
@export var nome_item: String = "Item"
@export var textura: Texture2D
@export var desbloqueia_ataque: bool = false   # marque só no item da espada

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	# Se o item já foi coletado anteriormente, ele não aparece mais.
	if GameManager.itens_coletados.has(item_id):
		queue_free()
		return

	if textura:
		sprite.texture = textura   # o sprite do mundo usa a mesma imagem do inventário

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("Player"):
		return

	# Manda o item para o inventário
	body.inventario.adicionar_item(nome_item, textura)

	# Efeito especial opcional
	if desbloqueia_ataque:
		GameManager.pode_atacar = true
		print("Você desbloqueou o ATAQUE!")

	# Marca este item como coletado
	GameManager.itens_coletados[item_id] = true


	var textos: Array[String] = [
			"Você encontrou a espada!",
			"Agora você pode atacar. Pressione o x/quadrado/botão esquerdo."
		]
	DialogManager.start_dialog(textos, func(): queue_free())
	queue_free()
