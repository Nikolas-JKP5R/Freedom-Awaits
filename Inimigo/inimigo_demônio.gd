extends CharacterBody2D
# ===============================================================
# DEMÔNIO
# - Patrulha e persegue o player
# - Golpe de machado (o dano sai no quadro certo do golpe, só na frente)
# - INVESTIDA: de longe ele avisa (pisca vermelho) e corre muito rápido
# - Fúria com metade da vida: fica vermelho, mais rápido, ataca mais
# - Barra de vida, sons, música de combate, pode soltar poção
# ===============================================================

signal morreu

@export var velocidade: float = 95.0
@export var forca_pulo: float = -280.0
@export var velocidade_queda: float = 450.0
@export var vida_maxima: int = 14
@export var dano: int = 1
@export var gravidade: float = 900.0
@export var cooldown_ataque: float = 1.2
@export var duracao_ataque: float = 0.8   # (mantido por compatibilidade)
@export var forca_empurrao: float = 150.0  # (mantido por compatibilidade)
@export var tem_furia: bool = true
@export var alcance_visao_extra: float = 0.0   # >0: vê o player de mais longe (boss usa a sala toda)

@export_group("Golpe")
@export var quadros_dano: Vector2i = Vector2i(9, 11)   # quadros do "cleave" que machucam

@export_group("Investida")
@export var usa_investida: bool = true
@export var velocidade_investida: float = 380.0
@export var cooldown_investida: float = 4.5
@export var distancia_min_investida: float = 150.0

@export_group("Som e música")
@export var usa_musica_combate: bool = true      # desligado = continua a música da fase (boss)
@export var musica_combate: AudioStream = null   # vazio = música de combate padrão
@export var prioridade_musica: int = 0           # boss usa número maior
@export_range(-20.0, 6.0) var volume_musica: float = 0.0   # ajuste do volume da música (dB, negativo = mais baixo)
@export_range(0.0, 1.0) var chance_pocao: float = 0.5
@export var historia_ao_morrer: String = ""      # id de Historia.TEXTOS mostrado quando morre (boss: "vitoria")

const SOM_GOLPE := preload("res://Sons/sfx_ceifador_golpe.wav")

var vida: int
var player: Node2D = null
var jogador_no_alcance_ataque: bool = false
var pode_atacar: bool = true
var atacando: bool = false
var morto: bool = false
var direcao: int = 1
var travado: bool = false
var furioso: bool = false

var _ja_acertou := false
var _cd_investida := 2.0
var _investindo := false
var _tempo_investida := 0.0
var _avisando := 0.0
var comp: ComponenteInimigo

@onready var animated_sprite = $AnimatedSprite2D
@onready var area_deteccao = $AreaDeteccao
@onready var area_ataque = $AreaAtaque
@onready var timer_ataque = $TimerAtaque
@onready var colisao_corpo = $CollisionShape2D
@onready var ray_chao_direita = $RayCastDireita
@onready var ray_chao_esquerda = $RayCastEsquerda


func _ready():
	vida = vida_maxima

	# Garante que o RayCastDireita é o espelho exato do RayCastEsquerda
	ray_chao_esquerda.position.x = -abs(ray_chao_esquerda.position.x)
	ray_chao_direita.position.x = abs(ray_chao_esquerda.position.x)
	ray_chao_direita.position.y = ray_chao_esquerda.position.y
	ray_chao_direita.target_position = ray_chao_esquerda.target_position
	ray_chao_direita.collision_mask = ray_chao_esquerda.collision_mask
	ray_chao_direita.enabled = ray_chao_esquerda.enabled

	comp = ComponenteInimigo.criar(self, animated_sprite, vida_maxima)
	comp.position = colisao_corpo.position + Vector2(0, -80)
	comp.altura_barra = 0.0
	comp.largura_barra = 70.0
	comp.musica = musica_combate
	comp.prioridade_musica = prioridade_musica
	comp.volume_musica = volume_musica
	comp.sem_musica = not usa_musica_combate
	comp.chance_pocao = chance_pocao
	comp.tom_som = 0.7

	area_deteccao.body_entered.connect(_on_area_deteccao_body_entered)
	area_deteccao.body_exited.connect(_on_area_deteccao_body_exited)
	area_ataque.body_entered.connect(_on_area_ataque_body_entered)
	area_ataque.body_exited.connect(_on_area_ataque_body_exited)
	timer_ataque.timeout.connect(_on_timer_ataque_timeout)
	animated_sprite.frame_changed.connect(_ao_mudar_quadro)

	timer_ataque.one_shot = true
	timer_ataque.wait_time = cooldown_ataque

	animated_sprite.play("idle")

	if is_in_group("InimigosEspada") and not GameManager.itens_coletados.has("1"):
		travado = true
		visible = false
		set_physics_process(false)
		colisao_corpo.set_deferred("disabled", true)
		area_deteccao.set_deferred("monitoring", false)
		area_ataque.set_deferred("monitoring", false)


