extends Node


const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const DungeonDefsScript := preload("res://scripts/dungeon/dungeon_defs.gd")
const MAP_THEME_DUNGEON := {"kemik": "kemik_mahzeni", "et": "et_kuyusu", "boynuz": "boynuzlu_kapi"}

const DUNGEON_DESPAWN_AFTER := 150.0
const DUNGEON_WAKE_DIST := 720.0
const DUNGEON_SLEEP_DIST := 1050.0
const DUNGEON_SLEEP_AFTER := 8.0
const DUNGEON_SPAWN_BUDGET := 2
const DUNGEON_REFILL := 240.0
const DUNGEON_SIGHT := 280.0
const DUNGEON_ALERT := 300.0
const DUNGEON_MEMORY := 4.0
const DUNGEON_LEASH := 900.0
const HUNTER_SIGHT := 340.0
const HUNTER_MEMORY := 7.5
const HUNTER_SEARCH := 11.0
const HUNTER_LEASH := 99999.0
const HUNTER_IDLE_SPEED := 0.6
const HUNTER_RAGE := 1.22
const HUNTER_RESPAWN := 300.0

const CAMPS: Array = [
	{"name": "GD-A", "cell": Vector2i(219, 225), "count": 24, "radius": 130.0, "refill": 150.0, "alert": 0.0, "ahead": [0.45, 0.25]},
	{"name": "GD-B", "cell": Vector2i(205, 236), "count": 16, "radius": 110.0, "refill": 150.0, "alert": 0.0, "ahead": [0.4, 0.2]},
	{"name": "GD-C", "cell": Vector2i(244, 182), "count": 14, "radius": 100.0, "refill": 150.0, "alert": 0.0, "ahead": [0.4, 0.15]},
	{"name": "GD-D", "cell": Vector2i(201, 195), "count": 16, "radius": 130.0, "refill": 150.0, "alert": 0.0, "ahead": [0.4, 0.15]},
	{"name": "GD-E", "cell": Vector2i(174, 219), "count": 14, "radius": 130.0, "refill": 150.0, "alert": 0.0, "ahead": [0.4, 0.15]},
	{"name": "GD-F", "cell": Vector2i(240, 219), "count": 12, "radius": 110.0, "refill": 150.0, "alert": 0.0, "ahead": [0.4, 0.15]},
	{"name": "GD-G", "cell": Vector2i(192, 171), "count": 10, "radius": 100.0, "refill": 150.0, "alert": 0.0, "ahead": [0.35, 0.1]},
	{"name": "K", "cell": Vector2i(125, 10), "count": 4, "radius": 60.0, "refill": 210.0},
	{"name": "KB", "cell": Vector2i(19, 13), "count": 4, "radius": 60.0, "refill": 210.0},
	{"name": "KD", "cell": Vector2i(239, 31), "count": 4, "radius": 60.0, "refill": 210.0},
	{"name": "D", "cell": Vector2i(248, 128), "count": 4, "radius": 60.0, "refill": 210.0},
	{"name": "B", "cell": Vector2i(8, 95), "count": 4, "radius": 60.0, "refill": 210.0},
	{"name": "GB", "cell": Vector2i(22, 232), "count": 4, "radius": 60.0, "refill": 210.0},
	{"name": "G", "cell": Vector2i(120, 236), "count": 5, "radius": 60.0, "refill": 210.0},
	{"name": "B2", "cell": Vector2i(8, 170), "count": 4, "radius": 60.0, "refill": 210.0},
]

