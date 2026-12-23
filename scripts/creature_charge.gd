extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const D := preload("res://scripts/creature_fx_draw.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const TEXEL := D.TEXEL
const FADE_IN := 0.08
const LANE_FADE := 0.18
const HIT_REACH := 22.0
const BODY_Y := -12.0
const DUST_STEP := 13.0
const PAW_EVERY := 0.11
const SHAKE := 0.22
const DUST := {
	1: [Color8(232, 214, 176), Color8(190, 164, 122), Color8(136, 110, 80)],
	2: [Color8(252, 253, 255), Color8(214, 226, 240), Color8(150, 168, 196)],
	3: [Color8(232, 214, 176), Color8(190, 164, 122), Color8(136, 110, 80)],
}
const LANE_BASE := Color(0.55, 0.06, 0.04, 0.2)
const LANE_FILL := Color(0.96, 0.26, 0.12, 0.3)
const LANE_EDGE := Color(1.0, 0.4, 0.22, 0.78)
const LANE_HOT := Color(1.0, 0.86, 0.62, 0.95)
const CHEVRON := Color(1.0, 0.74, 0.44, 0.9)
const STREAK := Color(1.0, 0.96, 0.86, 0.8)

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _dir: Vector2 = Vector2.RIGHT
var _warn: float = 0.6
var _len: float = 160.0
var _run: float = 0.5
var _width: float = 26.0
var _lvl: int = 1
var _t: float = 0.0
var _seed: float = 0.0
var _owner_ref: Node2D = null
var _lane: Node2D = null
var _fx: Node2D = null
var _parts: Array = []
var _impacts: Array = []
var _hit_ids: Dictionary = {}
var _last_pos: Vector2 = Vector2.INF
var _dust_acc: float = 0.0
var _paw_acc: float = 0.0
var _speed: float = 0.0
var _peak_speed: float = 0.0
var _skidded: bool = false
var _cancelled: bool = false
var _cancel_t: float = 0.0


func _ready() -> void:
	_dir = Vector2(data.get("dir", Vector2.RIGHT))
	_dir = _dir.normalized() if _dir.length() > 0.01 else Vector2.RIGHT
	_warn = maxf(float(data.get("warn", 0.6)), 0.05)
	_len = maxf(float(data.get("len", 160.0)), 24.0)
	_run = maxf(float(data.get("run", 0.5)), 0.1)
	_width = maxf(float(data.get("width", 26.0)), 10.0)
	_lvl = clampi(int(data.get("lvl", 1)), 1, 3)
	_seed = randf() * TAU
	_lane = Node2D.new()
	_lane.rotation = _dir.angle()
	add_child(_lane)
	_lane.draw.connect(_draw_lane)
	_fx = Node2D.new()
	_fx.top_level = true
	_fx.z_index = 2
	add_child(_fx)
	_fx.draw.connect(_draw_fx)
	EnemyTime.wait(get_tree(), _warn + _run + 1.4).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _owner_node() -> Node2D:
	if is_instance_valid(source):
		return source
	if is_instance_valid(_owner_ref):
		return _owner_ref
	var id: int = int(data.get("src", 0))
	if id > 0 and not authoritative:
		_owner_ref = NetworkManager.find_enemy_by_net_id(id) as Node2D
	return _owner_ref if is_instance_valid(_owner_ref) else null


func _owner_alive(o: Node2D) -> bool:
	return o != null and is_instance_valid(o) and o.get("is_dead") != true


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	var o: Node2D = _owner_node()
	if _t < _warn and not _cancelled:
		if not _owner_alive(o) or AbilitiesScript.caster_disabled(source, data):
			_cancelled = true
			_cancel_t = _t
		elif o != null:
			global_position = o.global_position
			_paw(delta)
	if _t >= _warn and _t < _warn + _run and not _cancelled and _owner_alive(o):
		_track_run(o, delta)
	_tick_parts(delta)
	if _lane:
		_lane.queue_redraw()
	if _fx:
		_fx.queue_redraw()


func _paw(delta: float) -> void:
	_paw_acc += delta
	if _paw_acc < PAW_EVERY:
		return
	_paw_acc -= PAW_EVERY
	var perp := Vector2(-_dir.y, _dir.x)
	var side: float = 1.0 if randf() < 0.5 else -1.0
	var p: Vector2 = global_position - _dir * 7.0 + perp * side * randf_range(2.0, 7.0)
	var v: Vector2 = -_dir * randf_range(26.0, 40.0) + perp * side * randf_range(4.0, 12.0) + Vector2(0.0, -10.0)
	_parts.append({"k": "dust", "p": p, "v": v, "t": 0.0, "life": 0.42, "r0": 1.4, "r1": 2.8})


func _track_run(o: Node2D, delta: float) -> void:
	var pos: Vector2 = o.global_position
	if _last_pos == Vector2.INF:
		_last_pos = pos
		_burst_dust(pos - _dir * 6.0, -_dir, 4, 1.0)
		return
	var step: Vector2 = pos - _last_pos
	_speed = step.length() / maxf(delta, 0.0001)
	_peak_speed = maxf(_peak_speed, _speed)
	_dust_acc += step.length()
	while _dust_acc >= DUST_STEP:
		_dust_acc -= DUST_STEP
		var perp := Vector2(-_dir.y, _dir.x)
		var p: Vector2 = pos - _dir * (6.0 + _dust_acc) + perp * randf_range(-5.0, 5.0)
		_parts.append({"k": "dust", "p": p, "v": perp * randf_range(-14.0, 14.0) + Vector2(0.0, -8.0), "t": 0.0, "life": 0.55,
			"r0": 2.4, "r1": 4.2})
	if _speed > 140.0:
		_parts.append({"k": "streak", "p": pos, "dir": step.normalized(), "t": 0.0, "life": 0.09, "len": clampf(_speed * 0.065, 8.0, 28.0)})
	if not _skidded and _peak_speed > 220.0 and _speed < 70.0:
		_skidded = true
		_burst_dust(pos + _dir * 4.0, _dir, 5, 0.9)
	_last_pos = pos
	for p in AbilitiesScript.damageable_players(get_tree()):
		var pn := p as Node2D
		var id: int = pn.get_instance_id()
		if _hit_ids.has(id):
			continue
		if pn.global_position.distance_to(pos) > HIT_REACH + AbilitiesScript.TARGET_BODY_RADIUS:
			continue
		_hit_ids[id] = true
		var at: Vector2 = pos.lerp(pn.global_position, 0.55) + Vector2(0.0, BODY_Y)
		_impacts.append({"p": at, "t": 0.0, "rot": randf() * TAU})
		_burst_dust(at - Vector2(0.0, BODY_Y), _dir, 6, 1.2)
		CameraShakeScript.add_at(at, SHAKE)
		if authoritative:
			AbilitiesScript.deal_special_damage(p, damage, source, "ork_charge")


func _burst_dust(at: Vector2, toward: Vector2, n: int, power: float) -> void:
	var base: float = toward.angle()
	for i in range(n):
		var a: float = base + randf_range(-1.3, 1.3)
		var v: Vector2 = Vector2.from_angle(a) * randf_range(28.0, 60.0) * power + Vector2(0.0, -14.0)
		_parts.append({"k": "dust", "p": at + Vector2.from_angle(a) * 3.0, "v": v, "t": 0.0, "life": randf_range(0.45, 0.65),
			"r0": 2.0 * power, "r1": 3.8 * power})


func _tick_parts(delta: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var q: Dictionary = _parts[i]
		q["t"] = float(q["t"]) + delta
		if float(q["t"]) >= float(q["life"]):
			_parts.remove_at(i)
			continue
		if q.has("v"):
			var v: Vector2 = q["v"]
			q["p"] = Vector2(q["p"]) + v * delta
			q["v"] = v * maxf(0.0, 1.0 - 5.0 * delta)
	for i in range(_impacts.size() - 1, -1, -1):
		_impacts[i]["t"] = float(_impacts[i]["t"]) + delta
		if float(_impacts[i]["t"]) > 0.3:
			_impacts.remove_at(i)


func _lane_alpha() -> float:
	if _cancelled:
		return maxf(0.0, 1.0 - (_t - _cancel_t) / 0.12)
	if _t < _warn:
		return clampf(_t / FADE_IN, 0.0, 1.0)
	return maxf(0.0, 1.0 - (_t - _warn) / LANE_FADE)


func _draw_lane() -> void:
	var a: float = _lane_alpha()
	if a <= 0.01:
		return
	var k: float = clampf(_t / _warn, 0.0, 1.0)
	var lx: float = _len / TEXEL
	var half: float = round(_width / TEXEL * 0.5)
	var tip: float = minf(half * 1.15, lx * 0.35)
	var start: float = 5.0
	var hot: bool = _t >= _warn - 0.14 and not _cancelled
	var fill_to: float = start + (lx - start) * ease(k, 0.7)
	for yy in range(-int(half), int(half) + 1):
		var ay: float = absf(float(yy))
		var x0: float = start + (half - sqrt(maxf(0.0, half * half - ay * ay))) * 0.7
		var x1: float = lx - ay / maxf(half, 1.0) * tip
		if x1 <= x0:
			continue
		_lane.draw_rect(Rect2(Vector2(x0, yy - 0.5) * TEXEL, Vector2(x1 - x0, 1.0) * TEXEL), Color(LANE_BASE, LANE_BASE.a * a))
		var f1: float = minf(fill_to, x1)
		if f1 > x0:
			var fc: Color = LANE_FILL
			if hot:
				fc = LANE_FILL.lerp(Color(1.0, 0.5, 0.3, 0.42), 0.6)
			_lane.draw_rect(Rect2(Vector2(x0, yy - 0.5) * TEXEL, Vector2(f1 - x0, 1.0) * TEXEL), Color(fc, fc.a * a))
		var edge: Color = LANE_HOT if hot else LANE_EDGE
		var edge_row: bool = absi(yy) == int(half)
		if edge_row:
			_lane.draw_rect(Rect2(Vector2(x0, yy - 0.5) * TEXEL, Vector2(x1 - x0, 1.0) * TEXEL), Color(edge, edge.a * a * 0.85))
		else:
			_lane.draw_rect(Rect2(Vector2(floor(x1) - 1.0, yy - 0.5) * TEXEL, Vector2(1.0, 1.0) * TEXEL), Color(edge, edge.a * a))
			_lane.draw_rect(Rect2(Vector2(floor(x0), yy - 0.5) * TEXEL, Vector2(1.0, 1.0) * TEXEL), Color(edge, edge.a * a * 0.6))
	if _t >= _warn:
		return
	var span: float = maxf(fill_to - start - 6.0, 0.0)
	var arm: int = maxi(int(half * 0.55), 3)
	var blink: float = 0.55 + 0.45 * sin(_t * lerpf(10.0, 30.0, k))
	for c in range(3):
		var u: float = fposmod(_t * 1.7 + float(c) / 3.0, 1.0)
		var cx: float = start + 4.0 + u * span
		if cx > fill_to - 2.0:
			continue
		var fade: float = smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.8, 1.0, u))
		var col := Color(CHEVRON, CHEVRON.a * a * fade * blink)
		for yy in range(-arm, arm + 1):
			var x: float = cx - absf(float(yy)) * 0.8
			_lane.draw_rect(Rect2(Vector2(floor(x), yy - 0.5) * TEXEL, Vector2(2.0, 1.0) * TEXEL), col)


