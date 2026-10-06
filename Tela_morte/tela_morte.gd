extends Control

@onready var botao = $Button

func _ready():
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func mostrar():
	visible = true
	get_tree().paused = true
	botao.grab_focus()  # dá foco ao botão para o controle funcionar


func _on_button_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()
