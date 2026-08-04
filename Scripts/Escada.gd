extends Area2D

var player_dentro = null

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body.is_in_group("Player"):
		player_dentro = body

func _on_body_exited(body):
	if body == player_dentro:
		player_dentro = null

func _process(delta):
	if player_dentro:
		if Input.is_action_pressed("ui_up"):
			player_dentro.velocity.y = -150
		elif Input.is_action_pressed("ui_down"):
			player_dentro.velocity.y = 150
