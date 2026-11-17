class_name PainelOpcoes
extends Control
# Opções: volumes, tela cheia e VSync. Salva ao sair.

signal fechado

var _primeiro: Control


func _ready() -> void:
	theme = UiTema.tema()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(UiTema.fundo_escuro(0.6))

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(520, 0)
	centro.add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	painel.add_child(coluna)
	coluna.add_child(UiTema.titulo("OPÇÕES", 34))

	coluna.add_child(UiTema.texto("ÁUDIO", 14, UiTema.COR_TITULO))
	_primeiro = _slider(coluna, "Volume geral", "Master")
	_slider(coluna, "Música", "Musica")
	_slider(coluna, "Efeitos sonoros", "SFX")

	coluna.add_child(UiTema.texto("VÍDEO", 14, UiTema.COR_TITULO))
	var cheia := CheckButton.new()
	cheia.text = "Tela cheia  (F11)"
	cheia.button_pressed = Configuracoes.tela_cheia
	cheia.toggled.connect(func(v):
		Configuracoes.set_tela_cheia(v)
		Som.clique())
	coluna.add_child(cheia)

	var vs := CheckButton.new()
	vs.text = "VSync (evita a tela 'rasgar')"
	vs.button_pressed = Configuracoes.vsync
	vs.toggled.connect(func(v):
		Configuracoes.set_vsync(v)
		Som.clique())
	coluna.add_child(vs)

	var voltar := UiTema.botao("Voltar", _fechar, coluna)
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	visible = false


func _slider(pai: Control, nome: String, bus: String) -> HSlider:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	pai.add_child(linha)

	var rotulo := UiTema.texto(nome, 16)
	rotulo.custom_minimum_size = Vector2(170, 0)
	linha.add_child(rotulo)

	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = Configuracoes.get_volume(bus)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(200, 24)
	s.focus_mode = Control.FOCUS_ALL
	linha.add_child(s)

	var pct := UiTema.texto("%d%%" % roundi(s.value * 100), 16, UiTema.COR_TITULO)
	pct.custom_minimum_size = Vector2(50, 0)
	linha.add_child(pct)

	s.value_changed.connect(func(v: float):
		Configuracoes.set_volume(bus, v)
		pct.text = "%d%%" % roundi(v * 100)
		if bus == "SFX":
			Som.foco())
	return s


func abrir() -> void:
	visible = true
	_primeiro.grab_focus()


func _fechar() -> void:
	Configuracoes.salvar()
	visible = false
	fechado.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausar")):
		_fechar()
		get_viewport().set_input_as_handled()
