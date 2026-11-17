extends Area2D
class_name MagiaCeifador
# Magia do Ceifador: um portal abre no chão (aviso) e uma mão sai dele.
# Só machuca nos quadros em que a mão está para fora.

var dano: int = 1
var frames: SpriteFrames
var quadros_dano := Vector2i(5, 11)

var _sprite: AnimatedSprite2D
var _acertou := false


func _ready() -> void:
	monitoring = true
	monitorable = false

	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	# O desenho do quadro fica com a base (chão) em y = +45 do centro
	_sprite.position = Vector2(3, -45)
	add_child(_sprite)

	var forma := RectangleShape2D.new()
	forma.size = Vector2(26, 52)
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position = Vector2(0, -26)
	add_child(col)

	_sprite.frame_changed.connect(_ao_mudar_quadro)
	_sprite.animation_finished.connect(queue_free)
	_sprite.play("spell")


func _ao_mudar_quadro() -> void:
	if _acertou:
		return
	var f := _sprite.frame
	if f < quadros_dano.x or f > quadros_dano.y:
		return
	for corpo in get_overlapping_bodies():
		if corpo.is_in_group("Player") and corpo.has_method("levar_dano"):
			corpo.levar_dano(dano, global_position.x)
			_acertou = true
			return
