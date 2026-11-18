extends Area2D

@export var item_id: String = ""
@export var nome_item: String = "Item"
@export var textura: Texture2D
@export var desbloqueia_ataque: bool = false   # marque só no item da espada

@onready var sprite: Sprite2D = $Sprite2D

var coletado: bool = false


func _ready() -> void:
	# Se o item já foi coletado anteriormente, ele não aparece mais.
	if GameManager.itens_coletados.has(item_id):
		queue_free()
		return

	if textura:
		sprite.texture = textura

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if coletado:
		return

	if not body.is_in_group("Player"):
		return

	coletado = true

	# Manda o item para o inventário (guardado no GameManager)
	GameManager.adicionar_ao_inventario(nome_item, textura)

	# Marca este item como coletado (ANTES de liberar os inimigos)
	GameManager.itens_coletados[item_id] = true

	# Efeito especial opcional
	if desbloqueia_ataque:
		GameManager.pode_atacar = true
		print("Você desbloqueou o ATAQUE!")

		# Libera todos os inimigos que estavam travados esperando a espada
		for inimigo in get_tree().get_nodes_in_group("InimigosEspada"):
			if inimigo.has_method("liberar"):
				inimigo.liberar()

	# Esconde o item e desativa a colisão enquanto o diálogo roda
	visible = false
	set_deferred("monitoring", false)

	var textos: Array[String] = [
		"Você encontrou a espada!",
		"Agora você pode lutar: ataque com J, clique esquerdo ou Y △ no controle.",
		"Cuidado... os inimigos do Subterrâneo despertaram."
	]
	DialogManager.start_dialog(textos, func(): queue_free())
