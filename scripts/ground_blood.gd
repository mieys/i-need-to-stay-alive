extends Node2D


enum Shape { ROUND, FAN, JET }

const STAY_TIME := 4.5
const FADE_TIME := 1.5
const MAX_ALIVE := 48
const MIN_INTERVAL_MS := 250
const META_LAST := &"ground_blood_ms"
const GROUND_Y := 0.75
const AIR_Z := 53
const TRAIL_PX := 3.0
const POWER_FULL_RATIO := 0.25

const C_BODY := Color(0.60, 0.08, 0.13)
const C_RIM := Color(0.26, 0.03, 0.06)
const C_LIP := Color(0.74, 0.15, 0.19)
const C_CLOT := Color(0.72, 0.62, 0.66)

static var _alive: Array = []

var shape: int = Shape.ROUND
var power: float = 1.0
var _rng := RandomNumberGenerator.new()
var _drops: Array = []
var _px: Dictionary = {}
var _elapsed: float = 0.0
var _fly_end: float = 0.0
var _fading: bool = false
var _stay_tween: Tween = null
var _air: Node2D = null


static func dir_from(target_pos: Vector2, source, is_dot: bool = false) -> Vector2:
	if is_dot or source == null or not is_instance_valid(source) or not (source is Node2D):
		return Vector2.ZERO
	var v: Vector2 = target_pos - (source as Node2D).global_position
	return v.normalized() if v.length_squared() > 1.0 else Vector2.ZERO


static func power_of(damage: float, max_hp: float) -> float:
	return clampf(damage / maxf(max_hp, 1.0) / POWER_FULL_RATIO, 0.0, 1.0)


static func spawn(host: Node2D, dir: Vector2 = Vector2.ZERO, pwr: float = 1.0) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if not host.is_visible_in_tree() or host.modulate.a < 0.3:
		return
	var tree: SceneTree = host.get_tree()
	if tree.current_scene == null:
		return
	var now: int = Time.get_ticks_msec()
	if host.has_meta(META_LAST) and now - int(host.get_meta(META_LAST)) < MIN_INTERVAL_MS:
		return
	host.set_meta(META_LAST, now)
	var node: Node2D = (load("res://scripts/ground_blood.gd") as GDScript).new()
	tree.current_scene.add_child(node)
	preload("res://scripts/enemy_abilities.gd").place_on_ground(tree, node)
	var feet: Node2D = host.get_node_or_null("Shadow") as Node2D
	node.global_position = feet.global_position if feet != null else host.global_position
	var a = host.get("anim")
	var px: Vector2 = Vector2(0.6, 0.6)
	if a != null and is_instance_valid(a) and a is Node2D:
		px = (a as Node2D).global_scale.abs()
	node.global_scale = px
	var body_local: Vector2 = (host.global_position - node.global_position) / px
	node.call("_setup", body_local, dir, pwr)
	node.call("_attach_air", host)


