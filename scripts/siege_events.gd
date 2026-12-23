extends Node


const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const MissionSpotsScript := preload("res://scripts/mission_spots.gd")
const BaseZonesScript := preload("res://scripts/pvp/base_zones.gd")
const EnemyPathingScript := preload("res://scripts/enemy_pathing.gd")

const KINDS := ["halka", "duvar", "akin"]
const MIN_TIER := 2
const FIRST_DELAY := Vector2(35.0, 55.0)
const GAP := Vector2(70.0, 100.0)
const RETRY := 8.0
const WARN := {"halka": 1.7, "duvar": 1.7, "akin": 1.9}
const SIZE := {"halka": 22, "duvar": 20, "akin": 14}
const MIN_SIZE := {"halka": 10, "duvar": 8, "akin": 5}
const EXTRA_PLAYER_SIZE := 0.5
const CAP_HEADROOM := 1.15
const BAND := Vector2(360.0, 700.0)
const BAND_FAR := 900.0
const RING_SECTORS := 12
const RING_GAP := 2
const RING_MIN_SPOTS := 6
const WALL_ARC_DEG := 70.0
const WALL_SPOTS := 5
const WALL_MIN_SPOTS := 3
const AKIN_RUN := 5.5
const AKIN_SURGE := 2.0
const AKIN_TRIES := 28
const LANE_STEP := 16.0
const AKIN_OVERSHOOT := 380.0
const AKIN_HIT := 18.0
const AKIN_TRAMPLE_MULT := 1.2
const AKIN_WIDTH := 64.0
const AKIN_ROW := 13.0
const AKIN_FEAR_BACK := 4000.0
const AKIN_FAMILIES := ["rat", "goblin", "gnoll", "kertenkele", "slime", "ork", "iskelet", "hayalet", "demon", "pelte", "vampire"]
const AKIN_NEVER := ["golem", "agac", "bitki", "mantar", "zombie", "gonca", "filiz", "lich", "rontgen", "iblis"]
const SPAWN_PER_FRAME := 8
const TITLES := {"halka": "KUŞATMA: ÇEMBER", "duvar": "KUŞATMA: DUVAR", "akin": "KUŞATMA: AKIN", "orman_bati": "ORMAN KOLU: KUZEYBATI", "orman_dogu": "ORMAN KOLU: KUZEYDOĞU"}
const BODIES := {
	"halka": "Her yandan geliyorlar. Boşluğu bul!",
	"duvar": "Tek yönden sıra sıra yürüyorlar.",
	"akin": "Sürü üstüne koşuyor. Kırmızı yoldan çekil!",
	"orman_bati": "Kuzeybatıdaki ormandan ikinci bir kol geliyor!",
	"orman_dogu": "Kuzeydoğudaki ormandan ikinci bir kol geliyor!",
}

var spawner: Node = null
var _clock: float = 0.0
var _next_at: float = -1.0
var _last_kind: String = ""
var _queue: Array = []
var _runners: Array = []


func host_tick(delta: float) -> void:
	_clock += delta
	_drain_queue()
	_tick_runners()
	if not _queue.is_empty() or MapProfilesScript.creatures_from_base():
		return
	var tier: int = int(spawner.call("_resolve_spawn_tier"))
	if tier < MIN_TIER:
		return
	if _next_at < 0.0:
		_next_at = _clock + randf_range(FIRST_DELAY.x, FIRST_DELAY.y)
		return
	if _clock < _next_at:
		return
	if bool(spawner.call("is_boss_tier_quiet")) or bool(spawner.call("is_tier_held_by_boss")) \
			or bool(spawner.call("is_boss_retreat_active")) or bool(spawner.call("is_tier_gate_waiting")) \
			or MissionSpotsScript.active():
		_next_at = _clock + RETRY
		return
	var first: String = pick_kind(_last_kind)
	var order: Array = [first]
	var rest: Array = KINDS.filter(func(k: String) -> bool: return k != first)
	rest.shuffle()
	order.append_array(rest)
	for kind: String in order:
		if start(kind, tier):
			_next_at = _clock + randf_range(GAP.x, GAP.y)
			return
	_next_at = _clock + RETRY


