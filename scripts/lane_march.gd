extends "res://scripts/base_march.gd"


const AllyTowerScript := preload("res://scripts/ally_tower.gd")
const SoldierScript := preload("res://scripts/kale_asker.gd")
const SaldiriScript := preload("res://scripts/kale_saldiri.gd")

const AGGRO := 170.0
const CHASE_LEASH := 330.0
const LANE_HALF := 150.0
const TOWER_ZONE := 170.0
const HOUSE_ZONE := 420.0
const TOWER_SHADOW := 30.0
const SIEGE_SEEK := 150.0
const SIEGE_STAND := 34.0
const SIEGE_REACH := 58.0
const STRIKE_DAMAGE := 4.0
const STRIKE_TIER_STEP := 0.10
const STRIKE_ELITE_MULT := 3.0
const DONE_META := &"lane_done"

var chasing: Dictionary = {}
var _extra_routes: Dictionary = {}
var _strikers: Dictionary = {}


func pick_route(id: int, pos: Vector2) -> PackedVector2Array:
	var e: Object = instance_from_id(id)
	if e != null and e.has_meta(&"lane") and not routes.is_empty():
		return routes[clampi(int(e.get_meta(&"lane")), 0, routes.size() - 1)]
	return super(id, pos)


func march_mult(e: Node) -> float:
	if not MapProfilesScript.single_road() or not e.has_meta(&"lane"):
		return super(e)
	return SaldiriScript.march_speed(e) / maxf(float(e.get("speed")), 1.0)


func add_route(key: String, path: PackedVector2Array) -> int:
	if not _ensure_routes():
		return 0
	var i: int = int(_extra_routes.get(key, -1))
	if i >= 0 and i < routes.size():
		routes[i] = path
		return i
	routes.append(path)
	_extra_routes[key] = routes.size() - 1
	return routes.size() - 1


func eligible(e: Node) -> bool:
	return super(e) and not e.has_meta(DONE_META)


func enlist(e: Node2D) -> void:
	var world: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if world == null or not _ensure_routes() or not eligible(e):
		return
	var path: PackedVector2Array = path_from(e.global_position, e.get_instance_id())
	if not path.is_empty():
		start(e, path, world)


func tick() -> void:
	var world: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	var house: HouseSiege = HouseSiege.live
	if world == null:
		return
	if house == null or house.collapsed or house.house_rect.size == Vector2.ZERO or GameManager.is_game_over or house.ending:
		release_all(world)
		chasing.clear()
		return
	if not _ensure_routes():
		return
	var lures: Array = lure_targets()
	var towers: Array = _living_towers()
	var road: bool = SaldiriScript.active()
	var players: Array = lures.filter(func(p: Node) -> bool: return p.is_in_group(&"player") or p.is_in_group(&"remote_players"))
	_strikers.clear()
	for id: int in marchers.keys():
		var m: Dictionary = marchers[id]
		var e: Variant = m["e"]
		if not _alive(e) or (e as Node).has_meta(&"raider"):
			marchers.erase(id)
			_hp.erase(id)
			continue
		var body: Node2D = e as Node2D
		var pos: Vector2 = body.global_position
		if body.is_in_group(&"besiegers") and house.holds_besieger(pos):
			_release(body, world)
			marchers.erase(id)
			continue
		var hit: bool = _was_hit(body, id)
		if road and not hit and house.house_rect.grow(SaldiriScript.DOOR_REACH).has_point(pos) \
				and (SaldiriScript.role_of(body) == SaldiriScript.SNEAK or not HouseSiege.near_any(pos, players, HouseSiege.RAID_PULL_RADIUS)) \
				and house.adopt_raider(body):
			marchers.erase(id)
			continue
		if road and SaldiriScript.role_of(body) == SaldiriScript.SNEAK:
			if hit and aggro_target(pos, players, CHASE_LEASH, towers) != null:
				_release(body, world)
				marchers.erase(id)
				chasing[id] = body
				continue
			_advance(id, m, pos, world, house)
			if not marchers.has(id) and not body.has_meta(&"raider"):
				body.set_meta(DONE_META, true)
			continue
		if not boxed_in(pos, lures) and aggro_target(pos, lures, CHASE_LEASH if hit else AGGRO, towers) != null:
			_release(body, world)
			marchers.erase(id)
			chasing[id] = body
			continue
		var tower: Node2D = _tower_near(pos, towers)
		if tower == null:
			_turn_back(id, m, pos, towers, world)
		if tower != null:
			_siege(m, body, tower, world)
			continue
		if m.has("siege"):
			m.erase("siege")
			var fresh: PackedVector2Array = path_from(pos, id)
			if not fresh.is_empty():
				m["path"] = fresh
				m["i"] = 0
				_set_goal(m, world)
		_advance(id, m, pos, world, house)
		if MapProfilesScript.single_road() and not marchers.has(id) and not body.has_meta(&"raider"):
			body.set_meta(DONE_META, true)
	for id: int in chasing.keys():
		var c: Variant = chasing[id]
		if not _alive(c) or (c as Node).has_meta(&"raider"):
			chasing.erase(id)
			_hp.erase(id)
			continue
		if aggro_target((c as Node2D).global_position, lures, CHASE_LEASH, towers) == null:
			chasing.erase(id)
	if _recruit_acc <= 0.0:
		_recruit_acc = RECRUIT_EVERY
		_recruit(lures, world)


