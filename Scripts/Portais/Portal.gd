extends Area2D
class_name PortalBase

@export var target_scene: PackedScene

# Nome do ponto onde o jogador vai aparecer na próxima fase
@export var target_spawn_id: String = ""

func _ready():
	body_entered.connect(_on_body_entered)


func _on_body_entered(body):
	if body.name == "Player":
		GameManager.spawn_id = target_spawn_id
		call_deferred("change_scene")


func change_scene():
	if target_scene:
		get_tree().change_scene_to_packed(target_scene)
