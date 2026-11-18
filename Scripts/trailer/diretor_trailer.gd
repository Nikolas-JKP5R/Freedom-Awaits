extends Node
# ===============================================================
# DIRETOR DO TRAILER
# Controla o jogo sozinho (anda, pula, ataca, troca de fase) e mostra
# os textos na tela. O Godot grava tudo com o "Movie Maker":
#
#   Godot.exe --path . --write-movie Trailer/trailer.avi --fixed-fps 30 --resolution 1280x720 res://Scenes/Trailer/GravarTrailer.tscn
#
# Para mudar o trailer, edite a função _rodar() abaixo.
# ===============================================================

const MUSICA := preload("res://Musicas/Koas Wrath.mp3.mpeg.mp3")
const COR_TITULO := Color(1.0, 0.82, 0.3)

var _camada: CanvasLayer
var _tela: Control
var _preto: ColorRect
var _titulo: Label
var _texto: Label
var _legenda: Label
var _legenda_sub: Label
var _musica: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar_tela()
	# Opcional: "-- --prints=PASTA" salva um print a cada 2s (para conferir o trailer)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--prints="):
			_tirar_prints(arg.substr(9))
	_rodar()


func _tirar_prints(pasta: String) -> void:
	var n := 0
	while is_inside_tree():
		await _esperar(2.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/trailer_%02d.png" % [pasta, n])
		n += 1


func _process(_delta: float) -> void:
	# O herói não morre durante o trailer
	GameManager.vida_atual = GameManager.vida_max


# ---------------------------------------------------------------
# Roteiro
# ---------------------------------------------------------------

func _rodar() -> void:
	_preparar_jogo()
	_musica.play()

	# --- Abertura com a história ---
	await _cartela("SAINT-DOMINGUE, 1791", "", 3.2)
	await _cartela("", "Meio milhão de pessoas viviam escravizadas\nna colônia mais rica do mundo.", 3.6)
	await _cartela("", "Até que, numa noite em Bois Caïman,\num povo inteiro jurou lutar pela liberdade.", 3.8)

	# --- Kervens correndo pela floresta ---
	await _ir_para("res://Scenes/fases/Cena2.tscn")
	_teleportar(Vector2(-310, 930))
	_mostrar_legenda("KERVENS", "Ele fugiu das correntes.")
	_clarear(0.8)
	_andar(1)
	await _esperar(0.7)
	await _pular()
	await _esperar(0.8)
	_parar()   # para antes do buraco (x ~ 250)
	await _esperar(0.8)
	await _esperar(0.4)
	await _escurecer(0.4)
	_esconder_legenda()

	# --- Ceifador (trazido para o chão largo do começo da fase) ---
	await _luta("Ceifador", Vector2(-110, -10), "ENFRENTE", "os monstros da opressão", 4.2, Vector2(80, 948))
	# --- Lutador ---
	await _luta("Lutador", Vector2(-90, -10), "", "Cada inimigo luta de um jeito", 3.6, Vector2(80, 948))
	# --- Lorde Sombrio (no lugar dele, perto do trono) ---
	await _luta("LordeSombrio", Vector2(-170, -10), "O LORDE SOMBRIO", "desperta do seu trono", 5.0)

	await _cartela("1802", "Napoleão envia seu exército\npara trazer a escravidão de volta.", 3.6)

	# --- Batalha final ---
	await _ir_para("res://Scenes/fases/salaboss.tscn")
	var boss := get_tree().current_scene.get_node_or_null("Boss")
	if boss:
		_teleportar(boss._centro() + Vector2(-240, 0))
	_mostrar_legenda("A BATALHA FINAL", "pela liberdade de uma nação")
	_clarear(0.6)
	await _combater(boss, 6.5)
	await _escurecer(0.5)
	_esconder_legenda()

	# --- Final ---
	await _cartela("", "1º de janeiro de 1804.\nNasce o Haiti, a primeira nação livre\nfundada por pessoas que se libertaram da escravidão.", 4.5)
	await _final()
	get_tree().quit()


# ---------------------------------------------------------------
# Cenas de luta
# ---------------------------------------------------------------

# lugar: se informado, leva o inimigo até lá antes da luta (para ele aparecer bem no quadro)
func _luta(nome: String, distancia: Vector2, titulo: String, sub: String, duracao: float, lugar := Vector2.INF) -> void:
	var cena := get_tree().current_scene
	# Garante que está na fase principal (onde ficam esses inimigos)
	if cena == null or not cena.scene_file_path.ends_with("Cena2.tscn"):
		await _ir_para("res://Scenes/fases/Cena2.tscn")
		cena = get_tree().current_scene
	var inimigo := cena.get_node_or_null(nome) as Node2D
	if inimigo == null:
		push_warning("Trailer: inimigo não encontrado: " + nome)
		return
	if lugar != Vector2.INF:
		inimigo.global_position = lugar
		if inimigo is CharacterBody2D:
			inimigo.velocity = Vector2.ZERO
	_teleportar(inimigo.global_position + distancia)
	_mostrar_legenda(titulo, sub)
	await _clarear(0.4)
	await _combater(inimigo, duracao)
	await _escurecer(0.4)
	_esconder_legenda()


# Chega perto e ataca o inimigo, desviando de vez em quando
func _combater(inimigo: Node2D, duracao: float) -> void:
	var t := 0.0
	var passo := 0
	while t < duracao:
		var p := _player()
		if p == null or not is_instance_valid(inimigo):
			await _esperar(0.25)
			t += 0.25
			continue
		var dx := inimigo.global_position.x - p.global_position.x
		if inimigo.has_method("_centro"):
			dx = inimigo._centro().x - p.global_position.x
		var dir := 1 if dx > 0 else -1
		if absf(dx) > 60.0:
			_andar(dir)
			await _esperar(0.2)
			_parar()
		else:
			# vira para o inimigo e ataca
			_andar(dir)
			await _esperar(0.03)
			_parar()
			_apertar("atacar")
			await _esperar(0.35)
			passo += 1
			if passo % 4 == 0:
				# pula para trás, como quem desvia
				_andar(-dir)
				await _pular()
				await _esperar(0.25)
				_parar()
		t += 0.4


# ---------------------------------------------------------------
# Controle do personagem
# ---------------------------------------------------------------

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("Player") as Node2D


func _teleportar(pos: Vector2) -> void:
	var p := _player()
	if p:
		p.global_position = pos
		p.velocity = Vector2.ZERO


func _andar(dir: int) -> void:
	Input.action_release("esquerda")
	Input.action_release("direita")
	Input.action_press("direita" if dir > 0 else "esquerda")


func _parar() -> void:
	Input.action_release("esquerda")
	Input.action_release("direita")


func _pular() -> void:
	Input.action_press("pulo")
	await _esperar(0.25)
	Input.action_release("pulo")


func _apertar(acao: String) -> void:
	Input.action_press(acao)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(acao)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true).timeout


