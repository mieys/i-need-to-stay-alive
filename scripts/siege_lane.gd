extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const D := preload("res://scripts/creature_fx_draw.gd")
const TEXEL := D.TEXEL
const GY := D.GROUND_Y
const REVEAL := 0.45
const CHEVRON_GAP := 70.0
const CHEVRON_SPEED := 120.0
const PEBBLES := 26
const HERD_PUFFS := 7
const HOLD_ALPHA := 0.35
const LANE_BASE := Color(0.55, 0.06, 0.04, 0.16)
const LANE_FILL := Color(0.96, 0.26, 0.12, 0.24)
const LANE_EDGE := Color(1.0, 0.4, 0.22, 0.8)
const LANE_HOT := Color(1.0, 0.86, 0.62, 0.95)
const CHEVRON := Color(1.0, 0.74, 0.44, 0.85)
const PEBBLE := [Color8(58, 44, 36), Color8(122, 100, 80), Color8(176, 150, 120)]
const HERD := {
	"sea": [Color8(250, 253, 255), Color8(200, 230, 246), Color8(118, 170, 206)],
	"forest": [Color8(232, 214, 176), Color8(190, 164, 122), Color8(136, 110, 80)],
	"snow": [Color8(252, 253, 255), Color8(214, 226, 240), Color8(150, 168, 196)],
}

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _dir: Vector2 = Vector2.RIGHT
var _len: float = 600.0
var _warn: float = 1.9
var _run: float = 5.0
var _width: float = 64.0
var _style: String = "sea"
var _t: float = 0.0
var _seed: float = 0.0
var _lane: Node2D = null
var _air: Node2D = null
var _pebbles: Array = []
var _herd: Array = []


func _ready() -> void:
	var to: Vector2 = Vector2(data.get("to", global_position + Vector2.RIGHT * 600.0))
	var d: Vector2 = to - global_position
	_len = maxf(d.length(), 40.0)
	_dir = d / _len
	_warn = maxf(float(data.get("warn", 1.9)), 0.2)
	_run = maxf(float(data.get("run", 5.0)), 0.5)
	_width = float(data.get("width", 64.0))
	_style = str(data.get("style", "sea"))
	if bool(data.get("snow", false)) and _style == "forest":
		_style = "snow"
	_seed = randf() * TAU
	_lane = Node2D.new()
	_lane.rotation = _dir.angle()
	add_child(_lane)
	_lane.draw.connect(_draw_lane)
	_air = Node2D.new()
	_air.z_index = 1
	add_child(_air)
	_air.draw.connect(_draw_air)
	var perp := Vector2(-_dir.y, _dir.x)
	for i in range(PEBBLES):
		var x: float = randf_range(40.0, _len - 30.0)
		var y: float = randf_range(-0.42, 0.42) * _width
		_pebbles.append({"x": x, "p": _dir * x + perp * y, "ph": randf() * TAU, "r": randf_range(0.8, 1.5)})
	for i in range(HERD_PUFFS):
		_herd.append({"x": randf_range(-26.0, 10.0), "y": randf_range(-0.45, 0.45) * _width, "ph": randf() * TAU, "r": randf_range(3.0, 5.2),
			"sp": randf_range(1.6, 2.6)})
	EnemyTime.wait(get_tree(), _warn + _run + 0.3).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	_lane.queue_redraw()
	_air.queue_redraw()


func _lane_alpha() -> float:
	if _t < _warn:
		return clampf(_t / 0.12, 0.0, 1.0)
	var after: float = _t - _warn
	var hold_end: float = _run * 0.55
	if after < 0.3:
		return lerpf(1.0, HOLD_ALPHA, after / 0.3)
	if after < hold_end:
		return HOLD_ALPHA
	return HOLD_ALPHA * maxf(0.0, 1.0 - (after - hold_end) / 0.5)


