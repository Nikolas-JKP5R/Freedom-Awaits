@tool
extends CharacterBody2D
# ===============================================================
# LORDE SOMBRIO (mini-chefe de capa)
# - Começa SENTADO no trono; levanta quando o player chega perto
# - De longe: atira bolas de energia escura
# - De perto: golpe de capa com avanço
# - TELEPORTE: some e aparece atrás do player depois de apanhar
# - Fúria (metade da vida): atira 3 bolas em leque e teleporta mais
# - Barra de vida, música de combate, sempre solta poção
# ===============================================================

signal morreu

enum Estado { SENTADO, LEVANTANDO, ANDAR, ATIRAR, GOLPE, TELEPORTE, MORTO }

const FOLHA_ANDAR := preload("res://sprites/Boss Walking.png")
const FOLHA_ATAQUE := preload("res://sprites/Boss Attack .png")
const FOLHA_TRONO := preload("res://sprites/Boss sitting entrance.png")
const SOM_GOLPE := preload("res://Sons/sfx_ceifador_golpe.wav")
const SOM_MAGIA := preload("res://Sons/sfx_ceifador_magia.wav")

@export_group("Vida")
@export var vida_maxima: int = 30
@export var comeca_sentado: bool = true

@export_group("Movimento")
@export var velocidade: float = 70.0
@export var gravidade: float = 900.0
@export var alcance_acordar: float = 230.0
@export var distancia_ideal: float = 150.0   # gosta de ficar longe e atirar

@export_group("Ataques")
@export var dano_golpe: int = 2
@export var dano_orbe: int = 1
@export var alcance_golpe: float = 60.0
@export var cooldown_ataque: float = 1.8
@export var velocidade_orbe: float = 210.0
@export var golpes_para_teleportar: int = 3

@export_group("Música")
@export var musica_combate: AudioStream = preload("res://Musicas/Koas Wrath.mp3.mpeg.mp3")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area_golpe: Area2D = $AreaGolpe
@onready var colisao: CollisionShape2D = $CollisionShape2D

var estado: Estado = Estado.SENTADO
var vida: int
var olhando: int = -1
var player: Node2D
var furioso := false
var comp: ComponenteInimigo

var _cd := 1.0
var _golpes_levados := 0
var _ja_acertou := false
var _atirou := false
var _avanco := 0.0

# deslocamento de cada animação para alinhar o corpo (olhando para a direita)
var _ajuste := {"andar": Vector2(0, 0), "ataque": Vector2(-7, 0), "trono": Vector2(0, -1), "levantar": Vector2(0, -1)}


func _ready() -> void:
	sprite.sprite_frames = criar_frames()
	_virar(olhando)
	if comeca_sentado:
		sprite.play("trono")
	else:
		sprite.play("andar")
	if Engine.is_editor_hint():
		return

	add_to_group("Inimigo")
	vida = vida_maxima
	estado = Estado.SENTADO if comeca_sentado else Estado.ANDAR
	player = get_tree().get_first_node_in_group("Player")

	comp = ComponenteInimigo.criar(self, sprite, vida_maxima)
	comp.altura_barra = 72.0
	comp.largura_barra = 50.0
	comp.musica = musica_combate
	comp.prioridade_musica = 5
	comp.chance_pocao = 1.0
	comp.tom_som = 0.85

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
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player")
		if player == null:
			return

	_cd = maxf(_cd - delta, 0.0)
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravidade * delta, 600.0)

	var dif := player.global_position - global_position

	match estado:
		Estado.SENTADO:
			velocity.x = 0.0
			if dif.length() < alcance_acordar:
				_levantar()
		Estado.LEVANTANDO, Estado.TELEPORTE:
			velocity.x = 0.0
		Estado.ANDAR:
			_andar(dif)
		Estado.ATIRAR:
			velocity.x = 0.0
		Estado.GOLPE:
			velocity.x = olhando * _avanco
			_avanco = move_toward(_avanco, 0.0, 500.0 * delta)

	move_and_slide()


func _levantar() -> void:
	estado = Estado.LEVANTANDO
	_virar(1 if player.global_position.x > global_position.x else -1)
	sprite.play("levantar")
	comp.combate(true)
	comp.tocar(SOM_MAGIA)


