extends PortalBase

func _ready():
	super() # chama o _ready do PortalBase
	target_scene = load("res://Scenes/fases/Cena3.tscn")
	# Brilho dourado dentro da boca do leão (entrada do Templo Antigo)
	criar_efeito(COR_DOURADA, Vector2(24, 27), Vector2(18, 0))
