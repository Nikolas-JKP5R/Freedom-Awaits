extends Area2D
class_name PortalBase

@export var target_scene: PackedScene

# Nome do ponto onde o jogador vai aparecer na próxima fase
@export var target_spawn_id: String = ""

func _ready():
	body_entered.connect(_on_body_entered)


func _on_body_entered(body):
	if body.name == "Player":
		GameManager.spawn_id = target_spawn_id
		call_deferred("change_scene")


func change_scene():
	if target_scene:
		Carregador.mudar_cena(target_scene.resource_path)


# Efeito visual de portal (brilho, redemoinho e faíscas).
# formato: "oval" (abertura/arco) ou "faixa" (buraco no chão, luz subindo)
const COR_ROXA := Color(0.62, 0.35, 1.0)
const COR_DOURADA := Color(1.0, 0.72, 0.18)

func criar_efeito(cor: Color, tamanho: Vector2, deslocamento := Vector2.ZERO, formato := "oval") -> Node2D:
	var efeito: Node2D = preload("res://Scripts/Portais/efeito_portal.gd").new()
	efeito.raio = tamanho
	efeito.formato = formato
	efeito.cor_principal = cor
	if cor == COR_DOURADA:
		efeito.cor_brilho = Color(1.0, 0.95, 0.6)   # centro amarelo-claro
		efeito.modulate = Color(0.72, 0.72, 0.72)   # dourado somado à cena estoura fácil: suaviza
	var forma := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if forma:
		efeito.position = forma.position + deslocamento
	add_child(efeito)
	return efeito