func _andar(dif: Vector2) -> void:
	_virar(1 if dif.x > 0.0 else -1)
	var dist := absf(dif.x)

	if _cd <= 0.0:
		if dist <= alcance_golpe and absf(dif.y) < 50.0:
			_comecar_golpe()
			return
		if absf(dif.y) < 100.0:
			_comecar_tiro()
			return

	# Mantém uma distância média: se aproxima se longe, recua se perto demais
	var alvo := 0.0
	if dist > distancia_ideal + 40.0:
		alvo = olhando * velocidade
	elif dist < alcance_golpe * 0.8 and _cd > 0.4:
		alvo = -olhando * velocidade * 0.7
	if alvo != 0.0 and not _chao_a_frente(signf(alvo)):
		alvo = 0.0
	velocity.x = alvo
	sprite.play("andar")
	sprite.speed_scale = 1.0 if alvo != 0.0 else 0.0
	if alvo == 0.0:
		sprite.frame = 0


func _chao_a_frente(dir: float) -> bool:
	var ini := global_position + Vector2(dir * 18.0, -4.0)
	var consulta := PhysicsRayQueryParameters2D.create(ini, ini + Vector2(0, 30))
	consulta.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()


func _comecar_golpe() -> void:
	estado = Estado.GOLPE
	_ja_acertou = false
	_avanco = 200.0
	sprite.speed_scale = 1.3 if furioso else 1.0
	sprite.play("ataque")


func _comecar_tiro() -> void:
	estado = Estado.ATIRAR
	_atirou = false
	sprite.speed_scale = 1.3 if furioso else 1.0
	sprite.play("ataque")


func _ao_mudar_quadro() -> void:
	if estado == Estado.GOLPE:
		if sprite.frame == 1:
			comp.tocar(SOM_GOLPE)
		if sprite.frame >= 2 and sprite.frame <= 4 and not _ja_acertou:
			for corpo in area_golpe.get_overlapping_bodies():
				if corpo.is_in_group("Player") and corpo.has_method("levar_dano"):
					corpo.levar_dano(dano_golpe, global_position.x)
					_ja_acertou = true
	elif estado == Estado.ATIRAR and sprite.frame == 3 and not _atirou:
		_atirou = true
		_atirar()


func _atirar() -> void:
	comp.tocar(SOM_MAGIA, 0.15)
	var origem := global_position + Vector2(olhando * 40.0, -50.0)
	var alvo := player.global_position + Vector2(0, -6)
	var dir_base := (alvo - origem).normalized()
	# Não atira para trás
	if signf(dir_base.x) != olhando:
		dir_base = Vector2(olhando, 0)
	var angulos := [0.0]
	if furioso:
		angulos = [-0.28, 0.0, 0.28]
	for a in angulos:
		var orbe := OrbeSombrio.new()
		orbe.direcao = dir_base.rotated(a)
		orbe.velocidade = velocidade_orbe
		orbe.dano = dano_orbe
		get_parent().add_child(orbe)
		orbe.global_position = origem


func _ao_terminar_animacao() -> void:
	match estado:
		Estado.LEVANTANDO:
			estado = Estado.ANDAR
			_cd = 0.6
		Estado.GOLPE, Estado.ATIRAR:
			estado = Estado.ANDAR
			sprite.speed_scale = 1.0
			_cd = cooldown_ataque * (0.6 if furioso else 1.0)


# ---------------------------------------------------------------
# Teleporte
# ---------------------------------------------------------------

func _teleportar() -> void:
	estado = Estado.TELEPORTE
	_golpes_levados = 0
	comp.tocar(SOM_MAGIA, 0.0)
	var t := create_tween()
	t.tween_property(sprite, "self_modulate:a", 0.0, 0.25)
	t.tween_callback(_mover_para_tras_do_player)
	t.tween_property(sprite, "self_modulate:a", 1.0, 0.25)
	t.tween_callback(func():
		if estado == Estado.TELEPORTE:
			estado = Estado.ANDAR
			_virar(1 if player.global_position.x > global_position.x else -1)
			_cd = 0.0)


