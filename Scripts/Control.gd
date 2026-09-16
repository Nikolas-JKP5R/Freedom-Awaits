extends Control

@onready var texto: RichTextLabel = $TextoAnimado

@export var duracao_segundos: float = 10.0
@export var largura_caixa: float = 900.0
@export var altura_caixa: float = 500.0
@export var posicao_y_inicio: float = 648.0
@export var posicao_y_fim: float = -altura_caixa
@export var proxima_cena := "res://Scenes/fases/Jogo.tscn"

var tempo_passado := 0.0
var pos_x: float

func _ready() -> void:
	# Tamanho fixo da caixa de texto (não deixa o BBCode cortar o conteúdo)
	texto.custom_minimum_size = Vector2(largura_caixa, altura_caixa)
	texto.size = Vector2(largura_caixa, altura_caixa)

	# Ativa quebra automática de linha e desliga o scroll (senão corta o texto)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.scroll_active = false
	texto.fit_content = true
	texto.bbcode_enabled = true

	# Centraliza o texto dentro da caixa
	texto.text = "[center]" + """Nas sombras da colônia de Saint-Domingue, onde o sofrimento ecoava entre plantações e correntes, um levante começou a tomar forma. A Revolução Haitiana surgia como um grito de liberdade contra anos de opressão e injustiça.

Entre aqueles que se recusaram a aceitar o destino imposto, estava Kervens.

Filho da terra e forjado pela dor, Kervens não era apenas mais um homem — ele era parte da chama que crescia. Cada passo seu carregava o peso de um povo inteiro, cada decisão moldava o futuro de uma nação ainda por nascer.

Agora, o chamado é inevitável.

Os inimigos se erguem, tentando esmagar a revolta antes que ela floresça. Mas a liberdade não recua.

Kervens deve se preparar.

Pegue suas armas.
Erga-se contra aqueles que tentam te silenciar.
Lute não apenas por si mesmo… mas por todos.

A revolução começou — e você faz parte dela.
APERTE ESPAÇO OU X PARA COMEÇAR.""" + "[/center]"

	# Centraliza horizontalmente na tela (1152 de largura)
	pos_x = (1152.0 - largura_caixa) / 2.0
	texto.position = Vector2(pos_x, posicao_y_inicio)
	texto.modulate = Color(1, 1, 1, 1)

func _process(delta: float) -> void:
	tempo_passado += delta
	var t: float = clamp(tempo_passado / duracao_segundos, 0.0, 1.0)

	var y: float = lerp(posicao_y_inicio, posicao_y_fim, t)
	texto.position = Vector2(pos_x, y)

	if t > 0.8:
		var fade = (t - 0.8) / 0.2
		texto.modulate.a = lerp(1.0, 0.0, fade)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pulo") or event.is_action_pressed("atacar"):
		ir_para_proxima_cena()

func ir_para_proxima_cena() -> void:
	get_tree().change_scene_to_file(proxima_cena)
