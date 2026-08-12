extends CharacterBody2D

@export var velocidade: float = 80.0
@export var vida_maxima: int = 3
@export var distancia_ataque: float = 50.0
@export var dano: int = 1

var vida: int
var player: Node2D = null

var pode_atacar: bool = true
var morto: bool = false

@onready var animated_sprite = $AnimatedSprite2D
@onready var area_deteccao = $AreaDeteccao
@onready var timer_ataque = $TimerAtaque


func _ready():
	vida = vida_maxima
	
	area_deteccao.body_entered.connect(_on_area_deteccao_body_entered)
	area_deteccao.body_exited.connect(_on_area_deteccao_body_exited)
	
	animated_sprite.play("idle")
