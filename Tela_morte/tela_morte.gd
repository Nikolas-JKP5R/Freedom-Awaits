extends Control
# Tela de morte: escurece em vermelho, "VOCÊ MORREU" aparece crescendo,
# mostra uma dica e o número de mortes, com opções para tentar de novo,
# voltar ao menu ou sair. Chamada pelo Player com o grupo "TelaMorte".

const SOM_MORTE := preload("res://Sons/sfx_morte_player.wav")

const DICAS := [
	"Os inimigos se preparam antes de atacar: fique de olho e desvie.",
	"O demônio pisca vermelho antes da investida. Pule por cima dele!",
	"O Ceifador abre um portal no chão antes da mão sair. Saia de cima!",
	"O Lorde Sombrio teleporta para as suas costas depois de apanhar.",
	"O Lutador agacha antes da voadora. É a hora de pular ou recuar.",
	"Poções de cura às vezes caem dos inimigos derrotados.",
	"Use o pulo duplo para fugir quando estiver cercado.",
	"Ataque e se afaste: trocar golpe com o inimigo raramente vale a pena.",
]

var _fundo: ColorRect
var _titulo: Label
var _dica: Label
var _info: Label
var _caixa: VBoxContainer
var _botoes: Array = []
var _som: AudioStreamPlayer


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("TelaMorte")
	theme = UiTema.tema()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Remove a versão antiga (fundo/texto/botão fixos da cena)
	for filho in get_children():
		filho.queue_free()
	_construir()


func _construir() -> void:
	_fundo = ColorRect.new()
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.color = Color(0.25, 0.0, 0.02, 0.0)
	_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	_caixa = VBoxContainer.new()
	_caixa.add_theme_constant_override("separation", 14)
	_caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(_caixa)

	_titulo = UiTema.titulo("VOCÊ MORREU", 64)
	_titulo.add_theme_color_override("font_color", Color(0.95, 0.15, 0.15))
	_titulo.add_theme_constant_override("outline_size", 12)
	_caixa.add_child(_titulo)

	_info = UiTema.texto("", 18, UiTema.COR_TEXTO_SUAVE)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caixa.add_child(_info)

	_dica = UiTema.texto("", 18, UiTema.COR_TITULO)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size = Vector2(620, 0)
	_caixa.add_child(_dica)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 10)
	_caixa.add_child(espaco)

	var coluna_botoes := VBoxContainer.new()
	coluna_botoes.add_theme_constant_override("separation", 10)
	coluna_botoes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_caixa.add_child(coluna_botoes)
	_botoes.append(UiTema.botao("Tentar de novo", _tentar_de_novo, coluna_botoes))
	_botoes.append(UiTema.botao("Menu principal", _menu, coluna_botoes))
	_botoes.append(UiTema.botao("Sair do jogo", _sair, coluna_botoes))
	UiTema.ligar_foco(_botoes)

	_som = AudioStreamPlayer.new()
	_som.stream = SOM_MORTE
	_som.bus = &"SFX"
	_som.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_som)


func mostrar() -> void:
	if visible and is_visible_in_tree():
		return
	GameManager.mortes += 1
	# Garante que a camada aparece mesmo se foi escondida no editor
	var camada := get_parent()
	if camada is CanvasLayer:
		camada.visible = true
	visible = true
	get_tree().paused = true
	_som.play()

	_info.text = "Mortes: %d" % GameManager.mortes
	_dica.text = "Dica: " + DICAS[randi() % DICAS.size()]

	# Animação de entrada
	_caixa.modulate.a = 0.0
	for b in _botoes:
		b.disabled = true
	_titulo.pivot_offset = _titulo.size / 2.0
	_titulo.scale = Vector2(2.2, 2.2)
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(_fundo, "color:a", 0.88, 0.6)
	t.parallel().tween_property(_caixa, "modulate:a", 1.0, 0.6).set_delay(0.3)
	t.parallel().tween_property(_titulo, "scale", Vector2.ONE, 0.7).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		for b in _botoes:
			b.disabled = false
		_botoes[0].grab_focus())


func _tentar_de_novo() -> void:
	get_tree().paused = false
	GameManager.vida_atual = GameManager.vida_max
	Carregador.recarregar()


func _menu() -> void:
	GameManager.ir_para_menu()


func _sair() -> void:
	get_tree().quit()


# Mantém compatibilidade com a conexão antiga do botão na cena
func _on_button_pressed() -> void:
	_tentar_de_novo()
