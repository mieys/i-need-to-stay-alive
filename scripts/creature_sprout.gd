extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const D := preload("res://scripts/creature_fx_draw.gd")
const TEXEL := D.TEXEL
const GY := D.GROUND_Y
const THREAD_SHARE := 0.6
const BURST_LIFE := 0.55
const THREAD := Color8(240, 234, 216)
const THREAD_DARK := Color8(110, 88, 66)
const SOIL := [Color8(54, 36, 26), Color8(92, 64, 42), Color8(132, 96, 64)]
const CAP := [Color8(92, 22, 26), Color8(204, 50, 42), Color8(255, 244, 232)]
const DUST := [Color8(196, 170, 136), Color8(150, 122, 92), Color8(102, 80, 60)]

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _warn: float = 0.9
var _from: Vector2 = Vector2(-40.0, 0.0)
var _t: float = 0.0
var _seed: float = 0.0
var _burst: float = -1.0
var _crumbs: Array = []
var _air: Node2D = null


func _ready() -> void:
	_warn = maxf(float(data.get("warn", 0.9)), 0.1)
	_from = Vector2(data.get("from", Vector2(-40.0, 0.0)))
	_seed = randf() * TAU
	_air = Node2D.new()
	_air.z_index = 1
	add_child(_air)
	_air.draw.connect(_draw_air)
	EnemyTime.wait(get_tree(), _warn + BURST_LIFE + 0.3).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if _burst < 0.0:
		var k: float = _t / _warn
		if k > 0.35 and randf() < delta * 10.0:
			_crumbs.append({"p": Vector2(randf_range(-5.0, 5.0), randf_range(-2.0, 2.0)), "v": Vector2(randf_range(-12.0, 12.0), -randf_range(30.0, 50.0)),
				"t": 0.0, "life": 0.35, "dust": false})
		if _t >= _warn:
			_burst = 0.0
			for i in range(8):
				var a: float = -PI * 0.5 + randf_range(-1.2, 1.2)
				_crumbs.append({"p": Vector2(0.0, -2.0), "v": Vector2.from_angle(a) * randf_range(50.0, 90.0), "t": 0.0, "life": randf_range(0.4, 0.55),
					"dust": false})
			for i in range(5):
				var a2: float = _seed + float(i) / 5.0 * TAU
				_crumbs.append({"p": Vector2(cos(a2), sin(a2) * GY) * 4.0, "v": Vector2(cos(a2), sin(a2) * GY) * 30.0 + Vector2(0.0, -8.0),
					"t": 0.0, "life": randf_range(0.45, 0.6), "dust": true})
	else:
		_burst += delta
	for i in range(_crumbs.size() - 1, -1, -1):
		var q: Dictionary = _crumbs[i]
		q["t"] = float(q["t"]) + delta
		if float(q["t"]) >= float(q["life"]):
			_crumbs.remove_at(i)
			continue
		q["p"] = Vector2(q["p"]) + Vector2(q["v"]) * delta
		if bool(q["dust"]):
			q["v"] = Vector2(q["v"]) * maxf(0.0, 1.0 - 4.0 * delta)
		else:
			q["v"] = Vector2(q["v"]) + Vector2(0.0, 260.0 * delta)
	queue_redraw()
	_air.queue_redraw()


func _thread_point(u: float) -> Vector2:
	var base: Vector2 = _from.lerp(Vector2.ZERO, u)
	var d: Vector2 = -_from
	var perp: Vector2 = Vector2(-d.y, d.x).normalized() if d.length() > 0.1 else Vector2.UP
	var amp: float = 3.0 * sin(u * PI)
	return base + perp * amp * sin(u * PI * 3.0 + _seed)


