extends Node2D


const CELL := 0.903
const LIFE := 0.8
const BLAST := 0.7
const DEBRIS := 14

const C_RIM := Color(1.0, 0.9, 0.6)
const C_RIM_IN := Color(1.0, 0.55, 0.18)
const C_BAND := Color(0.95, 0.42, 0.1)
const C_FILL := Color(0.85, 0.18, 0.04)
const C_CORE := Color(1.0, 0.5, 0.15)
const C_FLASH := Color(1.0, 0.95, 0.8)
const C_SCORCH := Color(0.14, 0.07, 0.04)
const C_ROCK := Color(0.3, 0.18, 0.12)
const C_HOT := Color(1.0, 0.6, 0.2)

var radius: float = 220.0
var _t: float = 0.0
var _seed: float = 0.0


func setup(r: float, _c: Color = Color.WHITE) -> void:
	radius = r


func _ready() -> void:
	_seed = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _h(i: float) -> float:
	var v: float = sin((i + _seed) * 12.9898 + 78.233) * 43758.5453
	return v - floor(v)


func _span(x0: int, x1: int, y: int, c: Color) -> void:
	if x1 >= x0:
		draw_rect(Rect2(Vector2(x0, y) * CELL, Vector2((x1 - x0 + 1) * CELL, CELL)), c)


func _disc(r: float, c: Color, sy: float = 1.0) -> void:
	var ry: int = int(ceil(r * sy))
	for dy in range(-ry, ry + 1):
		var yy: float = dy / sy
		if absf(yy) > r:
			continue
		var xo: int = int(floor(sqrt(r * r - yy * yy)))
		_span(-xo, xo, dy, c)


func _ring(r: float, th: float, c: Color) -> void:
	var ri: float = maxf(0.0, r - th)
	var ry: int = int(ceil(r))
	for dy in range(-ry, ry + 1):
		if absf(dy) > r:
			continue
		var xo: int = int(floor(sqrt(r * r - dy * dy)))
		if absf(dy) < ri:
			var xi: int = int(floor(sqrt(ri * ri - dy * dy)))
			_span(-xo, -xi - 1, dy, c)
			_span(xi + 1, xo, dy, c)
		else:
			_span(-xo, xo, dy, c)


func _draw() -> void:
	var R: float = radius / CELL
	_disc(14.0, Color(C_SCORCH, 0.45 * (1.0 - _t / LIFE)), 0.5)
	var bt: float = _t / BLAST
	if bt > 1.0:
		return
	var e: float = 1.0 - pow(1.0 - bt, 3.0)
	var r: float = round(6.0 + e * (R - 6.0))
	var a: float = pow(1.0 - bt, 1.5)
	_disc(r, Color(C_FILL, 0.22 * a))
	_ring(r, maxf(3.0, r * 0.18), Color(C_BAND, 0.3 * a))
	_disc(round(r * 0.4), Color(C_CORE, 0.3 * a))
	if bt < 0.85:
		_ring(r, 3.0, Color(C_RIM_IN, a))
		_ring(r, 1.0, Color(C_RIM, a))
	if bt < 0.2:
		_disc(14.0 * (1.0 + bt), Color(C_FLASH, 1.0 - bt / 0.2))
	for i in DEBRIS:
		var ang: float = _h(i + 60.0) * TAU
		var d: float = e * R * (0.35 + 0.5 * _h(i + 80.0))
		var up: float = sin(bt * PI) * (5.0 + _h(i) * 9.0)
		var pc: Color = C_HOT if i % 3 == 0 else C_ROCK
		pc.a = a
		draw_rect(Rect2(Vector2(int(cos(ang) * d), int(sin(ang) * d - up)) * CELL, Vector2(2.0 * CELL, CELL)), pc)
