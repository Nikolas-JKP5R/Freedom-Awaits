extends Node2D
# Deixa o cenário mais bonito em qualquer fase:
#  - vaga-lumes / brasas brilhando e flutuando
#  - poeira fina caindo
#  - vinheta (bordas da tela mais escuras) para dar clima
# Fica dentro do Player e acompanha a câmera.

@export var vaga_lumes: bool = true
@export var poeira: bool = true
@export var vinheta: bool = true
@export_range(0.0, 1.0) var forca_vinheta: float = 0.55
@export var cor_vaga_lume: Color = Color(1.0, 0.85, 0.45)
@export var area_efeito: Vector2 = Vector2(320, 190)   # metade do tamanho da área com partículas


func _ready() -> void:
	z_index = 5
	if vaga_lumes:
		add_child(_criar_vaga_lumes())
	if poeira:
		add_child(_criar_poeira())
	if vinheta:
		add_child(_criar_vinheta())


func _textura_brilho() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 16
	t.height = 16
	return t


func _criar_vaga_lumes() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "VagaLumes"
	p.amount = 40
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.local_coords = false
	p.texture = _textura_brilho()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area_efeito
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, -4)
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 12.0
	p.angular_velocity_min = -20.0
	p.angular_velocity_max = 20.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.6
	var c := Gradient.new()
	c.set_color(0, Color(cor_vaga_lume, 0.0))
	c.set_color(1, Color(cor_vaga_lume, 0.0))
	c.add_point(0.2, Color(cor_vaga_lume, 0.9))
	c.add_point(0.5, Color(cor_vaga_lume, 0.35))
	c.add_point(0.8, Color(cor_vaga_lume, 0.85))
	p.color_ramp = c
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	return p


func _criar_poeira() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Poeira"
	p.amount = 60
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area_efeito
	p.direction = Vector2(0.4, 1)
	p.spread = 25.0
	p.gravity = Vector2(2, 3)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 10.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var c := Gradient.new()
	c.set_color(0, Color(0.9, 0.9, 1.0, 0.0))
	c.set_color(1, Color(0.9, 0.9, 1.0, 0.0))
	c.add_point(0.3, Color(0.9, 0.9, 1.0, 0.35))
	c.add_point(0.7, Color(0.9, 0.9, 1.0, 0.25))
	p.color_ramp = c
	return p


func _criar_vinheta() -> CanvasLayer:
	var camada := CanvasLayer.new()
	camada.name = "Vinheta"
	camada.layer = 5   # abaixo do diálogo (10) e do inventário (50)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float forca = 0.55;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	uv.x *= 1.4;
	float d = length(uv);
	float v = smoothstep(0.35, 0.85, d) * forca;
	COLOR = vec4(0.02, 0.0, 0.05, v);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("forca", forca_vinheta)
	r.material = mat
	camada.add_child(r)
	return camada
