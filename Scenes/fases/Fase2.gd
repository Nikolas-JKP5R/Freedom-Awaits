extends Node2D

func _ready():
	await get_tree().process_frame
	
	if GameManager.spawn_id != "":
		for child in get_children():
			if child is SpawnPoint:
				if child.spawn_id == GameManager.spawn_id:
					$Player.global_position = child.global_position
					break

	# Se o player já tinha pego a espada ANTES de entrar nessa cena,
	# os inimigos já nasceram visíveis (a trava do _ready deles resolve sozinha).
	# Isso aqui só é necessário se você quiser reagir a uma coleta
	# que aconteça DEPOIS que a cena já carregou (ex: pegou o item, andou até aqui,
	# sem trocar de cena no meio - normalmente não é o caso, mas cobre o cenário).
	pass