func _centro() -> Vector2:
	return colisao_corpo.global_position


func _physics_process(delta):
	if morto:
		return

	_cd_investida = maxf(_cd_investida - delta, 0.0)

	if alcance_visao_extra > 0.0 and player == null:
		var p := get_tree().get_first_node_in_group("Player") as Node2D
		if p and p.global_position.distance_to(_centro()) <= alcance_visao_extra:
			player = p
			comp.combate(true)

	if not is_on_floor():
		velocity.y += gravidade * delta
		if velocity.y > velocidade_queda:
			velocity.y = velocidade_queda

	if _avisando > 0.0:
		_avisando -= delta
		velocity.x = 0
		# pisca vermelho avisando a investida
		comp.cor_forcada = Color(1.8, 0.3, 0.3) if int(_avisando * 20) % 2 == 0 else Color(1, 1, 1)
		if _avisando <= 0.0:
			_comecar_corrida()
		move_and_slide()
		return

	if _investindo:
		_investida(delta)
		move_and_slide()
		return

	if atacando:
		velocity.x = 0
		move_and_slide()
		return

	if player:
		perseguir_player()
		if jogador_no_alcance_ataque and pode_atacar:
			atacar()
		elif _pode_investir():
			_avisar_investida()
	else:
		patrulhar()

	move_and_slide()


func get_ray_chao() -> RayCast2D:
	return ray_chao_direita if direcao == 1 else ray_chao_esquerda


func patrulhar():
	if not is_on_floor():
		return

	if not get_ray_chao().is_colliding() or is_on_wall():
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

	var diferenca_x = player.global_position.x - _centro().x
	if abs(diferenca_x) < 30.0:
		velocity.x = 0
		if animated_sprite.animation != "idle":
			animated_sprite.play("idle")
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


# ---------------------------------------------------------------
# Golpe
# ---------------------------------------------------------------

func atacar():
	if morto or not pode_atacar or player == null:
		return

	pode_atacar = false
	atacando = true
	_ja_acertou = false

	if is_on_floor():
		velocity.y = forca_pulo * 0.7

	animated_sprite.play("cleave")
	await animated_sprite.animation_finished

	if morto:
		return

	atacando = false
	timer_ataque.start()


func _ao_mudar_quadro() -> void:
	if not atacando or morto or animated_sprite.animation != "cleave":
		return
	var f: int = animated_sprite.frame
	if f == quadros_dano.x - 1:
		comp.tocar(SOM_GOLPE)
	if f >= quadros_dano.x and f <= quadros_dano.y and not _ja_acertou:
		_tentar_acertar()


func _tentar_acertar() -> void:
	# Só acerta quem está na frente dele
	for corpo in area_ataque.get_overlapping_bodies():
		if corpo.is_in_group("Player") and corpo.has_method("levar_dano"):
			var na_frente: bool = (corpo.global_position.x - _centro().x) * direcao > -20.0
			if na_frente:
				corpo.levar_dano(dano, _centro().x)
				_ja_acertou = true


func _on_timer_ataque_timeout():
	if morto:
		return
	pode_atacar = true


# ---------------------------------------------------------------
# Investida
# ---------------------------------------------------------------

func _pode_investir() -> bool:
	if not usa_investida or _cd_investida > 0.0 or not is_on_floor() or player == null:
		return false
	var dif := player.global_position - _centro()
	return absf(dif.x) >= distancia_min_investida and absf(dif.y) < 90.0 and get_ray_chao().is_colliding()


