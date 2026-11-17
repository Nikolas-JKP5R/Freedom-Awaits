extends Node2D
# ===============================================================
# LINHA DE VISÃO: o personagem não vê o outro lado das paredes.
# 1) Cria oclusores (sombras) a partir das colisões dos tiles/paredes
# 2) Um shader escurece tudo que fica atrás de uma parede em relação ao player
# Fica dentro do Player. Não aparece no minimapa (camada de visibilidade 2).
# ===============================================================

@export var ativo: bool = true
@export_range(0.0, 1.0) var escuridao: float = 0.9   # 1 = preto total atrás das paredes
@export var borda_visivel: float = 30.0              # quanto da parede continua visível
@export var altura_olhos: float = -10.0              # de onde o personagem "olha"

const CODIGO_SHADER := """
shader_type canvas_item;
render_mode unshaded;

uniform vec2 olho_uv;   // posição do olho na tela (0..1)
uniform float escuridao = 0.9;
uniform float borda = 10.0;

void fragment() {
	vec2 olho = screen_uv_to_sdf(olho_uv);
	vec2 alvo = screen_uv_to_sdf(SCREEN_UV);
	vec2 d = alvo - olho;
	float dist = length(d);
	float visivel = 1.0;
	if (dist > 2.0) {
		vec2 dir = d / dist;
		float t = 0.0;
		bool saiu = false;   // ignora a parede se o olho começar dentro dela
		for (int i = 0; i < 72; i++) {
			if (t >= dist) break;
			float s = texture_sdf(olho + dir * t);
			if (s > 0.5) {
				saiu = true;
			} else if (saiu) {
				visivel = smoothstep(borda, 0.0, dist - t);
				break;
			}
			t += max(abs(s), 1.5);
		}
	}
	COLOR = vec4(0.0, 0.0, 0.03, (1.0 - visivel) * escuridao);
}
"""

static var _tilesets_prontos := {}

var _sombra: ColorRect
var _material: ShaderMaterial


func _ready() -> void:
	if not ativo:
		return
	_criar_sombra()
	_preparar_oclusores.call_deferred()
	# A barra de vida fica presa ao player no mundo: deixa ela por cima da sombra
	var hud := get_parent().get_node_or_null("HudVida") as CanvasItem
	if hud:
		hud.z_index = 60
		hud.z_as_relative = false


func _process(_delta: float) -> void:
	if _material:
		# Converte a posição do olho (mundo) para a posição na tela (0..1)
		var vp := get_viewport()
		var na_tela: Vector2 = vp.get_canvas_transform() * (global_position + Vector2(0, altura_olhos))
		_material.set_shader_parameter("olho_uv", na_tela / vp.get_visible_rect().size)


func _criar_sombra() -> void:
	_material = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = CODIGO_SHADER
	_material.shader = sh
	_material.set_shader_parameter("escuridao", escuridao)
	_material.set_shader_parameter("borda", borda_visivel)

	_sombra = ColorRect.new()
	_sombra.material = _material
	_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sombra.size = Vector2(1600, 1000)
	_sombra.position = -_sombra.size / 2.0
	_sombra.z_index = 50
	_sombra.z_as_relative = false
	_sombra.visibility_layer = 2   # o minimapa só desenha a camada 1
	add_child(_sombra)


func _preparar_oclusores() -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	# Tiles com colisão viram oclusores
	for tm in cena.find_children("*", "TileMapLayer", true, false):
		if tm.tile_set and tm.collision_enabled:
			_oclusores_do_tileset(tm.tile_set)
			tm.occlusion_enabled = true
	# Paredes feitas com StaticBody2D também
	for corpo in cena.find_children("*", "StaticBody2D", true, false):
		for forma in corpo.get_children():
			_oclusor_da_forma(forma)


func _oclusores_do_tileset(ts: TileSet) -> void:
	var id := ts.get_instance_id()
	if _tilesets_prontos.has(id) and is_instance_valid(instance_from_id(id)):
		return
	_tilesets_prontos[id] = true
	if ts.get_physics_layers_count() == 0:
		return
	var camada := ts.get_occlusion_layers_count()
	ts.add_occlusion_layer()
	ts.set_occlusion_layer_sdf_collision(camada, true)

	for i in ts.get_source_count():
		var fonte := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
		if fonte == null:
			continue
		for t in fonte.get_tiles_count():
			var coords := fonte.get_tile_id(t)
			for a in fonte.get_alternative_tiles_count(coords):
				var dados := fonte.get_tile_data(coords, fonte.get_alternative_tile_id(coords, a))
				if dados == null:
					continue
				var poligonos: Array[PackedVector2Array] = []
				for fisica in ts.get_physics_layers_count():
					for p in dados.get_collision_polygons_count(fisica):
						var pts := dados.get_collision_polygon_points(fisica, p)
						if pts.size() >= 3:
							poligonos.append(pts)
				if poligonos.is_empty():
					continue
				if dados.has_method("set_occluder_polygons_count"):
					dados.set_occluder_polygons_count(camada, poligonos.size())
					for k in poligonos.size():
						var oc := OccluderPolygon2D.new()
						oc.polygon = poligonos[k]
						dados.set_occluder_polygon(camada, k, oc)
				else:
					var oc := OccluderPolygon2D.new()
					oc.polygon = poligonos[0]
					dados.set_occluder(camada, oc)


func _oclusor_da_forma(forma: Node) -> void:
	var pontos := PackedVector2Array()
	if forma is CollisionShape2D and forma.shape is RectangleShape2D and not forma.disabled:
		var e: Vector2 = forma.shape.size / 2.0
		pontos = PackedVector2Array([Vector2(-e.x, -e.y), Vector2(e.x, -e.y), Vector2(e.x, e.y), Vector2(-e.x, e.y)])
	elif forma is CollisionPolygon2D and not forma.disabled:
		pontos = forma.polygon
	if pontos.size() < 3:
		return
	var oc := LightOccluder2D.new()
	oc.occluder = OccluderPolygon2D.new()
	oc.occluder.polygon = pontos
	oc.sdf_collision = true
	forma.add_child(oc)