func _mover_para_tras_do_player() -> void:
	if player == null or not is_instance_valid(player):
		return
	# Tenta aparecer atrás de onde o player está olhando, senão do outro lado
	var lados := [1.0, -1.0]
	if player.has_node("AnimatedSprite2D") and player.get_node("AnimatedSprite2D").flip_h:
		lados = [1.0, -1.0]
	else:
		lados = [-1.0, 1.0]
	for lado in lados:
		var x: float = player.global_position.x + lado * 70.0
		var ini := Vector2(x, player.global_position.y - 30.0)
		var consulta := PhysicsRayQueryParameters2D.create(ini, ini + Vector2(0, 120))
		consulta.exclude = [get_rid(), player.get_rid()]
		var hit := get_world_2d().direct_space_state.intersect_ray(consulta)
		if not hit.is_empty():
			global_position = hit["position"] + Vector2(0, -1)
			velocity = Vector2.ZERO
			return


# ---------------------------------------------------------------
# Dano e morte
# ---------------------------------------------------------------

func levar_dano(quantidade: int, _origem_x = null) -> void:
	if estado == Estado.MORTO or estado == Estado.TELEPORTE:
		return
	vida = max(vida - quantidade, 0)
	comp.levou_dano(vida)

	if vida <= 0:
		_morrer()
		return

	if estado == Estado.SENTADO:
		_levantar()
		return

	if not furioso and vida * 2 <= vida_maxima:
		furioso = true
		comp.furioso = true
		velocidade *= 1.3
		golpes_para_teleportar = max(1, golpes_para_teleportar - 1)

	_golpes_levados += 1
	if _golpes_levados >= golpes_para_teleportar and estado in [Estado.ANDAR, Estado.ATIRAR]:
		_teleportar()


func _morrer() -> void:
	estado = Estado.MORTO
	velocity = Vector2.ZERO
	colisao.set_deferred("disabled", true)
	area_golpe.set_deferred("monitoring", false)
	comp.morreu()
	sprite.speed_scale = 0.0
	var t := create_tween()
	t.tween_property(sprite, "self_modulate", Color(2.5, 1.0, 2.5, 1.0), 0.15)
	t.tween_property(sprite, "self_modulate:a", 0.0, 0.9)
	t.parallel().tween_property(sprite, "scale", sprite.scale * Vector2(1.4, 0.2), 0.9)
	t.tween_callback(func():
		morreu.emit()
		queue_free())


# ---------------------------------------------------------------
# Visual
# ---------------------------------------------------------------

func _virar(dir: int) -> void:
	olhando = dir
	sprite.flip_h = dir == -1   # a folha olha para a direita
	if area_golpe:
		area_golpe.scale.x = dir
	_aplicar_ajuste()


func _aplicar_ajuste() -> void:
	var a: Vector2 = _ajuste.get(String(sprite.animation), Vector2.ZERO)
	sprite.offset = Vector2(a.x * olhando, a.y)


func _process(_delta: float) -> void:
	if sprite:
		_aplicar_ajuste()


# ---------------------------------------------------------------
# Animações
# ---------------------------------------------------------------

static func _add(sf: SpriteFrames, nome: String, folha: Texture2D, largura: int, altura: int, quadros: Array, fps: float, repetir: bool) -> void:
	sf.add_animation(nome)
	sf.set_animation_speed(nome, fps)
	sf.set_animation_loop(nome, repetir)
	for i in quadros:
		var t := AtlasTexture.new()
		t.atlas = folha
		t.region = Rect2(i * largura, 0, largura, altura)
		sf.add_frame(nome, t)


static func criar_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add(sf, "andar", FOLHA_ANDAR, 64, 64, range(16), 14, true)
	_add(sf, "ataque", FOLHA_ATAQUE, 66, 64, range(10), 12, false)
	_add(sf, "trono", FOLHA_TRONO, 46, 65, [9], 1, true)
	_add(sf, "levantar", FOLHA_TRONO, 46, 65, [9, 8, 7, 6, 5, 4, 3, 2, 1, 0], 8, false)
	return sf
