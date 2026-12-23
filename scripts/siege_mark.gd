extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const D := preload("res://scripts/creature_fx_draw.gd")
const TEXEL := D.TEXEL
const GY := D.GROUND_Y
const RIPPLE_EVERY := 0.34
const RIPPLE_LIFE := 0.8
const END_LIFE := 0.5
const EYE := Color8(255, 58, 46)
const EYE_HOT := Color8(255, 214, 190)
const SHADE := Color(0.03, 0.02, 0.05, 1.0)
const WATER := Color8(214, 240, 255)
const WATER_DEEP := Color8(120, 186, 222)
const LEAF := [Color8(52, 92, 44), Color8(96, 148, 66), Color8(150, 196, 96)]
const SNOW_LEAF := [Color8(120, 140, 170), Color8(206, 220, 240), Color8(252, 253, 255)]
const DIRT := [Color8(236, 224, 196), Color8(206, 188, 154), Color8(168, 146, 112)]
const EYE_GLOW := Color8(255, 70, 50)

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _warn: float = 1.3
var _style: String = "sea"
var _t: float = 0.0
var _seed: float = 0.0
var _parts: Array = []
var _ripple_acc: float = 0.0
var _ripples: Array = []
var _ended: bool = false
var _air: Node2D = null
var _snow: bool = false


func _ready() -> void:
	_warn = maxf(float(data.get("warn", 1.3)), 0.2)
	_style = str(data.get("style", "sea"))
	_snow = bool(data.get("snow", false))
	_seed = randf() * TAU
	_ripple_acc = RIPPLE_EVERY
	_air = Node2D.new()
	_air.z_index = 1
	add_child(_air)
	_air.draw.connect(_draw_air)
	EnemyTime.wait(get_tree(), _warn + END_LIFE + 0.2).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if _t < _warn:
		if _style == "sea":
			_ripple_acc += delta
			if _ripple_acc >= RIPPLE_EVERY:
				_ripple_acc -= RIPPLE_EVERY
				_ripples.append(0.0)
			if randf() < delta * 9.0:
				_parts.append({"k": "bubble", "p": Vector2(randf_range(-9.0, 9.0), randf_range(-4.0, 4.0)), "v": Vector2(0.0, -6.0), "t": 0.0,
					"life": randf_range(0.25, 0.45)})
		elif randf() < delta * 7.0:
			var lp: Array = SNOW_LEAF if _snow else LEAF
			_parts.append({"k": "leaf", "p": Vector2(randf_range(-10.0, 10.0), randf_range(-14.0, -2.0)), "v": Vector2(randf_range(-14.0, 14.0), -randf_range(6.0, 18.0)),
				"t": 0.0, "life": randf_range(0.45, 0.7), "c": lp[randi() % lp.size()]})
	elif not _ended:
		_ended = true
		_end_burst()
	for i in range(_ripples.size() - 1, -1, -1):
		_ripples[i] = float(_ripples[i]) + delta
		if float(_ripples[i]) >= RIPPLE_LIFE:
			_ripples.remove_at(i)
	for i in range(_parts.size() - 1, -1, -1):
		var q: Dictionary = _parts[i]
		q["t"] = float(q["t"]) + delta
		if float(q["t"]) >= float(q["life"]):
			_parts.remove_at(i)
			continue
		q["p"] = Vector2(q["p"]) + Vector2(q["v"]) * delta
		if str(q["k"]) == "drop":
			q["v"] = Vector2(q["v"]) + Vector2(0.0, 240.0 * delta)
		elif str(q["k"]) == "leaf":
			q["v"] = Vector2(q["v"]) * maxf(0.0, 1.0 - 1.5 * delta) + Vector2(sin(_t * 9.0 + float(i)) * 20.0 * delta, 14.0 * delta)
	queue_redraw()
	_air.queue_redraw()


func _end_burst() -> void:
	if _style == "sea":
		for i in range(9):
			var a: float = -PI * 0.5 + randf_range(-1.25, 1.25)
			_parts.append({"k": "drop", "p": Vector2(0.0, -2.0), "v": Vector2.from_angle(a) * randf_range(55.0, 95.0), "t": 0.0, "life": randf_range(0.35, 0.5)})
	else:
		var lp: Array = SNOW_LEAF if _snow else LEAF
		for i in range(8):
			var a2: float = randf() * TAU
			_parts.append({"k": "leaf", "p": Vector2(0.0, -8.0), "v": Vector2.from_angle(a2) * randf_range(30.0, 60.0), "t": 0.0, "life": randf_range(0.4, 0.6),
				"c": lp[randi() % lp.size()]})
		for i in range(4):
			var a3: float = _seed + float(i) / 4.0 * TAU
			_parts.append({"k": "dust", "p": Vector2(cos(a3), sin(a3) * GY) * 3.0, "v": Vector2(cos(a3), sin(a3) * GY) * 26.0, "t": 0.0, "life": 0.5})


