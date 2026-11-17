@tool
extends CharacterBody2D
# ===============================================================
# CEIFADOR (Bringer of Death)
# - Patrulha, vira na beirada/parede e para um pouco
# - Vê o player e persegue
# - Golpe de foice (perto) com aviso antes do golpe
# - Magia: abre um portal embaixo do player e uma mão sai do chão
#   (usa quando o player está longe ou num lugar que ele não alcança)
# - Fica vermelho e mais rápido com metade da vida (fúria)
# - Barra de vida em cima da cabeça
# - Música de luta própria
# - Pode soltar uma poção de cura ao morrer
# ===============================================================

signal morreu

enum Estado { PATRULHA, PARADO, PERSEGUIR, GOLPE, MAGIA, DANO, MORTO }

const FOLHA := preload("res://sprites/Bringer-of-Death-SpritSheet.png")
const QUADRO := Vector2(140, 93)
const DESLOCAMENTO_X := 35.0   # o corpo fica à direita do centro do quadro

@export_group("Vida")
@export var vida_maxima: int = 16
@export var item_ao_morrer: PackedScene = preload("res://Scenes/Itens/ItemCura.tscn")
@export_range(0.0, 1.0) var chance_item: float = 0.6

@export_group("Movimento")
@export var velocidade_patrulha: float = 45.0
@export var velocidade_perseguir: float = 85.0
@export var gravidade: float = 900.0
@export var tempo_parado: float = 1.0          # pausa ao virar na patrulha

@export_group("Visão")
@export var alcance_visao: float = 260.0
@export var alcance_perder: float = 450.0       # desiste de perseguir além disso

@export_group("Golpe")
@export var dano_golpe: int = 2
@export var alcance_golpe: float = 70.0
@export var cooldown_golpe: float = 1.6
@export var quadros_dano_golpe: Vector2i = Vector2i(4, 6)   # quadros da animação que machucam

@export_group("Magia")
@export var usa_magia: bool = true
@export var dano_magia: int = 1
@export var cooldown_magia: float = 5.0
@export var distancia_min_magia: float = 120.0

@export_group("Som")
@export var musica_luta: AudioStream = preload("res://Musicas/Wrath of Ku.mp3.mpeg.mp3")
@export var som_golpe: AudioStream = preload("res://Sons/sfx_ceifador_golpe.wav")
@export var som_magia: AudioStream = preload("res://Sons/sfx_ceifador_magia.wav")
@export var som_dano: AudioStream = preload("res://Sons/sfx_ceifador_dano.wav")
@export var som_morte: AudioStream = preload("res://Sons/sfx_ceifador_morte.wav")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area_golpe: Area2D = $AreaGolpe
@onready var ray_chao: RayCast2D = $RayChao
@onready var colisao: CollisionShape2D = $CollisionShape2D

var estado: Estado = Estado.PATRULHA
var vida: int
var olhando: int = -1            # -1 esquerda, 1 direita
var player: Node2D = null
var furioso: bool = false

var _cd_golpe: float = 0.0
var _cd_magia: float = 2.0
var _timer_estado: float = 0.0
var _ja_acertou: bool = false
var _flash: float = 0.0
var _mostrar_barra: float = 0.0

var _sfx: AudioStreamPlayer2D
var _em_luta: bool = false


func _ready() -> void:
	sprite.sprite_frames = criar_frames()
	sprite.play("idle")
	_virar_para(olhando)
	if Engine.is_editor_hint():
		return

	add_to_group("Inimigo")
	vida = vida_maxima
	player = get_tree().get_first_node_in_group("Player")

	_sfx = AudioStreamPlayer2D.new()
	_sfx.bus = &"SFX"
	add_child(_sfx)

	sprite.animation_finished.connect(_ao_terminar_animacao)
	sprite.frame_changed.connect(_ao_mudar_quadro)

	if ComponenteInimigo.deve_travar(self):
		travado = true
		ComponenteInimigo.travar(self, colisao)


var travado := false

func liberar() -> void:
	if not travado:
		return
	travado = false
	ComponenteInimigo.destravar(self, colisao)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or estado == Estado.MORTO:
		return

	_cd_golpe = maxf(_cd_golpe - delta, 0.0)
	_cd_magia = maxf(_cd_magia - delta, 0.0)
	_timer_estado -= delta
	_atualizar_flash(delta)

	if not is_on_floor():
		velocity.y = minf(velocity.y + gravidade * delta, 600.0)

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")

	match estado:
		Estado.PATRULHA:
			_patrulhar()
		Estado.PARADO:
			_parado()
		Estado.PERSEGUIR:
			_perseguir()
		Estado.GOLPE, Estado.MAGIA, Estado.DANO:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)

	move_and_slide()
	_atualizar_musica()


# ---------------------------------------------------------------
# Estados
# ---------------------------------------------------------------

