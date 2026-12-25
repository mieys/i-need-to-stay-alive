extends Node


const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const EnemyPathingScript := preload("res://scripts/enemy_pathing.gd")
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")

const GROUP := "base_march"
const TICK := 0.5
const RECRUIT_EVERY := 1.0
const SHARE_PCT := 85
const AGGRO_RADIUS := 300.0
const LEASH_RADIUS := 560.0
const HUNTER_FAR := 1500.0
const HUNTER_NEAR := 1300.0
const HIT_HOLD := 4.0
const ARRIVE := 44.0
const CORNER_ARRIVE := 10.0
const CORNER_OVERSHOOT := 22.0
const SPREAD := 22.0
const SKIP_SLACK := 160.0
const GOAL_SPEED := 1.0
const STUCK_SECONDS := 6.0
const STUCK_GAIN := 8.0
const ROUTE_RETRY := 2.0
const SKIP_GROUPS: Array[StringName] = [&"mission_copies", &"guards", &"neutral_camp", &"boss", &"forest_boss"]

const LANE_SLACK := 200.0

var route: PackedVector2Array = PackedVector2Array()
var routes: Array[PackedVector2Array] = []
var marchers: Dictionary = {}
var _hp: Dictionary = {}
var _free_until: Dictionary = {}
var _clock: float = 0.0
var _acc: float = 0.0
var _recruit_acc: float = 0.0
var _route_wait: float = 0.0


