extends RefCounted


const Profiles := preload("res://scripts/creature_gib_profiles.gd")
enum { LIQUID, CHIP, WISP }
const GRAVITY := 300.0
const PULSES := [0.0, 0.05, 0.2, 0.36]
const POOL_START := 0.35
const POOL_TIME := 1.1
const UPPER_LAND := 1.0
const LOWER_LAND := 1.2
const WISP_LIFE := 0.8

var kind: int = LIQUID
var drips: bool = true
var end: float = 0.0
var _pool: float = 1.0
var _side: float = 1.0
var _h: float = 20.0
var _body := Color.RED
var _rim := Color.BLACK
var _lip := Color.WHITE
var _bits: Array = []
var _blobs: Array = []


static func matter_of(id: String) -> Array:
	match Profiles.profile_of(id):
		"tas":
			return [CHIP, 0.0, 0.8]
		"kemik":
			return [CHIP, 0.0, 0.6]
		"bitki":
			return [CHIP, 0.45, 0.7]
		"ruh":
			return [WISP, 0.0, 0.8]
		"jole", "mantar", "kabak":
			return [LIQUID, 0.8, 0.8]
	return [LIQUID, 1.0, 1.0]


func setup(id: String, color: Color, height: float, wide: float, side: float) -> void:
	var m: Array = matter_of(id)
	kind = int(m[0])
	_pool = float(m[1])
	drips = kind == LIQUID
	_side = side
	_h = height
	_body = color
	_rim = Color(color.r * 0.45, color.g * 0.42, color.b * 0.5)
	_lip = color.lerp(Color.WHITE, 0.32)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var reach: float = minf(wide * 0.3, height * 0.3)
	var n: int = clampi(roundi((14.0 + height * 0.5) * float(m[2])), 8, 40)
	for i in n:
		var birth: float = float(PULSES[i % PULSES.size()]) + rng.randf() * 0.07
		var at := Vector2(rng.randf_range(-reach, reach), -height * 0.5)
		var up: float = height * rng.randf_range(0.12, 0.62) * (1.0 - birth)
		_bit(rng, birth, at, up, rng.randf_range(-1.0, 1.0) * height * 0.95 + side * height * 0.25, rng.randi_range(1, 3))
	if kind != WISP:
		for i in clampi(roundi(n * 0.4), 4, 12):
			var low: bool = i % 2 == 0
			var from := Vector2((-side if low else side) * height * rng.randf_range(0.3, 0.8), -1.0)
			_bit(rng, LOWER_LAND if low else UPPER_LAND, from, height * rng.randf_range(0.04, 0.14), rng.randf_range(-1.0, 1.0) * height, 1)
	if _pool > 0.0:
		var w: float = clampf(height * 0.42, 6.0, 26.0) * _pool
		_blobs = [[Vector2(0.0, 1.0), w, 0.0], [Vector2(side * height * 0.55, 2.0), w * 0.95, 0.45],
			[Vector2(-side * height * 0.42, 1.0), w * 0.8, 0.6], [Vector2(side * height * 0.22, 3.0), w * 0.7, 0.25]]
		end = maxf(end, POOL_START + 0.6 + POOL_TIME)


func _bit(rng: RandomNumberGenerator, birth: float, at: Vector2, up: float, vx: float, size: int) -> void:
	var ground: float = roundf(rng.randf_range(-2.0, 5.0))
	var vy: float = sqrt(2.0 * GRAVITY * maxf(1.0, up))
	var fly: float = (vy + sqrt(vy * vy + 2.0 * GRAVITY * maxf(0.0, ground - at.y))) / GRAVITY
	if kind == WISP:
		fly = WISP_LIFE * rng.randf_range(0.7, 1.1)
	_bits.append([birth, at, vx, vy, fly, ground, size, rng.randf() * TAU])
	end = maxf(end, birth + fly)


