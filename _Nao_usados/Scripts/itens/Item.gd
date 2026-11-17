extends Area2D

@export var item_id: String = ""

func _ready():
	# Se o item já foi coletado anteriormente, ele não aparece mais.
	if GameManager.itens_coletados.has(item_id):
		queue_free()

func _on_body_entered(body):
	if body.is_in_group("Player"):
		# Desbloqueia o ataque
		GameManager.pode_atacar = true

		# Marca este item como coletado
		GameManager.itens_coletados[item_id] = true

		# Esconde o item e desativa a colisão (sem remover ainda)
		hide()
		set_deferred("monitoring", false)

		# Mostra a mensagem e só remove o item quando o diálogo terminar
		var textos: Array[String] = [
			"Você encontrou a espada!",
			"Agora você pode atacar. Pressione o x/quadrado/botão esquerdo."
		]
		DialogManager.start_dialog(textos, func(): queue_free())
