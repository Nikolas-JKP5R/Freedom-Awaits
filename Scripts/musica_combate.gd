class_name MusicaCombate
extends RefCounted
# Música de combate compartilhada por todos os inimigos.
#   MusicaCombate.entrar(inimigo, musica, prioridade)  -> inimigo começou a lutar
#   MusicaCombate.sair(inimigo)                         -> parou de lutar / morreu
# Enquanto houver algum inimigo lutando, a música da fase (grupo "MusicaFase")
# fica pausada e toca a música do inimigo de maior prioridade (ex: boss).

const MUSICA_PADRAO := preload("res://Musicas/Wrath of Ku.mp3.mpeg.mp3")

static var _lutando: Dictionary = {}        # inimigo -> [musica, prioridade]
static var _player: AudioStreamPlayer = null
static var _tocando: AudioStream = null


const VOLUME_BASE := -5.0

# volume_db: ajuste em relação ao volume normal (negativo = mais baixo)
static func entrar(inimigo: Node, musica: AudioStream = null, prioridade: int = 0, volume_db: float = 0.0) -> void:
	if musica == null:
		musica = MUSICA_PADRAO
	_lutando[inimigo] = [musica, prioridade, volume_db]
	_atualizar(inimigo.get_tree())


static func sair(inimigo: Node) -> void:
	if not _lutando.has(inimigo):
		return
	_lutando.erase(inimigo)
	if inimigo.is_inside_tree():
		_atualizar(inimigo.get_tree())


static func _atualizar(arvore: SceneTree) -> void:
	# Remove inimigos que já sumiram
	for chave in _lutando.keys():
		if not is_instance_valid(chave) or not chave.is_inside_tree():
			_lutando.erase(chave)

	if _lutando.is_empty():
		if is_instance_valid(_player):
			_player.stop()
		_tocando = null
		arvore.call_group("MusicaFase", "voltar_musica")
		return

	# Escolhe a música de maior prioridade
	var melhor: AudioStream = null
	var melhor_p := -999
	var melhor_vol := 0.0
	for v in _lutando.values():
		if v[1] > melhor_p:
			melhor_p = v[1]
			melhor = v[0]
			melhor_vol = v[2]

	# O player de áudio vive dentro da cena atual (some quando a cena troca)
	if not is_instance_valid(_player) or (not _player.is_inside_tree() and _player.get_parent() == null):
		if arvore.current_scene == null:
			return   # trocando de cena: tenta de novo quando a próxima entrar
		_player = AudioStreamPlayer.new()
		_player.bus = &"Musica"
		_player.process_mode = Node.PROCESS_MODE_ALWAYS
		# deferred: a cena pode estar montando os filhos neste momento
		arvore.current_scene.add_child.call_deferred(_player)
		_tocando = null

	_player.volume_db = VOLUME_BASE + melhor_vol
	arvore.call_group("MusicaFase", "pausar_musica")
	if _tocando != melhor:
		_tocando = melhor
		if melhor is AudioStreamMP3 or melhor is AudioStreamOggVorbis:
			melhor.loop = true
		_player.stream = melhor
		if _player.is_inside_tree():
			_player.play()
		else:
			var p := _player
			(func():
				if is_instance_valid(p) and p.is_inside_tree():
					p.play()).call_deferred()
