extends PortalBase

func _ready():
	super() # chama o _ready do PortalBase
	
	target_scene = load("res://Scenes/fases/Cena2.tscn")
	target_spawn_id = "esquerda"