func _patrulhar() -> void:
	if _ve_player():
		_mudar(Estado.PERSEGUIR)
		return
	if is_on_floor() and (not ray_chao.is_colliding() or is_on_wall()):
		velocity.x = 0.0
		_virar_para(-olhando)
		_timer_estado = tempo_parado
		_mudar(Estado.PARADO)
		return
	velocity.x = olhando * velocidade_patrulha
	_animar("walk")


func _parado() -> void:
	velocity.x = 0.0
	_animar("idle")
	if _ve_player():
		_mudar(Estado.PERSEGUIR)
	elif _timer_estado <= 0.0:
		_mudar(Estado.PATRULHA)


func _perseguir() -> void:
	if player == null or not is_instance_valid(player):
		_mudar(Estado.PATRULHA)
		return
	var dif := player.global_position - global_position
	var dist := dif.length()

	if dist > alcance_perder:
		_mudar(Estado.PATRULHA)
		return

	var direcao := 1 if dif.x > 0.0 else -1
	_virar_para(direcao)

	# Golpe de perto
	if absf(dif.x) <= alcance_golpe and absf(dif.y) < 50.0 and _cd_golpe <= 0.0:
		_comecar_golpe()
		return

	var sem_caminho := is_on_floor() and not ray_chao.is_colliding()
	var player_alto := absf(dif.y) > 60.0
	# Não consegue chegar no player: usa magia com mais frequência
	if (sem_caminho or player_alto) and _cd_magia > 2.5:
		_cd_magia = 2.5

	# Magia de longe, ou quando não consegue chegar no player
	if usa_magia and _cd_magia <= 0.0 and (dist >= distancia_min_magia or sem_caminho or player_alto):
		_comecar_magia()
		return

	# Anda até ficar perto (sem empurrar o player) e sem cair no buraco
	if sem_caminho or absf(dif.x) < alcance_golpe * 0.6:
		velocity.x = 0.0
		_animar("idle")
	else:
		velocity.x = direcao * velocidade_perseguir
		_animar("walk")


func _comecar_golpe() -> void:
	velocity.x = 0.0
	_ja_acertou = false
	_mudar(Estado.GOLPE)
	sprite.play("attack")


func _comecar_magia() -> void:
	velocity.x = 0.0
	_mudar(Estado.MAGIA)
	sprite.play("cast")
	_tocar(som_magia)


func _mudar(novo: Estado) -> void:
	estado = novo


func _animar(nome: String) -> void:
	if sprite.animation != nome:
		sprite.play(nome)


# ---------------------------------------------------------------
# Animações
# ---------------------------------------------------------------

func _ao_mudar_quadro() -> void:
	if estado == Estado.GOLPE:
		if sprite.frame == quadros_dano_golpe.x - 1:
			_tocar(som_golpe)
		if sprite.frame >= quadros_dano_golpe.x and sprite.frame <= quadros_dano_golpe.y and not _ja_acertou:
			for corpo in area_golpe.get_overlapping_bodies():
				if corpo.is_in_group("Player") and corpo.has_method("levar_dano"):
					corpo.levar_dano(dano_golpe, global_position.x)
					_ja_acertou = true


func _ao_terminar_animacao() -> void:
	match estado:
		Estado.GOLPE:
			_cd_golpe = cooldown_golpe * (0.6 if furioso else 1.0)
			_mudar(Estado.PERSEGUIR)
		Estado.MAGIA:
			_soltar_magia()
			_cd_magia = cooldown_magia * (0.6 if furioso else 1.0)
			_mudar(Estado.PERSEGUIR)
		Estado.DANO:
			_mudar(Estado.PERSEGUIR)
		Estado.MORTO:
			_finalizar_morte()


func _soltar_magia() -> void:
	if player == null or not is_instance_valid(player):
		return
	var alvo := _chao_abaixo(player.global_position)
	var magia := MagiaCeifador.new()
	magia.dano = dano_magia
	magia.frames = criar_frames_magia()
	get_parent().add_child(magia)
	magia.global_position = alvo


