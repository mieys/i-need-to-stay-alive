extends Node


const SoldierScript := preload("res://scripts/kale_asker.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const MarchScript := preload("res://scripts/lane_march.gd")

const GROUP := &"kale_ordu_mgr"
const SQUAD_SIZE := 3
const MAX_SOLDIERS := 24
const MAX_LEVEL := 3
const UPGRADE_COSTS: Array[int] = [60, 90, 120]
const SYNC_EVERY := 0.1
const IDLE_SYNC_EVERY := 1.0
const ROW := 8

var units: Dictionary = {}
var next_lane: int = 0
var lanes: Array = []
var _next_id: int = 1
var _sync: float = 0.0


static func get_mgr(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(GROUP) if tree != null else null


static func spawn(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null or get_mgr(tree) != null:
		return null
	var m: Node = (load("res://scripts/kale_ordu.gd") as GDScript).new()
	m.name = "KaleOrdu"
	m.set("lanes", march_routes(MapProfilesScript.creature_lanes()))
	tree.current_scene.add_child(m)
	return m


static func march_routes(creature_lanes: Array) -> Array:
	var out: Array = []
	for lane: Array in creature_lanes:
		var path := PackedVector2Array(middle_lane(creature_lanes) if MapProfilesScript.single_road() else lane)
		path.reverse()
		if MapProfilesScript.single_road():
			path = mirrored_route(path)
		out.append(path)
	return out


static func meet_point(path: PackedVector2Array) -> Vector2:
	var ours: Array = MapProfilesScript.current().get("bizim_kuleler", [])
	var theirs: Array = MapProfilesScript.current().get("kuleler", [])
	if path.size() < 2 or ours.is_empty() or theirs.is_empty():
		return Vector2.INF
	var front: float = -INF
	for t: Vector2 in ours:
		front = maxf(front, t.x)
	var foe: float = INF
	for t: Vector2 in theirs:
		foe = minf(foe, t.x)
	return Vector2((front + foe) * 0.5, path[0].y)


static func mirrored_route(path: PackedVector2Array) -> PackedVector2Array:
	var meet: Vector2 = meet_point(path)
	if meet == Vector2.INF:
		return path
	var length: float = 0.0
	for k in range(1, path.size()):
		length += path[k - 1].distance_to(path[k])
	var met: float = MarchScript.progress(path, meet)
	var base: Rect2 = MapProfilesScript.creature_base_rect()
	var lead := Vector2(base.position.x, base.get_center().y)
	var extra: float = lead.distance_to(path[path.size() - 1]) + length - met - met
	if extra <= 0.0:
		return path
	var out := PackedVector2Array([path[0] + Vector2(signf(path[0].x - path[path.size() - 1].x) * extra, 0.0)])
	out.append_array(path)
	return out


static func middle_lane(creature_lanes: Array) -> Array:
	var mid: Array = creature_lanes[0].duplicate()
	for k in mid.size():
		var sum := Vector2.ZERO
		for lane: Array in creature_lanes:
			sum += lane[k]
		mid[k] = sum / float(creature_lanes.size())
	return mid


static func is_authority() -> bool:
	return SoldierScript.is_authority()


func _enter_tree() -> void:
	add_to_group(GROUP)


func _exit_tree() -> void:
	for u: Variant in units.values():
		if is_instance_valid(u):
			(u as Node).queue_free()
	units.clear()


func alive_count() -> int:
	var n: int = 0
	for u: Variant in units.values():
		if is_instance_valid(u) and not u.is_dead:
			n += 1
	return n


static func upgrade_cost(at_level: int) -> int:
	return 0 if at_level >= MAX_LEVEL else UPGRADE_COSTS[maxi(at_level, 0)]


static func squad_size(at_level: int) -> int:
	return SQUAD_SIZE + clampi(at_level, 0, MAX_LEVEL)


func level() -> int:
	var camp: Node = get_tree().get_first_node_in_group(&"kale_kampi_mgr")
	return int(camp.get("asker_seviye")) if camp != null else 0


func current_tier() -> int:
	var spawner: Node = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner != null and spawner.has_method("_current_tier"):
		return maxi(1, int(spawner.call("_current_tier")))
	return 1


func road_wave() -> void:
	if not is_authority() or GameManager.is_game_over:
		return
	if get_tree().get_nodes_in_group("castle_core").is_empty() and not MapProfilesScript.final_boss_mode():
		return
	hire_squad()


func hire_squad() -> void:
	var count: int = mini(squad_size(level()), MAX_SOLDIERS - alive_count())
	if not is_authority() or lanes.is_empty() or count <= 0:
		return
	var tier: int = current_tier()
	var lane: int = next_lane
	var start: Vector2 = (lanes[0] as PackedVector2Array)[0]
	for k in count:
		var u: Node2D = _make(_next_id, lane, tier)
		u.global_position = start + Vector2(-20.0 * float(k >> 1), -10.0 if k % 2 == 0 else 10.0)
		_next_id += 1
	next_lane = (next_lane + 1) % maxi(1, lanes.size())
	_sync = 0.0


func _make(id: int, lane: int, tier: int) -> Node2D:
	var u: Node2D = SoldierScript.new()
	u.call("setup", id, lane, tier, level())
	if not lanes.is_empty():
		u.set("route", lanes[clampi(lane, 0, lanes.size() - 1)])
	get_tree().current_scene.add_child(u)
	units[id] = u
	return u


func _physics_process(delta: float) -> void:
	_drop_fallen()
	if not is_authority() or GameManager.is_game_over:
		return
	for u: Variant in units.values():
		u.call("tick", delta)
		_next_id = maxi(_next_id, int(u.soldier_id) + 1)
	_sync -= delta
	if _sync > 0.0:
		return
	_sync = SYNC_EVERY if not units.is_empty() else IDLE_SYNC_EVERY
	if not NetworkManager.net_active(self):
		return
	var data: PackedFloat32Array = state()
	for t: int in NetworkManager.main_rpc_targets():
		NetworkManager._rpc_ordu_state.rpc_id(t, data)


func _drop_fallen() -> void:
	for id: int in units.keys():
		var u: Variant = units[id]
		if not is_instance_valid(u):
			units.erase(id)
		elif u.is_dead and u.gone >= SoldierScript.DEATH_SECONDS:
			(u as Node).queue_free()
			units.erase(id)


func state() -> PackedFloat32Array:
	var out := PackedFloat32Array([float(next_lane)])
	for u: Variant in units.values():
		var at: Vector2 = (u as Node2D).global_position
		out.append_array(PackedFloat32Array([float(u.soldier_id), float(u.lane), at.x, at.y,
				u.health / maxf(1.0, u.max_health), float(u.state), float(u.facing), float(u.swing)]))
	return out


func apply_state(data: PackedFloat32Array) -> void:
	if data.is_empty() or (data.size() - 1) % ROW != 0:
		return
	next_lane = int(data[0])
	var seen: Dictionary = {}
	var tier: int = current_tier()
	for k in range(1, data.size(), ROW):
		var id: int = int(data[k])
		var at := Vector2(data[k + 2], data[k + 3])
		seen[id] = true
		var u: Variant = units.get(id)
		if not is_instance_valid(u):
			if int(data[k + 5]) == SoldierScript.State.DEAD:
				continue
			u = _make(id, int(data[k + 1]), tier)
			(u as Node2D).global_position = at
		u.call("apply_net", at, data[k + 4], int(data[k + 5]), int(data[k + 6]), int(data[k + 7]))
	for id: int in units.keys():
		if not seen.has(id):
			var gone: Variant = units[id]
			if is_instance_valid(gone):
				(gone as Node).queue_free()
			units.erase(id)
