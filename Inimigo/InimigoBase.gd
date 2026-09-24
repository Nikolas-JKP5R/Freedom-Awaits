extends CharacterBody2D

enum State {
	CHASE,
	ATTACK
}

var current_state = State.CHASE

@export var speed: float = 120.0
@export var gravity: float = 900.0
@export var vida: int = 5
@export var cooldown_ataque: float = 3.0

var player: Node2D = null
var pode_atacar: bool = true
var atacando: bool = false
var player_no_range: bool = false


func _ready():
	player = get_tree().get_first_node_in_group("Player")
	$Hitbox.monitoring = false

	$AttackRange.body_entered.connect(_on_attack_range_body_entered)
	$AttackRange.body_exited.connect(_on_attack_range_body_exited)


func _physics_process(delta):
	if player == null:
		return

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0

	match current_state:
		State.CHASE:
			chase_state()

		State.ATTACK:
			move_and_slide()
			return

	move_and_slide()


func chase_state():
	var dir = player.global_position.x - global_position.x

	# flip correto
	if dir > 0:
		$AnimatedSprite2D.flip_h = true
	elif dir < 0:
		$AnimatedSprite2D.flip_h = false

	# se player está fora do range → perseguir
	if not player_no_range:
		velocity.x = sign(dir) * speed

		if $AnimatedSprite2D.animation != "Walk":
			$AnimatedSprite2D.play("Walk")
	else:
		velocity.x = 0

		if pode_atacar and not atacando:
			current_state = State.ATTACK
			call_deferred("atacar")


func atacar():
	atacando = true
	pode_atacar = false
	velocity.x = 0

	$AnimatedSprite2D.play("Attack")

	await get_tree().create_timer(0.15).timeout
	$Hitbox.monitoring = true

	await get_tree().create_timer(0.2).timeout
	$Hitbox.monitoring = false

	await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(cooldown_ataque).timeout

	atacando = false
	pode_atacar = true
	current_state = State.CHASE


func _on_attack_range_body_entered(body):
	if body.is_in_group("Player"):
		player_no_range = true


func _on_attack_range_body_exited(body):
	if body.is_in_group("Player"):
		player_no_range = false


func levar_dano(dano: int):
	vida -= dano
	print("Inimigo tomou dano:", dano, "| Vida:", vida)

	if vida <= 0:
		morrer()


func morrer():
	print("Inimigo morreu!")
	queue_free()