const TICK := 0.2
const SIGHT := 340.0
const ALERT_RADIUS := 420.0
const MEMORY := 4.5
const SEARCH_TIME := 7.0
const ARRIVE_TIMEOUT := 6.0
const LEASH := 1000.0
const RETURN_WARP_AFTER := 45.0
const PATROL_RADIUS := 85.0
const IDLE_SPEED := 0.35
const SEARCH_SPEED := 1.0
const RETURN_SPEED := 0.9
const CLEAR_RADIUS := 800.0
const SPAWN_PER_TICK := 3
const NEUTRAL_COUNT := 3
const NEUTRAL_HOME_RADIUS := 30.0
const NEUTRAL_AREA := 150.0
const NEUTRAL_LEASH := 420.0
const NEUTRAL_MEMORY := 3.0
const NEUTRAL_SEARCH := 0.6
const NEUTRAL_ALERT := 220.0
const NEUTRAL_REFILL := 120.0
const NEUTRAL_CLEAR_RADIUS := 280.0
const NEUTRAL_PATROL := 26.0
const NEUTRAL_IDLE_SPEED := 0.25
const NEUTRAL_HIT_PULL := 700.0
const NEUTRAL_GOLD_BASE := 10
const NEUTRAL_GOLD_PER_TIER := 4

enum S { IDLE, CHASE, SEARCH, RETURN }

var _camps: Array = []
var _g: Dictionary = {}
var _acc: float = 0.0
var _inited: bool = false
var _clock: float = 0.0


func _ready() -> void:
	add_to_group(&"guard_camps")


func _physics_process(delta: float) -> void:
	if NetworkManager.net_active(self) and not NetworkManager.is_host:
		return
	_acc += delta
	if _acc < TICK:
		return
	var dt: float = _acc
	_acc = 0.0
	tick(dt)


func tick(dt: float) -> void:
	_clock += dt
	if GameManager.is_game_over:
		return
	if not _inited:
		if not _init_camps():
			return
	_ensure_dungeon_camps()
	var players: Array = _players()
	_update_dungeon_activity(players, dt)
	_refill(players)
	var world: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if world == null:
		return
	for id: int in _g.keys():
		var e: Object = instance_from_id(id)
		if e == null or not is_instance_valid(e) or e.get("is_dead") == true:
			_g.erase(id)
			continue
		_think(e as Node2D, _g[id], dt, world, players)


func _init_camps() -> bool:
	var layer: TileMapLayer = GameManager.get_forest_layer()
	var spawner: Node = _spawner()
	var edge: bool = MapProfilesScript.feature("kenar_bekcileri")
	if spawner == null or (layer == null and edge):
		return false
	for def: Dictionary in (CAMPS if edge else []):
		var center: Vector2 = layer.to_global(layer.map_to_local(def["cell"]))
		_camps.append({"def": def, "center": center, "guards": [], "empty_since": -1.0, "queue": int(def["count"])})
	var spots: Array = MapProfilesScript.current().get("orman_kamplari", [])
	for i in spots.size():
		var ndef: Dictionary = neutral_camp_def(i, spots[i])
		_camps.append({"def": ndef, "center": spots[i], "guards": [], "empty_since": -1.0, "queue": int(ndef["count"])})
	_inited = true
	return true


static func neutral_camp_def(i: int, pos: Vector2) -> Dictionary:
	return {"name": "ORMAN-%d" % (i + 1), "pos": pos, "count": NEUTRAL_COUNT, "radius": NEUTRAL_HOME_RADIUS, "refill": NEUTRAL_REFILL,
			"neutral": true, "area": NEUTRAL_AREA, "leash": NEUTRAL_LEASH, "memory": NEUTRAL_MEMORY, "search": NEUTRAL_SEARCH,
			"alert": NEUTRAL_ALERT, "clear_radius": NEUTRAL_CLEAR_RADIUS, "ahead": [0.5, 0.2]}


static func neutral_gold(tier: int) -> int:
	return NEUTRAL_GOLD_BASE + NEUTRAL_GOLD_PER_TIER * maxi(tier, 1)


