class_name Historia
extends RefCounted
# ===============================================================
# HISTÓRIA DO JOGO: a Revolução Haitiana (1791 - 1804)
# Cada parte aparece UMA vez por partida, no momento certo do jogo.
# Para mudar um texto, edite a lista abaixo (cada item = uma fala).
# ===============================================================

const TEXTOS := {
	# Começo da Cena2 (primeira vez na floresta)
	"inicio": [
		"Saint-Domingue, 1791. A colônia francesa mais rica do mundo, movida pelo açúcar e pelo café.",
		"Essa riqueza vinha do trabalho forçado de cerca de meio milhão de africanos escravizados.",
		"Na noite de 14 de agosto, na cerimônia de Bois Caïman, líderes como Dutty Boukman juraram lutar pela liberdade.",
		"Dias depois, as plantações do norte se levantaram. Kervens fugiu das correntes e correu para a floresta.",
		"Ele precisa de força para seguir em frente... e de uma arma para lutar.",
	],
	# Sala do Super Pulo
	"pulo": [
		"1793. A revolta cresceu tanto que a França não conseguia mais controlar a colônia.",
		"Em 1794, o governo francês aboliu a escravidão. A notícia correu entre os revoltosos como esperança.",
		"Com o coração mais leve, Kervens sente que pode saltar mais alto do que nunca.",
	],
	# Cena3 (onde está a espada)
	"espada_fase": [
		"Entre os líderes surgiu Toussaint Louverture, um homem que nasceu escravizado.",
		"Ele transformou grupos de rebeldes em um exército disciplinado e virou general.",
		"Para se juntar às tropas de Toussaint, Kervens precisa de uma arma. Ela está escondida aqui.",
	],
	# Volta para a Cena2 com a espada (os inimigos aparecem)
	"napoleao": [
		"1802. Napoleão Bonaparte enviou milhares de soldados para retomar a colônia.",
		"O objetivo era devolver o poder aos colonos e trazer de volta a escravidão.",
		"A floresta se encheu de inimigos. Agora, com a espada em mãos, Kervens vai lutar.",
	],
	# Entrada da sala do boss
	"boss": [
		"Toussaint foi enganado, preso e levado para a França, onde morreu em 1803.",
		"Antes de partir, ele disse: \"Ao me derrubar, vocês cortaram apenas o tronco da árvore da liberdade.\"",
		"\"Ela brotará de novo pelas raízes, pois elas são profundas e numerosas.\"",
		"Jean-Jacques Dessalines assumiu a luta. Chegou a hora da batalha final contra o exército inimigo.",
	],
	# Quando o boss morre
	"vitoria": [
		"18 de novembro de 1803: a Batalha de Vertières.",
		"O exército francês foi derrotado e deixou a ilha. A liberdade está a um passo.",
		"Pegue a chave e abra o caminho, Kervens.",
	],
}

# Texto mostrado na tela final, antes dos créditos (BBCode)
const EPILOGO := """[font_size=44][b]LIBERDADE[/b][/font_size]

Em 1º de janeiro de 1804, Jean-Jacques Dessalines declarou a independência.

A antiga colônia ganhou o nome de [b]Haiti[/b] — "Ayiti", palavra do povo taíno que quer dizer "terra de montanhas".

O Haiti se tornou o primeiro país independente da América Latina e a primeira nação do mundo fundada por pessoas que se libertaram da escravidão.

A revolução que começou numa noite em Bois Caïman mudou a história das Américas.

Kervens, e milhares como ele, nunca mais seriam escravizados."""


# Mostra uma parte da história (só uma vez por partida)
static func mostrar(id: String, atraso: float = 0.0) -> void:
	if GameManager.historia_vista.has(id) or not TEXTOS.has(id):
		return
	GameManager.historia_vista[id] = true
	var arvore := Engine.get_main_loop() as SceneTree
	if atraso > 0.0:
		await arvore.create_timer(atraso).timeout
	# Espera outro diálogo terminar, se tiver algum aberto
	while DialogManager.is_showing_dialog:
		await arvore.create_timer(0.3).timeout
	if arvore.current_scene == null:
		return
	var linhas: Array[String] = []
	for t in TEXTOS[id]:
		linhas.append(t)
	DialogManager.start_dialog(linhas)


# Chamado pelo Player quando uma fase começa
static func ao_entrar_na_fase(cena: String) -> void:
	var nome := cena.get_file().get_basename()
	match nome:
		"Cena2":
			if GameManager.itens_coletados.has("1"):
				mostrar("napoleao", 0.8)
			else:
				mostrar("inicio", 0.8)
		"salaitem":
			mostrar("pulo", 0.8)
		"Cena3":
			mostrar("espada_fase", 0.8)
		"salaboss":
			mostrar("boss", 0.8)
