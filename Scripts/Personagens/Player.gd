extends CharacterBody2D
class_name Player

enum State {
	IDLE,
	RUN,
	JUMP,
	FALL,
	CLIMB,
	ATTACK,
	HURT
}

# ---------------------------------------------------------------
# Ações do Mapa de Entrada (uma única convenção, teclado + gamepad)
# ---------------------------------------------------------------
const ACAO_ESQUERDA := "esquerda"
const ACAO_DIREITA := "direita"
const ACAO_SUBIR := "subir"
const ACAO_DESCER := "descer"
const ACAO_PULO := "pulo"
const ACAO_ATAQUE := "atacar"

@export_group("Movimento")
@export var speed: float = 200.0
@export var aceleracao: float = 1400.0        # chão: ganhar velocidade
@export var desaceleracao: float = 1800.0     # chão: frear / inverter direção
@export var aceleracao_ar: float = 1000.0
@export var desaceleracao_ar: float = 800.0

@export_group("Pulo")
@export var jump_force: float = -400.0
@export var forca_pulo_duplo: float = -400.0          # aumente (ex: -450) para um pulo duplo mais forte
@export var gravity: float = 900.0
@export var queda_maxima: float = 600.0
@export_range(0.0, 1.0) var corte_pulo: float = 0.5   # 1.0 = desliga o pulo variável
@export var tempo_coyote: float = 0.1                 # pular logo após sair da borda
@export var tempo_buffer_pulo: float = 0.1            # pular logo antes de pousar

@export_group("Escada")
@export var velocidade_escada: float = 150.0
@export var tempo_bloqueio_escada: float = 0.2        # evita reagarrar logo após pular

@export_group("Recuo")
@export var recuo_forca_x: float = 250.0
@export var recuo_forca_y: float = -150.0
@export var recuo_duracao: float = 0.2
@export var recuo_atrito: float = 600.0
@export var tempo_invulneravel: float = 0.4          # 0 = desliga

var current_state: State = State.IDLE
var pode_atacar: bool = false
var pode_pulo_duplo: bool = false
var pulos_restantes: int = 1
var na_escada: bool = false     # controlado pela Area2D da escada
var atacando: bool = false

var _coyote: float = 0.0
var _buffer_pulo: float = 0.0
var _bloqueio_escada: float = 0.0
var _recuo_timer: float = 0.0
var _invulneravel: float = 0.0
var _ataque_id: int = 0
var _pulo_cortavel: bool = false   # só o pulo normal pode ser cortado ao soltar o botão

@export_group("Sons")
@export var som_pulo: AudioStream = preload("res://Sons/sfx_pulo.wav")
@export var som_pulo_duplo: AudioStream = preload("res://Sons/sfx_pulo_duplo.wav")
@export var sons_passo: Array[AudioStream] = [
	preload("res://Sons/sfx_passo.wav"),
	preload("res://Sons/sfx_passo2.wav"),
]
@export var frames_passo: Array[int] = [1, 6]   # quadros da animação "walk" em que o pé toca o chão
@export_range(-40.0, 10.0) var volume_passo_db: float = -8.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var inventario = $Inventário

var _som_pulo: AudioStreamPlayer
var _som_passo: AudioStreamPlayer
var _passo_idx: int = 0


func _ready():
	_criar_sons()
	_ignorar_inimigos.call_deferred()
	# Conta um pedaço da história ao entrar em cada fase
	var cena := get_tree().current_scene
	if cena and cena.scene_file_path != "":
		Historia.ao_entrar_na_fase(cena.scene_file_path)
	$Hitbox.monitoring = false
	pode_pulo_duplo = GameManager.pode_pulo_duplo
	pode_atacar = GameManager.pode_atacar
	$HudVida.atualizar_vida()

	for acao in [ACAO_ESQUERDA, ACAO_DIREITA, ACAO_SUBIR, ACAO_DESCER, ACAO_PULO, ACAO_ATAQUE]:
		if not InputMap.has_action(acao):
			push_warning("Player: ação '%s' não existe no Mapa de Entrada." % acao)

	# ITENS DE TESTE (apague quando os itens forem pegos no jogo)
	


