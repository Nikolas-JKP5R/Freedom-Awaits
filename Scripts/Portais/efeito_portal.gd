extends Node2D
class_name EfeitoPortal
# Efeito visual de portal mágico: brilho pulsando, redemoinho girando,
# núcleo de luz e faíscas subindo. Pode ser usado em qualquer portal.

@export var raio: Vector2 = Vector2(24, 34)                 # tamanho (largura/altura) do portal
@export var cor_principal: Color = Color(0.62, 0.35, 1.0)    # roxo (mesma cor do ícone do Super Pulo)
@export var cor_brilho: Color = Color(0.55, 0.9, 1.0)        # azul claro no centro
@export var velocidade_giro: float = 1.6
@export var faiscas: bool = true
@export_enum("oval", "faixa") var formato: String = "oval"   # faixa = buraco no chão com luz subindo

var _t := 0.0


func _ready() -> void:
	z_index = 5   # na frente do cenário, atrás do player
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD   # luz "acesa"
	material = mat
	if faiscas:
		add_child(_criar_faiscas())


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if formato == "faixa":
		_desenhar_faixa()
		return
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)          # 0..1, pulsa
	var piscar := 0.85 + 0.15 * sin(_t * 11.0)       # cintilação rápida

	# Halo grande e suave (pulsa)
	for i in range(6, 0, -1):
		var k := float(i) / 6.0
		var r := raio * (1.0 + 0.4 * k) * (1.0 + 0.06 * pulso)
		_elipse(r, Color(cor_principal, 0.035 + 0.025 * pulso))

	# Interior do portal
	_elipse(raio, Color(cor_principal * 0.55, 0.55))

	# Redemoinho: arcos girando em sentidos opostos
	for anel in 4:
		var escala := 1.0 - anel * 0.2
		var sentido := 1.0 if anel % 2 == 0 else -1.0
		var ang := _t * velocidade_giro * sentido * (1.0 + anel * 0.35) + anel
		var cor := cor_principal.lerp(cor_brilho, anel / 3.0)
		_arco_eliptico(raio * escala, ang, PI * 1.1, Color(cor, 0.75 * piscar), 2.0)
		_arco_eliptico(raio * escala, ang + PI, PI * 0.6, Color(cor, 0.45 * piscar), 1.5)

	# Núcleo de luz no centro
	var nucleo := raio * (0.35 + 0.08 * pulso)
	_elipse(nucleo * 1.8, Color(cor_brilho, 0.12 * piscar))
	_elipse(nucleo, Color(cor_brilho, 0.35 * piscar))
	_elipse(nucleo * 0.45, Color(1, 1, 1, 0.5 * piscar))

	# Borda brilhante
	_arco_eliptico(raio, 0.0, TAU, Color(cor_brilho, 0.55 + 0.35 * pulso), 1.5)


# Buraco no chão: luz saindo de dentro, ondas brilhando e um feixe subindo
func _desenhar_faixa() -> void:
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)
	var piscar := 0.85 + 0.15 * sin(_t * 11.0)
	var meia := raio   # metade da largura/altura do buraco

	# Interior iluminado (mais forte no fundo)
	draw_rect(Rect2(-meia, meia * 2.0), Color(cor_principal * 0.6, 0.55))
	for i in 5:
		var k := float(i) / 5.0
		var r := Rect2(Vector2(-meia.x, -meia.y + meia.y * 2.0 * k), Vector2(meia.x * 2.0, meia.y * 2.0 * (1.0 - k)))
		draw_rect(r, Color(cor_brilho, 0.06 + 0.04 * pulso))

	# Feixe de luz subindo do buraco (vai sumindo para cima)
	var altura_feixe := 46.0 + 6.0 * pulso
	for i in 8:
		var k := float(i) / 8.0
		var h := altura_feixe * (1.0 - k)
		var largura := meia.x * (1.0 - 0.15 * k)
		draw_rect(Rect2(-largura, -meia.y - h, largura * 2.0, h), Color(cor_principal, 0.025 + 0.015 * pulso))

	# Ondas de luz se movendo dentro do buraco
	for onda in 3:
		var pts := PackedVector2Array()
		var y_base := -meia.y + meia.y * 2.0 * (onda + 1) / 4.0
		for i in 33:
			var x := -meia.x + meia.x * 2.0 * i / 32.0
			var y := y_base + sin(x * 0.18 + _t * (2.5 + onda) + onda) * 2.0
			pts.append(Vector2(x, y))
		draw_polyline(pts, Color(cor_brilho, 0.55 * piscar), 1.5, true)

	# Borda brilhante na boca do buraco
	draw_line(Vector2(-meia.x, -meia.y), Vector2(meia.x, -meia.y), Color(1, 1, 0.85, 0.6 + 0.3 * pulso), 2.0, true)


func _elipse(r: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, cor)


func _arco_eliptico(r: Vector2, inicio: float, abertura: float, cor: Color, largura: float) -> void:
	var pts := PackedVector2Array()
	var n := maxi(8, int(abertura * 10.0))
	for i in n + 1:
		var a := inicio + abertura * i / n
		pts.append(Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, cor, largura, true)


func _criar_faiscas() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 28
	p.lifetime = 1.6
	p.preprocess = 1.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(raio.x * 0.8, raio.y * 0.8)
	if formato == "faixa":
		p.amount = 40
		p.lifetime = 2.0
		p.preprocess = 2.0
		p.gravity = Vector2(0, -22)
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = Vector2(0, -18)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 14.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var c := Gradient.new()
	c.set_color(0, Color(1, 1, 1, 0.0))
	c.set_color(1, Color(cor_principal, 0.0))
	c.add_point(0.15, Color(1, 1, 1, 1.0))
	c.add_point(0.5, Color(cor_brilho, 0.9))
	p.color_ramp = c
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	return p
