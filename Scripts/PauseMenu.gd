extends CanvasLayer
## Menu de pausa. Instancie na cena do jogo (fase).
## ESC pausa/retoma. Opções: Voltar, Configurar áudio, Sair do jogo.

## Arraste aqui a sua cena ConfigMenu no Inspector.
@export var config_menu_scene: PackedScene

var _raiz: Control
var _caixa: VBoxContainer
var _botao_voltar: Button
var _botao_audio: Button
var _botao_sair: Button
var _config_menu: Control
var _mouse_mode_anterior: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 100
	# Precisa continuar processando enquanto o jogo está pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_ui()
	_raiz.visible = false


func _construir_ui() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)

	# Fundo escurecido (também bloqueia cliques no jogo)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(centro)

	_caixa = VBoxContainer.new()
	_caixa.custom_minimum_size = Vector2(280, 0)
	_caixa.add_theme_constant_override("separation", 12)
	centro.add_child(_caixa)

	var titulo := Label.new()
	titulo.text = "PAUSADO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	_caixa.add_child(titulo)

	_botao_voltar = _criar_botao("Voltar", _retomar)
	_botao_audio = _criar_botao("Configurar áudio", _abrir_audio)
	_botao_sair = _criar_botao("Sair do jogo", _sair)

	# Cena de configuração de áudio (fica por cima do menu de pausa)
	if config_menu_scene:
		_config_menu = config_menu_scene.instantiate() as Control
		add_child(_config_menu)
		_config_menu.visible = false
		_config_menu.fechado.connect(_on_config_fechado)
	else:
		push_warning("PauseMenu: config_menu_scene não foi atribuída no Inspector.")
		_botao_audio.disabled = true


func _criar_botao(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(acao)
	_caixa.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	# Se o painel de áudio estiver aberto, ele mesmo trata o ESC
	if _config_menu and _config_menu.visible:
		return
	if _raiz.visible:
		_retomar()
	else:
		_pausar()
	get_viewport().set_input_as_handled()


func _pausar() -> void:
	get_tree().paused = true
	_mouse_mode_anterior = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_caixa.visible = true
	_raiz.visible = true
	_botao_voltar.grab_focus()


func _retomar() -> void:
	if _config_menu:
		_config_menu.visible = false
	_raiz.visible = false
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode_anterior


func _abrir_audio() -> void:
	_caixa.visible = false
	_config_menu.abrir()


func _on_config_fechado() -> void:
	_caixa.visible = true
	_botao_audio.grab_focus()


func _sair() -> void:
	get_tree().paused = false
	get_tree().quit()
