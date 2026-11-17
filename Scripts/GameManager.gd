extends Node

var pode_pulo_duplo: bool = false
var pode_atacar: bool = false
var vida_max: int = 5
var vida_atual: int = 5
var itens_coletados := {}
var spawn_id: String = ""
# Itens do inventário: { "nome": String, "textura": Texture2D }
var inventario: Array[Dictionary] = []
var mortes: int = 0
var historia_vista := {}      # partes da história já mostradas nesta partida

# Tempo de jogo: começa ao apertar "Jogar" e não para (nem na pausa, diálogo ou morte).
# Só para ao sair para o menu, fechar o jogo ou zerar.
var tempo_jogo: float = 0.0
var cronometro_ativo: bool = false
var jogo_zerado: bool = false

const CENA_MENU := "res://Scenes/fases/Menu.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # continua contando com o jogo pausado


func _process(delta: float) -> void:
	if jogo_zerado:
		return
	# Também conta se a fase foi aberta direto pelo editor (F6)
	if cronometro_ativo or get_tree().get_first_node_in_group("Player") != null:
		tempo_jogo += delta


func zerar_jogo() -> void:
	jogo_zerado = true
	cronometro_ativo = false


func adicionar_ao_inventario(nome_item: String, textura: Texture2D) -> void:
	inventario.append({"nome": nome_item, "textura": textura})


# Tempo de jogo formatado: "05:32" ou "1:05:32"
@warning_ignore("integer_division")
func tempo_formatado() -> String:
	var total := int(tempo_jogo)
	var h := total / 3600
	var m := (total % 3600) / 60
	var s := total % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, s]
	return "%02d:%02d" % [m, s]


# Zera tudo para começar do zero
func novo_jogo() -> void:
	pode_pulo_duplo = false
	pode_atacar = false
	vida_atual = vida_max
	itens_coletados = {}
	spawn_id = ""
	inventario = []
	mortes = 0
	historia_vista = {}
	tempo_jogo = 0.0
	jogo_zerado = false
	cronometro_ativo = true


func ir_para_menu() -> void:
	cronometro_ativo = false
	jogo_zerado = true   # saiu da partida: para de contar
	get_tree().paused = false
	vida_atual = vida_max
	Carregador.mudar_cena(CENA_MENU)
