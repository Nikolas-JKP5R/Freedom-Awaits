extends Control

@onready var player = $introplayer
@onready var config_menu = $ConfigMenu

var started := false


func _ready() -> void:
	config_menu.visible = false
	config_menu.fechado.connect(_on_config_fechada)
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


func _on_config_pressed() -> void:
	if started:
		return

	$VBoxContainer.visible = false
	config_menu.abrir()


func _on_config_fechada() -> void:
	$VBoxContainer.visible = true
	$VBoxContainer/Config.grab_focus()


func _on_exit_pressed() -> void:
	get_tree().quit()
