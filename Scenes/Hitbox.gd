extends Area2D

@export var dano: int = 2

func _on_body_entered(body):
	if body.has_method("levar_dano"):
		body.levar_dano(dano)
