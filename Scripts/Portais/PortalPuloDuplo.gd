extends PortalBase

func _ready():
	super() # chama o _ready do PortalBase
	target_scene = load("res://Scenes/fases/salaitem.tscn")
	# Brilho roxo dentro do arco, para mostrar que é um portal
	criar_efeito(COR_ROXA, Vector2(22, 30), Vector2(0, -6))
