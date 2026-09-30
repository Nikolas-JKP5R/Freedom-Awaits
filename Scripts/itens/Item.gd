extends Area2D

func _on_body_entered(body):
	if body.is_in_group("Player"):
		GameManager.pode_atacar = true
		body.pode_atacar = true
		print("Você desbloqueou o ATAQUE!")

		# Evita que o sinal dispare de novo e esconde a espada
		set_deferred("monitoring", false)
		hide()

		# O tipo Array[String] é obrigatório, senão o start_dialog recusa o array
		var textos: Array[String] = [
			"Você desbloqueou o ataque! Use o botão esquerdo do mouse/X/Quadrado para atacar."
		]
		DialogManager.start_dialog(textos)

		queue_free()
