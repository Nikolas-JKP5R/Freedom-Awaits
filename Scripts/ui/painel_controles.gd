class_name PainelControles
extends Control
# Mostra o que cada tecla / botão do controle faz.
# Lê direto do Mapa de Entrada, então sempre mostra as teclas certas.

signal fechado

const ACOES := [
	["esquerda", "Andar para a esquerda"],
	["direita", "Andar para a direita"],
	["pulo", "Pular (no ar = pulo duplo, depois do Super Pulo)"],
	["atacar", "Atacar com a espada"],
	["subir", "Subir escada"],
	["descer", "Descer escada"],
	["inventario", "Mostrar / esconder inventário"],
	["mapa", "Abrir / fechar o mapa"],
	["pausar", "Pausar o jogo"],
	["ui_accept", "Passar o texto / confirmar"],
]

const DICAS := [
	"Segure o pulo para pular mais alto; solte cedo para um pulo curto.",
	"Inimigos piscam ou se preparam antes de atacar: use isso para desviar.",
	"Poções vermelhas recuperam vida (só são usadas se a vida não estiver cheia).",
	"F11 liga/desliga a tela cheia.",
]

const NOMES_CONTROLE := {
	JOY_BUTTON_A: "A / ✕", JOY_BUTTON_B: "B / ○", JOY_BUTTON_X: "X / □", JOY_BUTTON_Y: "Y / △",
	JOY_BUTTON_BACK: "Select", JOY_BUTTON_START: "Start", JOY_BUTTON_LEFT_SHOULDER: "LB / L1",
	JOY_BUTTON_RIGHT_SHOULDER: "RB / R1", JOY_BUTTON_DPAD_UP: "Direcional ↑",
	JOY_BUTTON_DPAD_DOWN: "Direcional ↓", JOY_BUTTON_DPAD_LEFT: "Direcional ←",
	JOY_BUTTON_DPAD_RIGHT: "Direcional →",
}

var _botao_voltar: Button


func _ready() -> void:
	theme = UiTema.tema()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(UiTema.fundo_escuro(0.6))

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(760, 0)
	centro.add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)

	coluna.add_child(UiTema.titulo("CONTROLES", 34))

	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 24)
	grade.add_theme_constant_override("v_separation", 6)
	coluna.add_child(grade)

	for cab in ["AÇÃO", "TECLADO / MOUSE", "CONTROLE"]:
		grade.add_child(UiTema.texto(cab, 14, UiTema.COR_TITULO))

	for a in ACOES:
		if not InputMap.has_action(a[0]):
			continue
		var teclado := []
		var controle := []
		for ev in InputMap.action_get_events(a[0]):
			var nome := _nome_evento(ev)
			if nome == "":
				continue
			if ev is InputEventKey or ev is InputEventMouseButton:
				if not teclado.has(nome):
					teclado.append(nome)
			elif not controle.has(nome):
				controle.append(nome)
		grade.add_child(UiTema.texto(a[1], 16))
		grade.add_child(UiTema.texto(", ".join(teclado) if teclado else "-", 16, UiTema.COR_TITULO))
		grade.add_child(UiTema.texto(", ".join(controle) if controle else "-", 16, UiTema.COR_TEXTO_SUAVE))

	coluna.add_child(HSeparator.new())
	for d in DICAS:
		var l := UiTema.texto("• " + d, 14, UiTema.COR_TEXTO_SUAVE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		coluna.add_child(l)

	_botao_voltar = UiTema.botao("Voltar", _fechar, coluna)
	_botao_voltar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	visible = false


func abrir() -> void:
	visible = true
	_botao_voltar.grab_focus()


func _fechar() -> void:
	visible = false
	fechado.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausar")):
		_fechar()
		get_viewport().set_input_as_handled()


static func _nome_evento(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var codigo: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		var nomes := {KEY_SPACE: "Espaço", KEY_ESCAPE: "Esc", KEY_ENTER: "Enter", KEY_KP_ENTER: "Enter",
			KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓"}
		if nomes.has(codigo):
			return nomes[codigo]
		return OS.get_keycode_string(codigo)
	if ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_LEFT: return "Clique esquerdo"
			MOUSE_BUTTON_RIGHT: return "Clique direito"
		return "Mouse %d" % ev.button_index
	if ev is InputEventJoypadButton:
		return NOMES_CONTROLE.get(ev.button_index, "Botão %d" % ev.button_index)
	if ev is InputEventJoypadMotion:
		if ev.axis == JOY_AXIS_LEFT_X or ev.axis == JOY_AXIS_LEFT_Y:
			var dir := ""
			if ev.axis == JOY_AXIS_LEFT_X:
				dir = "→" if ev.axis_value > 0 else "←"
			else:
				dir = "↓" if ev.axis_value > 0 else "↑"
			return "Analógico " + dir
		return "Eixo %d" % ev.axis
	return ""
