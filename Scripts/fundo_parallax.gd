extends CanvasLayer
# Fundo com parallax (usado na cena principal):
#   céu com lua (quase parado) > mausoléus (devagar) > arbustos (mais rápido)
# Fica atrás da fase (camada -10) e rola conforme a câmera anda.
# Cada camada se repete na horizontal e fica encostada embaixo da tela.

const CEU := preload("res://Sprits jogo/Background_0.png")
const MAUSOLEUS := preload("res://sprites/Background_1.png")
const ARBUSTO_1 := preload("res://Sprits jogo/Grass_background_1.png")
const ARBUSTO_2 := preload("res://Sprits jogo/Grass_background_2.png")

@export var velocidade_ceu: float = 0.03
@export var velocidade_mausoleus: float = 0.12
@export var velocidade_arbustos: float = 0.3
@export var escurecer: Color = Color(0.8, 0.8, 0.9)   # fundo um pouco mais escuro que a fase

var _camadas: Array = []   # [{no, largura, velocidade}]


func _ready() -> void:
	layer = -10
	var tela := get_viewport().get_visible_rect().size
	# Céu: cobre a tela inteira
	_criar([CEU], tela.y * 1.05 / CEU.get_height(), velocidade_ceu, tela, 0.0)
	# Mausoléus: ocupam a parte de baixo
	_criar([MAUSOLEUS], tela.y * 0.9 / MAUSOLEUS.get_height(), velocidade_mausoleus, tela, 1.0)
	# Arbustos e túmulos: bem embaixo, na frente
	_criar([ARBUSTO_1, ARBUSTO_2], tela.y * 0.75 / ARBUSTO_1.get_height(), velocidade_arbustos, tela, 1.0)


# alinhar_baixo: 0 = topo da tela, 1 = encostado embaixo
func _criar(imagens: Array, escala: float, velocidade: float, tela: Vector2, alinhar_baixo: float) -> void:
	var grupo := Node2D.new()
	add_child(grupo)
	var largura := 0.0
	var altura := 0.0
	for img: Texture2D in imagens:
		largura += img.get_width() * escala
		altura = maxf(altura, img.get_height() * escala)
	# Cópias suficientes para cobrir a tela mesmo rolando
	var copias := int(ceil(tela.x / largura)) + 2
	for c in copias:
		var x := c * largura
		for img: Texture2D in imagens:
			var s := Sprite2D.new()
			s.texture = img
			s.centered = false
			s.scale = Vector2(escala, escala)
			s.position = Vector2(x, (tela.y - img.get_height() * escala) * alinhar_baixo)
			s.modulate = escurecer
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			grupo.add_child(s)
			x += img.get_width() * escala
	_camadas.append({"no": grupo, "largura": largura, "velocidade": velocidade})


func _process(_delta: float) -> void:
	# Posição da câmera no mundo -> deslocamento de cada camada
	var vp := get_viewport()
	var transformacao := vp.get_canvas_transform()
	var camera_x := -transformacao.origin.x   # já em pixels de tela (inclui o zoom)
	for c in _camadas:
		var desloc := fposmod(camera_x * c["velocidade"], c["largura"])
		c["no"].position.x = -desloc
