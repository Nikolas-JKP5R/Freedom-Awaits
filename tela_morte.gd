extends Control

func _ready():
	visible = false


func mostrar():
	visible = true


func _on_button_pressed():
	get_tree().reload_current_scene()
