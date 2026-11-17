extends CanvasLayer
# ===============================================================
# MAPA (tecla M)
# - Na primeira vez que abre numa fase, "fotografa" a fase inteira
#   (só tiles e decoração, sem inimigos/efeitos) e guarda a imagem.
# - Mostra o mapa em tela cheia com o boneco piscando onde ele está.
# - Zoom: roda do mouse ou + / -   |   Mover: setas/WASD/analógico ou arrastar
# - Fecha com M ou ESC. O jogo fica pausado com o mapa aberto.
# ===============================================================

const CAMADA_FOTO := 1 << 19    # camada 20: para onde vão player/inimigos durante a foto
const TAMANHO_MAX := 8192        # largura/altura máxima da foto
const ESCALA_FOTO := 0.5         # foto em metade do tamanho real (boa qualidade)

static var _cache := {}          # cena -> {textura, limites}

var _raiz: Control
var _area: Control
var _imagem: TextureRect
var _marcador: Control
var _aviso: Label
var _info: Label
var _limites := Rect2()
var _zoom := 1.0
var _zoom_min := 0.1
var _arrastando := false
var _aberto := false
var _t := 0.0


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()
	_raiz.visible = false


# ---------------------------------------------------------------
# Interface
# ---------------------------------------------------------------

func _construir() -> void:
	_raiz = Control.new()
	_raiz.theme = UiTema.tema()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)
	_raiz.add_child(UiTema.fundo_escuro(0.85))

	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 40)
	_raiz.add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	coluna.add_child(UiTema.titulo("MAPA", 30))

	var moldura := PanelContainer.new()
	moldura.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(moldura)

	_area = Control.new()
	_area.clip_contents = true
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_area.gui_input.connect(_ao_mexer_no_mapa)
	moldura.add_child(_area)

	_imagem = TextureRect.new()
	_imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagem.stretch_mode = TextureRect.STRETCH_SCALE
	_imagem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_imagem.modulate = Color(1.45, 1.45, 1.45)   # clareia: a arte fica escura quando reduzida
	_imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_imagem)

	_marcador = Control.new()
	_marcador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marcador.draw.connect(_desenhar_marcador)
	_area.add_child(_marcador)

	_aviso = UiTema.texto("Gerando mapa...", 22, UiTema.COR_TITULO)
	_aviso.set_anchors_preset(Control.PRESET_CENTER)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.grow_vertical = Control.GROW_DIRECTION_BOTH
	_area.add_child(_aviso)

	_info = UiTema.texto("M / ESC: fechar     Roda do mouse ou + / -: zoom     Setas ou arrastar: mover     Espaço: centralizar em você", 14, UiTema.COR_TEXTO_SUAVE)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(_info)


# ---------------------------------------------------------------
# Abrir / fechar
# ---------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mapa"):
		if _aberto:
			_fechar()
		elif _pode_abrir():
			_abrir()
		get_viewport().set_input_as_handled()
	elif _aberto and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausar")):
		_fechar()
		get_viewport().set_input_as_handled()
	elif _aberto and event.is_action_pressed("pulo"):
		_centralizar_no_player()
		get_viewport().set_input_as_handled()
	elif _aberto and event is InputEventKey and event.pressed:
		if event.physical_keycode in [KEY_EQUAL, KEY_KP_ADD]:
			_mudar_zoom(1.25, _area.size / 2.0)
		elif event.physical_keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_mudar_zoom(0.8, _area.size / 2.0)


func _pode_abrir() -> bool:
	if get_tree().paused:
		return false   # pausa, diálogo ou tela de morte abertos
	return get_tree().current_scene != null


func _abrir() -> void:
	_aberto = true
	get_tree().paused = true
	_raiz.visible = true
	Som.clique()
	var cena := get_tree().current_scene.scene_file_path
	if _cache.has(cena):
		_mostrar(_cache[cena])
	else:
		_imagem.visible = false
		_marcador.visible = false
		_aviso.visible = true
		var dados = await _fotografar_fase()
		if dados == null:
			_aviso.text = "Não foi possível gerar o mapa."
			return
		_cache[cena] = dados
		if _aberto:
			_mostrar(dados)


func _fechar() -> void:
	_aberto = false
	_raiz.visible = false
	get_tree().paused = false
	Som.clique()


func _mostrar(dados: Dictionary) -> void:
	_aviso.visible = false
	_imagem.texture = dados["textura"]
	_imagem.visible = true
	_marcador.visible = true
	_limites = dados["limites"]
	await get_tree().process_frame   # espera a área ter tamanho
	# Zoom inicial: o mapa ocupa a altura da área (ou a largura, o que couber)
	var caber := minf(_area.size.x / _limites.size.x, _area.size.y / _limites.size.y)
	_zoom_min = caber
	_zoom = clampf(_area.size.y / _limites.size.y, caber, 2.0)
	_aplicar_zoom()
	_centralizar_no_player()


# ---------------------------------------------------------------
# Foto da fase
# ---------------------------------------------------------------