static func spawn_for_map(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null or tree.get_first_node_in_group(GROUP) != null:
		return null
	if not MapProfilesScript.creatures_from_base():
		return null
	var path: String = "res://scripts/lane_march.gd" if MapProfilesScript.castle_mode() else "res://scripts/base_march.gd"
	var m: Node = (load(path) as GDScript).new()
	m.name = "UsYuruyusu"
	tree.current_scene.add_child(m)
	return m


static func is_host_side() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


static func share_ok(id: int) -> bool:
	return posmod(hash(id * 7 + 3), 100) < SHARE_PCT


func _enter_tree() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	if not is_host_side():
		if not marchers.is_empty():
			marchers.clear()
		return
	_clock += delta
	_recruit_acc -= delta
	_acc -= delta
	if _acc > 0.0:
		return
	_acc = TICK
	tick()


func tick() -> void:
	var world: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	var house: HouseSiege = HouseSiege.live
	if world == null:
		return
	if house == null or house.collapsed or house.house_rect.size == Vector2.ZERO or GameManager.is_game_over or house.ending:
		release_all(world)
		return
	if route.is_empty():
		_route_wait -= TICK
		if _route_wait > 0.0:
			return
		_route_wait = ROUTE_RETRY
		routes = build_routes(house)
		if routes.is_empty():
			return
		route = routes[0]
	var players: Array = HouseSiege.visible_to_creatures(_outside_players())
	for id: int in marchers.keys():
		var m: Dictionary = marchers[id]
		var e: Variant = m["e"]
		if not _alive(e):
			marchers.erase(id)
			_hp.erase(id)
			continue
		if (e as Node).has_meta(&"raider"):
			marchers.erase(id)
			continue
		var pos: Vector2 = (e as Node2D).global_position
		if (e as Node).is_in_group(&"besiegers") and house.holds_besieger(pos):
			_release(e as Node, world)
			marchers.erase(id)
			continue
		var hit: bool = _was_hit(e as Node, id)
		if boxed_in(pos, players):
			_advance(id, m, pos, world, house)
			continue
		if hit:
			_free_until[id] = _clock + HIT_HOLD
			_release(e as Node, world)
			marchers.erase(id)
			continue
		if HouseSiege.near_any(pos, players, AGGRO_RADIUS if share_ok(id) else HUNTER_NEAR):
			_release(e as Node, world)
			marchers.erase(id)
			continue
		_advance(id, m, pos, world, house)
	if _recruit_acc <= 0.0:
		_recruit_acc = RECRUIT_EVERY
		_recruit(players, world)


func build_routes(house: HouseSiege) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var base: Rect2 = MapProfilesScript.creature_base_rect()
	var goal: Vector2 = house.door_goal_point()
	if base.size == Vector2.ZERO or not goal.is_finite():
		return out
	for lane: Array in MapProfilesScript.creature_lanes():
		var path: PackedVector2Array = lane_path(base.get_center(), lane, goal)
		if not path.is_empty():
			out.append(path)
	if out.is_empty():
		var direct: PackedVector2Array = lane_path(base.get_center(), [], goal)
		if not direct.is_empty():
			out.append(direct)
	return out


static func lane_path(from: Vector2, lane: Array, goal: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var at: Vector2 = from
	for p: Vector2 in lane + [goal]:
		var leg: PackedVector2Array = EnemyPathingScript.find_path(at, p)
		if leg.is_empty():
			return PackedVector2Array()
		out.append_array(leg)
		out.append(p)
		at = p
	return out


static func lane_of(id: int, count: int) -> int:
	return posmod(hash(id * 13 + 5), maxi(count, 1))


func pick_route(id: int, pos: Vector2) -> PackedVector2Array:
	if routes.size() < 2:
		return route
	var own: int = lane_of(id, routes.size())
	var best: int = own
	var best_d: float = _distance_to_route(pos, routes[own]) - LANE_SLACK
	for i in routes.size():
		var d: float = _distance_to_route(pos, routes[i])
		if i != own and d < best_d:
			best_d = d
			best = i
	return routes[best]


static func _distance_to_route(pos: Vector2, path: PackedVector2Array) -> float:
	var best: float = INF
	for i in range(1, path.size()):
		best = minf(best, pos.distance_to(Geometry2D.get_closest_point_to_segment(pos, path[i - 1], path[i])))
	return best


func path_from(pos: Vector2, id: int = 0) -> PackedVector2Array:
	var path: PackedVector2Array = pick_route(id, pos)
	if path.is_empty():
		return PackedVector2Array()
	var near_i: int = 0
	var near_d: float = INF
	for i in path.size():
		var d: float = pos.distance_to(path[i])
		if d < near_d:
			near_d = d
			near_i = i
	for i in range(path.size() - 1, -1, -1):
		if pos.distance_to(path[i]) <= near_d + SKIP_SLACK and not EnemyPathingScript.line_blocked(pos, path[i]):
			return path.slice(i)
	if not EnemyPathingScript.can_request():
		return PackedVector2Array()
	var own: PackedVector2Array = EnemyPathingScript.find_path(pos, path[near_i])
	if own.is_empty():
		return own
	own.append_array(path.slice(near_i + 1))
	return own


func eligible(e: Node) -> bool:
	if not _alive(e) or e.get("is_boss") == true or e.get("anchored") == true:
		return false
	if e.has_meta(&"raider") or e.has_meta(&"besiege_dormant") or (e.has_meta(&"mission_wave") and MapProfilesScript.castle_mode()):
		return false
	if e.is_in_group(&"besiegers") and HouseSiege.live != null and HouseSiege.live.holds_besieger((e as Node2D).global_position):
		return false
	for g: StringName in SKIP_GROUPS:
		if e.is_in_group(g):
			return false
	var v: Variant = e.get("_ew_slot")
	if v == null or int(v) < 0:
		return false
	return true


static func boxed_in(pos: Vector2, players: Array) -> bool:
	var castle: Rect2 = MapProfilesScript.castle_yard_rect()
	if castle.size == Vector2.ZERO or not castle.has_point(pos):
		return false
	var near: Node2D = null
	for p: Node in players:
		if not (p is Node2D):
			continue
		if castle.has_point((p as Node2D).global_position):
			return false
		if near == null or pos.distance_squared_to((p as Node2D).global_position) < pos.distance_squared_to(near.global_position):
			near = p as Node2D
	return near == null or EnemyPathingScript.line_blocked(pos, near.global_position)


func _recruit(players: Array, world: Object) -> void:
	var seen: Dictionary = {}
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		var id: int = n.get_instance_id()
		seen[id] = true
		if marchers.has(id):
			continue
		if not eligible(n):
			continue
		var pos: Vector2 = (n as Node2D).global_position
		var boxed: bool = boxed_in(pos, players)
		if _was_hit(n, id) and not boxed:
			continue
		if not boxed and _clock < float(_free_until.get(id, -1.0)):
			continue
		if not boxed and HouseSiege.near_any(pos, players, LEASH_RADIUS if share_ok(id) else HUNTER_FAR):
			continue
		var path: PackedVector2Array = path_from(pos, id)
		if path.is_empty():
			continue
		start(n as Node2D, path, world)
	for id: int in _hp.keys():
		if not seen.has(id):
			_hp.erase(id)
	for id: int in _free_until.keys():
		if not seen.has(id):
			_free_until.erase(id)


func start(e: Node2D, path: PackedVector2Array, world: Object) -> void:
	var id: int = e.get_instance_id()
	var a: float = randf() * TAU
	var m: Dictionary = {"e": e, "path": path, "i": 0, "off": Vector2(cos(a), sin(a)) * randf_range(0.0, SPREAD),
		"best": INF, "stuck": 0.0}
	marchers[id] = m
	_free_until.erase(id)
	var slot: int = int(e.get("_ew_slot"))
	world.call("set_dormant", slot, true)
	_set_goal(m, world)


static func goal_point(path: PackedVector2Array, i: int, off: Vector2) -> Vector2:
	if i >= path.size() - 1 or EnemyPathingScript.line_blocked(path[i], path[i] + off):
		return path[i]
	return path[i] + off


static func corner_goal(pos: Vector2, corner: Vector2) -> Vector2:
	var past: Vector2 = corner + pos.direction_to(corner) * CORNER_OVERSHOOT
	return corner if EnemyPathingScript.line_blocked(corner, past) else past


static func may_pass(pos: Vector2, path: PackedVector2Array, i: int, d: float) -> bool:
	if d > ARRIVE:
		return false
	return d <= CORNER_ARRIVE or i + 1 >= path.size() or not EnemyPathingScript.line_blocked(pos, path[i + 1])


func march_mult(_e: Node) -> float:
	return GOAL_SPEED


func _set_goal(m: Dictionary, world: Object) -> void:
	var g: Vector2 = goal_point(m["path"], int(m["i"]), m["off"])
	m["goal"] = g
	m["corner"] = false
	world.call("set_goal", int((m["e"] as Node).get("_ew_slot")), g.x, g.y, march_mult(m["e"] as Node))
	m["best"] = INF
	m["stuck"] = 0.0


func _advance(id: int, m: Dictionary, pos: Vector2, world: Object, house: HouseSiege) -> void:
	var path: PackedVector2Array = m["path"]
	var i: int = int(m["i"])
	var d: float = pos.distance_to(path[i] if m["corner"] else m["goal"])
	if may_pass(pos, path, i, d):
		m["i"] = int(m["i"]) + 1
		if int(m["i"]) >= path.size():
			marchers.erase(id)
			if not house.adopt_raider(m["e"] as Node2D):
				_release(m["e"] as Node, world)
			return
		_set_goal(m, world)
		return
	if d <= ARRIVE and not m["corner"]:
		var g: Vector2 = corner_goal(pos, path[i])
		m["corner"] = true
		m["goal"] = g
		world.call("set_goal", int((m["e"] as Node).get("_ew_slot")), g.x, g.y, march_mult(m["e"] as Node))
		m["best"] = INF
		return
	if d < float(m["best"]) - STUCK_GAIN:
		m["best"] = d
		m["stuck"] = 0.0
		return
	m["stuck"] = float(m["stuck"]) + TICK
	if float(m["stuck"]) < STUCK_SECONDS:
		return
	var fresh: PackedVector2Array = path_from(pos, id)
	if fresh.is_empty():
		marchers.erase(id)
		_release(m["e"] as Node, world)
		return
	m["path"] = fresh
	m["i"] = 0
	_set_goal(m, world)


func _was_hit(e: Node, id: int) -> bool:
	var h: Variant = e.get("health")
	if h == null:
		return false
	var prev: float = float(_hp.get(id, float(h)))
	_hp[id] = float(h)
	return float(h) < prev - 0.01


func _release(e: Node, world: Object) -> void:
	if not is_instance_valid(e):
		return
	var v: Variant = e.get("_ew_slot")
	if world != null and v != null and int(v) >= 0:
		world.call("set_dormant", int(v), false)


func release_all(world: Object) -> void:
	for id: int in marchers.keys():
		var e: Variant = (marchers[id] as Dictionary)["e"]
		if _alive(e):
			_release(e as Node, world)
	marchers.clear()


func _alive(e: Variant) -> bool:
	return is_instance_valid(e) and e is Node2D and not (e as Node).is_queued_for_deletion() and (e as Node).get("is_dead") != true


func _outside_players() -> Array:
	var out: Array = []
	var local_p: Node = get_tree().get_first_node_in_group("player")
	if local_p != null:
		out.append(local_p)
	out.append_array(get_tree().get_nodes_in_group("remote_players"))
	return out.filter(func(p: Node) -> bool:
		return p is Node2D and is_instance_valid(p) and p.get("is_dead") != true and p.get("is_downed") != true and not HouseSiege.in_house(p))
