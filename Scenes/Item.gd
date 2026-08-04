extends Area2D

func _on_body_entered(body):
	if body.is_in_group("Player"):
		body.pode_atacar = true
		print("Você desbloqueou o ATAQUE!")
		queue_free()