func _physics_process(delta):
	pode_atacar = GameManager.pode_atacar
	pode_pulo_duplo = GameManager.pode_pulo_duplo

	var direcao := Input.get_axis(ACAO_ESQUERDA, ACAO_DIREITA)
	var eixo_y := Input.get_axis(ACAO_SUBIR, ACAO_DESCER)   # -1 sobe, +1 desce

	_atualizar_timers(delta)
	if Input.is_action_just_pressed(ACAO_PULO):
		_buffer_pulo = tempo_buffer_pulo
	_atualizar_chao()
	_verificar_entrada_escada(eixo_y)

	if current_state != State.CLIMB:
		_aplicar_gravidade(delta)

	match current_state:
		State.IDLE, State.RUN:
			_estado_chao(direcao, delta)
		State.JUMP:
			jump_state(direcao, delta)
		State.FALL:
			fall_state(direcao, delta)
		State.CLIMB:
			climb_state(eixo_y, direcao)
		State.ATTACK:
			attack_state(delta)
		State.HURT:
			hurt_state(delta)

	move_and_slide()
	_pos_movimento(eixo_y)


# ===============================================================
# Estados
# ===============================================================

func _estado_chao(direcao: float, delta: float) -> void:
	# Saiu da borda: vira queda (o coyote time ainda permite pular)
	if not is_on_floor():
		_mudar_estado(State.FALL)
		return

	if tentar_atacar():
		return
	if _tentar_pular():
		return

	_mover_horizontal(direcao, delta)
	atualizar_direcao(direcao)

	if direcao != 0.0 or absf(velocity.x) > 5.0:
		_mudar_estado(State.RUN)
	else:
		_mudar_estado(State.IDLE)


func jump_state(direcao: float, delta: float) -> void:
	_mover_horizontal(direcao, delta)
	atualizar_direcao(direcao)

	# Pulo variável: soltar o botão cedo corta a subida (só no pulo normal, uma vez)
	if _pulo_cortavel and Input.is_action_just_released(ACAO_PULO):
		_pulo_cortavel = false
		if velocity.y < 0.0:
			velocity.y *= corte_pulo

	if _tentar_pular():   # pulo duplo
		return
	if velocity.y >= 0.0:
		_mudar_estado(State.FALL)


func fall_state(direcao: float, delta: float) -> void:
	_mover_horizontal(direcao, delta)
	atualizar_direcao(direcao)

	if is_on_floor():
		_pousar(direcao)
		return

	if _tentar_pular():   # coyote time ou pulo duplo
		return


func climb_state(eixo_y: float, direcao: float) -> void:
	# A escada acabou (ou o jogador saiu dela)
	if not na_escada:
		_mudar_estado(State.FALL)
		return

	# Pular da escada
	if _buffer_pulo > 0.0:
		pulos_restantes = _max_pulos() - 1
		_bloqueio_escada = tempo_bloqueio_escada
		velocity.x = direcao * speed
		_executar_pulo(jump_force, true)
		return

	velocity.x = 0.0
	velocity.y = eixo_y * velocidade_escada
	# Congela a animação quando está parado na escada
	sprite.speed_scale = 0.0 if absf(eixo_y) < 0.01 else 1.0


func attack_state(delta: float) -> void:
	# Mantém gravidade e desliza até parar (não congela no ar)
	var taxa := desaceleracao if is_on_floor() else desaceleracao_ar
	velocity.x = move_toward(velocity.x, 0.0, taxa * delta)


func hurt_state(delta: float) -> void:
	_recuo_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, recuo_atrito * delta)
	if _recuo_timer <= 0.0:
		_mudar_estado(State.FALL)   # o FALL detecta o chão e pousa


# ===============================================================
# Transições e utilidades
# ===============================================================

func _mudar_estado(novo: State, forcar: bool = false) -> void:
	if novo == current_state and not forcar:
		return

	var anterior := current_state
	current_state = novo

	if anterior == State.CLIMB:
		sprite.speed_scale = 1.0

	match novo:
		State.CLIMB:
			velocity = Vector2.ZERO
			pulos_restantes = _max_pulos()
			_coyote = 0.0
			_tocar(["Climb", "climb", "idle"])
		State.IDLE:
			_tocar(["idle"])
		State.RUN:
			_tocar(["walk"])
		State.JUMP:
			_tocar(["Jump"], forcar)
		State.FALL:
			_tocar(["Fall", "Jump"])
		State.ATTACK:
			_tocar(["Attack"], true)
		State.HURT:
			_tocar(["Hurt", "take_hit"], true)


