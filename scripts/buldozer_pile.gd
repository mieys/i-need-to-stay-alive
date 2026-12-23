extends Node2D


const DemirciMath := preload("res://scripts/demirci_math.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const PhysicsInterpScript := preload("res://scripts/physics_interp.gd")

const NODE_NAME := "DemirciBuldozer"
const CELL := 0.903
const FEET := Vector2(0.0, 8.0)
const GROUND := Vector2(0.0, 17.0)
const SLOT_FRONT := 19.0
const SLOT_ROW := 11.0
const SLOT_SIDE := 13.0
const SLOT_BEND := 2.6
const SWING_K := 57.5
const SWING_DAMP := 7.58
const FLING_LAG := 0.2
const GRAVITY := 430.0
const CARRY_HOLD := 0.25
const AIR_STRIKE_Z := 16.0
const AIR_STRIKE_SPEED := 70.0
const AIR_CHAIN_MAX := 2
const AIR_MAX := 32
const ELITE_WEIGHT := 4
const REHIT_MSEC := 900
const MAX_CLODS := 90
const MARK_LIFE := 2.2
const RING_LIFE := 0.38

const DIRT := [Color("5b3d28"), Color("7a5435"), Color("3f7d4a"), Color("2f6a3d"), Color("a67c4e")]
const SPARK := [Color("fff3cf"), Color("ffd27a")]
const C_ARC := Color("fff3d2")
const C_MARK := Color("3b2a1d")
const C_RING_HOT := Color("fff0c4")
const C_RING := Color("e0a35a")

var body: Node2D = null
var on_hit: Callable = Callable()
var on_blocked: Callable = Callable()
var capacity: int = DemirciMath.BULL_CAPACITY
var sling: bool = false
var running: bool = false
var angle: float = 0.0
var vel: Vector2 = Vector2.ZERO

var _psi: float = 0.0
var _psi_v: float = 0.0
var _pile: Array[Dictionary] = []
var _air: Array[Dictionary] = []
var _air_ids: Dictionary = {}
var _touched: Dictionary = {}
var _fling_t: float = 0.0
var _slam_t: float = -1.0
var _slam_wall: bool = false
var _t: float = 0.0
var _clods: Array[Dictionary] = []
var _marks: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _floor: Node2D = null


static func of(host: Node2D) -> Node2D:
	var cur: Node = host.get_node_or_null(NODE_NAME)
	if cur != null:
		return cur as Node2D
	var n: Node2D = (load("res://scripts/buldozer_pile.gd") as GDScript).new()
	n.name = NODE_NAME
	n.set("body", host)
	host.add_child(n)
	return n


func _ready() -> void:
	top_level = true
	z_index = 2


func _exit_tree() -> void:
	release()
	for a: Dictionary in _air:
		_reset_sprite(a)
	_air.clear()
	_air_ids.clear()
	if _floor != null and is_instance_valid(_floor):
		_floor.queue_free()
	_floor = null


func begin(a: float) -> void:
	release()
	running = true
	angle = a
	_psi = a
	_psi_v = 0.0
	_slam_t = -1.0
	_touched.clear()
	_dirt(_ground(), 12, -Vector2.from_angle(a) * 70.0)


func slam(wall: bool) -> void:
	if not running:
		return
	running = false
	vel = Vector2.ZERO
	_slam_t = DemirciMath.BULL_SLAM_DELAY
	_slam_wall = wall


func release() -> void:
	running = false
	_slam_t = -1.0
	for c: Dictionary in _pile:
		_reset_sprite(c)
	_pile.clear()


func count() -> int:
	return _pile.size()


func weight() -> int:
	var w: int = 0
	for c: Dictionary in _pile:
		w += int(c["w"])
	return w


func airborne() -> int:
	return _air.size()


func is_carrying(e: Node) -> bool:
	for c: Dictionary in _pile:
		if is_same(c["e"], e):
			return true
	return false


static func weight_of(e: Node) -> int:
	if e.get("is_elite") == true:
		return ELITE_WEIGHT
	var r: float = _body_r(e)
	return 1 if r < 17.0 else (2 if r < 26.0 else 4)


static func _body_r(e: Node) -> float:
	return float(e.get("_body_radius")) if e.get("_body_radius") != null else 12.0


func _alive(e: Variant) -> bool:
	return is_instance_valid(e) and e is Node2D and (e as Node).is_inside_tree() and e.get("is_dead") != true


func _usable(e: Variant) -> bool:
	return _alive(e) and e.has_method("carry_to") and e.get("is_ability_invisible") != true and e.get("is_retreating") != true


func _immovable(e: Node) -> bool:
	return e.get("is_boss") == true or e.get("anchored") == true


func _physics_process(delta: float) -> void:
	if body == null or not is_instance_valid(body):
		queue_free()
		return
	if running or _slam_t >= 0.0:
		_tick_pile(delta)
	if _slam_t >= 0.0:
		_slam_t -= delta
		if _slam_t < 0.0:
			_slam_hit()
	if not _air.is_empty():
		_tick_air(delta)


func _tick_pile(delta: float) -> void:
	_psi_v += (SWING_K * angle_difference(_psi, angle) - SWING_DAMP * _psi_v) * delta
	_psi = wrapf(_psi + _psi_v * delta, -PI, PI)
	for i in range(_pile.size() - 1, -1, -1):
		if not _usable(_pile[i]["e"]):
			_reset_sprite(_pile[i])
			_pile.remove_at(i)
	if running:
		_grab()
	_place(delta)
	if running:
		_fling(delta)


func _grab() -> void:
	var origin: Vector2 = body.global_position + FEET
	var reach: float = 26.0 + sqrt(float(_pile.size())) * 9.0
	var pile_at: Vector2 = origin + Vector2.from_angle(_psi) * reach * 0.62
	var pr: float = reach * 0.62 + 4.0
	var head: Vector2 = Vector2.from_angle(angle)
	var w: int = weight()
	var now: int = Time.get_ticks_msec()
	for e in EnemyQueryScript.candidates(get_tree(), pile_at, pr + 40.0):
		if not is_instance_valid(e):
			continue
		var at: Vector2 = (e as Node2D).global_position
		var er: float = minf(_body_r(e) * 0.5, 22.0)
		if at.distance_to(pile_at) > pr + er or (at - origin).dot(head) < -6.0:
			continue
		if not _usable(e) or is_carrying(e) or _in_air(e):
			continue
		if e.get("is_boss") == true and (at - origin).length() < er + 34.0 and on_blocked.is_valid():
			on_blocked.call()
			return
		var id: int = (e as Object).get_instance_id()
		if now - int(_touched.get(id, -REHIT_MSEC)) < REHIT_MSEC:
			continue
		_touched[id] = now
		_hit(e, &"touch", 0.0)
		_puff(at - Vector2(0.0, 6.0), 3, vel * 0.4, SPARK)
		if not _usable(e) or _immovable(e):
			continue
		var ew: int = weight_of(e)
		if w + ew <= capacity:
			w += ew
			_pile.append({"e": e, "w": ew, "f": SLOT_FRONT, "s": 0.0, "ph": randf() * TAU, "sp": e.get("frame_sprite")})
		else:
			var perp := Vector2(-head.y, head.x)
			var out: float = 1.0 if perp.dot(at - origin) >= 0.0 else -1.0
			_launch(e, vel * 0.5 + perp * out * 150.0, _roll(e, 1, 90.0, 130.0), 0.5, 0)


func _layout() -> void:
	var i: int = 0
	var row: int = 0
	while i < _pile.size():
		var n: int = mini(3 + row, _pile.size() - i)
		for j in n:
			var off: float = float(j) - float(n - 1) * 0.5
			_pile[i + j]["f"] = SLOT_FRONT + row * SLOT_ROW - absf(off) * SLOT_BEND
			_pile[i + j]["s"] = off * SLOT_SIDE
		i += n
		row += 1


func _place(delta: float) -> void:
	_t += delta
	_layout()
	var fwd: Vector2 = Vector2.from_angle(_psi)
	var side := Vector2(-fwd.y, fwd.x)
	var origin: Vector2 = body.global_position + FEET
	var k: float = 1.0 - exp(-16.0 * delta)
	for c: Dictionary in _pile:
		var e: Node2D = c["e"]
		var off: Vector2 = fwd * float(c["f"]) + side * float(c["s"])
		var base: Vector2 = e.global_position + vel * delta
		var np: Vector2 = base.lerp(origin + Vector2(off.x, off.y * 0.9), k)
		e.call("carry_to", _free_step(e.global_position, np), CARRY_HOLD)
		_lift(c, 1.5 + absf(sin(_t * 17.0 + float(c["ph"]))) * 2.5, 0.0)


func _free_step(from: Vector2, to: Vector2) -> Vector2:
	var p: Vector2 = from
	if not GameManager.is_position_blocked_by_walls(Vector2(to.x, p.y)):
		p.x = to.x
	if not GameManager.is_position_blocked_by_walls(Vector2(p.x, to.y)):
		p.y = to.y
	return p


func _fling(delta: float) -> void:
	_fling_t -= delta
	var lag: float = angle_difference(_psi, angle)
	if absf(lag) <= FLING_LAG or _fling_t > 0.0 or _pile.is_empty():
		return
	var out: float = -signf(lag)
	var best: int = 0
	var best_k: float = -INF
	for i in _pile.size():
		var v: float = float(_pile[i]["s"]) * out + float(_pile[i]["f"]) * 0.35 - float(_pile[i]["w"]) * 3.0
		if v > best_k:
			best_k = v
			best = i
	var c: Dictionary = _pile[best]
	_pile.remove_at(best)
	_reset_sprite(c)
	var e: Node2D = c["e"]
	_touched[e.get_instance_id()] = Time.get_ticks_msec()
	var fwd: Vector2 = Vector2.from_angle(_psi)
	_fling_t = clampf(0.3 - absf(lag) * 0.4, 0.09, 0.25)
	_hit(e, &"fling", 0.0)
	if _usable(e):
		_launch(e, vel * 0.65 + Vector2(-fwd.y, fwd.x) * out * (150.0 + absf(lag) * 170.0), _roll(e, 2, 95.0, 140.0), 0.8 + _sling_stun(), 0, true)


func _sling_stun() -> float:
	return DemirciMath.EVO_E3_STUN if sling else 0.0


func _slam_hit() -> void:
	var w: int = weight()
	var n: int = _pile.size()
	var r: float = DemirciMath.bull_slam_radius(w)
	var head: Vector2 = Vector2.from_angle(angle)
	var at: Vector2 = body.global_position + FEET + Vector2(head.x * 24.0, head.y * 18.0)
	var stun: float = DemirciMath.BULL_WALL_STUN if _slam_wall else DemirciMath.BULL_SLAM_STUN
	var carried: Array[Dictionary] = _pile.duplicate()
	_pile.clear()
	var seen: Dictionary = {}
	for c: Dictionary in carried:
		_reset_sprite(c)
		var e: Variant = c["e"]
		if not _usable(e):
			continue
		seen[(e as Object).get_instance_id()] = true
		_hit(e, &"slam", float(w))
		if not _usable(e):
			continue
		var a: float = angle + _roll(e, 3, -0.9, 0.9) + (PI if _slam_wall else 0.0)
		_launch(e, Vector2.from_angle(a) * _roll(e, 4, 40.0, 130.0) * (0.5 if _slam_wall else 1.0), _roll(e, 5, 110.0, 190.0), stun, AIR_CHAIN_MAX, true)
	for e in EnemyQueryScript.candidates(get_tree(), at, r):
		if not _alive(e) or seen.has((e as Object).get_instance_id()) or (e as Node2D).global_position.distance_to(at) > r:
			continue
		_hit(e, &"slam", float(w))
		if _usable(e) and not _immovable(e) and not _in_air(e):
			var d: Vector2 = ((e as Node2D).global_position - at).normalized()
			_launch(e, d * 90.0, _roll(e, 6, 70.0, 130.0), stun, AIR_CHAIN_MAX)
	if body.has_method("_on_bull_slammed"):
		body.call("_on_bull_slammed", n)
	var g: Vector2 = at + GROUND - FEET
	_rings.append({"p": g, "t": 0.0, "r": r})
	_dirt(g, 24 + mini(w, 20) * 2, Vector2.ZERO)


func _hit(e: Node, kind: StringName, w: float) -> void:
	if on_hit.is_valid():
		on_hit.call(e, kind, w, _slam_wall)


func _roll(e: Node, salt: int, lo: float, hi: float) -> float:
	var id: int = int(e.get_meta("network_enemy_id", 0))
	return lerpf(lo, hi, float(absi(hash(Vector2i(id if id > 0 else int(e.get_instance_id()), salt))) % 1000) / 999.0)


func _in_air(e: Node) -> bool:
	return _air_ids.has(e.get_instance_id())


func _puppet() -> bool:
	return NetworkManager.net_active(self) and not NetworkManager.is_host


func _launch(e: Node2D, v: Vector2, up: float, stun: float, gen: int, force: bool = false) -> void:
	if not force and _air.size() >= AIR_MAX:
		if not _puppet():
			e.call("apply_stun", stun)
		return
	var id: int = e.get_instance_id()
	_air_ids[id] = true
	_air.append({"e": e, "id": id, "v": v, "z": 0.0, "vz": up, "stun": stun, "gen": gen, "sp": e.get("frame_sprite"), "hit": {}})


func _tick_air(delta: float) -> void:
	var puppet: bool = _puppet()
	for i in range(_air.size() - 1, -1, -1):
		var a: Dictionary = _air[i]
		var e: Variant = a["e"]
		if not _usable(e):
			_reset_sprite(a)
			_air_ids.erase(a["id"])
			_air.remove_at(i)
			continue
		var n: Node2D = e as Node2D
		var v: Vector2 = a["v"]
		a["vz"] = float(a["vz"]) - GRAVITY * delta
		a["z"] = float(a["z"]) + float(a["vz"]) * delta
		n.call("carry_to", _free_step(n.global_position, n.global_position + v * delta), CARRY_HOLD)
		if float(a["z"]) <= 0.0:
			_reset_sprite(a)
			_air_ids.erase(a["id"])
			_air.remove_at(i)
			_dirt(n.global_position + GROUND - FEET, 3, Vector2.ZERO)
			if not puppet:
				n.call("apply_stun", float(a["stun"]))
			continue
		_lift(a, float(a["z"]), (1.0 if v.x >= 0.0 else -1.0) * snappedf(float(a["z"]) * 0.16, PI * 0.25))
		if int(a["gen"]) < AIR_CHAIN_MAX and float(a["z"]) < AIR_STRIKE_Z and v.length() > AIR_STRIKE_SPEED:
			_air_strike(a, n)


func _air_strike(a: Dictionary, n: Node2D) -> void:
	for o in EnemyQueryScript.candidates(get_tree(), n.global_position, 34.0):
		if not is_instance_valid(o) or is_same(o, n) or n.global_position.distance_to((o as Node2D).global_position) > minf(_body_r(o) * 0.5, 22.0) + 12.0:
			continue
		var id: int = (o as Object).get_instance_id()
		if (a["hit"] as Dictionary).has(id) or _air_ids.has(id) or not _usable(o) or is_carrying(o):
			continue
		a["hit"][id] = true
		_hit(o, &"knock", 0.0)
		if _usable(o) and not _immovable(o):
			_launch(o, (a["v"] as Vector2) * 0.6, 70.0, 0.4 + _sling_stun(), int(a["gen"]) + 1)


func _lift(c: Dictionary, z: float, rot: float) -> void:
	var sp: Variant = c.get("sp")
	if not is_instance_valid(sp) or not (sp is Node2D):
		return
	var s: Node2D = sp as Node2D
	if not c.has("base"):
		c["base"] = s.position
	var host: Node2D = s.get_parent() as Node2D
	var k: float = maxf(0.01, absf(host.global_scale.y)) if host != null else 1.0
	s.position = (c["base"] as Vector2) + Vector2(0.0, -z / k)
	s.rotation = rot


func _reset_sprite(c: Dictionary) -> void:
	var sp: Variant = c.get("sp")
	if c.has("base") and is_instance_valid(sp) and sp is Node2D:
		(sp as Node2D).position = c["base"]
		(sp as Node2D).rotation = 0.0
	c.erase("base")


func _ground() -> Vector2:
	return PhysicsInterpScript.visual_position(body) + GROUND


func _dirt(at: Vector2, n: int, v: Vector2) -> void:
	_puff(at, n, v, DIRT)


func _puff(at: Vector2, n: int, v: Vector2, cols: Array) -> void:
	for i in mini(n, MAX_CLODS - _clods.size()):
		_clods.append({"p": at + Vector2(randf_range(-5, 5), randf_range(-3, 3)), "z": randf_range(0, 4),
			"v": v + Vector2(randf_range(-45, 45), randf_range(-30, 30)), "vz": randf_range(30, 110),
			"t": 0.0, "l": randf_range(0.3, 0.65), "c": cols[randi() % cols.size()], "s": 2 if randf() < 0.3 else 1})


func _process(delta: float) -> void:
	if body == null or not is_instance_valid(body):
		return
	global_position = Vector2.ZERO
	if running:
		_run_fx()
	for i in range(_clods.size() - 1, -1, -1):
		var c: Dictionary = _clods[i]
		c["t"] = float(c["t"]) + delta
		if float(c["t"]) >= float(c["l"]):
			_clods.remove_at(i)
			continue
		c["p"] = (c["p"] as Vector2) + (c["v"] as Vector2) * delta
		c["z"] = maxf(0.0, float(c["z"]) + float(c["vz"]) * delta)
		c["vz"] = float(c["vz"]) - 420.0 * delta
	_age(_marks, delta, MARK_LIFE)
	_age(_rings, delta, RING_LIFE)
	queue_redraw()
	if _floor == null or not is_instance_valid(_floor):
		if _marks.is_empty() and _rings.is_empty():
			return
		_make_floor()
	if _floor != null:
		_floor.visible = body.is_visible_in_tree() and not (_marks.is_empty() and _rings.is_empty())
		_floor.queue_redraw()


func _age(list: Array[Dictionary], delta: float, life: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i]["t"] = float(list[i]["t"]) + delta
		if float(list[i]["t"]) >= life:
			list.remove_at(i)


func _run_fx() -> void:
	var head: Vector2 = Vector2.from_angle(angle)
	var perp := Vector2(-head.y, head.x)
	var g: Vector2 = _ground()
	var slip: float = perp.dot(vel)
	if absf(slip) > 18.0:
		_marks.append({"p": g + perp * 5.0 - head * 3.0, "t": 0.0})
		_marks.append({"p": g - perp * 5.0 - head * 3.0, "t": 0.0})
		if randf() < 0.5:
			_dirt(g, 1, perp * slip)
	if randf() < 0.3:
		_dirt(g + head * 12.0, 1, vel * 0.3 + perp * randf_range(-60.0, 60.0))


func _make_floor() -> void:
	var parent: Node = body.get_parent()
	if parent == null:
		return
	_floor = Node2D.new()
	_floor.name = "DemirciBuldozerIz"
	_floor.draw.connect(_draw_floor)
	parent.add_child(_floor)
	var map_node: Node = parent.get_node_or_null("Harita")
	parent.move_child(_floor, map_node.get_index() + 1 if map_node != null else body.get_index())


func _px(ci: CanvasItem, p: Vector2, s: int, c: Color) -> void:
	ci.draw_rect(Rect2((p / CELL).round() * CELL, Vector2(s, s) * CELL), c)


func _draw_floor() -> void:
	for m: Dictionary in _marks:
		_px(_floor, m["p"], 2, Color(C_MARK, 0.5 * (1.0 - float(m["t"]) / MARK_LIFE)))
	for q: Dictionary in _rings:
		var k: float = float(q["t"]) / RING_LIFE
		var r: float = float(q["r"]) * (1.0 - pow(1.0 - k, 3.0))
		var col := Color(C_RING_HOT if k < 0.5 else C_RING, (1.0 - k) * 0.9)
		var n: int = int(TAU * r / CELL)
		for i in n:
			var a: float = TAU * float(i) / float(n)
			_px(_floor, (q["p"] as Vector2) + Vector2(cos(a), sin(a) * 0.72) * r, 3 if k < 0.4 else 2, col)


func _draw() -> void:
	if body == null or not is_instance_valid(body) or not body.is_visible_in_tree():
		return
	if running:
		var at: Vector2 = _ground() - Vector2(0.0, 8.0)
		var r: float = 30.0 + sqrt(float(_pile.size())) * 10.0
		for q in 3:
			var ar: float = r + q * 4.0 + fmod(_t * 40.0, 4.0)
			var half: float = 0.62 - q * 0.1
			var col := Color(C_ARC, 0.75 - q * 0.22)
			var n: int = int(half * 2.0 * ar / CELL)
			for i in n:
				var a: float = _psi - half + half * 2.0 * float(i) / float(n)
				_px(self, at + Vector2(cos(a), sin(a) * 0.85) * ar, 1, col)
	for c: Dictionary in _clods:
		_px(self, (c["p"] as Vector2) - Vector2(0.0, float(c["z"])), int(c["s"]), Color(c["c"] as Color, 1.0 - float(c["t"]) / float(c["l"]) * 0.6))