func _in_area(center: Vector2, players: Array, area: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = area
	for p: Node2D in players:
		var d: float = p.global_position.distance_to(center)
		if d <= best_d:
			best_d = d
			best = p
	return best


func _nearest_player(pos: Vector2, players: Array, max_d: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = max_d
	for p: Node2D in players:
		var d: float = p.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = p
	return best


func _spawner() -> Node:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return null
	var s: Node = scene.get_node_or_null("EnemySpawner")
	return s if s != null and s.has_method("spawn_guard") else null


func _players() -> Array:
	var out: Array = []
	var tree: SceneTree = get_tree()
	var cands: Array = []
	var lp: Node = tree.get_first_node_in_group("player")
	if lp != null:
		cands.append(lp)
	if NetworkManager.net_active(self):
		cands.append_array(tree.get_nodes_in_group("remote_players"))
	for p: Node in cands:
		if not is_instance_valid(p) or not (p is Node2D):
			continue
		if p.get("is_dead") == true or p.get("is_downed") == true or p.get("is_indoors") == true:
			continue
		if p.has_method("is_invisible_now") and p.is_invisible_now():
			continue
		if p.get("is_invisible") == true:
			continue
		out.append(p)
	return out


func _seen_player(pos: Vector2, players: Array, world: Object, sight: float = SIGHT, dungeon: String = "") -> Node2D:
	var best: Node2D = null
	var best_d: float = sight
	for p: Node2D in players:
		if int(p.get("brush_state") if p.get("brush_state") != null else 0) == 1:
			continue
		if _dungeon_of(p) != dungeon:
			continue
		var d: float = pos.distance_to(p.global_position)
		if d < best_d and world.is_los_clear(pos, p.global_position):
			best_d = d
			best = p
	return best


func _refill(players: Array) -> void:
	var spawner: Node = _spawner()
	if spawner == null:
		return
	for camp: Dictionary in _camps:
		var alive: Array = []
		for e: Variant in camp["guards"]:
			if is_instance_valid(e) and (e as Node).get("is_dead") != true:
				alive.append(e)
		camp["guards"] = alive
		var def: Dictionary = camp["def"]
		if def.has("dungeon"):
			_refill_dungeon_camp(camp, spawner, players)
			continue
		if int(camp["queue"]) == 0 and alive.is_empty():
			if float(camp["empty_since"]) < 0.0:
				camp["empty_since"] = _clock
			elif _clock - float(camp["empty_since"]) >= float(def["refill"]):
				var near: bool = false
				for p: Node2D in players:
					if p.global_position.distance_to(camp["center"]) < float(def.get("clear_radius", CLEAR_RADIUS)):
						near = true
						break
				if not near:
					camp["queue"] = int(def["count"])
					camp["empty_since"] = -1.0
		elif not alive.is_empty():
			camp["empty_since"] = -1.0
		var n: int = mini(int(camp["queue"]), SPAWN_PER_TICK)
		for i in range(n):
			var pos: Variant = _camp_position(camp)
			camp["queue"] = int(camp["queue"]) - 1
			if pos == null:
				continue
			var e: Node = spawner.spawn_guard(pos, _roll_ahead(def))
			if e != null:
				if bool(def.get("neutral", false)):
					e.add_to_group("neutral_camp")
					e.set_meta("camp_gold", neutral_gold(int(spawner.call("_current_tier")) if spawner.has_method("_current_tier") else 1))
				camp["guards"].append(e)
				register_guard(e, camp)


func _roll_ahead(def: Dictionary) -> int:
	var table: Array = def.get("ahead", [])
	if table.size() < 2:
		return 0
	var r: float = randf()
	if r < float(table[1]):
		return 2
	if r < float(table[1]) + float(table[0]):
		return 1
	return 0


func register_guard(e: Node2D, camp: Dictionary) -> void:
	_g[e.get_instance_id()] = {"state": S.IDLE, "camp": camp, "home": e.global_position, "last_seen": e.global_position, "timer": 0.0,
			"goal_timer": randf_range(0.5, 3.0), "arrived": false, "return_time": 0.0, "slot_ready": false}


func _camp_position(camp: Dictionary) -> Variant:
	var cdef: Dictionary = camp["def"]
	if cdef.has("rect"):
		var rr: Rect2 = cdef["rect"]
		for _i in range(16):
			var q := Vector2(randf_range(rr.position.x + 8.0, rr.end.x - 8.0), randf_range(rr.position.y + 8.0, rr.end.y - 8.0))
			if not GameManager.is_position_blocked_by_walls(q):
				return q
		return null
	var r: float = float((camp["def"] as Dictionary)["radius"])
	for _i in range(12):
		var p: Vector2 = (camp["center"] as Vector2) + Vector2.from_angle(randf() * TAU) * randf_range(0.0, r)
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return null


func _slot(e: Object) -> int:
	var v: Variant = e.get("_ew_slot")
	return int(v) if v != null else -1


func _think(e: Node2D, g: Dictionary, dt: float, world: Object, players: Array) -> void:
	var slot: int = _slot(e)
	if slot < 0:
		return
	if not bool(g["slot_ready"]):
		g["slot_ready"] = true
		_enter(e, g, slot, world, S.IDLE)
	var pos: Vector2 = e.global_position
	var cdef: Dictionary = (g["camp"] as Dictionary)["def"]
	var hunter: bool = bool(cdef.get("hunter", false))
	var seen: Node2D = null
	if bool(cdef.get("neutral", false)):
		seen = _in_area((g["camp"] as Dictionary)["center"], players, float(cdef.get("area", NEUTRAL_AREA)))
		var hp: float = float(e.get("health")) if e.get("health") != null else 0.0
		if seen == null and hp < float(g.get("hp", hp)) - 0.01:
			seen = _nearest_player(pos, players, NEUTRAL_HIT_PULL)
		g["hp"] = hp
	else:
		seen = _seen_player(pos, players, world, float(cdef.get("sight", SIGHT)), str(cdef.get("dungeon", "")))
	var state: int = int(g["state"])
	if seen != null:
		g["last_seen"] = seen.global_position
		g["timer"] = 0.0
		if state != S.CHASE:
			_enter(e, g, slot, world, S.CHASE)
			_alert_pack(e, g)
			if hunter:
				_hunter_alert(seen, str(cdef.get("title", "")))
		return
	match state:
		S.IDLE:
			if cdef.has("route"):
				_route_patrol(e, g, slot, world, cdef["route"])
			elif bool(cdef.get("neutral", false)):
				_patrol(e, g, slot, world, dt, (g["camp"] as Dictionary)["center"], NEUTRAL_IDLE_SPEED, NEUTRAL_PATROL)
			elif cdef.has("rect"):
				var rr2: Rect2 = cdef["rect"]
				_patrol(e, g, slot, world, dt, rr2.get_center(), IDLE_SPEED, maxf(24.0, minf(rr2.size.x, rr2.size.y) * 0.45))
			else:
				_patrol(e, g, slot, world, dt, g["home"], IDLE_SPEED)
		S.CHASE:
			g["timer"] = float(g["timer"]) + dt
			if pos.distance_to(g["home"]) > float(cdef.get("leash", LEASH)):
				_enter(e, g, slot, world, S.RETURN)
			elif float(g["timer"]) >= float(cdef.get("memory", MEMORY)):
				_enter(e, g, slot, world, S.SEARCH)
		S.SEARCH:
			g["timer"] = float(g["timer"]) + dt
			if not bool(g["arrived"]):
				if pos.distance_to(g["last_seen"]) <= 40.0 or float(g["timer"]) >= ARRIVE_TIMEOUT:
					g["arrived"] = true
					g["timer"] = 0.0
			else:
				_patrol(e, g, slot, world, dt, g["last_seen"], 0.55, 110.0)
				if float(g["timer"]) >= float(cdef.get("search", SEARCH_TIME)):
					_enter(e, g, slot, world, S.RETURN)
		S.RETURN:
			g["return_time"] = float(g["return_time"]) + dt
			if pos.distance_to(g["home"]) <= 40.0:
				_heal(e)
				_enter(e, g, slot, world, S.IDLE)
			elif float(g["return_time"]) >= RETURN_WARP_AFTER and _seen_player(pos, players, world) == null:
				var far: bool = true
				for p: Node2D in players:
					if p.global_position.distance_to(pos) < 500.0:
						far = false
						break
				if far:
					e.global_position = g["home"]
					world.set_position(slot, g["home"])
					_heal(e)
					_enter(e, g, slot, world, S.IDLE)


func _enter(e: Node2D, g: Dictionary, slot: int, world: Object, state: int) -> void:
	g["state"] = state
	g["timer"] = 0.0
	g["arrived"] = false
	g["return_time"] = 0.0
	g["goal_timer"] = 0.0
	var cdef: Dictionary = (g["camp"] as Dictionary)["def"]
	if bool(cdef.get("hunter", false)) and world.has_method("set_rage_mult"):
		world.set_rage_mult(slot, HUNTER_RAGE if state == S.CHASE else 1.0)
	if state == S.RETURN and cdef.has("route"):
		g["home"] = _nearest_route_point(e.global_position, cdef["route"])
	match state:
		S.CHASE:
			world.set_goal(slot, 0.0, 0.0, 0.0)
			world.set_dormant(slot, false)
		S.SEARCH:
			world.set_dormant(slot, true)
			var ls: Vector2 = g["last_seen"]
			world.set_goal(slot, ls.x, ls.y, SEARCH_SPEED)
		S.RETURN:
			world.set_dormant(slot, true)
			var h: Vector2 = g["home"]
			world.set_goal(slot, h.x, h.y, RETURN_SPEED)
		_:
			world.set_dormant(slot, true)
			world.set_goal(slot, 0.0, 0.0, 0.0)


func _patrol(e: Node2D, g: Dictionary, slot: int, world: Object, dt: float, center: Vector2, speed_mult: float, radius: float = PATROL_RADIUS) -> void:
	g["goal_timer"] = float(g["goal_timer"]) - dt
	if float(g["goal_timer"]) > 0.0:
		return
	g["goal_timer"] = randf_range(2.5, 5.0)
	if randf() < 0.3:
		world.set_goal(slot, 0.0, 0.0, 0.0)
		return
	for _i in range(6):
		var p: Vector2 = center + Vector2.from_angle(randf() * TAU) * randf_range(radius * 0.3, radius)
		if not GameManager.is_position_blocked_by_walls(p):
			world.set_goal(slot, p.x, p.y, speed_mult)
			return


var _dungeon_ready: bool = false
var _map_id: String = ""
var _dungeon_seen: Dictionary = {}
var _dungeon_budget: int = 0


func _ensure_dungeon_camps() -> void:
	if _dungeon_ready:
		return
	var ds: Array[Dictionary] = DungeonWorldScript.dungeons().duplicate()
	var me: Dictionary = DungeonWorldScript.map_entry()
	if not me.is_empty():
		ds.append(me)
		_map_id = str(me["id"])
	if ds.is_empty():
		return
	_dungeon_ready = true
	for e: Dictionary in ds:
		var id: String = str(e["id"])
		var def: Dictionary = e["def"]
		var profiles: Dictionary = def.get("profiles", {})
		var n: int = 0
		for o: Dictionary in (e["data"] as Resource).objects:
			var t: String = str(o.get("type", ""))
			var props: Dictionary = o.get("props", {})
			if id == _map_id:
				def = DungeonDefsScript.by_id(str(MAP_THEME_DUNGEON.get(str(props.get("tema", "")), "")))
				profiles = def.get("profiles", {})
			var wr := Rect2(DungeonWorldScript.local_to_world(id, (o["rect"] as Rect2).position), (o["rect"] as Rect2).size)
			if id == _map_id and (t == "sakin" or t == "avci") and not bool((MapProfilesScript.current().get("ozellik", {}) as Dictionary).get("zindan_sakinleri", true)):
				continue
			if t == "sakin":
				var prof: String = str(props.get("profil", "oda"))
				var cd := {"name": "%s:%d" % [id, n], "dungeon": id, "rect": wr, "count": int(props.get("adet", 3)), "radius": wr.size.length() * 0.5,
						"refill": DUNGEON_REFILL, "alert": DUNGEON_ALERT, "ids": profiles.get(prof, profiles.get("oda", ["iskelet1"])),
						"ahead": 1 if prof == "kalp" else 0, "sight": DUNGEON_SIGHT, "memory": DUNGEON_MEMORY, "leash": DUNGEON_LEASH}
				_camps.append({"def": cd, "center": wr.get_center(), "guards": [], "empty_since": -1.0, "queue": 0, "active": false, "remember": int(cd["count"])})
				n += 1
			elif t == "avci":
				var route: Array = []
				for part: String in str(props.get("rota", "")).split(";", false):
					var xy: PackedStringArray = part.split(",")
					if xy.size() == 2:
						route.append(DungeonWorldScript.local_to_world(id, Vector2(float(xy[0]), float(xy[1]))))
				var hd: Dictionary = def.get("hunter", {})
				var cd2 := {"name": "%s:avci" % id, "dungeon": id, "rect": wr.grow(24.0), "count": 1, "radius": 40.0, "refill": HUNTER_RESPAWN,
						"alert": 0.0, "ids": [str(hd.get("id", "iskelet3"))], "ahead": 2, "hunter": true, "title": str(hd.get("name", "Avcı")),
						"route": route, "sight": HUNTER_SIGHT, "memory": HUNTER_MEMORY, "search": HUNTER_SEARCH, "leash": HUNTER_LEASH}
				_camps.append({"def": cd2, "center": wr.get_center(), "guards": [], "empty_since": -1.0, "queue": 0, "active": false, "remember": 1})


func _dungeon_of(p: Node) -> String:
	var d: String = str(p.get("in_dungeon") if p.get("in_dungeon") != null else "")
	if d == "" and _map_id != "":
		return _map_id
	return d


func notify_dungeon_entered(id: String) -> void:
	_dungeon_seen[id] = _clock


func _update_dungeon_activity(players: Array, _dt: float) -> void:
	if not _dungeon_ready:
		return
	for p: Node2D in players:
		var d: String = _dungeon_of(p)
		if d != "":
			_dungeon_seen[d] = _clock
	_dungeon_budget = DUNGEON_SPAWN_BUDGET
	for camp: Dictionary in _camps:
		var def: Dictionary = camp["def"]
		if not def.has("dungeon"):
			continue
		var id: String = str(def["dungeon"])
		var occupied: bool = _clock - float(_dungeon_seen.get(id, -9999.0)) < DUNGEON_DESPAWN_AFTER
		if occupied and not bool(def.get("hunter", false)):
			var near_d: float = 1.0e9
			for p: Node2D in players:
				if _dungeon_of(p) == id:
					near_d = minf(near_d, p.global_position.distance_to(camp["center"]))
			if near_d < DUNGEON_WAKE_DIST:
				camp["far_since"] = -1.0
			elif near_d > DUNGEON_SLEEP_DIST and bool(camp["active"]) and not _camp_engaged(camp):
				if float(camp.get("far_since", -1.0)) < 0.0:
					camp["far_since"] = _clock
				occupied = _clock - float(camp["far_since"]) < DUNGEON_SLEEP_AFTER
			elif not bool(camp["active"]):
				occupied = false
			else:
				camp["far_since"] = -1.0
		if occupied and not bool(camp["active"]):
			camp["active"] = true
			camp["queue"] = int(camp["remember"])
			camp["empty_since"] = -1.0
			camp["far_since"] = -1.0
		elif not occupied and bool(camp["active"]):
			camp["active"] = false
			var alive: int = 0
			for e: Variant in camp["guards"]:
				if is_instance_valid(e) and (e as Node).get("is_dead") != true:
					alive += 1
					_g.erase((e as Object).get_instance_id())
					_despawn(e as Node)
			camp["guards"] = []
			camp["remember"] = alive + int(camp["queue"])
			camp["queue"] = 0


func _camp_engaged(camp: Dictionary) -> bool:
	for e: Variant in camp["guards"]:
		if is_instance_valid(e):
			var g: Variant = _g.get((e as Object).get_instance_id())
			if g != null and int(g["state"]) in [S.CHASE, S.SEARCH]:
				return true
	return false


func _despawn(e: Node) -> void:
	var dm: Node = get_tree().get_first_node_in_group(&"dungeon_manager")
	if dm != null and dm.has_method("despawn_enemy"):
		dm.call("despawn_enemy", e)
	else:
		e.queue_free()


func _refill_dungeon_camp(camp: Dictionary, spawner: Node, players: Array) -> void:
	var def: Dictionary = camp["def"]
	if not bool(camp["active"]):
		return
	if (camp["guards"] as Array).is_empty() and int(camp["queue"]) == 0:
		if float(camp["empty_since"]) < 0.0:
			camp["empty_since"] = _clock
		elif _clock - float(camp["empty_since"]) >= float(def["refill"]):
			var near: bool = false
			for p: Node2D in players:
				if p.global_position.distance_to(camp["center"]) < 420.0:
					near = true
					break
			if not near:
				camp["queue"] = int(def["count"])
				camp["empty_since"] = -1.0
	elif not (camp["guards"] as Array).is_empty():
		camp["empty_since"] = -1.0
	if not spawner.has_method("spawn_dungeon_creature"):
		return
	var n: int = mini(mini(int(camp["queue"]), SPAWN_PER_TICK), _dungeon_budget)
	_dungeon_budget -= n
	for i in range(n):
		camp["queue"] = int(camp["queue"]) - 1
		var pos: Variant = _camp_position(camp)
		if pos == null:
			continue
		var e: Node = spawner.spawn_dungeon_creature(_pick_dungeon_id(def), pos, int(def.get("ahead", 0)), bool(def.get("hunter", false)), str(def["dungeon"]))
		if e != null:
			if bool(def.get("hunter", false)):
				e.set_meta("dungeon_hunter", true)
			camp["guards"].append(e)
			register_guard(e, camp)


func _pick_dungeon_id(def: Dictionary) -> String:
	var ids: Array = def.get("ids", [])
	if ids.is_empty():
		return "iskelet1"
	if bool(def.get("hunter", false)):
		return str(ids[0])
	var depth: int = clampi(1 + int(GameManager.run_max_tier) / 3, 1, ids.size())
	return str(ids[randi() % depth])


func _route_patrol(e: Node2D, g: Dictionary, slot: int, world: Object, route: Array) -> void:
	if route.is_empty():
		return
	var i: int = int(g.get("route_i", 0)) % route.size()
	var target: Vector2 = route[i]
	if e.global_position.distance_to(target) < 36.0 or float(g["goal_timer"]) > 40.0:
		i = (i + 1) % route.size()
		g["route_i"] = i
		g["goal_timer"] = 0.0
		target = route[i]
	g["goal_timer"] = float(g["goal_timer"]) + TICK
	world.set_goal(slot, target.x, target.y, HUNTER_IDLE_SPEED)


func _nearest_route_point(p: Vector2, route: Array) -> Vector2:
	var best: Vector2 = p
	var bd: float = INF
	for q: Vector2 in route:
		var d: float = p.distance_to(q)
		if d < bd:
			bd = d
			best = q
	return best


func _hunter_alert(seen: Node2D, title: String) -> void:
	var dm: Node = get_tree().get_first_node_in_group(&"dungeon_manager")
	if dm != null and dm.has_method("hunter_alert"):
		dm.call("hunter_alert", seen, title)


func _alert_pack(src: Node2D, sg: Dictionary) -> void:
	var alert: float = float(((sg["camp"] as Dictionary)["def"] as Dictionary).get("alert", ALERT_RADIUS))
	if alert <= 0.0:
		return
	var world: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if world == null:
		return
	for id: int in _g.keys():
		var g: Dictionary = _g[id]
		if g["camp"] != sg["camp"] or int(g["state"]) == S.CHASE:
			continue
		var o: Object = instance_from_id(id)
		if o == null or not is_instance_valid(o) or not (o is Node2D) or o == src:
			continue
		if (o as Node2D).global_position.distance_to(src.global_position) > alert:
			continue
		var slot: int = _slot(o)
		if slot < 0:
			continue
		g["last_seen"] = sg["last_seen"]
		_enter(o as Node2D, g, slot, world, S.CHASE)


func _heal(e: Node2D) -> void:
	if e.get("max_health") != null:
		e.set("health", e.get("max_health"))
		if e.has_signal("health_changed"):
			e.health_changed.emit(e.get("health"), e.get("max_health"))


func state_of(e: Object) -> int:
	if e == null:
		return -1
	var g: Variant = _g.get(e.get_instance_id())
	return int(g["state"]) if g != null else -1
