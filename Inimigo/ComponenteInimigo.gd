class_name ComponenteInimigo
extends Node2D
# Coisas que todo inimigo tem em comum. Adicione com:
#   comp = ComponenteInimigo.criar(self, $AnimatedSprite2D, vida_maxima)
# e chame comp.levou_dano(vida), comp.combate(true/false), comp.morreu().

const SOM_DANO := preload("res://Sons/sfx_ceifador_dano.wav")
const SOM_MORTE := preload("res://Sons/sfx_ceifador_morte.wav")
const POCAO := preload("res://Scenes/Itens/ItemCura.tscn")

var sprite: CanvasItem
var vida_maxima: int = 1
var vida: int = 1
var altura_barra: float = 60.0        # distância da barra acima da origem
var largura_barra: float = 40.0
var musica: AudioStream = null        # null = música de combate padrão
var prioridade_musica: int = 0
var volume_musica: float = 0.0        # ajuste de volume da música de combate (dB)
var sem_musica: bool = false          # true = não troca a música da fase ao lutar
var chance_pocao: float = 0.35
var tom_som: float = 1.0              # tom dos sons (menor = mais grave)
var furioso: bool = false             # deixa o inimigo avermelhado
var cor_forcada: Color = Color(0, 0, 0, 0)   # alfa > 0 = usa esta cor (ex: aviso de ataque)

var _flash: float = 0.0
var _mostrar_barra: float = 0.0
var _em_combate: bool = false
var _sfx: AudioStreamPlayer2D


static func criar(dono: Node2D, spr: CanvasItem, vida_max: int) -> ComponenteInimigo:
	var c := ComponenteInimigo.new()
	c.sprite = spr
	c.vida_maxima = vida_max
	c.vida = vida_max
	c.z_index = 20
	dono.add_child(c)
	return c


# Inimigos no grupo "InimigosEspada" ficam escondidos até o player pegar a espada.
# O Item da espada chama liberar() em todos eles.
static func deve_travar(dono: Node) -> bool:
	return dono.is_in_group("InimigosEspada") and not GameManager.itens_coletados.has("1")


static func travar(dono: CollisionObject2D, colisao: CollisionShape2D) -> void:
	dono.visible = false
	dono.set_physics_process(false)
	colisao.set_deferred("disabled", true)


static func destravar(dono: CollisionObject2D, colisao: CollisionShape2D) -> void:
	dono.visible = true
	dono.set_physics_process(true)
	colisao.set_deferred("disabled", false)


func _ready() -> void:
	_sfx = AudioStreamPlayer2D.new()
	_sfx.bus = &"SFX"
	add_child(_sfx)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	if sprite:
		var base := Color(1.0, 0.5, 0.5) if furioso else Color.WHITE
		if _flash > 0.0:
			sprite.modulate = Color(3, 3, 3)
		elif cor_forcada.a > 0.0:
			sprite.modulate = cor_forcada
		else:
			sprite.modulate = base
	if _mostrar_barra > 0.0:
		_mostrar_barra -= delta
		queue_redraw()


func levou_dano(vida_atual: int) -> void:
	vida = vida_atual
	_flash = 0.12
	_mostrar_barra = 3.0
	tocar(SOM_DANO)
	queue_redraw()


func combate(ligado: bool) -> void:
	if ligado == _em_combate:
		return
	_em_combate = ligado
	if sem_musica:
		return
	if ligado:
		MusicaCombate.entrar(get_parent(), musica, prioridade_musica, volume_musica)
	else:
		MusicaCombate.sair(get_parent())


func morreu(soltar_pocao: bool = true) -> void:
	combate(false)
	_mostrar_barra = 0.0
	queue_redraw()
	tocar(SOM_MORTE)
	if soltar_pocao and randf() < chance_pocao:
		var dono := get_parent() as Node2D
		var item := POCAO.instantiate()
		dono.get_parent().call_deferred("add_child", item)
		item.set_deferred("global_position", global_position)


func tocar(stream: AudioStream, variacao: float = 0.08) -> void:
	if stream == null or _sfx == null:
		return
	_sfx.stream = stream
	_sfx.pitch_scale = tom_som * randf_range(1.0 - variacao, 1.0 + variacao)
	_sfx.play()


func _exit_tree() -> void:
	combate(false)


func _draw() -> void:
	if _mostrar_barra <= 0.0 or vida <= 0:
		return
	var topo := Vector2(-largura_barra / 2.0, -altura_barra)
	var p := clampf(float(vida) / float(vida_maxima), 0.0, 1.0)
	draw_rect(Rect2(topo - Vector2(1, 1), Vector2(largura_barra + 2, 6)), Color.BLACK)
	draw_rect(Rect2(topo, Vector2(largura_barra, 4)), Color(0.25, 0.05, 0.05))
	draw_rect(Rect2(topo, Vector2(largura_barra * p, 4)), Color(0.9, 0.15, 0.2))
