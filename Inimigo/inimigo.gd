extends CharacterBody2D

@export var velocidade: float = 110.0
@export var vida_maxima: int = 6
@export var dano: int = 1
@export var gravidade: float = 900.0
@export var cooldown_ataque: float = 0.8
@export var duracao_ataque: float = 0.5

var vida: int
var player: Node2D = null
var jogador_no_alcance_ataque: bool = false
var pode_atacar: bool = true
var atacando: bool = false
var morto: bool = false

# Direção da patrulha
# 1 = direita
# -1 = esquerda
var direcao: int = 1

# =========================
# TRAVA POR ITEM
# =========================
var travado: bool = false
var comp: ComponenteInimigo


@onready var animated_sprite = $AnimatedSprite2D
@onready var area_deteccao = $AreaDeteccao
@onready var area_ataque = $AreaAtaque
@onready var timer_ataque = $TimerAtaque
@onready var colisao_corpo = $CollisionShape2D   # <-- ajuste o nome se o seu nó tiver outro nome

# Raycasts do chão
@onready var ray_chao_direita = $RayCastDireita
@onready var ray_chao_esquerda = $RayCastEsquerda


func _ready():
	vida = vida_maxima
	comp = ComponenteInimigo.criar(self, $AnimatedSprite2D, vida_maxima)
	comp.position = $CollisionShape2D.position
	comp.altura_barra = 34.0
	comp.largura_barra = 30.0
	comp.tom_som = 1.3

	# Conecta os sinais das áreas
	area_deteccao.body_entered.connect(_on_area_deteccao_body_entered)
	area_deteccao.body_exited.connect(_on_area_deteccao_body_exited)

	area_ataque.body_entered.connect(_on_area_ataque_body_entered)
	area_ataque.body_exited.connect(_on_area_ataque_body_exited)

	timer_ataque.timeout.connect(_on_timer_ataque_timeout)

	# Timer do cooldown
	timer_ataque.one_shot = true

	timer_ataque.wait_time = cooldown_ataque

	animated_sprite.play("idle")

	# =========================
	# TRAVA POR ITEM
	# =========================
	# Só trava se este inimigo estiver no grupo "InimigosEspada"
	if is_in_group("InimigosEspada") and not GameManager.itens_coletados.has("1"):
		travado = true
		visible = false
		set_physics_process(false)

		# Desativa a colisão FÍSICA do corpo (não só as áreas)
		colisao_corpo.set_deferred("disabled", true)

		area_deteccao.set_deferred("monitoring", false)
		area_ataque.set_deferred("monitoring", false)


func _physics_process(delta):
	if morto:
		return

	# =========================
	# GRAVIDADE
	# =========================

	if not is_on_floor():
		velocity.y += gravidade * delta

	# =========================
	# ATAQUE
	# =========================

	if atacando:
		velocity.x = 0
		move_and_slide()
		return

	# =========================
	# PLAYER NO ALCANCE DE ATAQUE
	# =========================

	if jogador_no_alcance_ataque and pode_atacar:
		atacar()

	# =========================
	# PLAYER DETECTADO
	# =========================

	elif player:
		perseguir_player()

	# =========================
	# NENHUM PLAYER
	# =========================

	else:
		patrulhar()

	move_and_slide()


# =========================================================
# PATRULHA
# =========================================================

func patrulhar():

	# Se estiver no ar, não toma decisões de patrulha
	if not is_on_floor():
		return

	# =========================
	# ANDANDO PARA A DIREITA
	# =========================

	if direcao == 1:

		if not ray_chao_direita.is_colliding():
			virar()

		else:
			velocity.x = velocidade

	# =========================
	# ANDANDO PARA A ESQUERDA
	# =========================

	elif direcao == -1:

		if not ray_chao_esquerda.is_colliding():
			virar()

		else:
			velocity.x = -velocidade

	# =========================
	# ANIMAÇÃO
	# =========================

	animated_sprite.flip_h = direcao < 0

	if animated_sprite.animation != "run":
		animated_sprite.play("run")


# =========================================================
# VIRAR
# =========================================================

func virar():

	# Inverte direção
	direcao *= -1

	velocity.x = 0

	animated_sprite.flip_h = direcao < 0


# =========================================================
# PERSEGUIR PLAYER
# =========================================================

