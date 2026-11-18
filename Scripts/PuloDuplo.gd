extends Area2D

@export var item_id: String = ""
@export var nome_item: String = "Pulo Duplo"
@export var textura: Texture2D   # ícone mostrado no inventário


func _ready() -> void:
	# Se o item já foi coletado anteriormente, ele não aparece
	if GameManager.itens_coletados.has(item_id):
		queue_free()
		return

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("Player"):
		return

	# Efeito primeiro, para não depender do inventário
	GameManager.pode_pulo_duplo = true

	# Manda o item para o inventário (guardado no GameManager)
	GameManager.adicionar_ao_inventario(nome_item, textura)

	# Marca o item como coletado
	GameManager.itens_coletados[item_id] = true

	var textos: Array[String] = [
		"Você conquistou o Super Pulo!",
		"Aperte o pulo de novo no ar para dar um pulo duplo e alcançar lugares mais altos."
	]
	DialogManager.start_dialog(textos)

	# Remove o item da cena
	queue_free()