func _tocar(nomes: Array, reiniciar: bool = false) -> void:
	for nome in nomes:
		if sprite.sprite_frames.has_animation(nome):
			if reiniciar or sprite.animation != nome:
				sprite.play(nome)
			return


func _max_pulos() -> int:
	return 2 if pode_pulo_duplo else 1


func _atualizar_timers(delta: float) -> void:
	_coyote = maxf(_coyote - delta, 0.0)
	_buffer_pulo = maxf(_buffer_pulo - delta, 0.0)
	_bloqueio_escada = maxf(_bloqueio_escada - delta, 0.0)
	_invulneravel = maxf(_invulneravel - delta, 0.0)
	sprite.modulate.a = 0.5 if _invulneravel > 0.0 else 1.0


func _atualizar_chao() -> void:
	if is_on_floor():
		_coyote = tempo_coyote
		pulos_restantes = _max_pulos()
	elif current_state != State.CLIMB and _coyote <= 0.0:
		# Saiu da borda sem pular: o pulo do chão foi perdido
		pulos_restantes = mini(pulos_restantes, _max_pulos() - 1)


func _aplicar_gravidade(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, queda_maxima)


func _mover_horizontal(direcao: float, delta: float) -> void:
	var no_chao := is_on_floor()
	if absf(direcao) > 0.0:
		var invertendo := absf(velocity.x) > 0.0 and signf(direcao) != signf(velocity.x)
		var taxa: float
		if invertendo:
			taxa = desaceleracao if no_chao else desaceleracao_ar
		else:
			taxa = aceleracao if no_chao else aceleracao_ar
		velocity.x = move_toward(velocity.x, direcao * speed, taxa * delta)
	else:
		var atrito := desaceleracao if no_chao else desaceleracao_ar
		velocity.x = move_toward(velocity.x, 0.0, atrito * delta)


func _tentar_pular() -> bool:
	if _buffer_pulo <= 0.0:
		return false

	if _coyote > 0.0:
		# Pulo "do chão" (inclui coyote time)
		pulos_restantes = _max_pulos() - 1
		_executar_pulo(jump_force, true)
	elif pulos_restantes > 0:
		# Pulo no ar (duplo): força própria e sem corte
		pulos_restantes -= 1
		_executar_pulo(forca_pulo_duplo, false)
	else:
		return false

	return true


func _executar_pulo(forca: float, cortavel: bool) -> void:
	# cortavel = pulo normal; não cortável = pulo duplo
	_tocar_som(_som_pulo, som_pulo if cortavel else som_pulo_duplo, randf_range(0.95, 1.05))
	velocity.y = forca
	_pulo_cortavel = cortavel
	_coyote = 0.0
	_buffer_pulo = 0.0
	_mudar_estado(State.JUMP, true)


func _pousar(direcao: float) -> void:
	if _tentar_pular():   # buffer de pulo: apertou um pouco antes de pousar
		return
	if direcao != 0.0 or absf(velocity.x) > 5.0:
		_mudar_estado(State.RUN)
	else:
		_mudar_estado(State.IDLE)


# ---------------------------------------------------------------
# Inimigos: o player passa através deles (não dá para subir em cima)
# Os golpes continuam funcionando, porque usam áreas de acerto separadas.
# ---------------------------------------------------------------

func _ignorar_inimigos() -> void:
	for inimigo in get_tree().get_nodes_in_group("Inimigo"):
		if inimigo is PhysicsBody2D and inimigo != self:
			add_collision_exception_with(inimigo)
			inimigo.add_collision_exception_with(self)


# ---------------------------------------------------------------
# Sons
# ---------------------------------------------------------------

func _criar_sons() -> void:
	_som_pulo = AudioStreamPlayer.new()
	_som_pulo.bus = &"SFX"
	_som_pulo.volume_db = -4.0
	add_child(_som_pulo)

	_som_passo = AudioStreamPlayer.new()
	_som_passo.bus = &"SFX"
	_som_passo.volume_db = volume_passo_db
	add_child(_som_passo)

	sprite.frame_changed.connect(_ao_mudar_quadro)


func _tocar_som(player_audio: AudioStreamPlayer, stream: AudioStream, tom: float = 1.0) -> void:
	if stream == null:
		return
	player_audio.stream = stream
	player_audio.pitch_scale = tom
	player_audio.play()