func _avisar_investida() -> void:
	_avisando = 0.45
	velocity.x = 0
	animated_sprite.play("idle")


func _comecar_corrida() -> void:
	comp.cor_forcada = Color(0, 0, 0, 0)
	if player:
		direcao = 1 if player.global_position.x > _centro().x else -1
		animated_sprite.flip_h = (direcao == 1)
	_investindo = true
	_tempo_investida = 0.8
	_ja_acertou = false
	animated_sprite.play("run")
	animated_sprite.speed_scale = 2.0
	comp.tocar(SOM_GOLPE, 0.0)


func _investida(delta: float) -> void:
	_tempo_investida -= delta
	velocity.x = direcao * velocidade_investida
	# Para na beirada, na parede, ou quando o tempo acaba
	var acabou := _tempo_investida <= 0.0 or not get_ray_chao().is_colliding() or is_on_wall()
	if not _ja_acertou:
		for corpo in area_ataque.get_overlapping_bodies():
			if corpo.is_in_group("Player") and corpo.has_method("levar_dano"):
				if (corpo.global_position.x - _centro().x) * direcao > -10.0:
					corpo.levar_dano(dano, _centro().x)
					_ja_acertou = true
					acabou = true
	if acabou:
		_investindo = false
		velocity.x = 0
		animated_sprite.speed_scale = 1.25 if furioso else 1.0
		_cd_investida = cooldown_investida * (0.6 if furioso else 1.0)
		animated_sprite.play("idle")


# ---------------------------------------------------------------
# Áreas
# ---------------------------------------------------------------

func _on_area_ataque_body_entered(body):
	if body.is_in_group("Player"):
		player = body
		jogador_no_alcance_ataque = true


func _on_area_ataque_body_exited(body):
	if body == player:
		jogador_no_alcance_ataque = false


func _on_area_deteccao_body_entered(body):
	if body.is_in_group("Player"):
		player = body
		comp.combate(true)


func _on_area_deteccao_body_exited(body):
	if body == player:
		if alcance_visao_extra > 0.0 and body.global_position.distance_to(_centro()) <= alcance_visao_extra:
			return   # boss continua vendo
		player = null
		jogador_no_alcance_ataque = false
		comp.combate(false)


# ---------------------------------------------------------------
# Dano e morte
# ---------------------------------------------------------------

func levar_dano(quantidade: int, _origem_x = null):
	if morto:
		return
	vida = max(vida - quantidade, 0)
	comp.levou_dano(vida)

	if vida <= 0:
		morrer()
		return

	# Apanhou: vai atrás de quem bateu
	var p := get_tree().get_first_node_in_group("Player")
	if p and player == null:
		player = p
		comp.combate(true)

	if not atacando and not _investindo and _avisando <= 0.0:
		animated_sprite.play("take_hit")
	if tem_furia and not furioso and vida * 2 <= vida_maxima:
		_entrar_em_furia()


func _entrar_em_furia():
	furioso = true
	comp.furioso = true
	velocidade *= 1.5
	timer_ataque.wait_time = cooldown_ataque * 0.6
	animated_sprite.speed_scale = 1.25


func morrer():
	if morto:
		return
	morto = true
	_investindo = false
	_avisando = 0.0
	comp.cor_forcada = Color(0, 0, 0, 0)

	velocity = Vector2.ZERO
	set_physics_process(false)

	area_deteccao.set_deferred("monitoring", false)
	area_ataque.set_deferred("monitoring", false)
	colisao_corpo.set_deferred("disabled", true)

	comp.morreu()
	animated_sprite.speed_scale = 1.0
	animated_sprite.play("death")
	await animated_sprite.animation_finished

	# Avisa a chave (e quem mais estiver ouvindo) ANTES de remover o nó
	morreu.emit()
	if historia_ao_morrer != "":
		Historia.mostrar(historia_ao_morrer, 0.3)
	queue_free()


func liberar():
	if not travado:
		return
	travado = false
	visible = true
	set_physics_process(true)
	colisao_corpo.set_deferred("disabled", false)
	area_deteccao.set_deferred("monitoring", true)
	area_ataque.set_deferred("monitoring", true)
