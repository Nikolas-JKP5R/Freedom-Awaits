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
	# Zerou o jogo: para o cronômetro
	GameManager.zerar_jogo()
	duracao_segundos = maxf(duracao_segundos, 45.0)   # tem mais texto (epílogo + créditos)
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

	var resultado := "[color=#ffd75a]Seu tempo: %s    Mortes: %d[/color]" % [GameManager.tempo_formatado(), GameManager.mortes]
	texto.text = "[center]" + Historia.EPILOGO + "\n\n" + resultado + "\n\n\n" + """[font_size=48][b]CRÉDITOS[/b][/font_size]

[b]Criadores:[/b]

João Pedro Gomes Calado
Nikolas Porto Ferreira
Marco Antônio Ramos Duarte
Petrus Reis Furtado

[b]Programação:[/b]

[i]João Pedro Gomes Calado[/i]
"Cada bug corrigido foi um passo mais perto de dar vida a esse mundo. Programar esse jogo foi um desafio que me ensinou muito, e ver tudo funcionando junto no final valeu cada linha de código."

[i]Nikolas Porto Ferreira[/i]
"Foram muitas noites testando e ajustando cada detalhe da lógica do jogo. Ver a mecânica finalmente rodar do jeito que imaginamos foi uma das sensações mais gratificantes desse projeto."

[b]Design:[/b]

[i]Petrus Reis Furtado[/i]
"Pensar em cada tela, cada elemento visual e como o jogador ia sentir a história foi o que mais me motivou. Espero que vocês tenham sentido a atmosfera que a gente quis passar."

[i]Marco Antônio Ramos Duarte[/i]
"Cuidar da parte visual e da experiência do jogador foi um processo de muito aprendizado. Cada escolha de design carrega um pedacinho do que a gente queria contar."

[b]Assets:[/b]

CVSOTN: https://www.spriters-resource.com/playstation/cvsotn/asset/69224/
CVSOTN: https://www.spriters-resource.com/playstation/cvsotn/asset/69226/
CHIERIT: https://chierit.itch.io/boss-demon-slime

Muito obrigado por jogar Freedom Awaits!

[font_size=64][b]FIM[/b][/font_size]""" + "[/center]"

	pos_x = (1152.0 - largura_caixa) / 2.0
	texto.position = Vector2(pos_x, posicao_y_inicio)
	texto.modulate = Color(1, 1, 1, 1)

	# Rola até o fim do texto (a altura real só existe depois de um quadro)
	await get_tree().process_frame
	var altura := maxf(texto.get_content_height(), texto.size.y)
	posicao_y_fim = minf(posicao_y_fim, -altura + 200.0)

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
