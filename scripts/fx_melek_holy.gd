extends Node2D


const BakedFx := preload("res://scripts/baked_fx.gd")
const BACK_FRAMES := preload("res://assets/fx/baked/melek_holy_back_frames.tres")
const FRONT_FRAMES := preload("res://assets/fx/baked/melek_holy_front_frames.tres")
const RING_SHADER := preload("res://shaders/melek_holy_ring.gdshader")
const NightGlowScript := preload("res://scripts/night_glow.gd")
const TEXEL := 1.212

const RADIUS := 260.0
const ALLY_RING_RADIUS := 130.0
const LIFE := 1.5
const BODY_CENTER := Vector2(0, -4)
const RING_TIME := 0.65
const RING_INNER := 0.86
const RING_GLOW_PX := 9.0
const RING_FADE_FROM := 0.45
const RING_LIGHT_POINTS := 33
const RING_LIGHT_PARTS := 2
const RING_LIGHT_ARC := TAU / RING_LIGHT_PARTS * 47.0 / 48.0

const GOLD := Color(1.0, 0.82, 0.22)
const GOLD_LIGHT := Color(1.0, 0.95, 0.6)

var ring_world_radius: float = RADIUS

var _host: Node2D = null
var _t: float = 0.0
var _front: Node2D = null
var _ring: Node2D = null
var _ring_mat: ShaderMaterial = null


func _ready() -> void:
	show_behind_parent = true
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_host = get_parent() as Node2D
	BakedFx.attach(self, BACK_FRAMES, TEXEL, false)
	_front = Node2D.new()
	_front.z_index = 0
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	BakedFx.attach(_front, FRONT_FRAMES, TEXEL, false)
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = RING_SHADER
	_ring_mat.set_shader_parameter("center", BODY_CENTER)
	_ring_mat.set_shader_parameter("texel", TEXEL)
	_ring_mat.set_shader_parameter("glow_px", RING_GLOW_PX)
	_ring_mat.set_shader_parameter("col1", GOLD)
	_ring_mat.set_shader_parameter("col2", GOLD_LIGHT)
	_ring = Node2D.new()
	_ring.material = _ring_mat
	_ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ring.draw.connect(_draw_ring)
	_front.add_child(_ring)
	for i in RING_LIGHT_PARTS:
		var light := RingLight.new()
		light.fx = self
		light.from_angle = TAU * float(i) / float(RING_LIGHT_PARTS)
		light.position = BODY_CENTER
		light.ready.connect(func() -> void: NightGlowScript.attach(light, {"color": GOLD_LIGHT, "radius": 48.0, "energy": 0.7}))
		_front.add_child(light)
	if _host != null:
		_host.add_child.call_deferred(_front)


func _exit_tree() -> void:
	if _front != null and is_instance_valid(_front):
		_front.queue_free()


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE or _host == null or not is_instance_valid(_host):
		queue_free()
		return
	var rk: float = _t / RING_TIME
	if rk < 1.0:
		_ring_mat.set_shader_parameter("radius1", ring_radius())
		_ring_mat.set_shader_parameter("radius2", ring_radius() * RING_INNER)
		_ring_mat.set_shader_parameter("fade", ring_alpha())
		_ring.queue_redraw()
	elif _ring.visible:
		_ring.visible = false


func _draw_ring() -> void:
	var r: float = ring_radius() + (RING_GLOW_PX + 2.0) * TEXEL
	_ring.draw_rect(Rect2(BODY_CENTER - Vector2(r, r), Vector2(r, r) * 2.0), Color.WHITE)


func ring_radius() -> float:
	var k: float = 1.0 - clampf(_t / RING_TIME, 0.0, 1.0)
	return ring_world_radius / maxf(0.01, absf(global_scale.x)) * (1.0 - k * k)


func ring_alpha() -> float:
	return 1.0 - smoothstep(RING_FADE_FROM, 1.0, _t / RING_TIME)


func get_night_glow_energy() -> float:
	return clampf(minf(_t / 0.15, (LIFE - _t) / 0.4), 0.0, 1.0)


class RingLight extends Node2D:
	var fx: Node2D = null
	var from_angle: float = 0.0

	func get_glow_segment() -> Array:
		if not is_instance_valid(fx):
			return []
		var r: float = fx.ring_radius()
		var pts: Array = []
		for i in RING_LIGHT_POINTS:
			pts.append(to_global(Vector2.from_angle(from_angle + RING_LIGHT_ARC * float(i) / float(RING_LIGHT_POINTS - 1)) * r))
		return pts

	func get_night_glow_energy() -> float:
		return fx.ring_alpha() if is_instance_valid(fx) else 0.0
