extends Area2D

@export var item_id: String = ""

func _ready():
	# Se o item já foi coletado anteriormente, ele não aparece mais.
	if GameManager.itens_coletados.has(item_id):
		queue_free()

func _on_body_entered(body):
	if body.is_in_group("Player"):
		# Desbloqueia o ataque
		GameManager.pode_atacar = true

		# Marca este item como coletado
		GameManager.itens_coletados[item_id] = true

		print("Você desbloqueou o ATAQUE!")

		# Remove o item da cena
		queue_free()
