extends AudioStreamPlayer
# Música de fundo da fase: começa sozinha, repete sem parar
# e pode ser trocada por uma música de luta (ex: o Ceifador).

@export_range(-40.0, 6.0) var volume: float = -6.0


func _ready() -> void:
	add_to_group("MusicaFase")
	bus = &"Musica"
	volume_db = volume
	# Faz a música repetir quando acaba
	if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
		stream.loop = true
	if not playing:
		play()


# Chamados por quem precisa de outra música (luta)
func pausar_musica() -> void:
	stream_paused = true


func voltar_musica() -> void:
	stream_paused = false
