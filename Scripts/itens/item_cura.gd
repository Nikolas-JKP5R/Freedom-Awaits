extends Area2D

@export var quantidade_cura: int = 1
@export var id_unico: String = ""   # preencha só se for um item que não deve reaparecer

func _ready() -> void:
	body_entered.connect(_ao_entrar_corpo)

	# Se já foi coletado antes (e tem id), some do mapa
	if id_unico != "" and GameManager.itens_coletados.has(id_unico):
		queue_free()

func _ao_entrar_corpo(corpo: Node) -> void:
	if corpo is Player and corpo.curar(quantidade_cura):
		if id_unico != "":
			GameManager.itens_coletados[id_unico] = true
		queue_free()
