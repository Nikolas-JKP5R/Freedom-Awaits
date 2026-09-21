extends Area2D
class_name Portalbase

@export var proxima_cena: String

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("Player"):
		get_tree().change_scene_to_file(proxima_cena)
