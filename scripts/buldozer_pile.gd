extends Node2D


const DemirciMath := preload("res://scripts/demirci_math.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const PhysicsInterpScript := preload("res://scripts/physics_interp.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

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
const TRAIL_LIFE := 1.8
const TRAIL_STEP := 4.0
const TRAIL_RIM := 8.0
const TRAIL_CORE := 5.5
const CLOD_RATE := 42.0
const BERM_LIFT := Vector2(0.0, 11.0)
const FADE_TIME := 0.15
const LUMP_KINDS := 6
const LUMP_COUNT := 30

const SPARK := [Color("fff3cf"), Color("ffd27a")]
const SOILS := {
	&"toprak": {"tones": [Color("3b2616"), Color("5b3d28"), Color("7a5435"), Color("a67c4e")], "top": Color("3f8a4a"),
		"boom": "kb_toz", "boom_tint": Color.WHITE, "ring_tint": Color.WHITE},
	&"kum": {"tones": [Color("8a5f38"), Color("b5854e"), Color("d3a566"), Color("efd29a")], "top": Color("f7e2b4"),
		"boom": "kb_toz", "boom_tint": Color(1.35, 1.3, 1.2), "ring_tint": Color(1.3, 1.2, 1.05)},
	&"camur": {"tones": [Color("231a14"), Color("3f3023"), Color("5a4632"), Color("7d6848")], "top": Color("5f7a3a"),
		"boom": "kb_toz", "boom_tint": Color(0.78, 0.76, 0.72), "ring_tint": Color(0.75, 0.75, 0.72)},
	&"kar": {"tones": [Color("5b7391"), Color("8fa9c4"), Color("c3d6e6"), Color("eef6fb")], "top": Color("ffffff"),
		"boom": "kb_hava", "boom_tint": Color.WHITE, "ring_tint": Color.TRANSPARENT},
}

static var _lump_cache: Dictionary = {}
static var _disc_cache: Dictionary = {}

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
var _trail: Array[Dictionary] = []
var _trail_at: Vector2 = Vector2.INF
var _lumps: Array[Dictionary] = []
var _flung: Array[Dictionary] = []
var _fade: float = 0.0
var _soil: StringName = &"toprak"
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in LUMP_COUNT:
		var outer: bool = i % 2 == 1
		_lumps.append({"u": -1.0 + float(i / 2) / 7.0 + (0.07 if outer else 0.0), "d": (6.0 if outer else -3.0) + randf_range(-2.0, 2.0),
			"ph": randf() * TAU, "k": randi() % LUMP_KINDS})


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
	_soil = soil_of_map()
	_trail_at = Vector2.INF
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
	_slam_fx(g, r)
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
	_puff(at, n, v, _tones())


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
		_run_fx(delta)
	for i in range(_clods.size() - 1, -1, -1):
		var c: Dictionary = _clods[i]
		c["t"] = float(c["t"]) + delta
		if float(c["t"]) >= float(c["l"]):
			_clods.remove_at(i)
			continue
		c["p"] = (c["p"] as Vector2) + (c["v"] as Vector2) * delta
		c["z"] = maxf(0.0, float(c["z"]) + float(c["vz"]) * delta)
		c["vz"] = float(c["vz"]) - 420.0 * delta
	_tick_flung(delta)
	_fade = move_toward(_fade, 1.0 if running else 0.0, delta / FADE_TIME)
	_age(_trail, delta, TRAIL_LIFE)
	queue_redraw()
	var busy: bool = _fade > 0.0 or not _trail.is_empty()
	if _floor == null or not is_instance_valid(_floor):
		if not busy:
			return
		_make_floor()
	if _floor != null:
		_floor.visible = body.is_visible_in_tree()
		_floor.queue_redraw()


func _tick_flung(delta: float) -> void:
	for i in range(_flung.size() - 1, -1, -1):
		var c: Dictionary = _flung[i]
		c["p"] = (c["p"] as Vector2) + (c["v"] as Vector2) * delta
		c["vz"] = float(c["vz"]) - GRAVITY * delta
		c["z"] = float(c["z"]) + float(c["vz"]) * delta
		if float(c["z"]) <= 0.0:
			_dirt(c["p"], 3, Vector2.ZERO)
			_flung.remove_at(i)


func _age(list: Array[Dictionary], delta: float, life: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i]["t"] = float(list[i]["t"]) + delta
		if float(list[i]["t"]) >= life:
			list.remove_at(i)


func _run_fx(delta: float) -> void:
	var head: Vector2 = Vector2.from_angle(angle)
	var perp := Vector2(-head.y, head.x)
	var g: Vector2 = _ground()
	if _trail_at.distance_to(g) > TRAIL_STEP:
		_trail_at = g
		_trail.append({"p": g - head * 4.0, "t": 0.0, "n": perp * (1.0 if randf() < 0.5 else -1.0), "w": randf_range(0.8, 1.15),
			"k": randi() % LUMP_KINDS if randf() < 0.45 else -1})
	if randf() < 1.0 - exp(-CLOD_RATE * delta):
		var u: float = randf_range(-0.8, 0.8)
		_dirt(g + Vector2.from_angle(_psi + u) * _reach(), 2, vel * 0.7 + perp * u * 90.0)


func _slam_fx(at: Vector2, r: float) -> void:
	var soil: Dictionary = SOILS[_soil]
	for i in LUMP_COUNT:
		var a: float = TAU * float(i) / float(LUMP_COUNT) + randf_range(-0.2, 0.2)
		_flung.append({"p": at, "v": Vector2(cos(a), sin(a) * 0.7) * r * randf_range(1.0, 1.9), "z": 4.0, "vz": randf_range(90.0, 170.0), "k": i % LUMP_KINDS})
	if _floor == null or not is_instance_valid(_floor):
		_make_floor()
	if (soil["ring_tint"] as Color).a > 0.0:
		_burst(_floor, "seismic_ring", at, r / 88.0, 0, soil["ring_tint"])
	_burst(body.get_parent(), str(soil["boom"]), at - Vector2(0.0, 6.0), r / 74.0, 9, soil["boom_tint"])


func _burst(parent: Node, sheet: String, at: Vector2, k: float, z: int, tint: Color) -> void:
	if parent == null or not body.is_visible_in_tree():
		return
	var s := AnimatedSprite2D.new()
	s.sprite_frames = load("res://assets/fx/enchant/%s_frames.tres" % sheet)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = z
	s.scale = Vector2.ONE * k
	s.modulate = tint
	parent.add_child(s)
	s.global_position = at
	s.reset_physics_interpolation()
	s.animation_finished.connect(s.queue_free)
	s.play(s.sprite_frames.get_animation_names()[0])


static func soil_of_map() -> StringName:
	if MapProfilesScript.snowfall() or MapProfilesScript.cold_climate():
		return &"kar"
	if MapProfilesScript.sandstorm():
		return &"kum"
	if MapProfilesScript.swamp_hazards():
		return &"camur"
	return &"toprak"


func _tones() -> Array:
	return SOILS[_soil]["tones"]


func _reach() -> float:
	return 24.0 + sqrt(float(_pile.size())) * 8.0


static func _lump(soil: StringName, kind: int) -> ImageTexture:
	if not _lump_cache.has(soil):
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var list: Array[ImageTexture] = []
		for i in LUMP_KINDS:
			list.append(_bake_lump(rng, 7 + i % 3 * 2, SOILS[soil]["tones"], SOILS[soil]["top"]))
		_lump_cache[soil] = list
	return _lump_cache[soil][kind]


static func _bake_lump(rng: RandomNumberGenerator, r: int, tones: Array, top: Color) -> ImageTexture:
	var s: int = r * 2 + 3
	var mask := PackedByteArray()
	mask.resize(s * s)
	for i in 4:
		var c := Vector2(s / 2 + rng.randf_range(-r * 0.4, r * 0.4), s / 2 + rng.randf_range(-r * 0.25, r * 0.35))
		var lr: float = r * rng.randf_range(0.5, 0.75)
		for y in s:
			for x in s:
				if Vector2(x - c.x, (y - c.y) * 1.15).length_squared() < lr * lr:
					mask[y * s + x] = 1
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in range(1, s - 1):
		for x in range(1, s - 1):
			var i: int = y * s + x
			if mask[i] == 0:
				continue
			var rim: bool = mask[i - 1] == 0 or mask[i + 1] == 0 or mask[i - s] == 0 or mask[i + s] == 0
			var up: bool = y < 3 or mask[i - s * 3] == 0
			var low: bool = y > s - 4 or mask[i + s * 3] == 0
			var col: Color = tones[0] if rim else (tones[3] if up else (tones[1] if low else tones[2]))
			if up and not rim and x < s / 2:
				col = top
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _disc(rx: int) -> ImageTexture:
	if not _disc_cache.has(rx):
		var ry: int = maxi(1, roundi(rx * 0.62))
		var img := Image.create(rx * 2 + 1, ry * 2 + 1, false, Image.FORMAT_RGBA8)
		for y in ry * 2 + 1:
			var hw: int = roundi(rx * sqrt(maxf(0.0, 1.0 - pow(float(y - ry) / float(ry), 2.0))))
			img.fill_rect(Rect2i(rx - hw, y, hw * 2 + 1, 1), Color.WHITE)
		_disc_cache[rx] = ImageTexture.create_from_image(img)
	return _disc_cache[rx]


func _stamp(ci: CanvasItem, tex: Texture2D, at: Vector2, k: float, col: Color = Color.WHITE) -> void:
	var sz: Vector2 = tex.get_size() * CELL * k
	ci.draw_texture_rect(tex, Rect2(((at - sz * 0.5) / CELL).round() * CELL, sz), false, col)


func _make_floor() -> void:
	var parent: Node = body.get_parent()
	if parent == null:
		return
	_floor = Node2D.new()
	_floor.name = "DemirciBuldozerIz"
	_floor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_floor.draw.connect(_draw_floor)
	parent.add_child(_floor)
	var map_node: Node = parent.get_node_or_null("Harita")
	parent.move_child(_floor, map_node.get_index() + 1 if map_node != null else body.get_index())


func _px(ci: CanvasItem, p: Vector2, s: int, c: Color) -> void:
	ci.draw_rect(Rect2((p / CELL).round() * CELL, Vector2(s, s) * CELL), c)


func _draw_floor() -> void:
	var tones: Array = _tones()
	for pass_i in 2:
		var w: float = TRAIL_RIM if pass_i == 0 else TRAIL_CORE
		var col: Color = tones[2] if pass_i == 0 else tones[1]
		for m: Dictionary in _trail:
			var rx: int = roundi(w * float(m["w"]) * clampf((TRAIL_LIFE - float(m["t"])) / 0.7, 0.0, 1.0))
			if rx > 0:
				_stamp(_floor, _disc(rx), m["p"], 1.0, col)
	for m: Dictionary in _trail:
		if int(m["k"]) >= 0:
			_stamp(_floor, _lump(_soil, int(m["k"])), (m["p"] as Vector2) + (m["n"] as Vector2) * 9.0, 0.6 * clampf((TRAIL_LIFE - float(m["t"])) / 0.4, 0.0, 1.0))
	if _fade > 0.0:
		_berm(_floor, false)


func _berm(ci: CanvasItem, front: bool) -> void:
	var c0: Vector2 = _ground() - BERM_LIFT
	var r: float = _reach()
	var spread: float = 0.72 + 0.02 * float(_pile.size())
	for c: Dictionary in _lumps:
		var u: float = float(c["u"])
		var a: float = _psi + u * spread
		var off := Vector2(cos(a), sin(a) * 0.85) * (r + float(c["d"]) - absf(u) * 5.0)
		if (off.y >= 0.0) == front:
			_stamp(ci, _lump(_soil, int(c["k"])), c0 + off - Vector2(0.0, absf(sin(_t * 13.0 + float(c["ph"]))) * 5.0), 0.6 + 0.4 * _fade)


func _draw() -> void:
	if body == null or not is_instance_valid(body) or not body.is_visible_in_tree():
		return
	if _fade > 0.0:
		_berm(self, true)
	for c: Dictionary in _flung:
		_stamp(self, _lump(_soil, int(c["k"])), (c["p"] as Vector2) - Vector2(0.0, float(c["z"])), 1.0)
	for c: Dictionary in _clods:
		_px(self, (c["p"] as Vector2) - Vector2(0.0, float(c["z"])), int(c["s"]) + 1, Color(c["c"] as Color, 1.0 - float(c["t"]) / float(c["l"]) * 0.6))
