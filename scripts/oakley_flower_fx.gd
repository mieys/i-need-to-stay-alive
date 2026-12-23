extends Node2D


const FlowerShader := preload("res://shaders/oakley_yildiz_cicegi.gdshader")

const FOOT_Y := 20.0
const CROWN_R: Array[float] = [10.0, 14.0, 18.0]
const GROW_TIME := 0.5
const BIRTH_DELAY := 1.0
const QUAD_ORIGIN := Vector2(-34.0, -30.0)
const QUAD_SIZE := Vector2(68.0, 70.0)
enum { LAYER_GROUND, LAYER_BACK, LAYER_FRONT }
const LAYER_NAMES: Array[String] = ["FxGround", "FxBack", "FxFront"]
const GROUND_HALF_W := 22.0
const GROUND_HEIGHT := 22.0
const GROUND_FOOT := FOOT_Y - 1.0 + 10.0 + 1.0

static var _layer_tex: Array[Texture2D] = []

var flower: Node2D = null


func get_night_glow_energy() -> float:
	if is_instance_valid(flower) and flower.has_method("get_night_glow_energy"):
		return flower.call("get_night_glow_energy")
	return 1.0


static func grow_k(grow_age: float) -> float:
	return clampf(grow_age / GROW_TIME, 0.0, 1.0)


static func crown_radius(s_from: int, s_to: int, grow_age: float) -> float:
	var a: float = CROWN_R[s_from] if s_from >= 0 else 0.0
	return lerpf(a, CROWN_R[s_to], 1.0 - pow(1.0 - grow_k(grow_age), 3.0))


static func layer_texture(layer: int) -> Texture2D:
	if _layer_tex.is_empty():
		for l in 3:
			var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			img.set_pixel(0, 0, Color(float(l) * 0.5, 0.0, 0.0, 1.0))
			_layer_tex.append(ImageTexture.create_from_image(img))
	return _layer_tex[layer]


static func make_material(flower_seed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FlowerShader
	m.set_shader_parameter("seed", flower_seed)
	m.set_shader_parameter("origin", QUAD_ORIGIN)
	m.set_shader_parameter("size", QUAD_SIZE)
	return m


static func make_quad(mat: ShaderMaterial, layer: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = LAYER_NAMES[layer]
	s.texture = layer_texture(layer)
	s.centered = false
	s.position = QUAD_ORIGIN
	s.scale = QUAD_SIZE
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.material = mat
	return s


static func set_stage(mat: ShaderMaterial, s_from: int, s_to: int) -> void:
	mat.set_shader_parameter("from_stage", s_from)
	mat.set_shader_parameter("stage", s_to)


static func update_material(mat: ShaderMaterial, age: float, s_from: int, s_to: int, grow_age: float) -> void:
	mat.set_shader_parameter("t", age)
	mat.set_shader_parameter("grow", grow_k(grow_age))
	mat.set_shader_parameter("rad", crown_radius(s_from, s_to, grow_age))
