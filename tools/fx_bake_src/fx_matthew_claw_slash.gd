extends Node2D


const PixelDraw := preload("res://scripts/pixel_draw.gd")

const LIFETIME := 0.2

var _t: float = 0.0
var _claw_color: Color = Color(1.0, 0.55, 0.15, 1.0)
var _spike_angles: Array = []


func setup(color: Color = Color(1.0, 0.55, 0.15, 1.0)) -> void:
	_claw_color = color


func _ready() -> void:
	z_index = 60
	var rs := RandomNumberGenerator.new()
	rs.seed = int(OS.get_environment("BAKE_SEED")) ## pişirme: iki geçişte aynı geometri (orijinalde get_instance_id)
	for i in range(7):
		_spike_angles.append(rs.randf_range(-1.5, 1.5))


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var frac: float = _t / LIFETIME
	var fade: float = 1.0 - frac
	if frac < 0.3:
		var k: float = frac / 0.3
		PixelDraw.disc(self, Vector2(3.0, 0.0), lerp(4.0, 14.0, k), Color(1.0, 0.95, 0.8, (1.0 - k) * 0.95))
	for i in range(_spike_angles.size()):
		var ang: float = _spike_angles[i]
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		var grow: float = clampf(frac / 0.35, 0.0, 1.0)
		var reach: float = lerp(6.0, 24.0, grow) * (0.8 + 0.2 * sin(float(i) * 2.1))
		var a: float = fade * 0.95
		if a > 0.02:
			PixelDraw.line(self, dir * 5.0, dir * reach, Color(_claw_color, a), 2)
	for i in range(3):
		var offset_y: float = float(i - 1) * 10.0
		var center: Vector2 = Vector2(-12.0, offset_y)
		var sweep_total: float = 1.2
		var col := _claw_color
		col.a *= fade * 0.7
		PixelDraw.ring(self, center, 22.0, col, 2, 0, 0, 0.0, -sweep_total * 0.5, sweep_total)
	for i in range(_spike_angles.size()):
		var dist: float = 12.0 + frac * 40.0
		var p: Vector2 = Vector2(dist, 0.0).rotated(_spike_angles[i])
		var a: float = fade * 0.9
		if a > 0.02:
			PixelDraw.px(self, p, 2, Color(1.0, 0.8, 0.4, a))
