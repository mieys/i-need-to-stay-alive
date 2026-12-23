extends Node


const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const CastleWavesScript := preload("res://scripts/castle_waves.gd")
const MapMeta := preload("res://scripts/kale_vadisi_meta.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

const GROUP := &"kale_saldiri"
const BEARER_GROUP := &"kale_sancak"

const ROLE_META := &"kale_rol"
const SNEAK := "sinsi"
const CASTER := "buyucu"
const BEARER := "sancak"
const CASTER_FAMILIES: Array[String] = ["lich", "iblis"]

const SNEAK_SPEED := 128.0
const CASTER_SPEED := 66.0
const BEARER_SPEED := 72.0
const DEFAULT_SPEED := 75.0
const MASS_SPEED := {"iskelet": 75.0, "goblin": 84.0, "gnoll": 84.0, "zombie": 64.0, "ork": 74.0,
	"hayalet": 84.0, "vampire": 82.0, "golem": 60.0, "demon": 72.0}

const CROWD_HEALTH := 0.55
const LEVEL_SHOT: Array[float] = [11.0, 110.0, 340.0]
const LEVEL_HIT: Array[float] = [9.0, 50.0, 120.0, 280.0]

const TOWER_STRIKERS := 32
const STRIKE_MULT := 1.2
const DOOR_REACH := 96.0
const CASTER_STAND := 130.0

const AURA_RADIUS := 110.0
const AURA_SPEED := 1.3
const AURA_DAMAGE := 1.2
const AURA_TICK := 0.5
const BANNER_TEX: Texture2D = preload("res://assets/map/kale_sus/sus.png")
const BANNER_REGION := Rect2(422, 238, 23, 47)
const BANNER_AT := Vector2(-13.0, -26.0)

const SNEAK_QUOTA := 30.0
const SNEAK_SECONDS := 4.0

const ASSAULT_WARN := 8.0
const COLUMN_MIN_TIER := 2
const COLUMN_CHANCE := 0.6
const COLUMN_SHARE := 1.0
const COLUMN_SPAWN_SECONDS := 8.0
const COLUMN_WARN := 5.0
const COLUMN_TOGETHER_AT := 36.0
const COLUMN_SOLO_AT := 50.0
const SOLO_DENSE_FROM := 20.0
const SEQUENCE_PLAYERS := 2
const COLUMN_ENTRIES: Array[Dictionary] = [
	{"kind": "orman_bati", "at": Vector2(1704, 624), "join": 1900.0},
	{"kind": "orman_dogu", "at": Vector2(2520, 580), "via": Vector2(2440, 808), "join": 2040.0},
]
const COLUMN_SCATTER := 36.0
const LAIR_CLEAR := 48.0

const ADAPT_MIN := 0.85
const ADAPT_MAX := 1.6
const ADAPT_UP := 0.05
const ADAPT_TOWER_LOST := 0.25
const ADAPT_HOUSE_HIT := 0.12
const ADAPT_TOWER_HIT := 0.06
const ADAPT_HOUSE_POINTS := 20.0
const ADAPT_TOWER_RATIO := 0.08
const ADAPT_PRODUCT_MAX := 1.65
const ADAPT_SECONDS := 20.0
const ADAPT_HELD_MARGIN := 40.0

var adapt: float = 1.0
var assault: bool = false
var column_queue: Array[Dictionary] = []
var plan: Dictionary = {}
var _window: int = -1
var _last_column: int = -10
var _warned: bool = false
var _column_accum: float = 0.0
var _column_rate: float = 0.0
var _aura: Dictionary = {}
var _aura_wait: float = 0.0
var _adapt_wait: float = ADAPT_SECONDS
var _deepest: float = INF
var _was: Dictionary = {}


static func active() -> bool:
	return MapProfilesScript.castle_mode() and MapProfilesScript.single_road()


static func get_mgr(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(GROUP) if tree != null else null


static func role_of(e: Node) -> String:
	return str(e.get_meta(ROLE_META, ""))


static func assign_role(e: Node, id: String, sneak: bool) -> void:
	if e.get("is_elite") == true:
		return
	if sneak:
		e.set_meta(ROLE_META, SNEAK)
	elif CASTER_FAMILIES.has(Enemy.family_of_id(id)):
		e.set_meta(ROLE_META, CASTER)


static func march_speed(e: Node) -> float:
	match role_of(e):
		SNEAK:
			return SNEAK_SPEED
		CASTER:
			return CASTER_SPEED
		BEARER:
			return BEARER_SPEED
	return float(MASS_SPEED.get(Enemy.family_of_id(str(e.get_meta("creature_id", ""))), DEFAULT_SPEED))


static func crowd_mult(e: Node) -> float:
	return 1.0 + CROWD_HEALTH * float(maxi(int(e.get_meta("mp_player_count", 1)), 1) - 1)


static func tower_shot(e: Node, level: int, cap: float) -> float:
	return minf(LEVEL_SHOT[clampi(level, 1, LEVEL_SHOT.size()) - 1] * crowd_mult(e), cap)


static func soldier_hit(e: Node, level: int, cap: float) -> float:
	return minf(LEVEL_HIT[clampi(level, 0, LEVEL_HIT.size() - 1)] * crowd_mult(e), cap)


static func raise_banner(e: Node) -> void:
	if not (e is Node2D) or e.is_in_group(BEARER_GROUP):
		return
	e.add_to_group(BEARER_GROUP)
	e.set_meta(ROLE_META, BEARER)
	var tex := AtlasTexture.new()
	tex.atlas = BANNER_TEX
	tex.region = BANNER_REGION
	var flag := Sprite2D.new()
	flag.name = "Sancak"
	flag.texture = tex
	flag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flag.position = BANNER_AT
	flag.show_behind_parent = true
	e.add_child(flag)


static func clear_of_lair(path: PackedVector2Array) -> bool:
	var lair := PackedVector2Array(MapMeta.BOSS_INI)
	for i in range(1, path.size()):
		var length: float = path[i - 1].distance_to(path[i])
		for step in range(int(length / 16.0) + 1):
			var p: Vector2 = path[i - 1].move_toward(path[i], 16.0 * float(step))
			if Geometry2D.is_point_in_polygon(p, lair):
				return false
			for k in lair.size():
				if Geometry2D.get_closest_point_to_segment(p, lair[k], lair[(k + 1) % lair.size()]).distance_to(p) < LAIR_CLEAR:
					return false
	return true


static func column_waypoints(entry: Dictionary, lane: Array) -> Array:
	var join_x: float = float(entry["join"])
	var out: Array = [entry["via"]] if entry.has("via") else []
	for i in range(1, lane.size()):
		var a: Vector2 = lane[i - 1]
		var b: Vector2 = lane[i]
		if a.x >= join_x and b.x < join_x:
			out.append(a.lerp(b, inverse_lerp(a.x, b.x, join_x)))
		if b.x < join_x - 40.0:
			out.append(b)
	return out


static func sequential(players: int) -> bool:
	return players <= SEQUENCE_PLAYERS


static func column_start(players: int, tier_dur: float) -> float:
	return tier_dur - (COLUMN_SOLO_AT if sequential(players) else COLUMN_TOGETHER_AT)


static func dense_from(players: int, with_column: bool, tier_dur: float) -> float:
	var from: float = tier_dur - CastleWavesScript.ASSAULT_SECONDS
	return from + SOLO_DENSE_FROM if with_column and sequential(players) else from


static func road_density(tier_time: float, span: float, tier_dur: float, players: int, with_column: bool) -> float:
	if span <= 0.0 or tier_dur <= CastleWavesScript.ASSAULT_SECONDS:
		return 1.0
	var at: float = fposmod(tier_time, tier_dur)
	var inside: float = maxf(0.0, minf(at + span, tier_dur) - maxf(at, dense_from(players, with_column, tier_dur)))
	return 1.0 + (CastleWavesScript.ASSAULT_DENSITY - 1.0) * clampf(inside / span, 0.0, 1.0)


static func adapt_step(value: float, was: Dictionary, now: Dictionary, held: bool) -> float:
	var out: float = value
	if int(now["down"]) > int(was["down"]):
		out -= ADAPT_TOWER_LOST
	elif float(was["house"]) - float(now["house"]) > ADAPT_HOUSE_POINTS:
		out -= ADAPT_HOUSE_HIT
	elif float(was["towers"]) - float(now["towers"]) > float(was["towers"]) * ADAPT_TOWER_RATIO:
		out -= ADAPT_TOWER_HIT
	elif held and float(now["towers"]) >= float(was["towers"]) - 1.0:
		out += ADAPT_UP
	return clampf(out, ADAPT_MIN, ADAPT_MAX)


static func count_mult(value: float, pressure: float) -> float:
	return maxf(ADAPT_MIN, minf(value, ADAPT_PRODUCT_MAX / maxf(pressure, 1.0)))


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	name = "KaleSaldiri"


func _exit_tree() -> void:
	_clear_aura()


func host_tick(delta: float, spawner: Node) -> void:
	var dur: float = float(spawner.get("tier_duration"))
	var time: float = float(spawner.call("_tier_time"))
	var tier: int = int(spawner.call("_resolve_spawn_tier"))
	var players: int = int(spawner.call("_player_count"))
	if tier <= 0 or dur <= CastleWavesScript.ASSAULT_SECONDS:
		assault = false
		column_queue.clear()
		return
	var window: int = floori(time / dur)
	var into: float = fposmod(time, dur)
	if window != _window:
		_open_window(window, into, tier, dur)
	if not _warned and into >= dur - CastleWavesScript.ASSAULT_SECONDS - ASSAULT_WARN and into < dur - CastleWavesScript.ASSAULT_SECONDS:
		_warned = true
		_announce_assault()
	assault = CastleWavesScript.assault_at(time, dur)
	_tick_column(delta, spawner, into, dur, tier, players)
	_tick_aura(delta)
	_tick_adapt(delta)


func _open_window(window: int, into: float, tier: int, dur: float) -> void:
	_window = window
	_warned = into >= dur - CastleWavesScript.ASSAULT_SECONDS - ASSAULT_WARN
	plan = {}
	column_queue.clear()
	if tier >= COLUMN_MIN_TIER and window - _last_column >= 2 and into < dur - CastleWavesScript.ASSAULT_SECONDS and randf() < COLUMN_CHANCE:
		plan_column(window)


func plan_column(window: int, entry: int = -1) -> void:
	_last_column = window
	plan = {"entry": randi() % COLUMN_ENTRIES.size() if entry < 0 else entry, "warned": false, "sent": false, "path": PackedVector2Array()}


func has_column() -> bool:
	return not plan.is_empty()


func _announce_assault() -> void:
	var war: Node = get_tree().get_first_node_in_group(&"koridor_savasi")
	if war != null:
		war.call("_notice", "assault", 0, 0)


func _tick_column(delta: float, spawner: Node, into: float, dur: float, tier: int, players: int) -> void:
	if has_column() and not bool(plan["sent"]):
		var start: float = column_start(players, dur)
		if not bool(plan["warned"]) and into >= start - COLUMN_WARN:
			plan["warned"] = true
			_warn_column(spawner)
		if into >= start:
			plan["sent"] = true
			_queue_column(spawner, tier, players)
	if column_queue.is_empty():
		_column_accum = 0.0
		return
	_column_accum += delta * _column_rate
	var room: int = int(spawner.call("_scaled_enemy_cap")) - int(spawner.call("_regular_enemy_count"))
	while _column_accum >= 1.0 and not column_queue.is_empty() and room > 0:
		var row: Dictionary = column_queue.pop_front()
		spawner.call("spawn_column_member", int(row["tier"]), row["pos"], int(row["lane"]))
		_column_accum -= 1.0
		room -= 1
	_column_accum = minf(_column_accum, 4.0)


func column_path(spawner: Node) -> PackedVector2Array:
	var entry: Dictionary = COLUMN_ENTRIES[int(plan["entry"])]
	var march: Node = spawner.get_tree().get_first_node_in_group(&"base_march")
	var house: HouseSiege = HouseSiege.live
	var lanes: Array = MapProfilesScript.creature_lanes()
	if march == null or house == null or lanes.is_empty():
		return PackedVector2Array()
	var path: PackedVector2Array = march.call("lane_path", entry["at"], column_waypoints(entry, lanes[0]), house.door_goal_point())
	return path if not path.is_empty() and clear_of_lair(path) else PackedVector2Array()


func _warn_column(spawner: Node) -> void:
	var path: PackedVector2Array = column_path(spawner)
	if path.is_empty():
		plan = {}
		return
	plan["path"] = path
	var entry: Dictionary = COLUMN_ENTRIES[int(plan["entry"])]
	var at: Vector2 = entry["at"]
	spawner.call("siege_announce", str(entry["kind"]), PackedVector2Array([at, at + Vector2(-44.0, 24.0), at + Vector2(44.0, 24.0)]), PackedVector2Array(), COLUMN_WARN)


func _queue_column(spawner: Node, tier: int, players: int) -> void:
	var march: Node = spawner.get_tree().get_first_node_in_group(&"base_march")
	var path: PackedVector2Array = plan["path"]
	if march == null or path.is_empty():
		return
	var lane: int = int(march.call("add_route", str(COLUMN_ENTRIES[int(plan["entry"])]["kind"]), path))
	var at: Vector2 = COLUMN_ENTRIES[int(plan["entry"])]["at"]
	var count: int = maxi(1, roundi(CastleWavesScript.road_total(tier, players) * COLUMN_SHARE * count_mult(adapt, _pressure_of(spawner))))
	for i in count:
		var pos: Vector2 = at
		for _attempt in 6:
			var p: Vector2 = at + Vector2(randf_range(-COLUMN_SCATTER, COLUMN_SCATTER), randf_range(-COLUMN_SCATTER, COLUMN_SCATTER))
			if not GameManager.is_position_blocked_by_walls(p):
				pos = p
				break
		column_queue.append({"tier": tier, "pos": pos, "lane": lane})
	_column_rate = float(count) / COLUMN_SPAWN_SECONDS
	_column_accum = 0.0


static func _pressure_of(spawner: Node) -> float:
	var p: Variant = spawner.get("_pressure")
	return float(p.get("value")) if p != null else 1.0


func _tick_aura(delta: float) -> void:
	_aura_wait -= delta
	if _aura_wait > 0.0:
		return
	_aura_wait = AURA_TICK
	var touched: Dictionary = {}
	for b: Node in get_tree().get_nodes_in_group(BEARER_GROUP):
		if not (b is Node2D) or b.get("is_dead") == true:
			continue
		var at: Vector2 = (b as Node2D).global_position
		for e: Node in EnemyQueryScript.candidates(get_tree(), at, AURA_RADIUS):
			if e == b or not e.has_method("set_aura") or e.get("is_dead") == true or e.get("is_boss") == true or e.is_in_group(BEARER_GROUP):
				continue
			if at.distance_to((e as Node2D).global_position) <= AURA_RADIUS:
				touched[e.get_instance_id()] = e
	for id: int in _aura:
		if not touched.has(id) and is_instance_valid(_aura[id]):
			_aura[id].set_aura(1.0, 1.0)
	for id: int in touched:
		touched[id].set_aura(AURA_SPEED, AURA_DAMAGE)
	_aura = touched


func _clear_aura() -> void:
	for id: int in _aura:
		if is_instance_valid(_aura[id]):
			_aura[id].set_aura(1.0, 1.0)
	_aura.clear()


func _tick_adapt(delta: float) -> void:
	_adapt_wait -= delta
	var march: Node = get_tree().get_first_node_in_group(&"base_march")
	if march != null:
		for m: Dictionary in (march.get("marchers") as Dictionary).values():
			var e: Variant = m["e"]
			if is_instance_valid(e):
				_deepest = minf(_deepest, (e as Node2D).global_position.x)
		for e: Variant in (march.get("chasing") as Dictionary).values():
			if is_instance_valid(e):
				_deepest = minf(_deepest, (e as Node2D).global_position.x)
	if _adapt_wait > 0.0:
		return
	_adapt_wait = ADAPT_SECONDS
	var now: Dictionary = _defence()
	if not _was.is_empty():
		adapt = adapt_step(adapt, _was, now, _deepest < INF and _deepest > float(now["front"]) - ADAPT_HELD_MARGIN)
	_was = now
	_deepest = INF


func _defence() -> Dictionary:
	var down: int = 0
	var towers: float = 0.0
	var front: float = -INF
	for t: Node in get_tree().get_nodes_in_group(&"ally_towers"):
		if t.get("is_dead") == true:
			down += 1
			continue
		towers += float(t.get("health")) + float(t.get("shield"))
		front = maxf(front, (t as Node2D).global_position.x)
	var house: HouseSiege = HouseSiege.live
	if front == -INF and house != null:
		front = house.house_rect.get_center().x + 200.0
	return {"down": down, "towers": towers, "house": 0.0 if house == null else house.hp + house.shield, "front": front}


func state() -> Dictionary:
	return {"adapt": adapt, "assault": assault, "last_column": _last_column}


func apply_state(data: Dictionary) -> void:
	adapt = clampf(float(data.get("adapt", 1.0)), ADAPT_MIN, ADAPT_MAX)
	assault = bool(data.get("assault", false))
	_last_column = int(data.get("last_column", -10))
