extends Node2D

func _ready():
	await get_tree().process_frame
	
	if GameManager.spawn_id != "":
		
		for child in get_children():
			
			if child is SpawnPoint:
				
				if child.spawn_id == GameManager.spawn_id:
					$Player.global_position = child.global_position
					break
