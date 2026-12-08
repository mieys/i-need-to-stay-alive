extends Node2D


const FADE_TIME := 0.3
const WIDTH := 2.0
const C_LINE := Color(1.0, 0.62, 0.84, 0.55)
const C_SHINE := Color(1.0, 0.9, 0.96, 0.9)
const SHINE_LEN := 0.45
const SHINE_SPEED := 1.6

var owner_body: Node2D = null
var _t: float = 0.0
var _fade: float = 0.0
var _ending: bool = false
var _radius: float = 0.0


func setup(body: Node2D) -> void:
	owner_body = body
	name = "SlimeRangeRing"
	z_index = -1


func finish() -> void:
	_ending = true


func is_ending() -> bool:
	return _ending


static func max_weapon_range(body: Node) -> float:
	var best: float = 0.0
	var ws: Variant = body.get("owned_weapon_nodes") if body != null else null
	if ws is Array:
		for w in ws:
			if is_instance_valid(w) and "attack_range" in w:
				best = maxf(best, float(w.attack_range))
	return best


func _process(delta: float) -> void:
	if not is_instance_valid(owner_body):
		queue_free()
		return
	_t += delta
	_fade = clampf(_fade + (delta if not _ending else -delta) / FADE_TIME, 0.0, 1.0)
	if _ending and _fade <= 0.0:
		queue_free()
		return
	var gs: float = absf(owner_body.global_scale.x)
	_radius = max_weapon_range(owner_body) / maxf(0.01, gs)
	queue_redraw()


func _draw() -> void:
	if _radius <= 1.0 or _fade <= 0.0:
		return
	var seg: int = clampi(int(_radius / 6.0), 48, 160)
	var c := Color(C_LINE.r, C_LINE.g, C_LINE.b, C_LINE.a * _fade)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, seg, c, WIDTH, false)
	var a0: float = _t * SHINE_SPEED
	var s := Color(C_SHINE.r, C_SHINE.g, C_SHINE.b, C_SHINE.a * _fade)
	draw_arc(Vector2.ZERO, _radius, a0, a0 + SHINE_LEN, maxi(6, int(seg * SHINE_LEN / TAU) + 2), s, WIDTH, false)