func _dust_pal() -> Array:
	return DUST.get(_lvl, DUST[1])


func _draw_fx() -> void:
	var pal: Array = _dust_pal()
	for q: Dictionary in _parts:
		if str(q["k"]) != "dust":
			continue
		var u: float = float(q["t"]) / float(q["life"])
		var r: float = lerpf(float(q["r0"]), float(q["r1"]), sqrt(u)) * (1.0 - smoothstep(0.55, 1.0, u) * 0.8)
		var al: float = 0.85 * (1.0 - smoothstep(0.5, 1.0, u))
		D.disc(_fx, Vector2(q["p"]) + Vector2(0.0, 0.6) * TEXEL, r, Color(pal[2], al))
	for q: Dictionary in _parts:
		if str(q["k"]) != "dust":
			continue
		var u: float = float(q["t"]) / float(q["life"])
		var r: float = lerpf(float(q["r0"]), float(q["r1"]), sqrt(u)) * (1.0 - smoothstep(0.55, 1.0, u) * 0.8)
		var al: float = 0.85 * (1.0 - smoothstep(0.5, 1.0, u))
		D.disc(_fx, Vector2(q["p"]) - Vector2(0.0, r * 0.2) * TEXEL, r * 0.84, Color(pal[1], al))
		if r >= 2.0:
			D.disc(_fx, Vector2(q["p"]) - Vector2(r * 0.25, r * 0.45) * TEXEL, r * 0.42, Color(pal[0], al))
	for q: Dictionary in _parts:
		if str(q["k"]) != "streak":
			continue
		var u: float = float(q["t"]) / float(q["life"])
		var d: Vector2 = q["dir"]
		var perp := Vector2(-d.y, d.x)
		var base: Vector2 = Vector2(q["p"]) + Vector2(0.0, BODY_Y)
		for s in [-7.0, -2.5, 2.5, 7.0]:
			var l: float = float(q["len"]) * (0.65 + 0.35 * absf(sin(s * 1.7 + _seed)))
			var a: Vector2 = base - d * 9.0 + perp * s
			D.tapered_line(_fx, a, a - d * l, Color(STREAK, STREAK.a * (1.0 - u)), Color(STREAK, 0.0), 1)
	for im: Dictionary in _impacts:
		_draw_impact(Vector2(im["p"]), float(im["t"]), float(im["rot"]))


func _draw_impact(at: Vector2, t: float, rot: float) -> void:
	var u: float = clampf(t / 0.3, 0.0, 1.0)
	var grow: float = 0.55 + 0.6 * ease(u, 0.4)
	var fade: float = 1.0 - smoothstep(0.45, 1.0, u)
	var rays: int = 6
	for i in range(rays):
		var a: float = rot + float(i) / float(rays) * TAU
		var l: float = (9.0 if i % 2 == 0 else 6.0) * grow
		var tip: Vector2 = at + Vector2.from_angle(a) * l
		var mid: Vector2 = at + Vector2.from_angle(a) * l * 0.45
		D.line(_fx, at, tip, Color(Color8(255, 150, 60), fade), 1)
		D.line(_fx, at, mid, Color(Color8(255, 236, 190), fade), 2)
	D.disc(_fx, at, 2.6 * grow * (1.0 - u * 0.6), Color(Color8(255, 250, 230), fade))