func draw_ground(ci: CanvasItem, foot: Vector2, t: float) -> void:
	for layer in 3:
		for b: Array in _blobs:
			var g: float = clampf((t - POOL_START - float(b[2])) / POOL_TIME, 0.0, 1.0)
			g = 1.0 - (1.0 - g) * (1.0 - g)
			var w: float = float(b[1]) * g
			if w < 1.5:
				continue
			var at: Vector2 = (foot + (b[0] as Vector2)).round()
			match layer:
				0:
					_oval(ci, at, w, w * 0.34, _rim)
				1:
					_oval(ci, at, w - 1.0, w * 0.34 - 1.0, _body)
				2:
					if w > 5.0:
						ci.draw_rect(Rect2(at + Vector2(-roundf(w * 0.5), -roundf(w * 0.34 - 2.0)), Vector2(roundf(w * 0.45), 1.0)), _lip)
	for b: Array in _bits:
		if kind == WISP or t < float(b[0]) + float(b[4]):
			continue
		var x: float = roundf(foot.x + (b[1] as Vector2).x + float(b[2]) * float(b[4]))
		var y: float = foot.y + float(b[5])
		var s: float = float(b[6])
		if kind == CHIP:
			_chip(ci, x, y, s)
		else:
			ci.draw_rect(Rect2(x - s, y, s * 2.0, 1.0), _body)
			if s >= 2.0:
				ci.draw_rect(Rect2(x - s + 1.0, y + 1.0, s * 2.0 - 2.0, 1.0), _rim)


func draw_air(ci: CanvasItem, foot: Vector2, t: float) -> void:
	for b: Array in _bits:
		var e: float = t - float(b[0])
		if e < 0.0 or e >= float(b[4]):
			continue
		var at: Vector2 = b[1]
		var s: float = float(b[6])
		if kind == WISP:
			var k: float = e / float(b[4])
			var wx: float = roundf(foot.x + at.x + sin(float(b[7]) + e * 5.0) * 3.0 + float(b[2]) * 0.25 * k)
			var wy: float = roundf(foot.y + at.y - k * _h * 0.7)
			var ws: float = maxf(1.0, roundf((s + 1.0) * (1.0 - k)))
			ci.draw_rect(Rect2(wx, wy, ws, ws + 1.0), _lip if k < 0.5 else _body)
			continue
		var x: float = roundf(foot.x + at.x + float(b[2]) * e)
		var y: float = roundf(foot.y + at.y - float(b[3]) * e + 0.5 * GRAVITY * e * e)
		if kind == CHIP:
			_chip(ci, x, y, s)
			continue
		var fall: float = -float(b[3]) + GRAVITY * e
		var tail: float = clampf(roundf(absf(fall) / 45.0), 0.0, 3.0)
		var wide: float = maxf(1.0, s - 1.0)
		ci.draw_rect(Rect2(x, y - (tail if fall > 0.0 else 0.0), 1.0, tail + wide), _rim if s < 2.0 else _body)
		ci.draw_rect(Rect2(x, y, wide, wide), _body)


func _chip(ci: CanvasItem, x: float, y: float, s: float) -> void:
	ci.draw_rect(Rect2(x, y - s, s + 1.0, s), _body)
	ci.draw_rect(Rect2(x, y - s, s, 1.0), _lip)
	ci.draw_rect(Rect2(x, y - 1.0, s + 1.0, 1.0), _rim)


static func _oval(ci: CanvasItem, at: Vector2, rx: float, ry: float, c: Color) -> void:
	if rx < 1.0:
		return
	var n: int = maxi(0, int(roundf(ry)))
	for y in range(-n, n + 1):
		var k: float = float(y) / (maxf(ry, 0.5) + 0.5)
		var w: float = roundf(rx * sqrt(maxf(0.0, 1.0 - k * k)))
		if w >= 1.0:
			ci.draw_rect(Rect2(at.x - w, at.y + float(y), w * 2.0, 1.0), c)