static func progress(path: PackedVector2Array, pos: Vector2) -> float:
	var best_d: float = INF
	var best_s: float = 0.0
	var walked: float = 0.0
	for i in range(1, path.size()):
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(pos, path[i - 1], path[i])
		var d: float = pos.distance_to(near)
		if d < best_d:
			best_d = d
			best_s = walked + path[i - 1].distance_to(near)
		walked += path[i - 1].distance_to(path[i])
	return best_s


static func passed_tower(path: PackedVector2Array, pos: Vector2, towers: Array) -> Node2D:
	var first: Node2D = null
	var first_s: float = INF
	for t: Node2D in towers:
		if _distance_to_route(t.global_position, path) > AllyTowerScript.LANE_DIST:
			continue
		var s: float = progress(path, t.global_position)
		if s < first_s:
			first_s = s
			first = t
	return first if first != null and progress(path, pos) > first_s else null


static func leftover_tower(path: PackedVector2Array, pos: Vector2, towers: Array, house_at: Vector2) -> Node2D:
	if pos.distance_to(house_at) > HOUSE_ZONE:
		return null
	var best: Node2D = null
	for t: Node2D in towers:
		if _distance_to_route(t.global_position, path) <= AllyTowerScript.LANE_DIST:
			return null
		if best == null or pos.distance_to(t.global_position) < pos.distance_to(best.global_position):
			best = t
	return best


func _turn_back(id: int, m: Dictionary, pos: Vector2, towers: Array, world: Object) -> void:
	var route_now: PackedVector2Array = pick_route(id, pos)
	var tower: Node2D = passed_tower(route_now, pos, towers)
	if tower == null and HouseSiege.live != null:
		tower = leftover_tower(route_now, pos, towers, HouseSiege.live.house_rect.get_center())
	if tower == null:
		return
	var way: PackedVector2Array = m["path"]
	if not way.is_empty() and m.get("back_end") == way[way.size() - 1]:
		return
	var stand: Vector2 = tower.global_position + tower.global_position.direction_to(pos) * SIEGE_STAND
	if not EnemyPathingScript.can_request():
		return
	var back: PackedVector2Array = EnemyPathingScript.find_path(pos, stand)
	if back.is_empty():
		return
	back.append(stand)
	m["back_end"] = stand
	m["path"] = back
	m["i"] = 0
	_set_goal(m, world)


func _recruit(lures: Array, world: Object) -> void:
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		var id: int = n.get_instance_id()
		if marchers.has(id) or chasing.has(id) or not eligible(n):
			continue
		var path: PackedVector2Array = path_from((n as Node2D).global_position, id)
		if not path.is_empty():
			start(n as Node2D, path, world)