func _fotografar_fase():
	var cena := get_tree().current_scene
	var limites := _calcular_limites(cena)
	if limites.size == Vector2.ZERO:
		return null

	var escala := ESCALA_FOTO
	escala = minf(escala, TAMANHO_MAX / limites.size.x)
	escala = minf(escala, TAMANHO_MAX / limites.size.y)
	var tamanho := Vector2i(ceili(limites.size.x * escala), ceili(limites.size.y * escala))

	# A foto desenha só a camada 1. Player, inimigos, itens e partículas saem
	# da camada 1 por um instante (continuam aparecendo na tela normal do jogo).
	var tirados := {}
	for item in cena.find_children("*", "CanvasItem", true, false):
		if item.get_canvas_layer_node() != null:
			continue   # está numa camada de tela (HUD, fundo), não no mundo
		if _eh_personagem(item) or item is CPUParticles2D or item is GPUParticles2D:
			tirados[item] = item.visibility_layer
			item.visibility_layer = (item.visibility_layer & ~1) | CAMADA_FOTO

	var vp := SubViewport.new()
	vp.size = tamanho
	vp.world_2d = get_viewport().world_2d
	vp.canvas_cull_mask = 1
	vp.transparent_bg = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera2D.new()
	cam.position = limites.get_center()
	cam.zoom = Vector2(escala, escala)
	vp.add_child(cam)
	add_child(vp)
	cam.make_current()

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	for item in tirados:
		if is_instance_valid(item):
			item.visibility_layer = tirados[item]

	img.generate_mipmaps()
	return {"textura": ImageTexture.create_from_image(img), "limites": limites}


func _eh_personagem(no: Node) -> bool:
	var n := no
	while n and n != get_tree().current_scene:
		if n.is_in_group("Player") or n.is_in_group("Inimigo") or n is CharacterBody2D:
			return true
		if n is Area2D:
			return true   # itens, portais e gatilhos ficam de fora
		n = n.get_parent()
	return false


func _calcular_limites(cena: Node) -> Rect2:
	var limites := Rect2()
	var achou := false
	for tm in cena.find_children("*", "TileMapLayer", true, false):
		var usado: Rect2i = tm.get_used_rect()
		if usado.size == Vector2i.ZERO or tm.tile_set == null:
			continue
		var meio := Vector2(tm.tile_set.tile_size) / 2.0
		var a: Vector2 = tm.to_global(tm.map_to_local(usado.position) - meio)
		var b: Vector2 = tm.to_global(tm.map_to_local(usado.end) - meio)
		var r := Rect2(a, Vector2.ZERO).expand(b)
		limites = r if not achou else limites.merge(r)
		achou = true
	return limites.grow(32) if achou else Rect2()


# ---------------------------------------------------------------
# Zoom, mover e marcador
# ---------------------------------------------------------------

func _process(delta: float) -> void:
	if not _aberto or not _imagem.visible:
		return
	_t += delta
	var mover := Input.get_vector("esquerda", "direita", "subir", "descer")
	if mover != Vector2.ZERO:
		_imagem.position -= mover * 600.0 * delta
		_prender()
	_atualizar_marcador()


func _ao_mexer_no_mapa(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_mudar_zoom(1.15, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_mudar_zoom(1.0 / 1.15, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_arrastando = event.pressed
	elif event is InputEventMouseMotion and _arrastando:
		_imagem.position += event.relative
		_prender()


func _mudar_zoom(fator: float, ponto: Vector2) -> void:
	if not _imagem.visible:
		return
	var antes := (ponto - _imagem.position) / _zoom   # ponto do mapa sob o mouse
	_zoom = clampf(_zoom * fator, _zoom_min, 2.0)
	_aplicar_zoom()
	_imagem.position = ponto - antes * _zoom
	_prender()


func _aplicar_zoom() -> void:
	_imagem.size = _limites.size * _zoom


func _prender() -> void:
	# Não deixa o mapa sair da área (centraliza se for menor que ela)
	var tam := _imagem.size
	var area := _area.size
	var pos := _imagem.position
	pos.x = (area.x - tam.x) / 2.0 if tam.x <= area.x else clampf(pos.x, area.x - tam.x, 0.0)
	pos.y = (area.y - tam.y) / 2.0 if tam.y <= area.y else clampf(pos.y, area.y - tam.y, 0.0)
	_imagem.position = pos


func _posicao_player_no_mapa() -> Vector2:
	var p := get_tree().get_first_node_in_group("Player") as Node2D
	if p == null:
		return Vector2(-1000, -1000)
	return _imagem.position + (p.global_position - _limites.position) * _zoom


func _centralizar_no_player() -> void:
	var p := get_tree().get_first_node_in_group("Player") as Node2D
	if p == null:
		return
	_imagem.position = _area.size / 2.0 - (p.global_position - _limites.position) * _zoom
	_prender()


func _atualizar_marcador() -> void:
	_marcador.position = _posicao_player_no_mapa()
	_marcador.queue_redraw()


func _desenhar_marcador() -> void:
	var pulso := 1.0 + 0.25 * sin(_t * 8.0)
	_marcador.draw_circle(Vector2.ZERO, 14.0 * pulso, Color(1.0, 0.85, 0.2, 0.25))
	_marcador.draw_circle(Vector2.ZERO, 7.0, Color.BLACK)
	_marcador.draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.85, 0.2))
	# setinha apontando para o boneco
	var seta := PackedVector2Array([Vector2(0, -12), Vector2(-7, -24), Vector2(7, -24)])
	_marcador.draw_colored_polygon(seta, Color(1.0, 0.85, 0.2))
	_marcador.draw_polyline(PackedVector2Array([seta[0], seta[1], seta[2], seta[0]]), Color.BLACK, 1.5)
	var nome := "VOCÊ"
	var fonte := ThemeDB.fallback_font
	var largura := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	_marcador.draw_string_outline(fonte, Vector2(-largura / 2.0, -28), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
	_marcador.draw_string(fonte, Vector2(-largura / 2.0, -28), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.4))