func _ao_mudar_quadro() -> void:
	# Passos sincronizados com a animação de andar
	if sons_passo.is_empty():
		return
	if sprite.animation != &"walk" or not is_on_floor():
		return
	if not sprite.frame in frames_passo:
		return
	_passo_idx = (_passo_idx + 1) % sons_passo.size()
	_tocar_som(_som_passo, sons_passo[_passo_idx], randf_range(0.9, 1.1))


# ---------------------------------------------------------------
# Escada
# ---------------------------------------------------------------

func _verificar_entrada_escada(eixo_y: float) -> void:
	if not na_escada or _bloqueio_escada > 0.0:
		return
	if current_state in [State.CLIMB, State.ATTACK, State.HURT]:
		return

	var quer_subir := eixo_y < 0.0
	# Só agarra apertando "descer" se realmente dá para descer (sem chão logo abaixo)
	var quer_descer := eixo_y > 0.0 and not test_move(global_transform, Vector2(0, 2))

	if quer_subir or quer_descer:
		_mudar_estado(State.CLIMB)


func _pos_movimento(eixo_y: float) -> void:
	# Chegou no chão descendo a escada
	if current_state == State.CLIMB and is_on_floor() and eixo_y > 0.0:
		_mudar_estado(State.IDLE)


# ---------------------------------------------------------------
# Ataque
# ---------------------------------------------------------------

func tentar_atacar() -> bool:
	if not pode_atacar or atacando:
		return false
	if not is_on_floor():   # sem ataque no ar
		return false
	if not Input.is_action_just_pressed(ACAO_ATAQUE):
		return false
	atacar()
	return true


func atacar() -> void:
	atacando = true
	_ataque_id += 1
	var id := _ataque_id

	_mudar_estado(State.ATTACK, true)
	$Hitbox.set_deferred("monitoring", true)

	await sprite.animation_finished

	# Se o ataque foi cancelado (dano) ou substituído, não mexe em nada
	if id != _ataque_id:
		return

	$Hitbox.set_deferred("monitoring", false)
	atacando = false
	_mudar_estado(State.IDLE if is_on_floor() else State.FALL)


func _cancelar_ataque() -> void:
	_ataque_id += 1
	atacando = false
	$Hitbox.set_deferred("monitoring", false)


# ---------------------------------------------------------------
# Dano / morte
# ---------------------------------------------------------------

func levar_dano(dano: int, origem_x = null):
	if _invulneravel > 0.0:
		return

	GameManager.vida_atual = max(GameManager.vida_atual - dano, 0)
	print("Tomou dano: ", dano, " | Vida: ", GameManager.vida_atual, "/", GameManager.vida_max)
	$HudVida.atualizar_vida()

	_cancelar_ataque()

	var direcao_recuo: float
	if origem_x != null:
		direcao_recuo = signf(global_position.x - float(origem_x))
		if direcao_recuo == 0.0:
			direcao_recuo = _direcao_oposta_ao_olhar()
	else:
		direcao_recuo = _direcao_oposta_ao_olhar()

	velocity = Vector2(direcao_recuo * recuo_forca_x, recuo_forca_y)
	_recuo_timer = recuo_duracao
	_invulneravel = tempo_invulneravel
	_mudar_estado(State.HURT, true)

	if GameManager.vida_atual <= 0:
		morrer()


func curar(quantidade: int) -> bool:
	# Retorna false se a vida já está cheia (o item não é consumido)
	if GameManager.vida_atual >= GameManager.vida_max:
		return false

	GameManager.vida_atual = mini(GameManager.vida_atual + quantidade, GameManager.vida_max)
	print("Curou: ", quantidade, " | Vida: ", GameManager.vida_atual, "/", GameManager.vida_max)
	$HudVida.atualizar_vida()
	return true


func _direcao_oposta_ao_olhar() -> float:
	return 1.0 if sprite.flip_h else -1.0


func atualizar_direcao(direcao) -> void:
	if direcao > 0.0:
		sprite.flip_h = false
	elif direcao < 0.0:
		sprite.flip_h = true


func morrer():
	# Restaura a vida completa sempre
	GameManager.vida_atual = GameManager.vida_max
	print("💚 Vida restaurada: ", GameManager.vida_atual, "/", GameManager.vida_max)

	$HudVida.atualizar_vida()

	_cancelar_ataque()
	velocity = Vector2.ZERO

	# Para o jogador
	set_physics_process(false)

	# Mostra tela de morte
	get_tree().call_group("TelaMorte", "mostrar")