# ---------------------------------------------------------------
# Preparação
# ---------------------------------------------------------------

func _preparar_jogo() -> void:
	GameManager.novo_jogo()
	GameManager.pode_atacar = true
	GameManager.pode_pulo_duplo = true
	GameManager.itens_coletados = {"1": true, "2": true}   # espada e pulo duplo
	for id in Historia.TEXTOS:
		GameManager.historia_vista[id] = true             # sem diálogos no trailer
	# A música do trailer toca no Master; a do jogo fica muda
	var bus := AudioServer.get_bus_index("Musica")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, true)


func _ir_para(caminho: String) -> void:
	_preto.color.a = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(caminho)
	await get_tree().process_frame
	await get_tree().process_frame
	_preparar_fase()
	await _esperar(0.3)


func _preparar_fase() -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	# Tira gatilhos de diálogo, paredes mortais e portais (para nada trocar de fase sozinho)
	for n in cena.find_children("*", "Area2D", true, false):
		var script_path: String = n.get_script().resource_path if n.get_script() else ""
		if "dialog_texts" in n or script_path.contains("parede_mortal") or n is PortalBase:
			n.queue_free()
	# Visual limpo: sem HUD
	var p := _player()
	if p:
		for nome in ["HudVida", "Inventário"]:
			var no := p.get_node_or_null(nome)
			if no:
				no.visible = false


# ---------------------------------------------------------------
# Textos e transições
# ---------------------------------------------------------------

