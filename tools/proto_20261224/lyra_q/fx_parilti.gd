extends Sprite2D

const DUR := 0.42
const DEEP: Array[Color] = [Color8(96, 164, 238), Color8(244, 128, 44)]
const PALE: Array[Color] = [Color8(238, 250, 255), Color8(255, 242, 178)]

var target_set: int = 0
var _t := 0.0


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://tools/proto_20261224/lyra_q/parilti.gdshader")
	m.set_shader_parameter("deep", DEEP[target_set])
	m.set_shader_parameter("pale", PALE[target_set])
	material = m
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	_sync()


func _process(delta: float) -> void:
	_t += delta
	if _t >= DUR:
		queue_free()
		return
	_sync()


func _sync() -> void:
	var a: AnimatedSprite2D = get_parent().get("anim")
	texture = a.sprite_frames.get_frame_texture(a.animation, a.frame)
	position = a.position
	offset = a.offset
	scale = a.scale
	flip_h = a.flip_h
	(material as ShaderMaterial).set_shader_parameter("progress", _t / DUR)
