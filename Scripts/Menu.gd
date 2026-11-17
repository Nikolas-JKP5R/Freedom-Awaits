extends Control
# Menu principal: Jogar, Controles, Opções, Créditos, Sair.
# "Jogar" sempre começa do zero e mantém a intro (o personagem sai correndo).

const VERSAO := "v1.0"

# Edite aqui os créditos do jogo
const CREDITOS := [
	["FREEDOM AWAITS", ""],
	["Criadores", "João Pedro Gomes Calado, Nikolas Porto Ferreira, Marco Antônio Ramos Duarte, Petrus Reis Furtado"],
	["Programação", "João Pedro Gomes Calado, Nikolas Porto Ferreira"],
	["Design", "Petrus Reis Furtado, Marco Antônio Ramos Duarte"],
	["Músicas", "sidewalkteapot (Ancestral Tide, Isle of Echoes, Koa's Wrath, Wrath of Ku)"],
	["Assets", "Castlevania SOTN (spriters-resource), Boss Demon Slime (chierit), Bringer of Death"],
	["Tema", "A Revolução Haitiana (1791 - 1804)"],
	["", ""],
	["Obrigado por jogar!", ""],
]

@onready var player = $introplayer
@onready var config_menu = $ConfigMenu

var started := false
var _ui: Control
var _menu: Control
var _botoes: Array = []
var _controles: PainelControles
var _opcoes: PainelOpcoes
var _creditos: Control


func _ready() -> void:
	get_tree().paused = false
	# Esconde o menu antigo da cena
	$VBoxContainer.visible = false
	config_menu.visible = false
	config_menu.process_mode = Node.PROCESS_MODE_DISABLED
	_construir()
	_botoes[0].grab_focus()


func _construir() -> void:
	_ui = Control.new()
	_ui.theme = UiTema.tema()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)

	# Escurece o fundo nas laterais para o texto aparecer bem
	var sombra := ColorRect.new()
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	sombra.color = Color(0, 0, 0, 0.35)
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(sombra)

	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.add_theme_constant_override("separation", 10)
	_ui.add_child(_menu)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	coluna.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu.add_child(coluna)

	_botoes.append(UiTema.botao("Jogar", _novo_jogo, coluna))
	_botoes.append(UiTema.botao("Controles", _abrir.bind("controles"), coluna))
	_botoes.append(UiTema.botao("Opções", _abrir.bind("opcoes"), coluna))
	_botoes.append(UiTema.botao("Créditos", _abrir.bind("creditos"), coluna))
	_botoes.append(UiTema.botao("Sair", func(): get_tree().quit(), coluna))
	# Botões um pouco menores no menu inicial
	for b in _botoes:
		b.custom_minimum_size = Vector2(210, 36)
		b.add_theme_font_size_override("font_size", 17)
	UiTema.ligar_foco(_botoes)

	var rodape := UiTema.texto("Setas / Analógico: escolher    Enter / A: confirmar    F11: tela cheia", 13, UiTema.COR_TEXTO_SUAVE)
	rodape.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rodape.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rodape.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rodape.offset_bottom = -10
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(rodape)

	var versao := UiTema.texto(VERSAO, 13, UiTema.COR_TEXTO_SUAVE)
	versao.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	versao.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	versao.grow_vertical = Control.GROW_DIRECTION_BEGIN
	versao.offset_right = -12
	versao.offset_bottom = -10
	_ui.add_child(versao)

	_controles = PainelControles.new()
	_controles.fechado.connect(_ao_fechar.bind(1))
	_ui.add_child(_controles)

	_opcoes = PainelOpcoes.new()
	_opcoes.fechado.connect(_ao_fechar.bind(2))
	_ui.add_child(_opcoes)

	_creditos = _criar_creditos()
	_ui.add_child(_creditos)


func _criar_creditos() -> Control:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.visible = false
	raiz.add_child(UiTema.fundo_escuro(0.6))
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(560, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	painel.add_child(coluna)
	coluna.add_child(UiTema.titulo("CRÉDITOS", 34))
	for c in CREDITOS:
		if c[0] == "" and c[1] == "":
			coluna.add_child(HSeparator.new())
			continue
		var l1 := UiTema.texto(c[0], 18 if c[1] != "" else 22, UiTema.COR_TITULO)
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		coluna.add_child(l1)
		if c[1] != "":
			var l2 := UiTema.texto(c[1], 16)
			l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			coluna.add_child(l2)
	var voltar := UiTema.botao("Voltar", func(): _fechar_creditos(), coluna)
	voltar.name = "Voltar"
	voltar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return raiz


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _creditos.visible:
		_fechar_creditos()
		get_viewport().set_input_as_handled()


func _abrir(qual: String) -> void:
	if started:
		return
	_menu.visible = false
	match qual:
		"controles":
			_controles.abrir()
		"opcoes":
			_opcoes.abrir()
		"creditos":
			_creditos.visible = true
			_creditos.find_child("Voltar", true, false).grab_focus()


func _ao_fechar(indice: int) -> void:
	_menu.visible = true
	_botoes[indice].grab_focus()


func _fechar_creditos() -> void:
	_creditos.visible = false
	_ao_fechar(3)


# Sempre começa do zero
func _novo_jogo() -> void:
	if started:
		return
	started = true
	GameManager.novo_jogo()
	_ui.visible = false
	# Faz o personagem começar a correr (a intro troca de cena sozinha)
	player.start_intro()


# Mantidas para as conexões antigas da cena
func _on_start_pressed() -> void:
	_novo_jogo()


func _on_config_pressed() -> void:
	_abrir("opcoes")


func _on_exit_pressed() -> void:
	get_tree().quit()
