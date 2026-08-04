extends Area2D
func _on_body_entered(body):
	if body.is_in_group("Player"):
		GameManager.pode_pulo_duplo = true
		print("Pulo duplo desbloqueado!")
		queue_free()
		