func _draw_lane() -> void:
	var a: float = _lane_alpha()
	if a <= 0.01:
		return
	var k: float = clampf(_t / _warn, 0.0, 1.0)
	var lx: float = _len / TEXEL
	var half: float = round(_width / TEXEL * 0.5)
	var tip: float = minf(half * 1.2, lx * 0.2)
	var hot: bool = _t >= _warn - 0.18 and _t < _warn + 0.12
	var fill_to: float = lx * ease(clampf(_t / REVEAL, 0.0, 1.0), 0.6)
	for yy in range(-int(half), int(half) + 1):
		var ay: float = absf(float(yy))
		var x0: float = (half - sqrt(maxf(0.0, half * half - ay * ay))) * 0.5
		var x1: float = minf(lx - ay / maxf(half, 1.0) * tip, fill_to)
		if x1 <= x0:
			continue
		_lane.draw_rect(Rect2(Vector2(x0, yy - 0.5) * TEXEL, Vector2(x1 - x0, 1.0) * TEXEL), Color(LANE_BASE, LANE_BASE.a * a))
		var pulse: float = 0.75 + 0.25 * sin(_t * lerpf(6.0, 20.0, k))
		var fc: Color = LANE_FILL.lerp(Color(1.0, 0.5, 0.3, 0.36), 0.6) if hot else LANE_FILL
		_lane.draw_rect(Rect2(Vector2(x0, yy - 0.5) * TEXEL, Vector2(x1 - x0, 1.0) * TEXEL), Color(fc, fc.a * a * pulse))
		var edge: Color = LANE_HOT if hot else LANE_EDGE
		if absi(yy) == int(half) or absi(yy) == int(half) - 1:
			var ea: float = 0.85 if absi(yy) == int(half) else 0.35
			_lane.draw_rect(Rect2(Vector2(x0, yy - 0.5) * TEXEL, Vector2(x1 - x0, 1.0) * TEXEL), Color(edge, edge.a * a * ea))
		elif x1 >= lx - ay / maxf(half, 1.0) * tip - 0.5:
			_lane.draw_rect(Rect2(Vector2(floor(x1) - 1.0, yy - 0.5) * TEXEL, Vector2(1.0, 1.0) * TEXEL), Color(edge, edge.a * a))
	if _t >= _warn:
		return
	var arm: int = maxi(int(half * 0.45), 4)
	var gap: float = CHEVRON_GAP / TEXEL
	var shift: float = fposmod(_t * CHEVRON_SPEED / TEXEL, gap)
	var blink: float = 0.6 + 0.4 * sin(_t * lerpf(8.0, 26.0, k))
	var cx: float = 12.0 + shift
	while cx < fill_to - 4.0 and cx < lx - tip:
		var fade: float = smoothstep(0.0, 18.0, cx) * (1.0 - smoothstep(lx - tip - 30.0, lx - tip, cx))
		var col := Color(CHEVRON, CHEVRON.a * a * fade * blink)
		for yy in range(-arm, arm + 1):
			var x: float = cx - absf(float(yy)) * 0.85
			_lane.draw_rect(Rect2(Vector2(floor(x), yy - 0.5) * TEXEL, Vector2(2.0, 1.0) * TEXEL), col)
		cx += gap


func _draw_air() -> void:
	var a: float = _lane_alpha()
	var perp := Vector2(-_dir.y, _dir.x)
	if _t < _warn + 0.4:
		var k: float = clampf(_t / _warn, 0.0, 1.0)
		var shown: float = _len * ease(clampf(_t / REVEAL, 0.0, 1.0), 0.6)
		for q: Dictionary in _pebbles:
			if float(q["x"]) > shown:
				continue
			var hop: float = absf(sin(_t * 26.0 + float(q["ph"]))) * (0.6 + 2.6 * k)
			var p: Vector2 = Vector2(q["p"])
			var pa: float = a if _t < _warn else a * 0.5
			D.px(_air, p + Vector2(0.0, TEXEL), Color(PEBBLE[0], 0.45 * pa), 1)
			D.disc(_air, p - Vector2(0.0, hop), float(q["r"]), Color(PEBBLE[1], pa))
			D.px(_air, p - Vector2(0.0, hop + TEXEL * 0.5), Color(PEBBLE[2], pa), 1)
	var herd_a: float = clampf(_t / 0.3, 0.0, 1.0) * (1.0 - clampf((_t - _warn - 0.2) / 0.6, 0.0, 1.0))
	if herd_a <= 0.01:
		return
	var pal: Array = HERD.get(_style, HERD["sea"])
	for pass_i in [2, 1, 0]:
		for q: Dictionary in _herd:
			var ph: float = fposmod(_t * float(q["sp"]) + float(q["ph"]) / TAU, 1.0)
			var r: float = float(q["r"]) * (0.55 + 0.6 * sin(ph * PI))
			var rise: float = -ph * 12.0
			var c: Vector2 = _dir * float(q["x"]) + perp * float(q["y"]) + Vector2(0.0, rise - 4.0)
			var al: float = 0.85 * herd_a * sin(ph * PI)
			match pass_i:
				2:
					D.disc(_air, c + Vector2(0.0, 0.8) * TEXEL, r, Color(pal[2], al))
				1:
					D.disc(_air, c - Vector2(0.0, r * 0.2) * TEXEL, r * 0.84, Color(pal[1], al))
				0:
					if r >= 2.4:
						D.disc(_air, c - Vector2(r * 0.25, r * 0.45) * TEXEL, r * 0.45, Color(pal[0], al))
