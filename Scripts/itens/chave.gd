extends Area2D

@export var item_id: String = ""
@export_file("*.tscn") var proxima_cena: String = "res://Scenes/fases/Cena2.tscn"

func _ready():
	# Se o item já foi coletado anteriormente, ele não aparece
	if GameManager.itens_coletados.has(item_id):
		queue_free()


func _on_body_entered(body):
	if body.is_in_group("Player"):

		# Marca o item como coletado
		GameManager.itens_coletados[item_id] = true

		print("Chave coletada!")

		# Vai para a próxima cena
		get_tree().change_scene_to_file(proxima_cena)
