extends Control

@onready var texto: RichTextLabel = $TextoAnimado

@export var duracao_segundos: float = 20.0
@export var largura_caixa: float = 900.0
@export var altura_caixa: float = 500.0
@export var posicao_y_inicio: float = 648.0
@export var posicao_y_fim: float = -altura_caixa
@export var proxima_cena := "res://Scenes/fases/Menu.tscn"
@export var caminho_fonte_pixelada := "res://Fonts/sua_fonte_pixelada.ttf"
@export var tamanho_fonte := 28

var tempo_passado := 0.0
var pos_x: float
var fundo: ColorRect

func _ready() -> void:
	criar_fundo_preto()
	configurar_texto()

func criar_fundo_preto() -> void:
	fundo = ColorRect.new()
	fundo.color = Color.BLACK
	fundo.size = Vector2(1152, 648)
	fundo.position = Vector2(0, 0)
	add_child(fundo)
	move_child(fundo, 0)

func configurar_texto() -> void:
	texto.custom_minimum_size = Vector2(largura_caixa, altura_caixa)
	texto.size = Vector2(largura_caixa, altura_caixa)

	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.scroll_active = false
	texto.fit_content = true
	texto.bbcode_enabled = true

	# Fonte opcional: só usa se o arquivo existir
	var fonte_pixelada = null
	if caminho_fonte_pixelada != "" and ResourceLoader.exists(caminho_fonte_pixelada):
		fonte_pixelada = load(caminho_fonte_pixelada)
	if fonte_pixelada:
		texto.add_theme_font_override("normal_font", fonte_pixelada)
		texto.add_theme_font_override("bold_font", fonte_pixelada)
	texto.add_theme_font_size_override("normal_font_size", tamanho_fonte)
	texto.add_theme_font_size_override("bold_font_size", tamanho_fonte)
	texto.add_theme_font_size_override("italics_font_size", tamanho_fonte)

	texto.add_theme_color_override("default_color", Color.WHITE)

	texto.text = "[center]" + """[font_size=48][b]INTRODUÇÃO[/b][/font_size]

[color=#ffd75a]Saint-Domingue, 1791[/color]

Nas sombras da colônia mais rica do Caribe, o sofrimento ecoava entre as plantações e o som das correntes. Foi ali que um levante começou a tomar forma: a Revolução Haitiana, um grito de liberdade contra séculos de opressão e injustiça.

Entre aqueles que se recusaram a aceitar o destino imposto, estava Kervens.

Filho daquela terra e forjado pela dor, Kervens não era apenas mais um homem — era parte da chama que crescia. Cada passo seu carregava o peso de um povo inteiro, e cada escolha ajudava a moldar o futuro de uma nação que ainda estava por nascer.

Agora, o chamado é inevitável.

Os inimigos se erguem para esmagar a revolta antes que ela floresça. Mas a liberdade não recua.

Kervens precisa se preparar.

Encontre sua arma.
Erga-se contra aqueles que tentam silenciar o seu povo.
Lute não apenas por você... mas por todos.

A revolução começou — e você faz parte dela.


[color=#ffd75a]Aperte ESPAÇO para começar[/color]""" + "[/center]"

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

	if t >= 1.0:
		ir_para_proxima_cena()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pulo") or event.is_action_pressed("atacar"):
		ir_para_proxima_cena()

func ir_para_proxima_cena() -> void:
	Carregador.mudar_cena(proxima_cena)
