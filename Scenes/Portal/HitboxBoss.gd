extends Area2D

@export var dano: int = 2

func _on_body_entered(body):
	if body.is_in_group("Player"):
		body.levar_dano(dano)
