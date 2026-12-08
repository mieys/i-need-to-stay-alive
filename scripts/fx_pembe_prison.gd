extends Node2D


const PembeMath := preload("res://scripts/pembe_math.gd")
const RISE_TIME := 0.2
const BREAK_TIME := 0.35
const SAFETY := 1.0

var _t: float = 0.0
var _dur: float = 3.0
var _broken_t: float = -1.0
var _spr: Node2D = null
var _base_pos: Vector2 = Vector2.ZERO
var _bounds: Rect2 = Rect2(-16, -40, 32, 40)
var _lift: float = 0.0
var _shards: Array = []


func start(duration: float) -> void:
	_dur = maxf(duration, 0.1)
	_t = 0.0
	_broken_t = -1.0
	_shards.clear()
	var host: Node = get_parent()
	if _spr == null and host != null:
		for key: String in ["frame_sprite", "anim_sprite"]:
			var s: Variant = host.get(key)
			if s is Node2D and is_instance_valid(s) and (s as Node2D).visible:
				_spr = s
				_base_pos = _spr.position
				break
	if host != null and host.has_method("_visual_bounds"):
		_bounds = host.call("_visual_bounds")
	z_index = 1
	queue_redraw()


func shatter() -> void:
	if _broken_t >= 0.0:
		return
	_broken_t = _t
	var c: Vector2 = _center()
	var r: float = _radius()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 14:
		var ang: float = TAU * float(i) / 14.0 + rng.randf_range(-0.2, 0.2)
		var dirv := Vector2(cos(ang), sin(ang))
		_shards.append({"p": c + dirv * r, "v": dirv * rng.randf_range(40.0, 90.0) + Vector2(0, -30.0)})


func _center() -> Vector2:
	return _bounds.get_center() - Vector2(0.0, _lift)


func _radius() -> float:
	return maxf(_bounds.size.x, _bounds.size.y) * 0.5 + 4.0


func _process(delta: float) -> void:
	_t += delta
	if _broken_t < 0.0 and _t > _dur + SAFETY:
		shatter()
	if _broken_t >= 0.0:
		var bt: float = _t - _broken_t
		_lift = PembeMath.E_PRISON_LIFT * maxf(0.0, 1.0 - bt / 0.15)
		for sh: Dictionary in _shards:
			sh["v"] = (sh["v"] as Vector2) + Vector2(0, 220.0 * delta)
			sh["p"] = (sh["p"] as Vector2) + (sh["v"] as Vector2) * delta
		if bt >= BREAK_TIME:
			_restore()
			queue_free()
			return
	else:
		_lift = PembeMath.E_PRISON_LIFT * minf(1.0, _t / RISE_TIME) + sin(_t * 4.0) * 1.5
	if _spr != null and is_instance_valid(_spr):
		_spr.position = _base_pos - Vector2(0.0, roundf(_lift))
	queue_redraw()


func _restore() -> void:
	if _spr != null and is_instance_valid(_spr):
		_spr.position = _base_pos
	_spr = null


func _exit_tree() -> void:
	_restore()


func _draw() -> void:
	var c: Vector2 = _center()
	var r: float = _radius()
	if _broken_t >= 0.0:
		var a: float = clampf(1.0 - (_t - _broken_t) / BREAK_TIME, 0.0, 1.0)
		draw_circle(c, r * (1.0 + (1.0 - a) * 0.2), Color(PembeMath.C_PALE, 0.35 * a * a))
		for sh: Dictionary in _shards:
			var p: Vector2 = (sh["p"] as Vector2).round()
			draw_rect(Rect2(p, Vector2(2, 2)), Color(PembeMath.C_PALE, a))
			draw_rect(Rect2(p + Vector2(2, 0), Vector2(1, 1)), Color(PembeMath.C_DEEP, a))
		return
	var k: float = minf(1.0, _t / RISE_TIME)
	var rr: float = r * (0.6 + 0.4 * k)
	draw_circle(_bounds.get_center() + Vector2(0.0, _bounds.size.y * 0.5), r * 0.55, Color(PembeMath.C_DEEP, 0.18 * k))
	draw_circle(c, rr, Color(PembeMath.C_DEEP, 0.18 * k))
	draw_arc(c, rr, 0.0, TAU, 40, Color(PembeMath.C_PALE, 0.9 * k), 2.0, false)
	draw_arc(c, rr - 2.0, PI * 1.05, PI * 1.45, 10, Color(PembeMath.C_WHITE, 0.9 * k), 2.0, false)
	var left: float = _dur - _t
	if left < 0.6:
		draw_arc(c, rr, 0.0, TAU, 40, Color(PembeMath.C_WHITE, 0.5 * (0.5 + 0.5 * sin(_t * 30.0))), 1.0, false)