func _chao_abaixo(ponto: Vector2) -> Vector2:
	var consulta := PhysicsRayQueryParameters2D.create(ponto, ponto + Vector2(0, 300))
	consulta.exclude = [get_rid(), player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(consulta)
	if hit.is_empty():
		return ponto + Vector2(0, 8)
	return hit["position"]


# ---------------------------------------------------------------
# Dano e morte
# ---------------------------------------------------------------

func levar_dano(quantidade: int, _origem_x = null) -> void:
	if estado == Estado.MORTO:
		return

	vida = max(vida - quantidade, 0)
	_flash = 0.15
	_mostrar_barra = 3.0
	queue_redraw()
	_tocar(som_dano)

	# Levou dano: vira para quem bateu e começa a perseguir
	if player:
		_virar_para(1 if player.global_position.x > global_position.x else -1)

	if vida <= 0:
		_morrer()
		return

	if not furioso and vida * 2 <= vida_maxima:
		furioso = true
		velocidade_perseguir *= 1.4
		sprite.speed_scale = 1.25

	# Durante golpe/magia ele não é interrompido (fica mais difícil)
	if estado in [Estado.PATRULHA, Estado.PARADO, Estado.PERSEGUIR]:
		_mudar(Estado.DANO)
		sprite.play("hurt")


func _morrer() -> void:
	_mudar(Estado.MORTO)
	velocity = Vector2.ZERO
	colisao.set_deferred("disabled", true)
	area_golpe.set_deferred("monitoring", false)
	sprite.speed_scale = 1.0
	sprite.play("death")
	_tocar(som_morte)
	_parar_luta()


func _finalizar_morte() -> void:
	if item_ao_morrer and randf() < chance_item:
		var item := item_ao_morrer.instantiate()
		get_parent().add_child(item)
		item.global_position = global_position
	morreu.emit()
	queue_free()


# ---------------------------------------------------------------
# Visual
# ---------------------------------------------------------------

func _virar_para(dir: int) -> void:
	olhando = dir
	# A folha de sprites olha para a esquerda
	sprite.flip_h = dir == 1
	sprite.position.x = DESLOCAMENTO_X * dir
	if area_golpe:
		area_golpe.scale.x = -dir
	if ray_chao:
		ray_chao.position.x = 22.0 * dir


func _atualizar_flash(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	var base := Color(1.0, 0.55, 0.55) if furioso else Color.WHITE
	sprite.modulate = Color(3, 3, 3) if _flash > 0.0 else base
	if _mostrar_barra > 0.0:
		_mostrar_barra -= delta
		if _mostrar_barra <= 0.0:
			queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint() or _mostrar_barra <= 0.0 or estado == Estado.MORTO:
		return
	var largura := 40.0
	var topo := Vector2(-largura / 2.0, -66.0)
	var p := float(vida) / float(vida_maxima)
	draw_rect(Rect2(topo - Vector2(1, 1), Vector2(largura + 2, 6)), Color.BLACK)
	draw_rect(Rect2(topo, Vector2(largura, 4)), Color(0.25, 0.05, 0.05))
	draw_rect(Rect2(topo, Vector2(largura * p, 4)), Color(0.85, 0.15, 0.85))


# ---------------------------------------------------------------
# Som e música de luta
# ---------------------------------------------------------------

func _tocar(stream: AudioStream) -> void:
	if stream == null or _sfx == null:
		return
	_sfx.stream = stream
	_sfx.pitch_scale = randf_range(0.92, 1.08)
	_sfx.play()


func _atualizar_musica() -> void:
	var lutando := estado in [Estado.PERSEGUIR, Estado.GOLPE, Estado.MAGIA, Estado.DANO]
	if lutando and not _em_luta:
		_em_luta = true
		MusicaCombate.entrar(self, musica_luta, 1)
	elif not lutando and _em_luta and estado != Estado.MORTO:
		_parar_luta()


func _parar_luta() -> void:
	if not _em_luta:
		return
	_em_luta = false
	MusicaCombate.sair(self)


func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		_parar_luta()


func _ve_player() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var dif := player.global_position - global_position
	return dif.length() <= alcance_visao and absf(dif.y) < 120.0


# ---------------------------------------------------------------
# Animações criadas a partir da folha de sprites
# ---------------------------------------------------------------

static func _quadro(col: int, lin: int) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = FOLHA
	t.region = Rect2(Vector2(col, lin) * QUADRO, QUADRO)
	return t


# lista de [coluna, linha]
static func _adicionar(sf: SpriteFrames, nome: String, quadros: Array, fps: float, repetir: bool) -> void:
	sf.add_animation(nome)
	sf.set_animation_speed(nome, fps)
	sf.set_animation_loop(nome, repetir)
	for q in quadros:
		sf.add_frame(nome, _quadro(q[0], q[1]))


static func _linha(lin: int, de: int, ate: int) -> Array:
	var r := []
	for c in range(de, ate + 1):
		r.append([c, lin])
	return r


static func criar_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_adicionar(sf, "idle", _linha(0, 0, 7), 8, true)
	_adicionar(sf, "walk", _linha(1, 0, 7), 10, true)
	_adicionar(sf, "attack", _linha(2, 0, 7) + _linha(3, 0, 1), 10, false)
	_adicionar(sf, "hurt", _linha(3, 2, 4), 10, false)
	_adicionar(sf, "death", _linha(3, 5, 7) + _linha(4, 0, 6), 10, false)
	_adicionar(sf, "cast", _linha(4, 7, 7) + _linha(5, 0, 7), 10, false)
	return sf


static func criar_frames_magia() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_adicionar(sf, "spell", _linha(6, 0, 7) + _linha(7, 0, 7), 12, false)
	return sf
