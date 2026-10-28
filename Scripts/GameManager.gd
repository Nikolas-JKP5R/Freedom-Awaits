extends Node

var pode_pulo_duplo: bool = false
var pode_atacar: bool = false
var vida_max: int = 5
var vida_atual: int = 5
var itens_coletados := {}
var spawn_id: String = ""
# Itens do inventário: { "nome": String, "textura": Texture2D }
var inventario: Array[Dictionary] = []

func adicionar_ao_inventario(nome_item: String, textura: Texture2D) -> void:
	inventario.append({"nome": nome_item, "textura": textura})
