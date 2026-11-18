extends CanvasLayer
# Inventário fixo na parte de baixo da tela (alto contraste).
# Mostra a Espada e o Super Pulo com as imagens dos próprios itens.
# Item ainda não coletado aparece escuro com "?".
# Some enquanto um diálogo está na tela.
# A tecla "inventario" esconde/mostra a barra.

const TAMANHO_SLOT := 56.0

const COR_FUNDO := Color(0.05, 0.05, 0.08, 0.92)
const COR_BORDA := Color(1.0, 0.85, 0.2)          # dourado forte
const COR_BORDA_BLOQ := Color(0.35, 0.35, 0.4)
const COR_TEXTO := Color(1, 1, 1)
const COR_TEXTO_BLOQ := Color(0.55, 0.55, 0.6)

# Imagens dos itens (as mesmas usadas no jogo).
# "recorte" tira a parte transparente em volta da imagem.
var slots_info := [
	{
		"id": "espada",
		"nome": "ESPADA",
		"imagem": preload("res://sprites/espada.png"),
		"recorte": Rect2(2, 6, 10, 43),
	},
	{
		"id": "pulo",
		"nome": "SUPER PULO",
		"imagem": preload("res://sprites/image-Photoroom.png"),
		"recorte": Rect2(48, 30, 61, 37),
	},
	{
		"id": "chave",
		"nome": "CHAVE",
		"imagem": preload("res://Scripts/itens/chave_sprit-removebg-preview.png"),
		"recorte": Rect2(60, 170, 396, 162),
		"suave": true,
	},
]

var _slots: Array[Dictionary] = []
var _barra: PanelContainer
var _escondido_pelo_jogador := false


func _ready() -> void:
	layer = 50
	# Continua rodando com o jogo pausado (o diálogo pausa o jogo)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_criar_interface()
	atualizar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario"):
		_escondido_pelo_jogador = not _escondido_pelo_jogador


func _process(_delta: float) -> void:
	var lendo_texto: bool = DialogManager.is_showing_dialog
	_barra.visible = not lendo_texto and not _escondido_pelo_jogador
	if _barra.visible:
		atualizar()


# ---------------------------------------------------------------
# Montagem da interface
# ---------------------------------------------------------------

func _criar_interface() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_barra = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_FUNDO
	estilo.border_color = COR_BORDA
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	estilo.shadow_color = Color(0, 0, 0, 0.6)
	estilo.shadow_size = 6
	_barra.add_theme_stylebox_override("panel", estilo)

	# Centralizado embaixo
	_barra.anchor_left = 0.5
	_barra.anchor_right = 0.5
	_barra.anchor_top = 1.0
	_barra.anchor_bottom = 1.0
	_barra.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_barra.offset_bottom = -12
	raiz.add_child(_barra)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	_barra.add_child(linha)

	for info in slots_info:
		_slots.append(_criar_slot(linha, info))


func _criar_slot(pai: Control, info: Dictionary) -> Dictionary:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 2)
	pai.add_child(coluna)

	var caixa := Panel.new()
	caixa.custom_minimum_size = Vector2(TAMANHO_SLOT, TAMANHO_SLOT)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.12, 0.12, 0.16)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	caixa.add_theme_stylebox_override("panel", estilo)
	coluna.add_child(caixa)

	var recorte := AtlasTexture.new()
	recorte.atlas = info["imagem"]
	recorte.region = info["recorte"]

	var icone := TextureRect.new()
	icone.texture = recorte
	icone.set_anchors_preset(Control.PRESET_FULL_RECT)
	icone.offset_left = 6
	icone.offset_top = 6
	icone.offset_right = -6
	icone.offset_bottom = -6
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# pixel art nítida; imagens grandes (como a chave) ficam melhores com filtro suave
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if info.get("suave", false) else CanvasItem.TEXTURE_FILTER_NEAREST
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(icone)

	var interrogacao := Label.new()
	interrogacao.text = "?"
	interrogacao.set_anchors_preset(Control.PRESET_FULL_RECT)
	interrogacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interrogacao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_estilo_label(interrogacao, 24)
	caixa.add_child(interrogacao)

	var nome := Label.new()
	nome.text = info["nome"]
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estilo_label(nome, 10)
	coluna.add_child(nome)

	return {
		"id": info["id"],
		"estilo": estilo,
		"icone": icone,
		"interrogacao": interrogacao,
		"nome": nome,
	}


func _estilo_label(label: Label, tamanho: int) -> void:
	label.add_theme_font_size_override("font_size", tamanho)
	label.add_theme_color_override("font_color", COR_TEXTO)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)


# ---------------------------------------------------------------
# Estado
# ---------------------------------------------------------------

func _liberado(id: String) -> bool:
	match id:
		"pulo":
			return GameManager.pode_pulo_duplo
		"espada":
			return GameManager.pode_atacar
		"chave":
			return GameManager.itens_coletados.has("chave")   # pega ao derrotar o chefe
	return false


func atualizar() -> void:
	for s in _slots:
		var liberado := _liberado(s["id"])
		var estilo: StyleBoxFlat = s["estilo"]
		estilo.border_color = COR_BORDA if liberado else COR_BORDA_BLOQ
		# Bloqueado: imagem quase apagada (silhueta) + "?"
		s["icone"].modulate = Color.WHITE if liberado else Color(0.15, 0.15, 0.18, 0.8)
		s["interrogacao"].visible = not liberado
		s["nome"].add_theme_color_override("font_color", COR_TEXTO if liberado else COR_TEXTO_BLOQ)