func _montar_tela() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 120
	add_child(_camada)

	# Contêiner do tamanho exato da tela (os textos se posicionam dentro dele)
	var tam := get_viewport().get_visible_rect().size
	_tela = Control.new()
	_tela.position = Vector2.ZERO
	_tela.size = tam
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(_tela)

	_preto = ColorRect.new()
	_preto.color = Color(0, 0, 0, 1)
	_preto.position = Vector2.ZERO
	_preto.size = tam
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(_preto)

	_titulo = _criar_label(56, COR_TITULO, 10, Rect2(60, 0, tam.x - 120, tam.y - 80))
	_texto = _criar_label(28, Color.WHITE, 6, Rect2(60, 80, tam.x - 120, tam.y - 80))
	_legenda = _criar_label(40, COR_TITULO, 8, Rect2(40, tam.y - 160, tam.x - 80, 60))
	_legenda_sub = _criar_label(24, Color.WHITE, 6, Rect2(40, tam.y - 100, tam.x - 80, 44))

	_musica = AudioStreamPlayer.new()
	_musica.stream = MUSICA
	_musica.bus = &"Master"
	_musica.volume_db = -4.0
	_musica.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_musica)


func _criar_label(tamanho: int, cor: Color, contorno: int, area: Rect2) -> Label:
	var l := Label.new()
	l.position = area.position
	l.size = area.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", contorno)
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.add_child(l)
	return l


# Tela preta com texto (aparece, espera, some)
func _cartela(titulo: String, texto: String, duracao: float) -> void:
	_preto.color.a = 1.0
	_titulo.text = titulo
	_texto.text = texto
	var tam := _tela.size
	if titulo == "":
		_texto.position.y = 0   # sem título: texto no meio
		_texto.size.y = tam.y
	else:
		_texto.position.y = 80
		_texto.size.y = tam.y - 80
	var t := _tween()
	t.tween_property(_titulo, "modulate:a", 1.0, 0.6)
	t.parallel().tween_property(_texto, "modulate:a", 1.0, 0.8).set_delay(0.2)
	t.tween_interval(maxf(duracao - 1.4, 0.2))
	t.tween_property(_titulo, "modulate:a", 0.0, 0.5)
	t.parallel().tween_property(_texto, "modulate:a", 0.0, 0.5)
	await t.finished


func _mostrar_legenda(titulo: String, sub: String) -> void:
	_legenda.text = titulo
	_legenda_sub.text = sub
	var t := _tween()
	t.tween_property(_legenda, "modulate:a", 1.0, 0.5).set_delay(0.3)
	t.parallel().tween_property(_legenda_sub, "modulate:a", 1.0, 0.5).set_delay(0.5)


func _esconder_legenda() -> void:
	_legenda.modulate.a = 0.0
	_legenda_sub.modulate.a = 0.0


func _clarear(tempo: float) -> void:
	var t := _tween()
	t.tween_property(_preto, "color:a", 0.0, tempo)
	await t.finished


func _escurecer(tempo: float) -> void:
	var t := _tween()
	t.tween_property(_preto, "color:a", 1.0, tempo)
	await t.finished


func _final() -> void:
	_preto.color.a = 1.0
	_titulo.add_theme_font_size_override("font_size", 84)
	_titulo.text = "FREEDOM AWAITS"
	_texto.text = "A Revolução Haitiana (1791 - 1804)\n\n\nJoão Pedro Gomes Calado  •  Nikolas Porto Ferreira\nMarco Antônio Ramos Duarte  •  Petrus Reis Furtado"
	_texto.add_theme_font_size_override("font_size", 22)
	_texto.position.y = 170
	_texto.size.y = _tela.size.y - 170
	_titulo.scale = Vector2(1.3, 1.3)
	_titulo.pivot_offset = _titulo.size / 2.0
	var t := _tween()
	t.tween_property(_titulo, "modulate:a", 1.0, 1.0)
	t.parallel().tween_property(_titulo, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_texto, "modulate:a", 1.0, 1.0).set_delay(1.0)
	t.tween_interval(3.5)
	t.tween_property(_musica, "volume_db", -40.0, 1.5)
	t.parallel().tween_property(_titulo, "modulate:a", 0.0, 1.5)
	t.parallel().tween_property(_texto, "modulate:a", 0.0, 1.5)
	await t.finished


func _tween() -> Tween:
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
