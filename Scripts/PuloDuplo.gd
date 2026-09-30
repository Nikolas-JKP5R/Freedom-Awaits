extends Area2D

@export var item_id: String = ""

func _ready():
	# Se o item já foi coletado anteriormente, ele não aparece
	if GameManager.itens_coletados.has(item_id):
		queue_free()


func _on_body_entered(body):
	if body.is_in_group("Player"):
		
		# Desbloqueia o pulo duplo
		GameManager.pode_pulo_duplo = true
		
		# Marca o item como coletado
		GameManager.itens_coletados[item_id] = true
		
		var textos: Array[String] = [
			"Você desbloqueou o pulo duplo!"
		]
		DialogManager.start_dialog(textos)
		
		# Remove o item da cena
		queue_free()