static func pick_kind(last: String) -> String:
	var pool: Array = KINDS.filter(func(k: String) -> bool: return k != last)
	return pool[randi() % pool.size()]


static func size_for(kind: String, players: int) -> int:
	return roundi(float(SIZE[kind]) * (1.0 + EXTRA_PLAYER_SIZE * float(maxi(players, 1) - 1)))


func start(kind: String, tier: int, anchor: Node2D = null) -> bool:
	if anchor == null:
		var anchors: Array = spawner.call("_outdoor_living_players")
		if anchors.is_empty():
			return false
		anchor = anchors[randi() % anchors.size()] as Node2D
	var center: Vector2 = anchor.global_position
	var roster: Array = spawner.call("_spawnable_roster", tier)
	if kind == "akin":
		roster = runner_roster(roster)
	if roster.is_empty():
		return false
	var cap: int = int(spawner.call("_scaled_enemy_cap"))
	var room: int = int(float(cap) * CAP_HEADROOM) - int(spawner.call("_regular_enemy_count"))
	var size: int = mini(size_for(kind, int(spawner.call("_player_count"))), room)
	if size < int(MIN_SIZE[kind]):
		return false
	var points: PackedVector2Array = _candidate_points(center)
	var spots: PackedVector2Array = PackedVector2Array()
	var lane: PackedVector2Array = PackedVector2Array()
	match kind:
		"halka":
			spots = ring_spots(points, center, randi() % RING_SECTORS)
			if spots.size() < RING_MIN_SPOTS:
				return false
		"duvar":
			var dir: Vector2 = spawner.call("_anchor_movement_direction", anchor)
			spots = wall_spots(points, center, dir.angle() if dir != Vector2.ZERO else randf() * TAU)
			if spots.size() < WALL_MIN_SPOTS:
				return false
		"akin":
			var origin: Vector2 = _akin_origin(points, center)
			if not origin.is_finite():
				return false
			var d: Vector2 = (center - origin).normalized()
			lane = PackedVector2Array([origin - d * 30.0, center + d * AKIN_OVERSHOOT])
			spots = PackedVector2Array([origin])
	var entries: Array = []
	if kind == "akin":
		var origin2: Vector2 = spots[0]
		var dir2: Vector2 = (lane[1] - lane[0]).normalized()
		var last_ok: Vector2 = origin2
		for i in range(size):
			var p: Vector2 = runner_spot(origin2, dir2, i)
			if bool(spawner.call("_spawn_point_invalid", p)):
				p = last_ok - dir2 * randf_range(0.0, 5.0)
			else:
				last_ok = p
			entries.append({"id": roster[randi() % roster.size()], "pos": p, "run": dir2})
	else:
		for i in range(size):
			var s: Vector2 = spots[i % spots.size()]
			entries.append({"id": roster[randi() % roster.size()], "pos": s + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 18.0)})
	_last_kind = kind
	var pending: int = int(spawner.get("_wave_pending"))
	spawner.set("_wave_pending", maxi(0, pending - size))
	spawner.call("siege_announce", kind, spots, lane, float(WARN[kind]))
	get_tree().create_timer(float(WARN[kind]), false).timeout.connect(_release.bind(entries, tier, kind))
	return true


func _akin_origin(points: PackedVector2Array, center: Vector2) -> Vector2:
	var order: Array = range(points.size())
	order.shuffle()
	for k in range(mini(order.size(), AKIN_TRIES)):
		var origin: Vector2 = points[int(order[k])]
		var d: Vector2 = (center - origin).normalized()
		if lane_clear(origin, center + d * AKIN_OVERSHOOT):
			return origin
	return Vector2.INF


