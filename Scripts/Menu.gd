extends Control

func _ready() -> void:
	$VBoxContainer/Start.grab_focus()


func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/fases/Introdução.tscn")


func _on_exit_pressed() -> void:
	get_tree().quit()