func _eye_alpha() -> float:
	if _t >= _warn:
		return 0.0
	var k: float = _t / _warn
	var appear: float = smoothstep(0.05, 0.3, k)
	var blink_a: float = fposmod(_t + _seed * 0.1, 0.9)
	var blink: float = 0.0 if (blink_a > 0.62 and blink_a < 0.72) else 1.0
	return appear * blink


func _draw() -> void:
	var k: float = clampf(_t / _warn, 0.0, 1.0)
	var end_u: float = clampf((_t - _warn) / END_LIFE, 0.0, 1.0)
	var shade_a: float = (0.16 + 0.12 * k) * (1.0 - end_u)
	if shade_a > 0.01:
		D.ground_disc(self, Vector2.ZERO, 13.0, Color(SHADE, shade_a))
		D.ground_disc(self, Vector2.ZERO, 8.0, Color(SHADE, shade_a))
	if _style == "sea":
		for r_t in _ripples:
			var u: float = float(r_t) / RIPPLE_LIFE
			var rr: float = lerpf(4.0, 22.0, ease(u, 0.6))
			D.ground_ring(self, Vector2.ZERO, rr, 1.0, Color(WATER, 0.7 * (1.0 - u)))
			D.ground_ring(self, Vector2.ZERO, rr - TEXEL, 1.0, Color(WATER_DEEP, 0.35 * (1.0 - u)))
		if _ended:
			D.ground_ring(self, Vector2.ZERO, lerpf(6.0, 26.0, ease(end_u, 0.5)), 2.0, Color(WATER, 0.8 * (1.0 - end_u)))


func _draw_air() -> void:
	var ea: float = _eye_alpha()
	if ea > 0.01:
		var k: float = clampf(_t / _warn, 0.0, 1.0)
		var y: float = -6.0 - 3.0 * k
		var drift: float = sin(_t * 2.3 + _seed) * TEXEL
		for side in [-1.0, 1.0]:
			var e := Vector2(side * 2.5 * TEXEL + drift, y)
			D.disc(_air, e, 2.6 + k, Color(EYE_GLOW, ea * 0.22))
			D.px(_air, e, Color(EYE, ea), 2)
			D.px(_air, e + Vector2(side * TEXEL * 2.0, TEXEL * 0.5), Color(EYE, ea * 0.8), 1)
			if k > 0.5:
				D.px(_air, e, Color(EYE_HOT, ea * (k - 0.5) / 0.5), 1)
	for q: Dictionary in _parts:
		var u: float = float(q["t"]) / float(q["life"])
		var p: Vector2 = Vector2(q["p"])
		match str(q["k"]):
			"bubble":
				D.px(_air, p, Color(WATER, 0.9 * (1.0 - u)), 1 if u < 0.7 else 2)
			"drop":
				D.px(_air, p, Color(WATER, 1.0 - smoothstep(0.6, 1.0, u)), 1)
				D.px(_air, p - Vector2(q["v"]).normalized() * TEXEL, Color(WATER_DEEP, 0.6 * (1.0 - u)), 1)
			"leaf":
				var c: Color = q["c"]
				D.px(_air, p, Color(c, 1.0 - smoothstep(0.6, 1.0, u)), 1)
				D.px(_air, p + Vector2(TEXEL if sin(_t * 14.0 + p.x) > 0.0 else -TEXEL, 0.0), Color(c.darkened(0.25), 0.8 * (1.0 - u)), 1)
			"dust":
				var r: float = lerpf(2.0, 4.4, sqrt(u)) * (1.0 - smoothstep(0.6, 1.0, u) * 0.8)
				var a: float = 0.5 * (1.0 - smoothstep(0.3, 1.0, u))
				D.disc(_air, p + Vector2(0.0, 0.5) * TEXEL, r, Color(DIRT[2], a))
				D.disc(_air, p - Vector2(0.0, r * 0.2) * TEXEL, r * 0.86, Color(DIRT[1], a))
				if r > 3.0:
					D.disc(_air, p - Vector2(r * 0.25, r * 0.45) * TEXEL, r * 0.4, Color(DIRT[0], a))