func _setup(body_local: Vector2, dir: Vector2 = Vector2.ZERO, pwr: float = 1.0) -> void:
	name = "GroundBlood"
	power = clampf(pwr, 0.0, 1.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	var origin := Vector2(roundf(body_local.x), 0.0)
	var z0: float = clampf(-body_local.y, 4.0, 20.0)
	if dir.length_squared() < 0.0001:
		shape = Shape.ROUND
		_setup_round(origin, z0)
	else:
		var d: Vector2 = dir.normalized()
		shape = Shape.FAN if _rng.randf() < 0.5 else Shape.JET
		if shape == Shape.FAN:
			_setup_fan(origin, z0, d)
		else:
			_setup_jet(origin, z0, d)
	for dr: Dictionary in _drops:
		_fly_end = maxf(_fly_end, float(dr["dur"]))
	_alive.append(self)
	while _alive.size() > MAX_ALIVE:
		var old = _alive.pop_front()
		if is_instance_valid(old):
			old.call("_fade", 0.5)


func _setup_round(origin: Vector2, z0: float) -> void:
	var pw: int = clampi(roundi(lerpf(1.0, 4.0, power)), 1, 4)
	var pool: Array = []
	for x in range(-pw, pw):
		pool.append([Vector2i(x, -1), 0])
		pool.append([Vector2i(x, 0), 2 if x == -pw or x == pw - 1 else 0])
	pool.append([Vector2i(-pw + 2, 0), 1])
	_add_ground(pool, 0.0)
	for i in _count(1.0, 5.0):
		var ang: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(5.0, 15.0) * lerpf(0.5, 1.0, power)
		var hs: float = _rng.randf() * lerpf(0.6, 1.0, power)
		var sz: Vector2i = Vector2i(2, 2) if hs > 0.8 else (Vector2i(2, 1) if hs > 0.45 else Vector2i(1, 1))
		if hs > 0.93:
			sz = Vector2i(3, 2)
		var to: Vector2 = Vector2(cos(ang) * dist, sin(ang) * dist * 0.5).round()
		var p: Array = []
		for y in sz.y:
			for x in sz.x:
				var cls: int = 2 if sz == Vector2i(1, 1) or (sz.y >= 2 and sz.x >= 2 and y == sz.y - 1) else 0
				p.append([Vector2i(to) + Vector2i(x, y), cls])
		if sz.x >= 2 and sz.y >= 2:
			p.append([Vector2i(to), 1])
		_add_drop(origin, to, z0, _rng.randf_range(3.0, 7.0), _rng.randf_range(0.16, 0.30), p)


func _setup_fan(origin: Vector2, z0: float, d: Vector2) -> void:
	var exit: Vector2 = origin + _ground(d * 3.0)
	_add_ground(_pool(origin, d, _pool_w()), 0.0)
	if power >= 0.2:
		_add_ground(_streak(origin, d, _rng.randf_range(9.0, 13.0) * _reach(), 0.35 * power), 0.06)
	for i in _count(3.0, 16.0):
		var a: float = deg_to_rad(_rng.randf_range(-35.0, 35.0))
		var dd: Vector2 = d.rotated(a)
		var reach: float = 1.0 - absf(a) / deg_to_rad(35.0) * 0.45
		var dist: float = (8.0 + pow(_rng.randf(), 0.8) * 36.0) * reach * _reach()
		var s: int = 0
		if dist < 16.0:
			s = 3 if _rng.randf() < 0.35 else 2
		elif dist < 28.0:
			s = 2 if _rng.randf() < 0.4 else 1
		else:
			s = 1 if _rng.randf() < 0.5 else 0
		var to: Vector2 = origin + _ground(dd * dist)
		_add_drop(exit, to, z0, _rng.randf_range(1.0, 4.0), 0.08 + dist / 220.0, _splat(to, dd, _cap(s)))


func _setup_jet(origin: Vector2, z0: float, d: Vector2) -> void:
	var exit: Vector2 = origin + _ground(d * 3.0)
	_add_ground(_pool(origin, d, _pool_w()), 0.0)
	if power >= 0.2:
		_add_ground(_streak(origin, d, _rng.randf_range(16.0, 22.0) * _reach(), 0.5 * power), 0.07)
	var n: int = _count(3.0, 10.0)
	var far: float = _rng.randf_range(50.0, 58.0) * _reach()
	for i in n:
		var k: float = (float(i) + _rng.randf_range(0.0, 0.8)) / float(n)
		var dist: float = lerpf(minf(14.0, far * 0.4), far, k)
		var dd: Vector2 = d.rotated(deg_to_rad(_rng.randf_range(-12.0, 12.0) * (1.0 - k * 0.5)))
		var s: int = 3 if i == n - 1 else (1 if _rng.randf() < 0.55 else (2 if k < 0.6 else 0))
		var to: Vector2 = origin + _ground(dd * dist)
		_add_drop(exit, to, z0, _rng.randf_range(0.5, 2.5), 0.06 + dist / 260.0, _splat(to, dd, _cap(s)))
	for i in _rng.randi_range(0, roundi(lerpf(0.0, 5.0, power))):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var dd2: Vector2 = d.rotated(deg_to_rad(side * _rng.randf_range(18.0, 32.0)))
		var dist2: float = _rng.randf_range(10.0, 30.0) * _reach()
		var to2: Vector2 = origin + _ground(dd2 * dist2)
		_add_drop(exit, to2, z0, _rng.randf_range(1.0, 3.0), 0.08 + dist2 / 220.0, _splat(to2, dd2, _rng.randi_range(0, 1)))


func _ground(v: Vector2) -> Vector2:
	return Vector2(v.x, v.y * GROUND_Y)


func _reach() -> float:
	return lerpf(0.35, 1.1, power)


func _count(lo: float, hi: float) -> int:
	var base: int = roundi(lerpf(lo, hi, power))
	return _rng.randi_range(base, base + 2)


func _cap(s: int) -> int:
	return mini(s, 1 if power < 0.25 else (2 if power < 0.55 else 3))


func _pool_w() -> int:
	return 1 if power < 0.3 else (2 if power < 0.65 else _rng.randi_range(2, 3))


func _pool(origin: Vector2, d: Vector2, pw: int) -> Array:
	var c: Vector2i = Vector2i((origin + _ground(d * 2.0)).round())
	var out: Array = []
	for x in range(-pw, pw):
		out.append([c + Vector2i(x, -1), 0])
		out.append([c + Vector2i(x, 0), 0])
	out.append([c + Vector2i(-pw + 1, -1), 1])
	return out


func _streak(origin: Vector2, d: Vector2, length: float, wide_frac: float) -> Array:
	var out: Array = []
	var gd: Vector2 = _ground(d).normalized()
	var nrm := Vector2(-gd.y, gd.x)
	if nrm.y < 0.0:
		nrm = -nrm
	var x := 2.0
	while x <= length:
		var k: float = x / length
		var q: Vector2 = origin + gd * x
		if not (k > 0.7 and _rng.randf() < 0.4):
			out.append([Vector2i(q.round()), 0])
			if k < wide_frac:
				out.append([Vector2i((q + nrm).round()), 0])
		x += 0.5
	return out


func _splat(to: Vector2, dd: Vector2, s: int) -> Array:
	var p: Vector2i = Vector2i(to.round())
	var gd: Vector2 = _ground(dd).normalized()
	var out: Array = []
	match s:
		0:
			out.append([p, 0])
		1:
			out.append([p, 0])
			out.append([p + Vector2i(roundi(gd.x), roundi(gd.y)), 0])
		_:
			var wide: bool = absf(gd.x) >= absf(gd.y)
			var w: int = (3 if wide else 2) if s == 3 else 2
			var h: int = (2 if wide else 3) if s == 3 else 2
			var o: Vector2i = p - Vector2i(w / 2, h / 2)
			for y in h:
				for x in w:
					out.append([o + Vector2i(x, y), 0])
			out.append([o, 1])
			var c: Vector2 = Vector2(o) + Vector2(w - 1, h - 1) * 0.5
			var r: float = maxf(w, h) * 0.5 + 0.5
			for i in (3 if s == 3 else 2):
				out.append([Vector2i((c + gd * (r + float(i))).round()), 0])
			if s == 3:
				var side := Vector2(-gd.y, gd.x) * _rng.randf_range(-1.5, 1.5)
				out.append([Vector2i((c + gd * (r + 5.0 + _rng.randf_range(0.0, 2.0)) + side).round()), 0])
	return out


func _add_drop(from: Vector2, to: Vector2, z0: float, h: float, dur: float, pix: Array) -> void:
	_drops.append({"from": from, "to": to, "z0": z0, "h": h, "dur": dur, "pix": pix, "fly": true, "landed": false})


func _add_ground(pix: Array, delay: float) -> void:
	_drops.append({"from": Vector2.ZERO, "to": Vector2.ZERO, "z0": 0.0, "h": 0.0, "dur": delay, "pix": pix,
		"fly": false, "landed": false})


func _attach_air(host: Node2D) -> void:
	if host == null or not is_instance_valid(host):
		return
	var a := Node2D.new()
	a.name = "GroundBloodAir"
	a.top_level = true
	a.z_index = AIR_Z
	a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.add_child(a)
	a.global_position = global_position
	a.global_scale = global_scale
	a.draw.connect(_draw_air)
	_air = a


func _free_air() -> void:
	if _air != null and is_instance_valid(_air):
		_air.queue_free()
	_air = null


func _exit_tree() -> void:
	_alive.erase(self)
	_free_air()


func _land_due() -> void:
	for dr: Dictionary in _drops:
		if dr["landed"] or _elapsed < float(dr["dur"]):
			continue
		dr["landed"] = true
		for e: Array in dr["pix"]:
			var v: Vector2i = e[0]
			_px[v] = maxi(int(_px.get(v, 0)), int(e[1]))


func _process(delta: float) -> void:
	_elapsed += delta
	_land_due()
	queue_redraw()
	if _air != null and is_instance_valid(_air):
		_air.queue_redraw()
	if _elapsed >= _fly_end:
		set_process(false)
		_free_air()
		_stay_tween = create_tween()
		_stay_tween.tween_property(self, "modulate", C_CLOT, STAY_TIME)
		_stay_tween.tween_callback(_fade.bind(FADE_TIME))


func _fade(time: float) -> void:
	if _fading:
		return
	_fading = true
	set_process(false)
	_free_air()
	if _stay_tween != null and _stay_tween.is_valid():
		_stay_tween.kill()
	_elapsed = maxf(_elapsed, _fly_end)
	_land_due()
	queue_redraw()
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, time)
	tw.tween_callback(queue_free)


