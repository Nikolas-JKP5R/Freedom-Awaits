extends Area2D
var player_dentro = null

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body.is_in_group("Player"):
		player_dentro = body
		body.na_escada = true
	
func _on_body_exited(body):
	if body == player_dentro:
		body.na_escada = false
		player_dentro = null
