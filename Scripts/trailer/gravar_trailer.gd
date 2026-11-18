extends Node
# Cena de partida do trailer. Cria o "diretor" na raiz da árvore
# (para ele continuar existindo quando as fases forem trocadas).
#
# Para gravar o trailer, rode no terminal, dentro da pasta do projeto:
#   Godot.exe --path . --write-movie Trailer/trailer.avi --fixed-fps 30 --resolution 1280x720 res://Scenes/Trailer/GravarTrailer.tscn
# Ou abra esta cena no editor e ative o Movie Maker (ícone de filme no canto de cima) antes de rodar (F6).

const DIRETOR := preload("res://Scripts/trailer/diretor_trailer.gd")


func _ready() -> void:
	# Grava sempre em janela (nunca em tela cheia)
	Configuracoes.tela_cheia = false
	Configuracoes.aplicar_video()
	var diretor := Node.new()
	diretor.set_script(DIRETOR)
	diretor.name = "DiretorTrailer"
	get_tree().root.add_child.call_deferred(diretor)
