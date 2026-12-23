extends Node2D

const DIR := "res://tools/proto_20261223/zaman_kirilmasi/"
const DUR := 6.0
const HIT := 0.32
const CLOSE := 0.55

var variant: String = "A"
var host: Node2D = null
var _t: float = 0.0
var _layer: CanvasLayer = null
var _rect: ColorRect = null
var _w: ShaderMaterial = null
var _obj: Sprite2D = null
var _o: ShaderMaterial = null
var _center: Vector2 = Vector2.ZERO


static func eo(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


static func ss(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func slowing() -> bool:
	return _t >= HIT and _t < HIT + DUR


static func seeds() -> PackedVector2Array:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var out := PackedVector2Array()
	for ring: Array in [[13.0, 4], [40.0, 7], [84.0, 10], [150.0, 13]]:
		var n: int = ring[1]
		var a0: float = r.randf() * TAU
		for i in n:
			var a: float = a0 + (float(i) + r.randf_range(-0.36, 0.36)) * TAU / float(n)
			out.append(Vector2.from_angle(a) * float(ring[0]) * r.randf_range(0.72, 1.28) * Vector2(1.0, 0.85))
	return out


func _ready() -> void:
	z_index = 1
	_center = host.global_position
	_w = ShaderMaterial.new()
	_w.shader = load(DIR + "dunya.gdshader")
	_layer = CanvasLayer.new()
	_layer.layer = 1
	add_child(_layer)
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _w
	_layer.add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	match variant:
		"A":
			_w.set_shader_parameter("tint", Vector3(0.66, 0.90, 1.18))
			_make("saat.gdshader", Vector2(128, 96))
		"B":
			_w.set_shader_parameter("tint", Vector3(0.80, 0.84, 1.20))
			_w.set_shader_parameter("glow_col", Vector3(0.88, 0.94, 1.0))
			_w.set_shader_parameter("seeds", seeds())
		"C":
			_w.set_shader_parameter("tint", Vector3(1.20, 1.0, 0.74))
			_w.set_shader_parameter("glow_col", Vector3(1.0, 0.90, 0.62))
			_w.set_shader_parameter("keep_sat", 0.3)
			_make("kum.gdshader", Vector2(80, 80))


func _make(sh: String, sz: Vector2) -> void:
	_o = ShaderMaterial.new()
	_o.shader = load(DIR + sh)
	_o.set_shader_parameter("size", sz)
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_obj = Sprite2D.new()
	_obj.texture = ImageTexture.create_from_image(img)
	_obj.scale = sz
	_obj.material = _o
	add_child(_obj)


func _process(delta: float) -> void:
	_t += delta
	var a: float = _t - HIT
	var left: float = DUR - a
	var end: float = ss((left) / CLOSE) if left < CLOSE else 1.0
	if _t > HIT + DUR + 0.6:
		queue_free()
		return
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var tl: Vector2 = inv * Vector2.ZERO
	_w.set_shader_parameter("view_tl", tl)
	_w.set_shader_parameter("view_size", inv * vs - tl)
	var c: Vector2 = _center if left > CLOSE else host.global_position
	_w.set_shader_parameter("center", c + Vector2(0, 8))
	_w.set_shader_parameter("heroes", PackedVector2Array([host.global_position + Vector2(0, 2)]))
	var front: float = 0.0
	var fk: float = 0.0
	if a > 0.0 and left > CLOSE:
		front = 14.0 + 760.0 * pow(clampf(a / 0.85, 0.0, 1.0), 1.35) if a < 0.85 else 2000.0
		fk = 1.0 - ss((a - 0.35) / 0.5)
	elif left <= CLOSE and left > 0.0:
		front = 700.0 * pow(left / CLOSE, 1.2)
		fk = ss((CLOSE - left) / 0.2) * 0.8
	_w.set_shader_parameter("front", front)
	_w.set_shader_parameter("front_k", fk)
	_w.set_shader_parameter("grade", 0.0 if a < 0.0 or left < 0.0 else 0.85)
	_w.set_shader_parameter("tick", exp(-fposmod(a, 1.0) * 5.0) if a > 0.9 else 0.0)
	if variant == "B":
		var ck: float = 0.0
		var cl: float = 0.0
		if a > 0.0 and left > 0.0:
			ck = (0.55 + 0.45 * exp(-a * 2.2) + 0.12 * a / DUR) * end
			cl = (0.4 + 0.6 * exp(-a * 2.6)) * end
		_w.set_shader_parameter("cracks", ck)
		_w.set_shader_parameter("crack_line", cl)
	if _obj == null:
		return
	if variant == "A":
		_obj.global_position = (host.global_position + Vector2(0, 14)).round()
		var open: float = eo(_t / 0.22)
		var out: float = 1.0 - ss((-left) / 0.45) if left < 0.0 else 1.0
		_o.set_shader_parameter("grow", (0.55 + 0.45 * open) * (1.0 + 0.12 * (1.0 - out)))
		_o.set_shader_parameter("alpha", open * out)
		_o.set_shader_parameter("t", _t)
		var br: float = 0.0
		if a > 0.0:
			br = (1.0 + 0.5 * exp(-a * 7.0)) * eo(a / 0.1) * end
		_o.set_shader_parameter("broken", br)
		var m: float = 0.0
		if a < 0.0:
			m = -TAU * 2.0 * (1.0 - _t / HIT) * (1.0 - _t / HIT)
		elif left > 0.0:
			var n: float = floorf(a)
			m = TAU / 6.0 * (n + eo((a - n) / 0.14) - 1.0) if a >= 1.0 else 0.0
		else:
			m = TAU * 2.0 * eo(-left / 0.5)
		_o.set_shader_parameter("min_a", m)
		_o.set_shader_parameter("hour_a", m / 12.0 - TAU / 6.0)
	else:
		_obj.global_position = (host.global_position + Vector2(0, -14)).round()
		var op: float = eo(_t / 0.2)
		var ou: float = 1.0 - ss((-left) / 0.4) if left < 0.0 else 1.0
		_o.set_shader_parameter("grow", 0.7 + 0.3 * op)
		_o.set_shader_parameter("alpha", 0.8 * op * ou)
		_o.set_shader_parameter("rot", PI * (1.0 - eo(_t / HIT)) + PI * eo(-left / 0.4) * float(left < 0.0))
		_o.set_shader_parameter("left", clampf(left / DUR, 0.0, 1.0))