func lane_clear(a: Vector2, b: Vector2) -> bool:
	var dv: Vector2 = b - a
	var length: float = dv.length()
	if length < 1.0:
		return false
	var d: Vector2 = dv / length
	var perp := Vector2(-d.y, d.x)
	var outside: bool = MapProfilesScript.creatures_from_outside()
	var water: TileMapLayer = GameManager.get_water_layer()
	var land_any: bool = false
	for off: float in [-AKIN_WIDTH * 0.3, 0.0, AKIN_WIDTH * 0.3]:
		var land_from: Vector2 = Vector2.INF
		var land_to: Vector2 = Vector2.INF
		var t: float = 0.0
		while t <= length:
			var p: Vector2 = a + d * t + perp * off
			t += LANE_STEP
			var wet: bool = water != null and water.get_cell_source_id(water.local_to_map(water.to_local(p))) != -1
			var zone: bool = outside and not bool(spawner.call("_spawn_point_invalid", p))
			if zone or wet:
				if land_from.is_finite() and zone:
					break
				continue
			if not land_from.is_finite():
				land_from = p
			land_to = p
		if land_from.is_finite():
			land_any = true
			if EnemyPathingScript.line_blocked(land_from - d * LANE_STEP, land_to):
				return false
	return land_any


static func runner_roster(roster: Array) -> Array:
	var fast: Array = roster.filter(func(i: String) -> bool: return AKIN_FAMILIES.has(_fam(i)))
	if not fast.is_empty():
		return fast
	return roster.filter(func(i: String) -> bool: return not AKIN_NEVER.has(_fam(i)))


static func _fam(id: String) -> String:
	var i: int = id.length()
	while i > 0 and id[i - 1] >= "0" and id[i - 1] <= "9":
		i -= 1
	return id.substr(0, i)


static func runner_spot(origin: Vector2, dir: Vector2, i: int) -> Vector2:
	return origin - dir * float(i) * AKIN_ROW


static func ring_spots(points: PackedVector2Array, center: Vector2, gap_start: int) -> PackedVector2Array:
	var bins: Array = []
	for s in range(RING_SECTORS):
		bins.append(PackedVector2Array())
	for p: Vector2 in points:
		var a: float = fposmod((p - center).angle(), TAU)
		var b: int = mini(int(a / TAU * float(RING_SECTORS)), RING_SECTORS - 1)
		bins[b].append(p)
	var out := PackedVector2Array()
	for s in range(RING_SECTORS):
		var off: int = posmod(s - gap_start, RING_SECTORS)
		if off < RING_GAP:
			continue
		var bin: PackedVector2Array = bins[s]
		if not bin.is_empty():
			out.append(bin[randi() % bin.size()])
	return out


static func wall_spots(points: PackedVector2Array, center: Vector2, angle: float) -> PackedVector2Array:
	var half: float = deg_to_rad(WALL_ARC_DEG) * 0.5
	for attempt in range(8):
		var a0: float = angle + TAU / 8.0 * float((attempt + 1) / 2) * (1.0 if attempt % 2 == 1 else -1.0)
		var picked: Array = []
		for p: Vector2 in points:
			var da: float = absf(angle_difference(a0, (p - center).angle()))
			if da <= half:
				picked.append({"p": p, "a": angle_difference(a0, (p - center).angle())})
		if picked.size() < WALL_MIN_SPOTS:
			continue
		picked.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["a"]) < float(y["a"]))
		var out := PackedVector2Array()
		var n: int = mini(WALL_SPOTS, picked.size())
		for k in range(n):
			var idx: int = roundi(float(k) / float(maxi(n - 1, 1)) * float(picked.size() - 1))
			var q: Vector2 = picked[idx]["p"]
			if out.is_empty() or out[out.size() - 1].distance_to(q) > 8.0:
				out.append(q)
		if out.size() >= WALL_MIN_SPOTS:
			return out
	return PackedVector2Array()


func _candidate_points(center: Vector2) -> PackedVector2Array:
	var src: PackedVector2Array = spawner.call("outside_points") if MapProfilesScript.creatures_from_outside() else _ring_samples(center)
	var near := PackedVector2Array()
	for p: Vector2 in src:
		var d: float = p.distance_to(center)
		if d >= BAND.x and d <= BAND.y:
			near.append(p)
	if near.size() < RING_MIN_SPOTS:
		for p: Vector2 in src:
			var d2: float = p.distance_to(center)
			if d2 > BAND.y and d2 <= BAND_FAR:
				near.append(p)
	return near


