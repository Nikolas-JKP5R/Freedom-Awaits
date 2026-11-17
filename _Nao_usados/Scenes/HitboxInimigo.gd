extends Area2D

@export var dano: int = 1

func _on_body_entered(body):
	if body.is_in_group("Player") and body.has_method("levar_dano"):
		body.levar_dano(dano)
