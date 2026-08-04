extends CanvasLayer

@onready var barra = $TextureProgressBar
@onready var texto = $TextureProgressBar/Label

func _process(delta):
	var vida = GameManager.vida_atual
	var vida_max = GameManager.vida_max
	
	var porcentagem = (vida / vida_max) * 100
	
	barra.value = porcentagem
	texto.text = str(int(porcentagem)) + "%"