func perseguir_player():

	if player == null:
		return

	var nova_direcao = sign(player.global_position.x - global_position.x)

	if nova_direcao == 0:
		velocity.x = 0
		return

	# =========================
	# PLAYER ESTÁ À DIREITA
	# =========================

	if nova_direcao > 0:

		# Não deixa entrar no buraco
		if not ray_chao_direita.is_colliding():

			velocity.x = 0

			if animated_sprite.animation != "idle":
				animated_sprite.play("idle")

			return

		direcao = 1
		velocity.x = velocidade

	# =========================
	# PLAYER ESTÁ À ESQUERDA
	# =========================

	else:

		# Não deixa entrar no buraco
		if not ray_chao_esquerda.is_colliding():

			velocity.x = 0

			if animated_sprite.animation != "idle":
				animated_sprite.play("idle")

			return

		direcao = -1
		velocity.x = -velocidade

	# =========================
	# VIRAR SPRITE
	# =========================

	animated_sprite.flip_h = direcao < 0

	# =========================
	# ANIMAÇÃO
	# =========================

	if animated_sprite.animation != "run":
		animated_sprite.play("run")


# =========================================================
# ATAQUE
# =========================================================

func atacar():

	if morto:
		return

	pode_atacar = false
	atacando = true
	velocity.x = 0

	print("INIMIGO COMEÇOU O ATAQUE")

	# Toca animação
	animated_sprite.play("attack")

	# Espera metade da animação
	await get_tree().create_timer(duracao_ataque / 2.0).timeout

	if morto:
		return

	# Verifica se o player ainda está no alcance
	if jogador_no_alcance_ataque and player != null:

		if is_instance_valid(player):

			if player.has_method("levar_dano"):

				player.levar_dano(dano, global_position.x)

			else:

				print("ERRO: O Player não possui a função levar_dano()")

	# Espera o restante da animação
	await get_tree().create_timer(duracao_ataque / 2.0).timeout

	if morto:
		return

	atacando = false

	# Começa cooldown
	timer_ataque.start()

	print("ATAQUE TERMINOU - COOLDOWN")


# =========================================================
# TIMER DO ATAQUE
# =========================================================

func _on_timer_ataque_timeout():

	if morto:
		return

	pode_atacar = true

	print("INIMIGO PODE ATACAR NOVAMENTE")


# =========================================================
# ÁREA DE ATAQUE
# =========================================================

func _on_area_ataque_body_entered(body):

	if body.is_in_group("Player"):

		# Guarda referência do player
		player = body

		# Player está no alcance
		jogador_no_alcance_ataque = true

		print("PLAYER ENTROU NO ALCANCE DO ATAQUE")


func _on_area_ataque_body_exited(body):

	if body == player:

		jogador_no_alcance_ataque = false

		print("PLAYER SAIU DO ALCANCE DO ATAQUE")


# =========================================================
# RECEBER DANO
# =========================================================

func levar_dano(quantidade: int):

	if morto:
		return

	vida -= quantidade
	vida = max(vida, 0)
	comp.levou_dano(vida)

	if vida <= 0:
		morrer()
		return

	# Apanhou: vai atrás do player mesmo se não tinha visto
	if player == null:
		player = get_tree().get_first_node_in_group("Player")
		comp.combate(true)


# =========================================================
# MORRER
# =========================================================

func morrer():

	if morto:
		return

	morto = true
	comp.morreu()

	velocity = Vector2.ZERO

	set_physics_process(false)

	# Desativa as áreas
	area_deteccao.set_deferred("monitoring", false)
	area_ataque.set_deferred("monitoring", false)

	# Some piscando e depois é removido
	colisao_corpo.set_deferred("disabled", true)
	animated_sprite.stop()
	var t := create_tween()
	t.tween_property(animated_sprite, "scale:y", animated_sprite.scale.y * 0.1, 0.25)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)


# =========================================================
# DETECÇÃO DO PLAYER
# =========================================================

func _on_area_deteccao_body_entered(body):

	if body.is_in_group("Player"):

		player = body
		comp.combate(true)


func _on_area_deteccao_body_exited(body):

	if body == player:

		# Só remove o player se ele também
		# não estiver dentro da área de ataque
		if not jogador_no_alcance_ataque:

			player = null
			comp.combate(false)


func liberar():
	# Chamado pela cena quando o item é coletado durante o gameplay
	if not travado:
		return

	travado = false
	visible = true
	set_physics_process(true)

	# Reativa a colisão física do corpo
	colisao_corpo.set_deferred("disabled", false)

	area_deteccao.set_deferred("monitoring", true)
	area_ataque.set_deferred("monitoring", true)
