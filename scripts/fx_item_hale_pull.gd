extends Node2D


const CELL := 0.903
const LIFE := 0.85
const MAX_TARGETS := 8
const CHEST := Vector2(0.0, -2.0)
const FEET := Vector2(0.0, 11.0)
const S_BASE := Color(0.46, 0.4, 0.95)
const S_LIGHT := Color(0.66, 0.86, 1.0)
const S_HOT := Color(1.0, 1.0, 1.0)

@export var targets: Array = []

var _t: float = 0.0
var _glow: Node2D = null
var _seed: float = 0.0


func _ready() -> void:
	z_index = 5
	z_as_relative = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seed = float(randi() % 1000)
	if targets.size() > MAX_TARGETS:
		targets = targets.slice(0, MAX_TARGETS)
	_glow = Node2D.new()
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.draw.connect(_draw_layer.bind(_glow, true))
	add_child(_glow)
	_rescale()


func _rescale() -> void:
	var gs: float = maxf(0.01, absf(get_parent().global_scale.x)) if get_parent() is Node2D else 1.0
	scale = Vector2.ONE * CELL / gs


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()
	_glow.queue_redraw()


func _draw() -> void:
	_draw_layer(self, false)


static func h11(p: float) -> float:
	p = fposmod(p * 0.1031, 1.0)
	p *= p + 33.33
	p *= p + p
	return fposmod(p, 1.0)


func _px(ci: CanvasItem, p: Vector2, c: Color) -> void:
	ci.draw_rect(Rect2(p.round(), Vector2.ONE), c)


func _jag(a: Vector2, b: Vector2, seed: float, amp: float) -> Array:
	var pts: Array = [a, b]
	var lvl_amp: float = amp
	for lvl in 3:
		var out: Array = [pts[0]]
		for j in range(pts.size() - 1):
			var p0: Vector2 = pts[j]
			var p1: Vector2 = pts[j + 1]
			var nrm: Vector2 = (p1 - p0).orthogonal().normalized()
			out.append((p0 + p1) * 0.5 + nrm * (h11(seed + float(lvl * 17 + j) * 3.3) - 0.5) * 2.0 * lvl_amp)
			out.append(p1)
		pts = out
		lvl_amp *= 0.5
	return pts


func _bolt(ci: CanvasItem, glow: bool, pts: Array, fade: float, thick: bool) -> void:
	var n: int = pts.size()
	for j in range(n - 1):
		var p0: Vector2 = pts[j]
		var p1: Vector2 = pts[j + 1]
		var steps: int = int(maxf(absf(p1.x - p0.x), absf(p1.y - p0.y))) + 1
		for s in steps + 1:
			var q: Vector2 = p0.lerp(p1, float(s) / float(steps))
			var along: float = (float(j) + float(s) / float(steps)) / float(n - 1)
			var taper: float = sin(PI * clampf(along, 0.0, 1.0))
			if glow:
				ci.draw_rect(Rect2(q.round() - Vector2(1, 1), Vector2(3, 3)), Color(S_BASE.r, S_BASE.g, S_BASE.b) * (0.22 * fade * taper))
				continue
			_px(ci, q, Color(S_HOT if taper > 0.25 else S_LIGHT, fade))
			if thick and taper > 0.35:
				_px(ci, q + Vector2(0, 1), Color(S_BASE, fade * 0.9))
				_px(ci, q + Vector2(0, -1), Color(S_LIGHT, fade * 0.8))


func _bubble(ci: CanvasItem, glow: bool, c: Vector2, k: float) -> void:
	if k <= 0.0:
		return
	var r: float = 11.0
	var ry: float = 12.5
	for y in range(-int(ry), int(ry) + 1):
		for x in range(-int(r), int(r) + 1):
			var q: float = Vector2(x / r, y / ry).length()
			if q > 1.0:
				continue
			var rim: bool = q > 0.86
			if glow:
				ci.draw_rect(Rect2(c.round() + Vector2(x, y), Vector2.ONE), Color(S_LIGHT if rim else S_BASE) * ((0.08 + 0.25 * pow(q, 4.0)) * k))
			elif rim and y < 0 and (x + y) % 3 == 0:
				_px(ci, c + Vector2(x, y), Color(S_HOT, 0.6 * k))


func _absorb(ci: CanvasItem, glow: bool, feet: Vector2) -> void:
	var p: float = (_t - 0.28) / 0.5
	if p < 0.0 or p > 1.0:
		return
	var r: float = 20.0 * (1.0 - p) + 4.0
	var ry: float = r * 0.45
	var n: int = int(r * 8.0) + 24
	for k in n:
		var a: float = float(k) / float(n) * TAU
		var q: Vector2 = feet + Vector2(cos(a) * r, sin(a) * ry)
		if glow:
			ci.draw_rect(Rect2(q.round() - Vector2(1, 1), Vector2(3, 3)), Color(S_LIGHT) * (0.12 * (1.0 - p)))
		else:
			_px(ci, q, Color(S_HOT if p < 0.5 else S_LIGHT, 1.0 - p))


func _draw_layer(ci: CanvasItem, glow: bool) -> void:
	var chest: Vector2 = CHEST / CELL
	var feet: Vector2 = FEET / CELL
	var flash: float = clampf(1.0 - _t / 0.1, 0.0, 1.0)
	for i in targets.size():
		var e: Vector2 = Vector2(targets[i]) / CELL
		_bubble(ci, glow, e, flash)
		if _t > 0.02 and _t < 0.3:
			var fade: float = 1.0 if _t < 0.14 else 1.0 - (_t - 0.14) / 0.16
			var seed: float = _seed + float(i) * 13.0 + floorf(_t * 30.0)
			_bolt(ci, glow, _jag(e, chest, seed, 7.0), fade, true)
			if _t < 0.2:
				var mid: Vector2 = e.lerp(chest, 0.45)
				var dirv: Vector2 = (chest - e).normalized()
				var br: Vector2 = mid + dirv.orthogonal() * 9.0 * (h11(seed + 2.0) - 0.5) * 2.0 + dirv * 6.0
				_bolt(ci, glow, _jag(mid, br, seed + 5.0, 3.0), fade * 0.7, false)
	_absorb(ci, glow, feet)
