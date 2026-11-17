class_name OrbeSombrio
extends Area2D
# Bola de energia escura atirada pelo Lorde Sombrio.
# Voa em linha reta, machuca o player uma vez e some ao bater em parede.

var direcao := Vector2.RIGHT
var velocidade := 210.0
var dano := 1
var vida_util := 3.5
var raio := 6.0

var _t := 0.0


func _ready() -> void:
	monitorable = false
	var forma := CircleShape2D.new()
	forma.radius = raio
	var col := CollisionShape2D.new()
	col.shape = forma
	add_child(col)
	body_entered.connect(_ao_tocar)
	z_index = 15


func _physics_process(delta: float) -> void:
	_t += delta
	global_position += direcao * velocidade * delta
	queue_redraw()
	if _t >= vida_util:
		queue_free()


func _ao_tocar(corpo: Node) -> void:
	if corpo.is_in_group("Inimigo"):
		return
	if corpo.is_in_group("Player"):
		if corpo.has_method("levar_dano"):
			corpo.levar_dano(dano, global_position.x - direcao.x * 10.0)
	_explodir()


func _explodir() -> void:
	set_physics_process(false)
	set_deferred("monitoring", false)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(2.2, 2.2), 0.12)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
	t.tween_callback(queue_free)


func _draw() -> void:
	var pulso := 1.0 + 0.15 * sin(_t * 25.0)
	# rastro
	for i in range(1, 4):
		draw_circle(-direcao * i * 5.0, raio * (1.0 - i * 0.22), Color(0.45, 0.1, 0.7, 0.35 - i * 0.08))
	draw_circle(Vector2.ZERO, raio * 1.6 * pulso, Color(0.5, 0.1, 0.8, 0.35))
	draw_circle(Vector2.ZERO, raio * pulso, Color(0.65, 0.25, 1.0))
	draw_circle(Vector2.ZERO, raio * 0.45, Color(1, 0.9, 1))
