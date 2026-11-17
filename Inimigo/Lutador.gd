@tool
extends CharacterBody2D
# ===============================================================
# LUTADOR (artista marcial de vermelho)
# - Rápido: patrulha e corre atrás do player
# - Soco quando está perto
# - VOADORA: agacha (aviso) e pula com um chute voador
# - GANCHO: se o player está em cima dele, pula com um soco para cima
# - Barra de vida, música de combate, pode soltar poção
# ===============================================================

signal morreu

enum Estado { PATRULHA, PERSEGUIR, SOCO, AGACHAR, VOADORA, GANCHO, RECUPERAR, MORTO }

const F_PARADO := preload("res://sprites/Stand Black man real.png")
const F_ANDAR := preload("res://sprites/Walk Black man  real.png")
const F_SOCO := preload("res://sprites/Black man atack.png")
const F_PULO := preload("res://sprites/Black man super jump.png")
const SOM_GOLPE := preload("res://Sons/sfx_ceifador_golpe.wav")
const SOM_PULO := preload("res://Sons/sfx_pulo.wav")

@export_group("Vida")
@export var vida_maxima: int = 8

@export_group("Movimento")
@export var velocidade_patrulha: float = 60.0
@export var velocidade_correr: float = 135.0
@export var gravidade: float = 900.0
@export var alcance_visao: float = 240.0

@export_group("Ataques")
@export var dano: int = 1
@export var alcance_soco: float = 34.0
@export var cooldown_soco: float = 0.8
@export var cooldown_pulo: float = 2.8
@export var forca_voadora: Vector2 = Vector2(270, -290)
@export var forca_gancho: float = -400.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area_golpe: Area2D = $AreaGolpe
@onready var ray_chao: RayCast2D = $RayChao
@onready var colisao: CollisionShape2D = $CollisionShape2D

var estado: Estado = Estado.PATRULHA
var vida: int
var olhando := 1
var player: Node2D
var comp: ComponenteInimigo

var _cd_soco := 0.0
var _cd_pulo := 1.5
var _timer := 0.0
var _ja_acertou := false
var _saiu_do_chao := false

# Recortes de cada quadro: [x, largura]. O corpo fica a 20px da esquerda do recorte.
const RECORTE_PARADO := [[0, 40], [33, 40], [70, 40], [105, 40]]
const RECORTE_ANDAR := [[4, 40], [59, 40], [113, 40], [170, 40], [228, 40], [280, 40], [333, 40], [391, 40]]
const RECORTE_SOCO := [[11, 52], [58, 52], [124, 52], [189, 52], [251, 52], [316, 52], [380, 52], [460, 52]]
const RECORTE_PULO := [[0, 32], [21, 32], [48, 32], [79, 32], [108, 34], [137, 39]]

var _ajuste := {"parado": Vector2(0, 0), "andar": Vector2(0, 0), "soco": Vector2(6, 0),
	"agachar": Vector2(0, -6), "voadora": Vector2(0, -6), "gancho": Vector2(2, -6)}


func _ready() -> void:
	sprite.sprite_frames = criar_frames()
	sprite.play("parado")
	_virar(olhando)
	if Engine.is_editor_hint():
		return
	add_to_group("Inimigo")
	vida = vida_maxima
	player = get_tree().get_first_node_in_group("Player")

	comp = ComponenteInimigo.criar(self, sprite, vida_maxima)
	comp.altura_barra = 52.0
	comp.largura_barra = 30.0
	comp.tom_som = 1.2
	comp.chance_pocao = 0.3

	sprite.frame_changed.connect(_ao_mudar_quadro)
	sprite.animation_finished.connect(_ao_terminar_animacao)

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

	_cd_soco = maxf(_cd_soco - delta, 0.0)
	_cd_pulo = maxf(_cd_pulo - delta, 0.0)
	_timer -= delta
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravidade * delta, 650.0)

	match estado:
		Estado.PATRULHA:
			_patrulhar()
		Estado.PERSEGUIR:
			_perseguir()
		Estado.SOCO:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		Estado.AGACHAR:
			velocity.x = 0.0
			if _timer <= 0.0:
				_pular_voadora()
		Estado.VOADORA, Estado.GANCHO:
			_no_ar()
		Estado.RECUPERAR:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _timer <= 0.0:
				estado = Estado.PERSEGUIR

	move_and_slide()
	_aplicar_ajuste()


func _ve_player() -> bool:
	if player == null:
		return false
	var d := player.global_position - global_position
	return absf(d.x) < alcance_visao and absf(d.y) < 110.0


func _patrulhar() -> void:
	if _ve_player():
		estado = Estado.PERSEGUIR
		comp.combate(true)
		return
	if is_on_floor() and (not ray_chao.is_colliding() or is_on_wall()):
		_virar(-olhando)
	velocity.x = olhando * velocidade_patrulha
	sprite.play("andar")