func _ring_samples(center: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(48):
		var a: float = float(i) / 48.0 * TAU
		for dist in [420.0, 520.0, 620.0]:
			var p: Vector2 = center + Vector2.from_angle(a) * float(dist)
			if not bool(spawner.call("_spawn_point_invalid", p)) and not BaseZonesScript.near_any(p, 300.0):
				out.append(p)
	return out


func _release(entries: Array, tier: int, kind: String) -> void:
	if GameManager.is_game_over or (NetworkManager.net_active(self) and not NetworkManager.is_host):
		return
	for e: Dictionary in entries:
		e["tier"] = tier
		e["kind"] = kind
		_queue.append(e)


func _drain_queue() -> void:
	if _queue.is_empty():
		return
	var cap: int = int(float(int(spawner.call("_scaled_enemy_cap"))) * CAP_HEADROOM)
	var n: int = 0
	while not _queue.is_empty() and n < SPAWN_PER_FRAME:
		if int(spawner.call("_regular_enemy_count")) >= cap:
			_queue.clear()
			return
		var e: Dictionary = _queue.pop_front()
		var tier: int = int(e["tier"])
		var enemy: Node = spawner.call("_spawn_regular_at", str(e["id"]), Vector2(e["pos"]), tier, int(spawner.call("_scale_tier_for", tier)), false)
		n += 1
		if enemy == null:
			continue
		enemy.set_meta("siege", str(e["kind"]))
		if e.has("run"):
			_start_runner(enemy, Vector2(e["run"]))


func _start_runner(enemy: Node, dir: Vector2) -> void:
	var e2 := enemy as Node2D
	if e2 == null:
		return
	if enemy.has_method("apply_base_repel"):
		enemy.call("apply_base_repel", e2.global_position - dir * AKIN_FEAR_BACK, AKIN_RUN)
	if enemy.has_method("start_surge"):
		enemy.call("start_surge", "sprint", AKIN_RUN, AKIN_SURGE)
	_runners.append({"ref": weakref(enemy), "until": _clock + AKIN_RUN, "hit": {}})


func _tick_runners() -> void:
	if _runners.is_empty():
		return
	var players: Array = AbilitiesScript.damageable_players(get_tree())
	for i in range(_runners.size() - 1, -1, -1):
		var r: Dictionary = _runners[i]
		var e: Node2D = r["ref"].get_ref() as Node2D
		if e == null or not is_instance_valid(e) or e.get("is_dead") == true or _clock > float(r["until"]):
			_runners.remove_at(i)
			continue
		var hit: Dictionary = r["hit"]
		for p in players:
			var key: int = (p as Node).get_instance_id()
			if hit.has(key):
				continue
			if (p as Node2D).global_position.distance_to(e.global_position) <= AKIN_HIT + AbilitiesScript.TARGET_BODY_RADIUS:
				hit[key] = true
				AbilitiesScript.deal_special_damage(p, float(e.get("contact_damage")) * AKIN_TRAMPLE_MULT, e, "stampede")


func show_start(kind: String, spots: PackedVector2Array, lane: PackedVector2Array, warn: float) -> void:
	var tree: SceneTree = get_tree()
	var scene: Node = tree.current_scene
	if scene == null:
		return
	if scene.has_method("show_siege_notice"):
		scene.call("show_siege_notice", TITLES.get(kind, "KUŞATMA"), BODIES.get(kind, ""))
	var style: String = "forest" if MapProfilesScript.creatures_from_forest() or kind.begins_with("orman") else "sea"
	var snow: bool = MapProfilesScript.current_id() == "kis_ada"
	for s: Vector2 in spots:
		AbilitiesScript.spawn_world_fx(tree, "siege_mark", s, {"warn": warn, "style": style, "snow": snow}, false)
	if kind == "akin" and lane.size() == 2:
		AbilitiesScript.spawn_world_fx(tree, "siege_lane", lane[0], {"to": lane[1], "warn": warn, "run": AKIN_RUN, "width": AKIN_WIDTH, "style": style, "snow": snow}, false)
