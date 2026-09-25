extends CharacterBody2D

@export var velocidade: float = 80.0
@export var forca_pulo: float = -280.0
@export var velocidade_queda: float = 450.0
@export var vida_maxima: int = 10
@export var dano: int = 1
@export var gravidade: float = 900.0
@export var cooldown_ataque: float = 1.5
@export var duracao_ataque: float = 0.8
@export var forca_empurrao: float = 150.0

var vida: int
var player: Node2D = null
var jogador_no_alcance_ataque: bool = false
var pode_atacar: bool = true
var atacando: bool = false
var morto: bool = false
var direcao: int = 1
var travado: bool = false

@onready var animated_sprite = $AnimatedSprite2D
@onready var area_deteccao = $AreaDeteccao
@onready var area_ataque = $AreaAtaque
@onready var timer_ataque = $TimerAtaque
@onready var colisao_corpo = $CollisionShape2D
@onready var ray_chao_direita = $RayCastDireita
@onready var ray_chao_esquerda = $RayCastEsquerda

func _ready():
	vida = vida_maxima

	# Garante que o RayCastDireita é o espelho exato do RayCastEsquerda,
	# eliminando erro de configuração manual no editor
	ray_chao_esquerda.position.x = -abs(ray_chao_esquerda.position.x)
	ray_chao_direita.position.x = abs(ray_chao_esquerda.position.x)
	ray_chao_direita.position.y = ray_chao_esquerda.position.y
	ray_chao_direita.target_position = ray_chao_esquerda.target_position
	ray_chao_direita.collision_mask = ray_chao_esquerda.collision_mask
	ray_chao_direita.enabled = ray_chao_esquerda.enabled

	print("✅ Inimigo iniciado — Vida: ", vida, "/", vida_maxima)
	print("Ray Esq: ", ray_chao_esquerda.position, " Mask: ", ray_chao_esquerda.collision_mask)
	print("Ray Dir: ", ray_chao_direita.position, " Mask: ", ray_chao_direita.collision_mask)

	area_deteccao.body_entered.connect(_on_area_deteccao_body_entered)
	area_deteccao.body_exited.connect(_on_area_deteccao_body_exited)
	area_ataque.body_entered.connect(_on_area_ataque_body_entered)
	area_ataque.body_exited.connect(_on_area_ataque_body_exited)
	timer_ataque.timeout.connect(_on_timer_ataque_timeout)

	timer_ataque.one_shot = true
	if timer_ataque.wait_time <= 0:
		timer_ataque.wait_time = cooldown_ataque

	animated_sprite.play("idle")

	if is_in_group("InimigosEspada") and not GameManager.itens_coletados.has("1"):
		travado = true
		visible = false
		set_physics_process(false)
		colisao_corpo.set_deferred("disabled", true)
		area_deteccao.set_deferred("monitoring", false)
		area_ataque.set_deferred("monitoring", false)

func _physics_process(delta):
	if morto:
		return

	if not is_on_floor():
		velocity.y += gravidade * delta
		if velocity.y > velocidade_queda:
			velocity.y = velocidade_queda

	if atacando:
		velocity.x = 0
		move_and_slide()
		return

	if player:
		perseguir_player()
		if jogador_no_alcance_ataque and pode_atacar:
			atacar()
	else:
		patrulhar()

	move_and_slide()

func get_ray_chao() -> RayCast2D:
	return ray_chao_direita if direcao == 1 else ray_chao_esquerda

func patrulhar():
	if not is_on_floor():
		return

	if not get_ray_chao().is_colliding():
		virar()
		return

	velocity.x = velocidade * direcao
	animated_sprite.flip_h = (direcao == 1)

	if animated_sprite.animation != "run":
		animated_sprite.play("run")

func virar():
	direcao *= -1
	velocity.x = 0
	animated_sprite.flip_h = (direcao == 1)

func perseguir_player():
	if player == null:
		return

	var diferenca_x = player.global_position.x - global_position.x
	if abs(diferenca_x) < 4.0:
		velocity.x = 0
		return

	direcao = 1 if diferenca_x > 0 else -1
	animated_sprite.flip_h = (direcao == 1)

	if not get_ray_chao().is_colliding():
		velocity.x = 0
		if animated_sprite.animation != "idle":
			animated_sprite.play("idle")
		return

	velocity.x = velocidade * direcao
	if animated_sprite.animation != "run":
		animated_sprite.play("run")

func atacar():
	if morto or not pode_atacar or player == null:
		return

	pode_atacar = false
	atacando = true

	if is_on_floor():
		velocity.y = forca_pulo * 0.7

	animated_sprite.play("cleave")

	await animated_sprite.animation_finished

	if morto:
		return

	if is_instance_valid(player) and jogador_no_alcance_ataque:
		if player.has_method("levar_dano"):
			player.levar_dano(dano)
			var direcao_empurrao = -sign(direcao)
			if player.has_method("aplicar_forca_empurrao"):
				player.aplicar_forca_empurrao(Vector2(direcao_empurrao * forca_empurrao, -100))
			else:
				player.position.x += direcao_empurrao * 30

	atacando = false
	timer_ataque.start()

func _on_timer_ataque_timeout():
	if morto:
		return
	pode_atacar = true

func _on_area_ataque_body_entered(body):
	if body.is_in_group("Player"):
		player = body
		jogador_no_alcance_ataque = true

func _on_area_ataque_body_exited(body):
	if body == player:
		jogador_no_alcance_ataque = false

func levar_dano(quantidade: int):
	if morto:
		return
	vida = max(vida - quantidade, 0)
	print("🔥 LEVOU DANO! Vida: ", vida, "/", vida_maxima)

	if vida <= 0:
		print("💀 CHEGOU A 0 — VAI MORRER!")
		morrer()
	else:
		animated_sprite.play("take_hit")

func morrer():
	if morto:
		return
	morto = true
	print("☠️ EXECUTANDO MORRER()")

	# Para tudo
	velocity = Vector2.ZERO
	set_physics_process(false)

	# Desativa áreas e colisão
	area_deteccao.set_deferred("monitoring", false)
	area_ataque.set_deferred("monitoring", false)
	colisao_corpo.set_deferred("disabled", true)

	# Toca animação e espera terminar (funciona com AnimatedSprite2D)
	animated_sprite.play("death")
	await animated_sprite.animation_finished

	queue_free()
	print("👋 INIMIGO REMOVIDO DA CENA!")

func _on_area_deteccao_body_entered(body):
	if body.is_in_group("Player"):
		player = body

func _on_area_deteccao_body_exited(body):
	if body == player:
		player = null
		jogador_no_alcance_ataque = false

func liberar():
	if not travado:
		return
	travado = false
	visible = true
	set_physics_process(true)
	colisao_corpo.set_deferred("disabled", false)
	area_deteccao.set_deferred("monitoring", true)
	area_ataque.set_deferred("monitoring", true)
