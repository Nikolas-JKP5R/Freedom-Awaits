extends Control

@onready var texto: RichTextLabel = $TextoAnimado

@export var duracao_segundos: float = 10.0
@export var posicao_inicio: Vector2 = Vector2(100, 600)
@export var posicao_fim: Vector2 = Vector2(100, -200)
@export var proxima_cena = "res://Scenes/fases/Cena2.tscn"
var tempo_passado := 0.0

func _ready() -> void:
	texto.position = posicao_inicio
	texto.modulate = Color(1, 1, 1, 1)

func _process(delta: float) -> void:
	tempo_passado += delta
	var t: float = clamp(tempo_passado / duracao_segundos, 0.0, 1.0)
	
	# Movimento suave (Interpolação Linear)
	texto.position = posicao_inicio.lerp(posicao_fim, t)
	
	# Fade out nos 20% finais da animação
	if t > 0.8:
		var fade = (t - 0.8) / 0.2
		texto.modulate.a = lerp(1.0, 0.0, fade)
		
		
func _input(event):
	if event.is_action_pressed("pulo") or event.is_action_pressed("atacar"):
		ir_para_proxima_cena()


func ir_para_proxima_cena():
	get_tree().change_scene_to_file(proxima_cena)