func _color_at(v: Vector2i) -> Color:
	var cls: int = int(_px[v])
	if cls == 1:
		return C_LIP
	if cls == 2 or (not _px.has(v + Vector2i(0, 1)) and _px.has(v - Vector2i(0, 1))):
		return C_RIM
	return C_BODY


func _draw() -> void:
	if _px.is_empty():
		return
	var keys: Array = _px.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var start: Vector2i = keys[0]
	var run: int = 1
	var col: Color = _color_at(start)
	for i in range(1, keys.size() + 1):
		if i < keys.size():
			var v: Vector2i = keys[i]
			var c: Color = _color_at(v)
			if v.y == start.y and v.x == start.x + run and c == col:
				run += 1
				continue
			draw_rect(Rect2(Vector2(start), Vector2(run, 1)), col)
			start = v
			run = 1
			col = c
		else:
			draw_rect(Rect2(Vector2(start), Vector2(run, 1)), col)


func _air_pos(dr: Dictionary, k: float) -> Vector2:
	var p: Vector2 = (dr["from"] as Vector2).lerp(dr["to"], k)
	p.y -= float(dr["z0"]) * (1.0 - k) + float(dr["h"]) * sin(k * PI)
	return p


func _draw_air() -> void:
	if _air == null or not is_instance_valid(_air):
		return
	for dr: Dictionary in _drops:
		if not dr["fly"] or dr["landed"]:
			continue
		var k: float = clampf(_elapsed / float(dr["dur"]), 0.0, 1.0)
		var b: Vector2 = _air_pos(dr, k)
		var a: Vector2 = _air_pos(dr, maxf(0.0, k - 0.22))
		if a.distance_to(b) > TRAIL_PX:
			a = b + (a - b).normalized() * TRAIL_PX
		var steps: int = maxi(1, ceili(a.distance_to(b) * 2.0))
		var last := Vector2i(1 << 30, 0)
		for i in steps + 1:
			var q: Vector2i = Vector2i(a.lerp(b, float(i) / float(steps)).floor())
			if q != last:
				_air.draw_rect(Rect2(Vector2(q), Vector2.ONE), C_BODY)
				last = q
		_air.draw_rect(Rect2(b.floor(), Vector2.ONE), C_LIP)
