extends Node
# Autoload: Projeto > Configurações do Projeto > Globais > Autoload
# Nome do autoload: Configuracoes
# Guarda volume, tela cheia e VSync em user://configuracoes.cfg

const SAVE_PATH := "user://configuracoes.cfg"

# Nomes dos buses (precisam existir na aba "Áudio")
var volumes := {
	"Master": 1.0,
	"Musica": 1.0,
	"SFX": 1.0,
}
var tela_cheia := true
var vsync := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	carregar()
	for bus: String in volumes:
		_aplicar(bus)
	aplicar_video()
	_teclas_extras()


func _unhandled_input(event: InputEvent) -> void:
	# F11 liga/desliga tela cheia em qualquer lugar
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		set_tela_cheia(not tela_cheia)
		salvar()


func set_volume(bus: String, valor: float) -> void:
	volumes[bus] = valor
	_aplicar(bus)


func get_volume(bus: String) -> float:
	return volumes[bus]


func _aplicar(bus: String) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		push_warning("Bus de áudio não encontrado: " + bus)
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(volumes[bus]))
	AudioServer.set_bus_mute(idx, volumes[bus] <= 0.001)


func set_tela_cheia(ligado: bool) -> void:
	tela_cheia = ligado
	aplicar_video()


func set_vsync(ligado: bool) -> void:
	vsync = ligado
	aplicar_video()


func aplicar_video() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if tela_cheia:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func salvar() -> void:
	var cfg := ConfigFile.new()
	for bus: String in volumes:
		cfg.set_value("audio", bus, volumes[bus])
	cfg.set_value("video", "tela_cheia", tela_cheia)
	cfg.set_value("video", "vsync", vsync)
	cfg.save(SAVE_PATH)


func carregar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for bus: String in volumes:
		volumes[bus] = cfg.get_value("audio", bus, 1.0)
	tela_cheia = cfg.get_value("video", "tela_cheia", true)
	vsync = cfg.get_value("video", "vsync", true)


# ---------------------------------------------------------------
# Teclas a mais (sem precisar mexer no Mapa de Entrada)
# ---------------------------------------------------------------

func _teclas_extras() -> void:
	# Mapa na tecla M
	if not InputMap.has_action("mapa"):
		InputMap.add_action("mapa", 0.2)
	_add_tecla("mapa", KEY_M)
	_add_tecla("atacar", KEY_J)
	_add_tecla("atacar", KEY_K)
	_add_tecla("esquerda", KEY_LEFT)
	_add_tecla("direita", KEY_RIGHT)
	_add_tecla("subir", KEY_UP)
	_add_tecla("descer", KEY_DOWN)
	_add_botao("pausar", JOY_BUTTON_START)
	_add_botao("inventario", JOY_BUTTON_BACK)


func _add_tecla(acao: String, tecla: Key) -> void:
	if not InputMap.has_action(acao):
		return
	for ev in InputMap.action_get_events(acao):
		if ev is InputEventKey and (ev.physical_keycode == tecla or ev.keycode == tecla):
			return
	var e := InputEventKey.new()
	e.physical_keycode = tecla
	InputMap.action_add_event(acao, e)


func _add_botao(acao: String, botao: JoyButton) -> void:
	if not InputMap.has_action(acao):
		return
	for ev in InputMap.action_get_events(acao):
		if ev is InputEventJoypadButton and ev.button_index == botao:
			return
	var e := InputEventJoypadButton.new()
	e.button_index = botao
	e.device = -1
	InputMap.action_add_event(acao, e)
