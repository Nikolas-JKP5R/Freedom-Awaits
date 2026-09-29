extends AnimatedSprite2D

func _process(delta):
	atualizar_vida()

func atualizar_vida():
	var frame_vida = GameManager.vida_max - GameManager.vida_atual
	frame_vida = clamp(frame_vida, 0, GameManager.vida_max)
	frame = frame_vida
