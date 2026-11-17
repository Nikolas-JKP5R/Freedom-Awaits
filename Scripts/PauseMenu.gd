extends CanvasLayer
## Menu de pausa (ESC / Start). Instancie na cena da fase.
## Continuar, Controles, Opções, Reiniciar fase, Menu principal, Sair.

## (Antigo) cena de configuração de áudio. Não é mais necessária: o menu tem suas próprias opções.
@export var config_menu_scene: PackedScene

var _raiz: Control
var _caixa: Control
var _botoes: Array = []
var _controles: PainelControles
var _opcoes: PainelOpcoes
var _confirmar: Control
var _acao_confirmar: Callable
var _texto_confirmar: Label
var _tempo: Label
var _mouse_mode_anterior: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _pausado := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_ui()
	_raiz.visible = false


func _construir_ui() -> void:
	_raiz = Control.new()
	_raiz.theme = UiTema.tema()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)
	_raiz.add_child(UiTema.fundo_escuro(0.65))

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(340, 0)
	centro.add_child(painel)
	_caixa = painel

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	coluna.add_child(UiTema.titulo("PAUSADO", 36))

	_tempo = UiTema.texto("", 16, UiTema.COR_TEXTO_SUAVE)
	_tempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(_tempo)

	_botoes.append(UiTema.botao("Continuar", _retomar, coluna))
	_botoes.append(UiTema.botao("Controles", _abrir_controles, coluna))
	_botoes.append(UiTema.botao("Opções", _abrir_opcoes, coluna))
	_botoes.append(UiTema.botao("Reiniciar fase", func(): _perguntar("Reiniciar a fase? Você volta para o começo dela.", _reiniciar), coluna))
	_botoes.append(UiTema.botao("Menu principal", func(): _perguntar("Voltar ao menu principal? Você vai perder o progresso e começar do zero.", _menu), coluna))
	_botoes.append(UiTema.botao("Sair do jogo", func(): _perguntar("Sair do jogo?", _sair), coluna))
	UiTema.ligar_foco(_botoes)

	var dica := UiTema.texto("ESC / Start: voltar ao jogo", 13, UiTema.COR_TEXTO_SUAVE)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(dica)

	_controles = PainelControles.new()
	_controles.fechado.connect(_ao_fechar_painel.bind(1))
	_raiz.add_child(_controles)

	_opcoes = PainelOpcoes.new()
	_opcoes.fechado.connect(_ao_fechar_painel.bind(2))
	_raiz.add_child(_opcoes)

	_construir_confirmacao()


func _construir_confirmacao() -> void:
	_confirmar = Control.new()
	_confirmar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirmar.visible = false
	_raiz.add_child(_confirmar)
	_confirmar.add_child(UiTema.fundo_escuro(0.5))
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirmar.add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(420, 0)
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	painel.add_child(coluna)
	_texto_confirmar = UiTema.texto("", 18)
	_texto_confirmar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto_confirmar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(_texto_confirmar)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 14)
	coluna.add_child(linha)
	var sim := UiTema.botao("Sim", func(): _acao_confirmar.call(), linha)
	sim.custom_minimum_size = Vector2(140, 44)
	var nao := UiTema.botao("Não", _cancelar_confirmacao, linha)
	nao.custom_minimum_size = Vector2(140, 44)
	nao.name = "Nao"
	sim.focus_neighbor_right = sim.get_path_to(nao)
	nao.focus_neighbor_left = nao.get_path_to(sim)


func _unhandled_input(event: InputEvent) -> void:
	if _controles.visible or _opcoes.visible:
		return   # os painéis tratam o próprio ESC

	if event.is_action_pressed("pausar") or (_pausado and event.is_action_pressed("ui_cancel")):
		if _confirmar.visible:
			_cancelar_confirmacao()
		elif _pausado:
			_retomar()
		elif _pode_pausar():
			_pausar()
		else:
			return   # deixa outra tela (ex: mapa) usar a tecla
		get_viewport().set_input_as_handled()


func _pode_pausar() -> bool:
	# Não pausa por cima da tela de morte, do mapa nem durante diálogos
	if get_tree().paused:
		return false
	for n in get_tree().get_nodes_in_group("TelaMorte"):
		if n.visible:
			return false
	if DialogManager.is_showing_dialog:
		return false
	return true


func _pausar() -> void:
	_pausado = true
	get_tree().paused = true
	_tempo.text = "Tempo de jogo: %s    Mortes: %d" % [GameManager.tempo_formatado(), GameManager.mortes]
	_mouse_mode_anterior = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_caixa.visible = true
	_raiz.visible = true
	_botoes[0].grab_focus()
	Som.clique()


func _retomar() -> void:
	_pausado = false
	_controles.visible = false
	_opcoes.visible = false
	_confirmar.visible = false
	_raiz.visible = false
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode_anterior


func _abrir_controles() -> void:
	_caixa.visible = false
	_controles.abrir()


func _abrir_opcoes() -> void:
	_caixa.visible = false
	_opcoes.abrir()


func _ao_fechar_painel(indice_botao: int) -> void:
	_caixa.visible = true
	_botoes[indice_botao].grab_focus()


func _perguntar(texto: String, acao: Callable) -> void:
	_texto_confirmar.text = texto
	_acao_confirmar = acao
	_caixa.visible = false
	_confirmar.visible = true
	_confirmar.find_child("Nao", true, false).grab_focus()


func _cancelar_confirmacao() -> void:
	_confirmar.visible = false
	_caixa.visible = true
	_botoes[0].grab_focus()


func _reiniciar() -> void:
	get_tree().paused = false
	GameManager.vida_atual = GameManager.vida_max
	Carregador.recarregar()


func _menu() -> void:
	GameManager.ir_para_menu()


func _sair() -> void:
	get_tree().paused = false
	get_tree().quit()
