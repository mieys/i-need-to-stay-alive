extends RefCounted


const TEXTURE_PATH := "res://assets/map/harita_golgeleri.png"
const TINT := Color(0.28, 0.36, 0.42)
const SUN_SHIFT_X := -3.0
const NODE_NAME := "Gölgeler"
const ShadowsFlag := preload("res://scripts/shadows_flag.gd")
const AFTER_NODES := ["Yer", "Su"]

static var _material: ShaderMaterial = null


static func shadow_material() -> ShaderMaterial:
	if _material == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
render_mode blend_mul;
uniform vec3 tint = vec3(0.28, 0.36, 0.42);
uniform float shift_texels = 3.0; // sola uzatma (bkz. SUN_SHIFT_X): asıl gölge + sağdaki texel'in gölgesi
void fragment() {
	float a = max(texture(TEXTURE, UV).r, texture(TEXTURE, UV + vec2(shift_texels * TEXTURE_PIXEL_SIZE.x, 0.0)).r);
	COLOR = vec4(mix(vec3(1.0), tint, a), 1.0);
}
"""
		_material = ShaderMaterial.new()
		_material.shader = sh
		_material.set_shader_parameter("tint", Vector3(TINT.r, TINT.g, TINT.b))
		_material.set_shader_parameter("shift_texels", -SUN_SHIFT_X)
	return _material


static func attach(harita: Node, map_texture: String = "") -> Sprite2D:
	var tex_path: String = map_texture if map_texture != "" else TEXTURE_PATH
	if map_texture == "" and not ShadowsFlag.map:
		return null
	if harita == null or not ResourceLoader.exists(tex_path) or harita.get_node_or_null(NODE_NAME) != null:
		return null
	var spr := Sprite2D.new()
	spr.name = NODE_NAME
	spr.texture = load(tex_path) as Texture2D
	spr.centered = false
	spr.position = Vector2.ZERO
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.material = shadow_material()
	harita.add_child(spr)
	var idx: int = 0
	for n in AFTER_NODES:
		var c: Node = harita.get_node_or_null(n)
		if c != null:
			idx = maxi(idx, c.get_index() + 1)
	harita.move_child(spr, idx)
	return spr