func _ensure_routes() -> bool:
	if not routes.is_empty():
		return true
	var house: HouseSiege = HouseSiege.live
	if house == null or house.house_rect.size == Vector2.ZERO:
		return false
	_route_wait -= TICK
	if _route_wait > 0.0:
		return false
	_route_wait = ROUTE_RETRY
	routes = build_routes(house)
	if routes.is_empty():
		return false
	route = routes[0]
	return true


func lure_targets() -> Array:
	var out: Array = []
	var bodies: Array = _outside_players()
	for g: StringName in [&"player_allies", &"ally_soldiers"]:
		for a: Node in get_tree().get_nodes_in_group(g):
			if a is Node2D and is_instance_valid(a) and a.get("is_dead") != true and a.get("taunt_only") != true:
				bodies.append(a)
	for p: Node in HouseSiege.visible_to_creatures(bodies):
		if in_lane_zone((p as Node2D).global_position):
			out.append(p)
	return out


func in_lane_zone(pos: Vector2) -> bool:
	for path: PackedVector2Array in routes:
		if _distance_to_route(pos, path) <= LANE_HALF:
			return true
	for t: Vector2 in MapProfilesScript.current().get("bizim_kuleler", []):
		if pos.distance_to(t) <= TOWER_ZONE:
			return true
	var house: HouseSiege = HouseSiege.live
	if house != null and pos.distance_to(house.house_rect.get_center()) <= HOUSE_ZONE:
		return true
	return MapProfilesScript.castle_yard_rect().has_point(pos)


static func aggro_target(pos: Vector2, lures: Array, radius: float, towers: Array = []) -> Node2D:
	var best: Node2D = null
	var best_d: float = radius
	for p: Node2D in lures:
		var d: float = pos.distance_to(p.global_position)
		if d <= best_d and not tower_between(pos, p.global_position, towers):
			best_d = d
			best = p
	return best


static func tower_between(from: Vector2, to: Vector2, towers: Array) -> bool:
	for t: Node2D in towers:
		var c: Vector2 = t.global_position
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(c, from, to)
		if near.distance_to(c) > TOWER_SHADOW or near.distance_to(to) < 1.0 or near.distance_to(from) < 1.0:
			continue
		return true
	return false


func _living_towers() -> Array:
	return get_tree().get_nodes_in_group(AllyTowerScript.GROUP).filter(func(t: Node) -> bool:
		return is_instance_valid(t) and t.get("is_dead") != true)


static func _tower_near(pos: Vector2, towers: Array) -> Node2D:
	for t: Node2D in towers:
		if pos.distance_to(t.global_position) <= SIEGE_SEEK:
			return t
	return null


func strike_damage(e: Node) -> float:
	var tier: int = maxi(int(e.get_meta(&"spawn_tier", 1)), 1)
	return STRIKE_DAMAGE * (1.0 + STRIKE_TIER_STEP * float(tier - 1)) * (STRIKE_ELITE_MULT if e.get("is_elite") == true else 1.0)


func _siege(m: Dictionary, body: Node2D, tower: Node2D, world: Object) -> void:
	var slot: int = int(body.get("_ew_slot"))
	if slot < 0:
		return
	var pos: Vector2 = body.global_position
	var shooter: bool = SaldiriScript.active() and SaldiriScript.role_of(body) == SaldiriScript.CASTER
	if m.get("siege") != tower:
		m["siege"] = tower
		var away: Vector2 = tower.global_position.direction_to(pos).rotated(randf_range(-0.7, 0.7))
		var g: Vector2 = tower.global_position + away * (SaldiriScript.CASTER_STAND if shooter else SIEGE_STAND)
		world.call("set_dormant", slot, true)
		world.call("set_goal", slot, g.x, g.y, march_mult(body) if SaldiriScript.active() else GOAL_SPEED)
		m["goal"] = g
	if shooter or pos.distance_to(tower.global_position) > SIEGE_REACH:
		return
	if SaldiriScript.active():
		var busy: int = int(_strikers.get(tower, 0))
		if busy >= SaldiriScript.TOWER_STRIKERS:
			return
		_strikers[tower] = busy + 1
	body.call("strike_structure", tower, strike_damage(body) * (SaldiriScript.STRIKE_MULT * Enemy.damage_mult_of(body) if SaldiriScript.active() else 1.0))
