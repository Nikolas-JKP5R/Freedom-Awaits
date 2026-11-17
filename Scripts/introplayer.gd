extends Node2D

@export var speed: float = 250.0
@export_file("*.tscn") var next_scene: String = "res://Scenes/fases/Introdução.tscn"

var running := false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

func _ready():
	anim.play("idle")

func start_intro():
	running = true
	anim.flip_h = false
	anim.play("run")

func _process(delta):
	if !running:
		return

	position.x += speed * delta

	# Quando sair da tela, muda para a próxima cena
	if position.x >= 1200:
		running = false
		Carregador.mudar_cena(next_scene)
