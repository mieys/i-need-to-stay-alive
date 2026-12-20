extends Node2D


const PixelDraw := preload("res://scripts/pixel_draw.gd")

const LIFETIME := 0.32
const SNAP_T := 0.09
const HALF_W := 10.0
const ARCH := 3.0
const OPEN_GAP := 11.0

const TOOTH := Color(1.0, 0.97, 0.88, 1.0)
const TOOTH_SHADE := Color(0.86, 0.78, 0.66, 1.0)
const RIM := Color(0.36, 0.17, 0.08, 1.0)
const GLOW := Color(1.0, 0.62, 0.2, 1.0)
const SPARK := Color(1.0, 0.84, 0.45, 1.0)

const UPPER_FANGS := [[-5.5, 4.0], [-1.5, 2.0], [1.5, 2.0], [5.5, 4.0]]
const LOWER_FANGS := [[-3.5, 3.0], [3.5, 3.0]]

var _t: float = 0.0
var _spark_angles: Array = []


func _ready() -> void:
	z_index = 60
	var rs := RandomNumberGenerator.new()
	rs.seed = get_instance_id()
	for i in range(6):
		_spark_angles.append(TAU * float(i) / 6.0 + rs.randf_range(-0.35, 0.35))


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	_draw_lunge()
	draw_set_transform(Vector2.ZERO, -rotation)
	var gap: float
	var alpha: float
	var spread: float
	if _t < SNAP_T:
		var k: float = _t / SNAP_T
		gap = lerpf(OPEN_GAP, 0.0, k * k)
		alpha = lerpf(0.55, 1.0, k)
		spread = lerpf(0.85, 1.0, k)
	else:
		var u: float = (_t - SNAP_T) / (LIFETIME - SNAP_T)
		gap = 2.0 * sin(minf(u * 3.0, 1.0) * PI * 0.5)
		alpha = 1.0 - u * u
		spread = 1.0 + u * 0.18
	_draw_impact()
	_draw_jaw(-1.0, gap, alpha, spread, UPPER_FANGS)
	_draw_jaw(1.0, gap, alpha, spread, LOWER_FANGS)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_lunge() -> void:
	if _t > 0.14:
		return
	var a: float = (1.0 - _t / 0.14) * 0.7
	var back: float = lerpf(0.0, 6.0, _t / 0.14)
	for y in [-6.0, 0.0, 6.0]:
		var ln: float = 10.0 if y == 0.0 else 7.0
		PixelDraw.line(self, Vector2(-22.0 - back, y), Vector2(-22.0 - back + ln, y), Color(GLOW, a), 1)


func _jaw_y(side: float, x: float, gap: float, spread: float) -> float:
	var n: float = clampf(x / (HALF_W * spread), -1.0, 1.0)
	return side * (gap * 0.5 + 1.0 + ARCH * (1.0 - n * n))


func _draw_jaw(side: float, gap: float, alpha: float, spread: float, fangs: Array) -> void:
	if alpha <= 0.02:
		return
	var w: float = HALF_W * spread
	var step: float = PixelDraw.TEXEL
	var x: float = -w
	while x <= w + 0.01:
		var y: float = _jaw_y(side, x, gap, spread)
		PixelDraw.px(self, Vector2(x, y + side * step * 3.0), 1, Color(GLOW, alpha * 0.55))
		PixelDraw.px(self, Vector2(x, y + side * step * 2.0), 1, Color(RIM, alpha))
		PixelDraw.px(self, Vector2(x, y + side * step), 1, Color(TOOTH_SHADE, alpha))
		PixelDraw.px(self, Vector2(x, y), 1, Color(TOOTH, alpha))
		PixelDraw.px(self, Vector2(x, y - side * step), 1, Color(RIM, alpha * 0.85))
		x += step
	for f: Array in fangs:
		var fx: float = float(f[0]) * spread
		var flen: int = int(f[1])
		var base_y: float = _jaw_y(side, fx, gap, spread)
		for j in range(1, flen + 1):
			var half: int = int(floor(float(flen - j) / 2.0))
			var y: float = base_y - side * step * float(j)
			for dx in range(-half, half + 1):
				var col: Color = TOOTH_SHADE if dx > 0 else TOOTH
				PixelDraw.px(self, Vector2(fx + float(dx) * step, y), 1, Color(col, alpha))
			PixelDraw.px(self, Vector2(fx + float(-half - 1) * step, y), 1, Color(RIM, alpha * 0.85))
			PixelDraw.px(self, Vector2(fx + float(half + 1) * step, y), 1, Color(RIM, alpha * 0.85))
		PixelDraw.px(self, Vector2(fx, base_y - side * step * float(flen + 1)), 1, Color(RIM, alpha * 0.85))


func _draw_impact() -> void:
	if _t < SNAP_T:
		return
	var v: float = clampf((_t - SNAP_T) / 0.12, 0.0, 1.0)
	if v < 1.0:
		PixelDraw.disc(self, Vector2.ZERO, lerpf(4.0, 9.0, v), Color(1.0, 0.95, 0.8, (1.0 - v) * 0.85))
		PixelDraw.ring(self, Vector2.ZERO, lerpf(7.0, 17.0, v), Color(GLOW, (1.0 - v) * 0.8), 1)
	var s: float = clampf((_t - SNAP_T) / (LIFETIME - SNAP_T), 0.0, 1.0)
	var ease_s: float = 1.0 - (1.0 - s) * (1.0 - s)
	var a: float = (1.0 - s) * 0.95
	if a <= 0.02:
		return
	for ang: float in _spark_angles:
		var dir := Vector2(cos(ang), sin(ang))
		var r: float = 8.0 + ease_s * 14.0
		PixelDraw.line(self, dir * maxf(6.0, r - 4.0), dir * r, Color(SPARK, a), 1)
