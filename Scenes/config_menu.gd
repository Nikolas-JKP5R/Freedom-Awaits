extends Control
# Anexar na raiz da cena ConfigMenu

signal fechado

@onready var slider_master: HSlider = %SliderMaster
@onready var slider_musica: HSlider = %SliderMusica
@onready var slider_sfx: HSlider = %SliderSFX
@onready var botao_voltar: Button = %BotaoVoltar


func _ready() -> void:
	for s: HSlider in [slider_master, slider_musica, slider_sfx]:
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.01

	# Mostra os valores atuais
	slider_master.value = Configuracoes.get_volume("Master")
	slider_musica.value = Configuracoes.get_volume("Musica")
	slider_sfx.value = Configuracoes.get_volume("SFX")

	# Aplica em tempo real enquanto arrasta
	slider_master.value_changed.connect(func(v: float): Configuracoes.set_volume("Master", v))
	slider_musica.value_changed.connect(func(v: float): Configuracoes.set_volume("Musica", v))
	slider_sfx.value_changed.connect(func(v: float): Configuracoes.set_volume("SFX", v))

	botao_voltar.pressed.connect(_on_voltar_pressed)


func abrir() -> void:
	visible = true
	slider_master.grab_focus()


func _on_voltar_pressed() -> void:
	Configuracoes.salvar()
	visible = false
	fechado.emit()


func _unhandled_input(event: InputEvent) -> void:
	# Esc fecha só o painel (e impede o menu principal de fechar o jogo)
	if visible and event.is_action_pressed("ui_cancel"):
		_on_voltar_pressed()
		get_viewport().set_input_as_handled()
