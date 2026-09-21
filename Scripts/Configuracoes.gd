extends Node
# Autoload: Projeto > Configurações do Projeto > Globais > Autoload
# Nome do autoload: Configuracoes

const SAVE_PATH := "user://configuracoes.cfg"

# Nomes dos buses (precisam existir na aba "Áudio")
var volumes := {
	"Master": 1.0,
	"Musica": 1.0,
	"SFX": 1.0,
}


func _ready() -> void:
	carregar()
	for bus: String in volumes:
		_aplicar(bus)
	for i in AudioServer.bus_count:
		print("Bus ", i, ": '", AudioServer.get_bus_name(i), "'")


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


func salvar() -> void:
	var cfg := ConfigFile.new()
	for bus: String in volumes:
		cfg.set_value("audio", bus, volumes[bus])
	cfg.save(SAVE_PATH)


func carregar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for bus: String in volumes:
		volumes[bus] = cfg.get_value("audio", bus, 1.0)
