extends RefCounted


const SHADER := preload("res://shaders/fx_pixel_glow.gdshader")
const GLOW := 0.55
const CORE := 0.22
const BREATH := 5.0

static var _mats: Dictionary = {}


static func material(cell_px: Vector2, additive: bool = false, strength: float = 1.0) -> ShaderMaterial:
	if GLOW <= 0.0 or strength <= 0.0:
		return null
	var key: String = "%s|%s|%.3f" % [cell_px, additive, strength]
	if _mats.has(key):
		return _mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("glow", GLOW * strength)
	mat.set_shader_parameter("glow_core", CORE)
	mat.set_shader_parameter("breath_speed", BREATH)
	mat.set_shader_parameter("cell_px", cell_px)
	mat.set_shader_parameter("additive", additive)
	_mats[key] = mat
	return mat
