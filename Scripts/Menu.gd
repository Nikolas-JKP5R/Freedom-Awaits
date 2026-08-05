extends Control

@onready var player = $introplayer

var started := false

func _ready() -> void:
	$VBoxContainer/Start.grab_focus()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()	

func _on_start_pressed() -> void:
	if started:
		return

	started = true

	# Esconde o menu
	$VBoxContainer.visible = false

	# Faz o personagem começar a correr
	player.start_intro()

func _on_exit_pressed() -> void:
	get_tree().quit()