func _perseguir() -> void:
	if player == null:
		estado = Estado.PATRULHA
		return
	var d := player.global_position - global_position
	if absf(d.x) > alcance_visao * 1.8 or absf(d.y) > 220.0:
		estado = Estado.PATRULHA
		comp.combate(false)
		return

	_virar(1 if d.x > 0.0 else -1)

	if not is_on_floor():
		return

	# Player em cima: gancho
	if d.y < -45.0 and absf(d.x) < 45.0 and _cd_pulo <= 0.0:
		_gancho()
		return
	# Perto: soco
	if absf(d.x) <= alcance_soco and absf(d.y) < 35.0:
		if _cd_soco <= 0.0:
			_soco()
		else:
			velocity.x = 0.0
			sprite.play("parado")
		return
	# Distância média: voadora
	if absf(d.x) > 90.0 and absf(d.x) < 230.0 and absf(d.y) < 80.0 and _cd_pulo <= 0.0:
		_agachar()
		return

	if not ray_chao.is_colliding():
		velocity.x = 0.0
		sprite.play("parado")
		return
	velocity.x = olhando * velocidade_correr
	sprite.play("andar")


func _soco() -> void:
	estado = Estado.SOCO
	_ja_acertou = false
	velocity.x = olhando * 60.0
	sprite.play("soco")


func _agachar() -> void:
	estado = Estado.AGACHAR
	_timer = 0.3
	velocity.x = 0.0
	sprite.play("agachar")


func _pular_voadora() -> void:
	estado = Estado.VOADORA
	_ja_acertou = false
	_saiu_do_chao = false
	velocity = Vector2(olhando * forca_voadora.x, forca_voadora.y)
	sprite.play("voadora")
	comp.tocar(SOM_PULO)


func _gancho() -> void:
	estado = Estado.GANCHO
	_ja_acertou = false
	_saiu_do_chao = false
	velocity = Vector2(0.0, forca_gancho)
	sprite.play("gancho")
	comp.tocar(SOM_GOLPE)


func _no_ar() -> void:
	if not is_on_floor():
		_saiu_do_chao = true
	if not _ja_acertou:
		_acertar()
	if _saiu_do_chao and is_on_floor():
		_cd_pulo = cooldown_pulo
		estado = Estado.RECUPERAR
		_timer = 0.35
		sprite.play("parado")


func _acertar() -> void:
	for corpo in area_golpe.get_overlapping_bodies():
		if corpo.is_in_group("Player") and corpo.has_method("levar_dano"):
			corpo.levar_dano(dano, global_position.x)
			_ja_acertou = true
			return


func _ao_mudar_quadro() -> void:
	if estado == Estado.SOCO:
		if sprite.frame == 2:
			comp.tocar(SOM_GOLPE, 0.15)
		if sprite.frame >= 3 and sprite.frame <= 6 and not _ja_acertou:
			_acertar()


func _ao_terminar_animacao() -> void:
	if estado == Estado.SOCO:
		_cd_soco = cooldown_soco
		estado = Estado.PERSEGUIR


func levar_dano(quantidade: int, _origem_x = null) -> void:
	if estado == Estado.MORTO:
		return
	vida = max(vida - quantidade, 0)
	comp.levou_dano(vida)
	if vida <= 0:
		_morrer()
		return
	if estado == Estado.PATRULHA:
		estado = Estado.PERSEGUIR
		comp.combate(true)
	# leve recuo
	if player and is_on_floor() and estado in [Estado.PERSEGUIR, Estado.RECUPERAR]:
		velocity.x = -signf(player.global_position.x - global_position.x) * 120.0
		estado = Estado.RECUPERAR
		_timer = 0.2


func _morrer() -> void:
	estado = Estado.MORTO
	velocity = Vector2.ZERO
	colisao.set_deferred("disabled", true)
	area_golpe.set_deferred("monitoring", false)
	comp.morreu()
	sprite.play("agachar")
	var t := create_tween()
	t.tween_property(sprite, "self_modulate:a", 0.0, 0.6)
	t.parallel().tween_property(sprite, "position:y", sprite.position.y + 6.0, 0.6)
	t.tween_callback(func():
		morreu.emit()
		queue_free())


func _virar(dir: int) -> void:
	olhando = dir
	sprite.flip_h = dir == -1   # a folha olha para a direita
	if area_golpe:
		area_golpe.scale.x = dir
	if ray_chao:
		ray_chao.position.x = 14.0 * dir
	_aplicar_ajuste()


func _aplicar_ajuste() -> void:
	var a: Vector2 = _ajuste.get(String(sprite.animation), Vector2.ZERO)
	sprite.offset = Vector2(a.x * olhando, a.y)


static func _add(sf: SpriteFrames, nome: String, folha: Texture2D, altura: int, recortes: Array, fps: float, repetir: bool) -> void:
	sf.add_animation(nome)
	sf.set_animation_speed(nome, fps)
	sf.set_animation_loop(nome, repetir)
	for r in recortes:
		var t := AtlasTexture.new()
		t.atlas = folha
		t.region = Rect2(r[0], 0, r[1], altura)
		sf.add_frame(nome, t)


static func criar_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	_add(sf, "parado", F_PARADO, 64, RECORTE_PARADO, 6, true)
	_add(sf, "andar", F_ANDAR, 64, RECORTE_ANDAR, 14, true)
	_add(sf, "soco", F_SOCO, 64, RECORTE_SOCO, 16, false)
	_add(sf, "agachar", F_PULO, 66, [RECORTE_PULO[3]], 1, true)
	_add(sf, "voadora", F_PULO, 66, [RECORTE_PULO[4], RECORTE_PULO[5]], 8, false)
	_add(sf, "gancho", F_PULO, 66, [RECORTE_PULO[0], RECORTE_PULO[1], RECORTE_PULO[2]], 10, false)
	return sf
