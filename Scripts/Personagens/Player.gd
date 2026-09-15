extends CharacterBody2D
class_name Player         
enum State {
	IDLE,
	RUN,
	JUMP,
	FALL,
	CLIMB,
	ATTACK
}

var current_state = State.IDLE

@export var speed = 200
@export var gravity = 900
@export var jump_force = -400

var pode_atacar: bool = false
var pode_pulo_duplo: bool = false
var pulos_restantes: int = 1

var na_escada = false
var atacando = false

# =========================
# RECUO (KNOCKBACK)
# =========================
@export var recuo_forca_x = 250
@export var recuo_forca_y = -150
@export var recuo_duracao = 0.2

var em_recuo = false
var recuo_timer = 0.0


func _ready():
	$Hitbox.monitoring = false
	pode_pulo_duplo = GameManager.pode_pulo_duplo
	pode_atacar = GameManager.pode_atacar
	$HudVida.atualizar_vida()  # só atualiza a UI com o valor atual, não reseta

func _physics_process(delta):
	pode_atacar = GameManager.pode_atacar
	pode_pulo_duplo = GameManager.pode_pulo_duplo

	# Se estiver atacando, trava o resto
	if current_state == State.ATTACK:
		move_and_slide()
		return

	# Se estiver em recuo, aplica o deslize e ignora o controle normal
	if em_recuo:
		recuo_timer -= delta
		velocity.y += gravity * delta
		if recuo_timer <= 0:
			em_recuo = false
		move_and_slide()
		return

	# GRAVIDADE
	if not is_on_floor() and not na_escada:
		velocity.y += gravity * delta

	# RESET DE PULOS
	if is_on_floor():
		pulos_restantes = 1
		if pode_pulo_duplo:
			pulos_restantes = 2

	var direction = Input.get_axis("esquerda", "direita")

	# ESCADA
	if na_escada and (Input.is_action_pressed("ui_up") or Input.is_action_pressed("ui_down")):
		current_state = State.CLIMB

	match current_state:
		State.IDLE:
			idle_state(direction)

		State.RUN:
			run_state(direction)

		State.JUMP:
			jump_state(direction)

		State.FALL:
			fall_state(direction)

		State.CLIMB:
			climb_state()

	move_and_slide()


# =========================
# ESTADOS
# =========================

func idle_state(direction):
	velocity.x = 0
	
	if $AnimatedSprite2D.animation != "idle":
		$AnimatedSprite2D.play("idle")

	tentar_atacar()

	if direction != 0:
		current_state = State.RUN

	if Input.is_action_just_pressed("pulo") and pulos_restantes > 0:
		velocity.y = jump_force
		pulos_restantes -= 1
		current_state = State.JUMP


func run_state(direction):
	velocity.x = direction * speed
	
	if $AnimatedSprite2D.animation != "walk":
		$AnimatedSprite2D.play("walk")

	atualizar_direcao(direction)
	tentar_atacar()

	if direction == 0:
		current_state = State.IDLE

	if Input.is_action_just_pressed("pulo") and pulos_restantes > 0:
		velocity.y = jump_force
		pulos_restantes -= 1
		current_state = State.JUMP


func jump_state(direction):
	velocity.x = direction * speed
	atualizar_direcao(direction)

	if $AnimatedSprite2D.animation != "Jump":
		$AnimatedSprite2D.play("Jump")

	tentar_atacar()

	if velocity.y > 0:
		current_state = State.FALL


func fall_state(direction):
	velocity.x = direction * speed
	atualizar_direcao(direction)

	#if $AnimatedSprite2D.animation != "fall":
		#$AnimatedSprite2D.play("fall")

	tentar_atacar()

	# PULO DUPLO
	if Input.is_action_just_pressed("pulo") and pulos_restantes > 0:
		velocity.y = jump_force
		pulos_restantes -= 1
		current_state = State.JUMP

	if is_on_floor():
		if direction == 0:
			current_state = State.IDLE
		else:
			current_state = State.RUN


func climb_state():
	velocity.x = 0

	#if $AnimatedSprite2D.animation != "climb":
	#	$AnimatedSprite2D.play("climb")

	# Enquanto está na escada, o player recupera o(s) pulo(s)
	pulos_restantes = 1
	if pode_pulo_duplo:
		pulos_restantes = 2

	# Permite pular saindo da escada
	if Input.is_action_just_pressed("pulo"):
		na_escada = false
		velocity.y = jump_force
		pulos_restantes -= 1
		current_state = State.JUMP
		return

	if Input.is_action_pressed("Climb"):
		velocity.y = -150
	elif Input.is_action_pressed("ui_down"):
		velocity.y = 150
	else:
		velocity.y = 0

	if not na_escada:
		current_state = State.FALL

# =========================
# ATAQUE
# =========================

func tentar_atacar():
	if pode_atacar and Input.is_action_just_pressed("atacar"):
		current_state = State.ATTACK
		atacar()


func atacar():
	atacando = true
	velocity.x = 0

	$Hitbox.monitoring = true
	$AnimatedSprite2D.play("Attack")

	await $AnimatedSprite2D.animation_finished

	$Hitbox.monitoring = false
	atacando = false

	# Volta pro estado correto
	if not is_on_floor():
		current_state = State.FALL
	else:
		current_state = State.IDLE


# =========================
# DANO
# =========================
func levar_dano(dano: int, origem_x = null):
	GameManager.vida_atual -= dano
	GameManager.vida_atual = max(GameManager.vida_atual, 0)

	print("Player tomou dano: ", dano)
	print("Vida atual: ", GameManager.vida_atual)

	$HudVida.atualizar_vida()

	var direcao_recuo: float

	if origem_x != null:
		direcao_recuo = sign(global_position.x - origem_x)
		if direcao_recuo == 0:
			direcao_recuo = -1.0 if not $AnimatedSprite2D.flip_h else 1.0
	else:
		# Sem origem: empurra pro lado oposto de onde o player está olhando
		direcao_recuo = -1.0 if not $AnimatedSprite2D.flip_h else 1.0

	velocity.x = direcao_recuo * recuo_forca_x
	velocity.y = recuo_forca_y

	em_recuo = true
	recuo_timer = recuo_duracao
	current_state = State.FALL

	if GameManager.vida_atual <= 0:
		morrer()


# =========================
# DIREÇÃO
# =========================

func atualizar_direcao(direction):
	if direction > 0:
		$AnimatedSprite2D.flip_h = false
	elif direction < 0:
		$AnimatedSprite2D.flip_h = true
		
		
		
func morrer():
	
	# Para o jogador
	set_physics_process(false)
	
	# Mostra a tela de morte
	get_tree().call_group("TelaMorte", "mostrar")
