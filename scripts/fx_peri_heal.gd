extends Node2D


const LIFE := 2.1
const LEAD := 0.22
const MOTES := 8
const MOTE_GAP := 0.035
const MOTE_TIME := 0.62
const MOTE_RISE := 12.0
const MOTE_LAND: Array[Vector2] = [Vector2(-7, 0.15), Vector2(6, 0.3), Vector2(-2, 0.0), Vector2(9, 0.45),
		Vector2(-10, 0.5), Vector2(3, 0.25), Vector2(-5, 0.6), Vector2(8, 0.1)]
const LAND := LEAD + MOTE_TIME
const MOTE_SRC: Array[Vector2] = [Vector2(-5, -3), Vector2(4, -6), Vector2(0, 2), Vector2(-2, -8),
		Vector2(6, 0), Vector2(-6, 3), Vector2(2, -2), Vector2(-1, -5)]
const RING_TIME := 0.75
const RING_DOTS := 10
const PLUS_TIME := 0.8
const PLUSES := [[-9.0, 0.0, 2], [8.0, 0.12, 2], [-3.0, 0.24, 1], [11.0, 0.3, 1], [-12.0, 0.38, 1], [3.0, 0.44, 2]]
const C_ARM := Color(0.47, 0.92, 0.55)
const C_DARK := Color(0.22, 0.63, 0.28)
const C_CORE := Color(0.94, 1.0, 0.94)

var _t: float = 0.0
var _from := Vector2.ZERO
var _feet := Vector2.ZERO
var _head := Vector2(0.0, -40.0)
var _u: float = 1.5
var source: Node2D = null
var src_scale: float = 1.0


func setup(from: Vector2, feet: Vector2, head: Vector2, u: float) -> void:
	_from = from
	_feet = feet
	_head = head
	_u = maxf(0.5, u)


func _ready() -> void:
	z_index = 60
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	if is_instance_valid(source) and source.has_method("body_global"):
		_from = to_local(source.body_global())
	queue_redraw()


func _dot(p: Vector2, n: int, col: Color) -> void:
	var s: float = float(n) * _u
	draw_rect(Rect2((p / _u).round() * _u - Vector2(s, s) * 0.5, Vector2(s, s)), col)


func _plus(c: Vector2, arm: int, a: float) -> void:
	var col := Color(C_ARM.r, C_ARM.g, C_ARM.b, a)
	for k in range(1, arm + 1):
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_dot(c + d * float(k) * _u, 1, col)
	_dot(c, 1, Color(C_CORE.r, C_CORE.g, C_CORE.b, a))


static func mote_ease(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


static func mote_path(src: Vector2, ctrl: Vector2, tgt: Vector2, q: float) -> Vector2:
	return src.lerp(ctrl, q).lerp(ctrl.lerp(tgt, q), q)


func _draw() -> void:
	var chest: Vector2 = _feet.lerp(_head, 0.5)
	for i in MOTES:
		var src: Vector2 = _from + MOTE_SRC[i % MOTE_SRC.size()] * _u * src_scale
		var tt: float = (_t - LEAD - float(i) * MOTE_GAP) / MOTE_TIME
		var pre: float = (_t - float(i) * MOTE_GAP * 0.5) / LEAD
		if tt <= 0.0 and pre > 0.0:
			_dot(src, 1, Color(C_CORE.r, C_CORE.g, C_CORE.b, minf(1.0, pre)))
		if tt <= 0.0 or tt >= 1.0:
			continue
		var land: Vector2 = MOTE_LAND[i % MOTE_LAND.size()]
		var tgt: Vector2 = _head.lerp(chest, land.y) + Vector2(land.x * _u, 0.0)
		var ctrl := Vector2(lerpf(src.x, tgt.x, 0.45), minf(src.y, _head.y) - (MOTE_RISE + float(i % 3) * 5.0) * _u)
		var a: float = minf(1.0, tt * 4.0)
		for k in 3:
			var q: float = mote_ease(tt - float(k) * 0.06)
			if q <= 0.0:
				continue
			var p: Vector2 = mote_path(src, ctrl, tgt, q)
			if k == 0:
				_plus(p, 1, a)
			else:
				var c: Color = C_ARM if k == 1 else C_DARK
				_dot(p, 1, Color(c.r, c.g, c.b, a * (0.7 if k == 1 else 0.45)))
	var ft: float = (_t - LAND - float(MOTES - 1) * MOTE_GAP * 0.5) / 0.2
	if ft > 0.0 and ft < 1.0:
		_plus(chest, 2 + int(ft * 3.0), 1.0 - ft)
	var rt: float = (_t - LAND) / RING_TIME
	if rt > 0.0 and rt < 1.0:
		var c: Vector2 = _feet.lerp(_head, rt)
		var a: float = sin(rt * PI)
		for i in RING_DOTS:
			var ang: float = TAU * float(i) / float(RING_DOTS) + _t * 5.0
			var front: bool = sin(ang) > 0.0
			var col: Color = C_ARM if front else C_DARK
			_dot(c + Vector2(cos(ang) * 10.0, sin(ang) * 3.5) * _u, 1, Color(col.r, col.g, col.b, a * (1.0 if front else 0.6)))
	for p: Array in PLUSES:
		var pt: float = (_t - LAND - float(p[1])) / PLUS_TIME
		if pt <= 0.0 or pt >= 1.0:
			continue
		_plus(chest + Vector2(float(p[0]), 6.0 - pt * 20.0) * _u, int(p[2]), sin(pt * PI))
