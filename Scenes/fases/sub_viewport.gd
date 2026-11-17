extends SubViewport
# Minimapa: segue o player, mas a câmera fica presa dentro dos limites do mapa
# (calculados a partir dos tiles da fase), então nunca mostra o vazio de fora.

@export var margem: int = 16   # espaço extra em volta do mapa

@onready var player: CharacterBody2D = %Player
@onready var camera_2d: Camera2D = $Camera2D


func _ready() -> void:
	world_2d = get_tree().root.world_2d
	canvas_cull_mask = 1
	transparent_bg = false
	_limitar_ao_mapa.call_deferred()


func _physics_process(_delta: float) -> void:
	if player:
		camera_2d.global_position = player.global_position


func _limitar_ao_mapa() -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var limites := Rect2()
	var achou := false
	for tm in cena.find_children("*", "TileMapLayer", true, false):
		var usado: Rect2i = tm.get_used_rect()
		if usado.size == Vector2i.ZERO or tm.tile_set == null:
			continue
		var meio := Vector2(tm.tile_set.tile_size) / 2.0
		var a: Vector2 = tm.to_global(tm.map_to_local(usado.position) - meio)
		var b: Vector2 = tm.to_global(tm.map_to_local(usado.end) - meio)
		var r := Rect2(a, Vector2.ZERO).expand(b)
		limites = r if not achou else limites.merge(r)
		achou = true
	if not achou:
		return
	limites = limites.grow(margem)
	camera_2d.limit_left = int(limites.position.x)
	camera_2d.limit_top = int(limites.position.y)
	camera_2d.limit_right = int(limites.end.x)
	camera_2d.limit_bottom = int(limites.end.y)
	camera_2d.limit_smoothed = false
