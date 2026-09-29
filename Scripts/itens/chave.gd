extends Area2D

@export var item_id: String = ""
@export_file("*.tscn") var proxima_cena: String = "res://Scenes/fases/Cena2.tscn"

@onready var boss = get_node_or_null("%Boss/InimigoDemônio")

func _ready():
	if GameManager.itens_coletados.has(item_id):
		queue_free()
		return

	_esconder_chave()

	if boss == null:
		push_warning("Boss não encontrado! Verifique o caminho %Boss/InimigoDemônio.")
		return

	if not boss.has_signal("morreu"):
		push_warning("O nó do Boss não tem o sinal 'morreu'. Verifique o Boss.gd.")
		return

	boss.morreu.connect(_mostrar_chave)


func _esconder_chave():
	visible = false
	set_deferred("monitoring", false)


func _mostrar_chave():
	visible = true
	set_deferred("monitoring", true)


func _on_body_entered(body):
	if body.is_in_group("Player"):
		GameManager.itens_coletados[item_id] = true
		print("Chave coletada!")
		get_tree().change_scene_to_file(proxima_cena)
