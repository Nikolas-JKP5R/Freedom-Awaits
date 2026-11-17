class_name Carregador
extends RefCounted
# Troca de cena mostrando "Carregando..." no canto da tela.
#   Carregador.mudar_cena("res://Scenes/fases/Cena2.tscn")
#   Carregador.recarregar()   -> reinicia a cena atual

const ICONE := preload("res://Scripts/ui/icone_carregando.gd")

static var _camada: CanvasLayer = null
static var _carregando := false


static func mudar_cena(caminho: String) -> void:
	if _carregando or caminho == "":
		return
	_carregando = true
	var arvore := Engine.get_main_loop() as SceneTree
	_mostrar(arvore)
	# Espera o ícone aparecer na tela antes de começar
	await arvore.process_frame
	await arvore.process_frame

	# Carrega em segundo plano (o ícone continua girando)
	var cena: PackedScene = null
	if ResourceLoader.load_threaded_request(caminho) == OK:
		while ResourceLoader.load_threaded_get_status(caminho) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await arvore.process_frame
		cena = ResourceLoader.load_threaded_get(caminho) as PackedScene

	arvore.paused = false
	if cena:
		arvore.change_scene_to_packed(cena)
	else:
		arvore.change_scene_to_file(caminho)

	# Deixa a nova cena montar antes de esconder o ícone
	await arvore.process_frame
	await arvore.process_frame
	await arvore.create_timer(0.15, true).timeout
	_esconder()
	_carregando = false


static func recarregar() -> void:
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore.current_scene:
		mudar_cena(arvore.current_scene.scene_file_path)


static func esta_carregando() -> bool:
	return _carregando


static func _mostrar(arvore: SceneTree) -> void:
	if not is_instance_valid(_camada):
		_camada = CanvasLayer.new()
		_camada.layer = 128   # por cima de tudo
		_camada.process_mode = Node.PROCESS_MODE_ALWAYS
		var icone := Control.new()
		icone.set_script(ICONE)
		_camada.add_child(icone)
		arvore.root.add_child(_camada)   # fica na raiz: não some ao trocar de cena
	_camada.visible = true


static func _esconder() -> void:
	if is_instance_valid(_camada):
		_camada.visible = false
