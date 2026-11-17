class_name Som
extends RefCounted
# Sons de interface (funcionam até com o jogo pausado).

const FOCO := preload("res://Sons/sfx_ui_foco.wav")
const CLIQUE := preload("res://Sons/sfx_ui_clique.wav")

static var _player: AudioStreamPlayer = null


static func tocar(stream: AudioStream, volume_db: float = -8.0) -> void:
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore == null or arvore.root == null:
		return
	if not is_instance_valid(_player):
		_player = AudioStreamPlayer.new()
		_player.bus = &"SFX"
		_player.process_mode = Node.PROCESS_MODE_ALWAYS
		arvore.root.add_child.call_deferred(_player)
	_player.stream = stream
	_player.volume_db = volume_db
	if _player.is_inside_tree():
		_player.play()
	else:
		_player.play.call_deferred()


static func foco() -> void:
	tocar(FOCO, -14.0)


static func clique() -> void:
	tocar(CLIQUE, -8.0)
