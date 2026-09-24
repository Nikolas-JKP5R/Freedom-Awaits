extends SubViewport

@onready var player: CharacterBody2D = %Player
@onready var camera_2d: Camera2D = $Camera2D

func _ready() -> void:
	world_2d = get_tree().root.world_2d
	canvas_cull_mask = 1 
func _physics_process(_delta: float) -> void:
	if player:
		camera_2d.global_position = player.global_position