func _draw() -> void:
	var k: float = clampf(_t / _warn, 0.0, 1.0)
	var thread_fade: float = 1.0 if _burst < 0.0 else maxf(0.0, 1.0 - _burst / 0.3)
	if thread_fade > 0.0:
		var reach: float = ease(clampf(k / THREAD_SHARE, 0.0, 1.0), 0.6)
		var steps: int = maxi(int(_from.length() / TEXEL), 4)
		var drawn: int = int(float(steps) * reach)
		for i in range(1, drawn + 1):
			var u: float = float(i) / float(steps)
			var p: Vector2 = _thread_point(u)
			var edge_fade: float = smoothstep(0.0, 0.12, u)
			D.px(self, p + Vector2(0.0, TEXEL), Color(THREAD_DARK, 0.45 * thread_fade * edge_fade), 1)
			D.px(self, p, Color(THREAD, 0.85 * thread_fade * edge_fade), 1)
			if i % 9 == 4:
				var hair: Vector2 = Vector2.from_angle(_seed + float(i)) * TEXEL
				D.px(self, p + hair, Color(THREAD, 0.6 * thread_fade), 1)
				D.px(self, p + hair * 2.0, Color(THREAD, 0.35 * thread_fade), 1)
		if drawn < steps and drawn > 0:
			var tip: Vector2 = _thread_point(float(drawn) / float(steps))
			D.px(self, tip, Color(1.0, 1.0, 1.0, 0.9 * thread_fade), 2)
	var mound_k: float = clampf((k - 0.3) / 0.7, 0.0, 1.0)
	var flatten: float = 1.0 if _burst < 0.0 else maxf(0.0, 1.0 - _burst / 0.4)
	if mound_k > 0.0 and flatten > 0.0:
		var r: float = lerpf(2.0, 6.0, ease(mound_k, 0.5)) * (0.6 + 0.4 * flatten)
		var shake: float = sin(_t * 46.0) * 0.5 * mound_k if _burst < 0.0 else 0.0
		D.disc(self, Vector2(shake, 0.0), r + 1.0, Color(SOIL[0], 0.85 * flatten), GY)
		D.disc(self, Vector2(shake, -0.6), r, Color(SOIL[1], flatten), GY)
		D.disc(self, Vector2(shake - r * 0.25, -r * 0.35), r * 0.5, Color(SOIL[2], flatten), GY)
		var cap_k: float = clampf((k - 0.55) / 0.45, 0.0, 1.0) if _burst < 0.0 else 0.0
		if cap_k > 0.0:
			var y: float = lerpf(1.0, -2.5, ease(cap_k, 0.5)) * TEXEL
			for xx in range(-2, 3):
				var top: int = 2 if absi(xx) < 2 else 1
				for yy in range(top):
					var c: Color = CAP[0] if (absi(xx) == 2 or yy == top - 1 and top == 1) else CAP[1]
					D.px(self, Vector2(xx * TEXEL + shake, y - yy * TEXEL), c, 1)
			D.px(self, Vector2(-TEXEL + shake, y - TEXEL), CAP[2], 1)
			D.px(self, Vector2(TEXEL + shake, y), CAP[2], 1)


func _draw_air() -> void:
	for q: Dictionary in _crumbs:
		var u: float = float(q["t"]) / float(q["life"])
		var p: Vector2 = Vector2(q["p"])
		if bool(q["dust"]):
			var r: float = lerpf(1.6, 3.4, sqrt(u)) * (1.0 - smoothstep(0.6, 1.0, u) * 0.8)
			var a: float = 0.75 * (1.0 - smoothstep(0.4, 1.0, u))
			D.disc(_air, p + Vector2(0.0, 0.5) * TEXEL, r, Color(DUST[2], a))
			D.disc(_air, p - Vector2(0.0, r * 0.2) * TEXEL, r * 0.82, Color(DUST[1], a))
			if r > 2.0:
				D.disc(_air, p - Vector2(r * 0.25, r * 0.45) * TEXEL, r * 0.4, Color(DUST[0], a))
		else:
			D.px(_air, p, Color(SOIL[1], 1.0 - smoothstep(0.7, 1.0, u)), 1)
			D.px(_air, p - Vector2(0.0, TEXEL * 0.5), Color(SOIL[2], 0.6 * (1.0 - u)), 1)
