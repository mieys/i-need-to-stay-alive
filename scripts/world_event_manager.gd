extends Node2D
class_name WorldEventManager


enum MissionKind { CAPTURE_POINT, SECURE_AREA, COLLECT, ESCORT_VAN, DEFEND_TREE, KILL_YOUR_COPY,
	CLOSE_NESTS, BREAK_RITUAL, TREASURE_RUNNER, WANDERING_LIGHT }

const MISSION_LABELS := {
	MissionKind.CAPTURE_POINT: "Bayrağı Ele Geçir",
	MissionKind.SECURE_AREA: "Alanı Güvenceye Al",
	MissionKind.COLLECT: "Topla",
	MissionKind.ESCORT_VAN: "Konvoyu Koru",
	MissionKind.DEFEND_TREE: "Ağacı Koru",
	MissionKind.KILL_YOUR_COPY: "Kopyanı Öldür",
	MissionKind.CLOSE_NESTS: "Yuvaları Kapat",
	MissionKind.BREAK_RITUAL: "Ritüeli Boz",
	MissionKind.TREASURE_RUNNER: "Kaçan Hazine",
	MissionKind.WANDERING_LIGHT: "Gezici Işık",
}
const MISSION_KIND_NAMES := {
	MissionKind.CAPTURE_POINT: "capture_point",
	MissionKind.SECURE_AREA: "secure_area",
	MissionKind.COLLECT: "collect",
	MissionKind.ESCORT_VAN: "escort_van",
	MissionKind.DEFEND_TREE: "defend_tree",
	MissionKind.KILL_YOUR_COPY: "kill_your_copy",
	MissionKind.CLOSE_NESTS: "close_nests",
	MissionKind.BREAK_RITUAL: "break_ritual",
	MissionKind.TREASURE_RUNNER: "treasure_runner",
	MissionKind.WANDERING_LIGHT: "wandering_light",
}
const OPEN_MAP_ONLY_KINDS := [MissionKind.ESCORT_VAN, MissionKind.DEFEND_TREE]
const HIDDEN_LOCATION_KINDS := [MissionKind.KILL_YOUR_COPY, MissionKind.COLLECT]

const SLOT_COUNT := 2
const WARN_SECONDS := 60.0
const COOLDOWN_MIN := 240.0
const COOLDOWN_MAX := 360.0
const INITIAL_DELAY_MIN := 15.0
const INITIAL_DELAY_MAX := 30.0
const SECOND_CONCURRENT_MISSION_CHANCE := 0.2


const CLEARANCE_SAMPLE_STEP := 12.0
const SPAWN_CLEARANCE := {
	MissionKind.CAPTURE_POINT: 64.0,
	MissionKind.SECURE_AREA: 64.0,
	MissionKind.COLLECT: 48.0,
	MissionKind.ESCORT_VAN: 48.0,
	MissionKind.DEFEND_TREE: 96.0,
	MissionKind.KILL_YOUR_COPY: 32.0,
	MissionKind.CLOSE_NESTS: 64.0,
	MissionKind.BREAK_RITUAL: 80.0,
	MissionKind.TREASURE_RUNNER: 48.0,
	MissionKind.WANDERING_LIGHT: 48.0,
}
const DUNGEON_ROOMY_CLEARANCE := 112.0
const DUNGEON_ROOMY_KINDS := [MissionKind.CAPTURE_POINT, MissionKind.SECURE_AREA, MissionKind.BREAK_RITUAL, MissionKind.CLOSE_NESTS]
const COLLECT_ITEM_CLEARANCE := 16.0

const CAPTURE_RADIUS := 240.0
const CAPTURE_FILL_TIME_SOLO := 45.0
const CAPTURE_FILL_TIME_MIN := 12.0
const CAPTURE_TIMEOUT := 90.0
const CAPTURE_REWARD_GOLD := 180

const SECURE_RADIUS := 300.0
const SECURE_KILL_TARGET := 210
const SECURE_DURATION := 180.0
const SECURE_REWARD_GOLD := 300
const SECURE_WAVE_INTERVAL := 1.0
const SECURE_WAVE_COUNT := 3
const PROGRESS_SYNC_INTERVAL := 0.1

const COLLECT_BASE_TARGET := 25
const COLLECT_PER_EXTRA_PLAYER := 10
const COLLECT_SPREAD_RADIUS := 500.0
const COLLECT_DURATION := 150.0
const COLLECT_ITEM_RATIO := 2.0
const COLLECT_REWARD_GOLD := 225
const CollectItemScript := preload("res://scripts/mission_collect_item.gd")
const GoldRewardFx := preload("res://scripts/gold_reward_fx.gd")

const ESCORT_PUSH_RADIUS := 130.0
const ESCORT_BASE_SPEED := 9.6
const ESCORT_RETREAT_RATIO := 0.2
const ESCORT_SPEED_PER_EXTRA_PLAYER := 0.35
const ESCORT_MAX_SPEED_MULT := 2.05
const ESCORT_MIN_DISTANCE := 1600.0
const ESCORT_MAX_DISTANCE := 2600.0
const ESCORT_MAX_DETOUR := 1.6
const EnemyPathingScript: GDScript = preload("res://scripts/enemy_pathing.gd")
const ESCORT_TIMEOUT_BUFFER := 1.5
const ESCORT_REWARD_GOLD := 270
const VanScript := preload("res://scripts/mission_van.gd")

const TREE_DURATION := 170.0
const TREE_REWARD_GOLD := 330
const TreeScript := preload("res://scripts/mission_tree.gd")

const COPY_BASE_DAMAGE := 10.0
const COPY_REWARD_GOLD := 375
const CopyScript := preload("res://scripts/mission_player_copy.gd")
const COPY_LIFETIME: float = CopyScript.LIFETIME

const MissionSpotsScript := preload("res://scripts/mission_spots.gd")
const MissionTargetScript := preload("res://scripts/mission_target.gd")
const NestScript := preload("res://scripts/mission_nest.gd")
const RitualCrystalScript := preload("res://scripts/mission_ritual_crystal.gd")
const TreasureRunnerScript := preload("res://scripts/mission_treasure_runner.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")

const NEST_COUNT := 3
const NEST_MIN_COUNT := 2
const NEST_RING_MIN := 140.0
const NEST_RING_MAX := 260.0
const NEST_CLEARANCE := 24.0
const NEST_MIN_SPACING := 150.0
const NEST_HP_RATIO := 16.0
const NEST_SHIELD_RATIO := 0.25
const NEST_FALLBACK_HP := 600.0
const NEST_WAKE_RADIUS := 560.0
const NEST_WAVE_INTERVAL := 3.5
const NEST_WAVE_COUNT := 2
const NEST_WAVE_RING := 34.0
const NEST_DURATION := 150.0
const NEST_REWARD_GOLD := 300

const RITUAL_CRYSTALS := 3
const RITUAL_RING := 96.0
const RITUAL_CRYSTAL_CLEARANCE := 14.0
const RITUAL_HP_RATIO := 10.0
const RITUAL_SHIELD_RATIO := 0.3
const RITUAL_FALLBACK_HP := 400.0
const RITUAL_DURATION := 75.0
const RITUAL_WAKE_RADIUS := 600.0
const RITUAL_WAVE_INTERVAL := 5.0
const RITUAL_WAVE_COUNT := 2
const RITUAL_WAVE_RING := 70.0
const RITUAL_FAIL_WAVE := 8
const RITUAL_REWARD_GOLD := 330

const RUNNER_HP_RATIO := 14.0
const RUNNER_SHIELD_RATIO := 0.0
const RUNNER_FALLBACK_HP := 500.0
const RUNNER_LIFETIME := 50.0
const RUNNER_REWARD_GOLD := 225

const LIGHT_RADIUS := 150.0
const LIGHT_DARK_OUTER := 620.0
const LIGHT_SPEED := 36.0
const LIGHT_MIN_DISTANCE := 1300.0
const LIGHT_MAX_DISTANCE := 2100.0
const LIGHT_TIMEOUT_MULT := 2.0
const LIGHT_TIMEOUT_EXTRA := 30.0
const LIGHT_WAVE_INTERVAL := 4.0
const LIGHT_WAVE_COUNT := 2
const LIGHT_WAVE_RING := 400.0
const LIGHT_REWARD_GOLD := 300

var _next_mission_id: int = 1
var _slots: Array = [null, null]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i in range(SLOT_COUNT):
		var first: float = _rng.randf_range(INITIAL_DELAY_MIN, INITIAL_DELAY_MAX)
		if i > 0:
			first += _rng.randf_range(COOLDOWN_MIN, COOLDOWN_MAX)
		_slots[i] = {"state": "cooldown", "timer": first}
	GameManager.enemy_died.connect(_on_enemy_died)
	NetworkManager.world_event_item_collected.connect(_on_item_collected)
	NetworkManager.peer_needs_game_catchup.connect(_on_peer_needs_game_catchup)


func _on_peer_needs_game_catchup(peer_id: int) -> void:
	if not NetworkManager.is_multiplayer_active or not NetworkManager.is_host:
		return
	for i in range(SLOT_COUNT):
		var slot: Dictionary = _slots[i]
		var state: String = str(slot.get("state", ""))
		if state != "warning" and state != "active":
			continue
		var kind: int = int(slot["kind"])
		var hidden: bool = HIDDEN_LOCATION_KINDS.has(kind)
		var pos: Vector2 = Vector2.ZERO if hidden else (slot.get("pos", Vector2.ZERO) as Vector2)
		var radius: float = 0.0 if hidden else float(slot.get("radius", 0.0))
		if state == "warning":
			NetworkManager.broadcast_world_event_announced.rpc_id(peer_id, int(slot["id"]), MISSION_KIND_NAMES[kind], pos, radius,
					maxf(1.0, float(slot.get("timer", 1.0))), MISSION_LABELS[kind])
		else:
			_refresh_targets_extra(slot)
			var collected: Array = (slot.get("collected_set", {}) as Dictionary).keys()
			NetworkManager.broadcast_world_event_catchup.rpc_id(peer_id, int(slot["id"]), MISSION_KIND_NAMES[kind], MISSION_LABELS[kind],
					(slot.get("pos", Vector2.ZERO) as Vector2), float(slot.get("radius", 0.0)), maxf(0.0, float(slot.get("timer", 0.0))),
					(slot.get("extra", {}) as Dictionary), float(slot.get("progress", 0.0)), float(slot.get("target", 1.0)), collected)


func _process(delta: float) -> void:
	if GameManager.is_game_over:
		return
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return
	for i in range(SLOT_COUNT):
		_process_slot(i, delta)


func _process_slot(slot_i: int, delta: float) -> void:
	var slot: Dictionary = _slots[slot_i]
	match slot.get("state"):
		"cooldown":
			slot["timer"] -= delta
			if slot["timer"] <= 0.0:
				_begin_warning(slot_i)
		"warning":
			slot["timer"] -= delta
			if slot["timer"] <= 0.0:
				_activate_mission(slot_i)
		"active":
			_tick_mission(slot_i, delta)


func _available_kinds() -> Array:
	var out: Array = [MissionKind.CAPTURE_POINT, MissionKind.SECURE_AREA, MissionKind.COLLECT,
		MissionKind.ESCORT_VAN, MissionKind.DEFEND_TREE, MissionKind.KILL_YOUR_COPY,
		MissionKind.CLOSE_NESTS, MissionKind.BREAK_RITUAL, MissionKind.TREASURE_RUNNER, MissionKind.WANDERING_LIGHT]
	if MissionSpotsScript.active():
		out = out.filter(func(k) -> bool: return not OPEN_MAP_ONLY_KINDS.has(k))
	return out


func _radius_for(kind: int) -> float:
	match kind:
		MissionKind.SECURE_AREA:
			return SECURE_RADIUS
		MissionKind.COLLECT:
			return COLLECT_SPREAD_RADIUS
		MissionKind.ESCORT_VAN:
			return ESCORT_PUSH_RADIUS
		MissionKind.DEFEND_TREE:
			return 260.0
		MissionKind.KILL_YOUR_COPY:
			return 0.0
		MissionKind.CLOSE_NESTS:
			return NEST_RING_MAX + 40.0
		MissionKind.BREAK_RITUAL:
			return RITUAL_RING + 70.0
		MissionKind.TREASURE_RUNNER:
			return 120.0
		MissionKind.WANDERING_LIGHT:
			return LIGHT_RADIUS
	return CAPTURE_RADIUS


func debug_force_start_mission(kind_name: String, pos_override: Vector2 = Vector2.ZERO) -> bool:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return false
	var kind: Variant = null
	for k in MISSION_KIND_NAMES.keys():
		if MISSION_KIND_NAMES[k] == kind_name:
			kind = k
			break
	if kind == null:
		return false
	if MissionSpotsScript.active() and OPEN_MAP_ONLY_KINDS.has(kind):
		return false
	var pos: Vector2 = pos_override if pos_override != Vector2.ZERO else _pick_mission_position(kind)
	if pos == Vector2.ZERO:
		return false
	var radius: float = _radius_for(kind)
	debug_stop_missions()
	var slot_i := 0
	for i in range(SLOT_COUNT):
		if _slots[i].get("state") == "cooldown":
			slot_i = i
			break
	var id: int = _next_mission_id
	_next_mission_id += 1
	_slots[slot_i] = {
		"id": id, "kind": kind, "state": "warning", "timer": 0.0,
		"pos": pos, "radius": radius, "progress": 0.0, "target": 1.0,
	}
	if not HIDDEN_LOCATION_KINDS.has(kind):
		NetworkManager.broadcast_world_event_announced.rpc(id, kind_name, pos, radius, 0.0, MISSION_LABELS[kind])
	else:
		NetworkManager.broadcast_world_event_announced.rpc(id, kind_name, Vector2.ZERO, 0.0, 0.0, MISSION_LABELS[kind])
	return true


func debug_is_mission_running(kind_name: String) -> bool:
	return not _running_slots(kind_name).is_empty()


func debug_stop_missions(kind_name: String = "") -> int:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return 0
	var running: Array = _running_slots(kind_name)
	for i: int in running:
		var slot: Dictionary = _slots[i]
		_clear_mission_nodes(slot)
		_slots[i] = {"state": "cooldown", "timer": _rng.randf_range(COOLDOWN_MIN, COOLDOWN_MAX)}
		NetworkManager.broadcast_world_event_cancelled.rpc(int(slot["id"]))
	return running.size()


func _running_slots(kind_name: String) -> Array:
	var out: Array = []
	for i in range(SLOT_COUNT):
		var slot: Dictionary = _slots[i]
		if slot.get("state") in ["warning", "active"] and (kind_name == "" or MISSION_KIND_NAMES[slot["kind"]] == kind_name):
			out.append(i)
	return out


func _begin_warning(slot_i: int) -> void:
	var busy_kinds: Array = []
	for i in range(SLOT_COUNT):
		if i != slot_i and _slots[i].get("state") in ["warning", "active"]:
			busy_kinds.append(_slots[i].get("kind"))
	if not busy_kinds.is_empty() and _rng.randf() >= SECOND_CONCURRENT_MISSION_CHANCE:
		_slots[slot_i] = {"state": "cooldown", "timer": _rng.randf_range(COOLDOWN_MIN, COOLDOWN_MAX)}
		return
	var kinds: Array = _available_kinds().filter(func(k): return not busy_kinds.has(k))
	if kinds.is_empty():
		_slots[slot_i] = {"state": "cooldown", "timer": _rng.randf_range(COOLDOWN_MIN, COOLDOWN_MAX)}
		return
	var kind: MissionKind = kinds[_rng.randi() % kinds.size()]
	var pos: Vector2 = _pick_mission_position(kind)
	if pos == Vector2.ZERO:
		_slots[slot_i] = {"state": "cooldown", "timer": 5.0}
		return
	var radius: float = _radius_for(kind)
	var id: int = _next_mission_id
	_next_mission_id += 1
	_slots[slot_i] = {
		"id": id, "kind": kind, "state": "warning", "timer": WARN_SECONDS,
		"pos": pos, "radius": radius, "progress": 0.0, "target": 1.0,
	}
	if not HIDDEN_LOCATION_KINDS.has(kind):
		NetworkManager.broadcast_world_event_announced.rpc(id, MISSION_KIND_NAMES[kind], pos, radius, WARN_SECONDS, MISSION_LABELS[kind])
	else:
		NetworkManager.broadcast_world_event_announced.rpc(id, MISSION_KIND_NAMES[kind], Vector2.ZERO, 0.0, WARN_SECONDS, MISSION_LABELS[kind])


func _activate_mission(slot_i: int) -> void:
	var slot: Dictionary = _slots[slot_i]
	slot["state"] = "active"
	var extra: Dictionary = {}
	var player_count: int = _player_count()
	match slot["kind"]:
		MissionKind.CAPTURE_POINT:
			slot["timer"] = CAPTURE_TIMEOUT
			slot["target"] = 1.0
		MissionKind.SECURE_AREA:
			slot["timer"] = SECURE_DURATION
			slot["target"] = float(SECURE_KILL_TARGET)
			extra["kill_target"] = SECURE_KILL_TARGET
		MissionKind.COLLECT:
			var target: int = COLLECT_BASE_TARGET + COLLECT_PER_EXTRA_PLAYER * max(0, player_count - 1)
			var items: PackedVector2Array = _map_scatter_positions(int(ceil(float(target) * COLLECT_ITEM_RATIO)))
			slot["timer"] = COLLECT_DURATION
			slot["target"] = float(mini(target, items.size()))
			slot["items_total"] = int(slot["target"])
			slot["collected_set"] = {}
			extra["items"] = items
			extra["collect_target"] = int(slot["target"])
		MissionKind.ESCORT_VAN:
			var start_pos: Vector2 = slot["pos"]
			var route: PackedVector2Array = _escort_route(start_pos)
			var end_pos: Vector2 = route[route.size() - 1]
			var dist: float = VanScript.path_length(route)
			slot["start_pos"] = start_pos
			slot["end_pos"] = end_pos
			slot["route"] = route
			slot["distance"] = dist
			slot["timer"] = (dist / ESCORT_BASE_SPEED) * ESCORT_TIMEOUT_BUFFER
			slot["target"] = dist
			slot["progress"] = 0.0
			extra["start"] = start_pos
			extra["end"] = end_pos
			extra["route"] = route
			extra["push_radius"] = ESCORT_PUSH_RADIUS
		MissionKind.DEFEND_TREE:
			slot["timer"] = TREE_DURATION
			slot["target"] = 1.0
			var tree: Node2D = TreeScript.new()
			get_tree().current_scene.add_child(tree)
			tree.global_position = slot["pos"]
			tree.setup(player_count, true)
			slot["tree"] = tree
			GameManager.defend_tree_active = true
			GameManager.defend_tree_ref = tree
			extra["max_health"] = tree.max_health
			extra["max_shield"] = tree.max_shield
		MissionKind.KILL_YOUR_COPY:
			slot["timer"] = COPY_LIFETIME
			var spawned: Dictionary = _spawn_copies(slot["id"])
			slot["copies"] = spawned["nodes"]
			slot["target"] = float(spawned["nodes"].size())
			extra["copies"] = spawned["meta"]
		MissionKind.CLOSE_NESTS:
			slot["timer"] = NEST_DURATION
			var spots: PackedVector2Array = _place_ring(slot["pos"], NEST_COUNT, NEST_RING_MIN, NEST_RING_MAX, NEST_CLEARANCE, NEST_MIN_SPACING)
			if spots.size() < NEST_MIN_COUNT:
				spots = PackedVector2Array([slot["pos"]])
			var cal: float = MissionTargetScript.calibrate_hp(get_tree())
			var hp: float = cal * NEST_HP_RATIO if cal > 0.0 else NEST_FALLBACK_HP
			_spawn_targets(slot, NestScript, spots, hp, hp * NEST_SHIELD_RATIO)
			slot["target"] = float(spots.size())
			slot["wave_acc"] = 0.0
			extra["targets"] = slot["targets_meta"]
		MissionKind.BREAK_RITUAL:
			slot["timer"] = RITUAL_DURATION
			var cspots: PackedVector2Array = _place_ring(slot["pos"], RITUAL_CRYSTALS, RITUAL_RING * 0.85, RITUAL_RING * 1.15, RITUAL_CRYSTAL_CLEARANCE, RITUAL_RING * 0.9)
			if cspots.is_empty():
				cspots = PackedVector2Array([(slot["pos"] as Vector2) + Vector2(0, 40)])
			var cal2: float = MissionTargetScript.calibrate_hp(get_tree())
			var chp: float = cal2 * RITUAL_HP_RATIO if cal2 > 0.0 else RITUAL_FALLBACK_HP
			_spawn_targets(slot, RitualCrystalScript, cspots, chp, chp * RITUAL_SHIELD_RATIO)
			slot["target"] = float(cspots.size())
			slot["wave_acc"] = 0.0
			extra["targets"] = slot["targets_meta"]
			extra["duration"] = RITUAL_DURATION
		MissionKind.TREASURE_RUNNER:
			slot["timer"] = RUNNER_LIFETIME
			var cal3: float = MissionTargetScript.calibrate_hp(get_tree())
			var rhp: float = cal3 * RUNNER_HP_RATIO if cal3 > 0.0 else RUNNER_FALLBACK_HP
			_spawn_targets(slot, TreasureRunnerScript, PackedVector2Array([slot["pos"]]), rhp, rhp * RUNNER_SHIELD_RATIO)
			for r: Node in slot["targets"]:
				r.set("base_speed", _average_base_speed())
				r.set("home", slot["pos"])
			slot["target"] = 1.0
			extra["targets"] = slot["targets_meta"]
		MissionKind.WANDERING_LIGHT:
			var lroute: PackedVector2Array = _escort_route(slot["pos"], LIGHT_MIN_DISTANCE, LIGHT_MAX_DISTANCE)
			var ldist: float = VanScript.path_length(lroute)
			slot["route"] = lroute
			slot["distance"] = ldist
			slot["end_pos"] = lroute[lroute.size() - 1]
			slot["timer"] = (ldist / LIGHT_SPEED) * LIGHT_TIMEOUT_MULT + LIGHT_TIMEOUT_EXTRA
			slot["target"] = ldist
			slot["progress"] = 0.0
			slot["wave_acc"] = 0.0
			extra["route"] = lroute
			extra["light_radius"] = LIGHT_RADIUS
			extra["dark_outer"] = LIGHT_DARK_OUTER
	slot["extra"] = extra
	_slots[slot_i] = slot
	NetworkManager.broadcast_world_event_started.rpc(slot["id"], MISSION_KIND_NAMES[slot["kind"]], slot.get("pos", Vector2.ZERO), slot["radius"], slot["timer"], extra)
	NetworkManager.broadcast_world_event_progress.rpc(slot["id"], slot["progress"], slot["target"])


func _tick_mission(slot_i: int, delta: float) -> void:
	var slot: Dictionary = _slots[slot_i]
	slot["timer"] -= delta
	var done := false
	var success := false
	match slot["kind"]:
		MissionKind.CAPTURE_POINT:
			var players_inside: int = _players_in_radius(slot["pos"], slot["radius"])
			if players_inside > 0:
				var fill_time: float = max(CAPTURE_FILL_TIME_MIN, CAPTURE_FILL_TIME_SOLO / float(players_inside))
				slot["progress"] = min(1.0, slot["progress"] + delta / fill_time)
				_sync_progress(slot, slot["progress"], 1.0)
				if slot["progress"] >= 1.0:
					done = true
					success = true
		MissionKind.SECURE_AREA:
			if _players_in_radius(slot["pos"], slot["radius"]) > 0:
				slot["wave_acc"] = float(slot.get("wave_acc", 0.0)) + delta
				if slot["wave_acc"] >= SECURE_WAVE_INTERVAL:
					slot["wave_acc"] = 0.0
					var spawner: Node = get_tree().current_scene.get_node_or_null("EnemySpawner")
					if spawner and spawner.has_method("spawn_mission_wave"):
						spawner.spawn_mission_wave(slot["pos"], slot["radius"] * 0.85, SECURE_WAVE_COUNT)
			if slot["progress"] >= float(SECURE_KILL_TARGET):
				done = true
				success = true
		MissionKind.COLLECT:
			if slot["progress"] >= float(slot["items_total"]):
				done = true
				success = true
		MissionKind.ESCORT_VAN:
			var pushers: int = _players_in_radius(_escort_current_pos(slot), ESCORT_PUSH_RADIUS)
			var speed: float = ESCORT_BASE_SPEED
			var pushed: bool = pushers > 0
			if pushed:
				speed *= min(ESCORT_MAX_SPEED_MULT, 1.0 + float(pushers - 1) * ESCORT_SPEED_PER_EXTRA_PLAYER)
				slot["progress"] = min(slot["distance"], slot["progress"] + speed * delta)
			else:
				slot["progress"] = max(0.0, slot["progress"] - speed * ESCORT_RETREAT_RATIO * delta)
			_sync_progress(slot, slot["progress"], slot["distance"])
			if slot["progress"] >= slot["distance"]:
				done = true
				success = true
		MissionKind.DEFEND_TREE:
			var tree: Node2D = slot.get("tree")
			if tree == null or not is_instance_valid(tree) or tree.is_dead:
				done = true
				success = false
			else:
				_sync_progress(slot, tree.health + tree.shield, tree.max_health + tree.max_shield)
				if slot["timer"] <= 0.0:
					done = true
					success = true
		MissionKind.KILL_YOUR_COPY:
			var copies: Array = slot.get("copies", [])
			var alive := 0
			for c in copies:
				if is_instance_valid(c) and not c.is_dead:
					alive += 1
			_sync_progress(slot, float(copies.size() - alive), float(copies.size()))
			if alive == 0:
				done = true
				success = true
		MissionKind.CLOSE_NESTS:
			var living: Array = _living_targets(slot)
			_sync_progress(slot, float(int(slot["target"]) - living.size()), float(slot["target"]))
			if living.is_empty():
				done = true
				success = true
			else:
				slot["wave_acc"] = float(slot.get("wave_acc", 0.0)) + delta
				if slot["wave_acc"] >= NEST_WAVE_INTERVAL:
					slot["wave_acc"] = 0.0
					for n: Node2D in living:
						if _players_in_radius(n.global_position, NEST_WAKE_RADIUS) > 0 and _spawn_wave(n.global_position, NEST_WAVE_RING, NEST_WAVE_COUNT) > 0:
							n.call("on_spawned_wave")
		MissionKind.BREAK_RITUAL:
			var crystals: Array = _living_targets(slot)
			_sync_progress(slot, float(int(slot["target"]) - crystals.size()), float(slot["target"]))
			if crystals.is_empty():
				done = true
				success = true
			elif _players_in_radius(slot["pos"], RITUAL_WAKE_RADIUS) > 0:
				slot["wave_acc"] = float(slot.get("wave_acc", 0.0)) + delta
				if slot["wave_acc"] >= RITUAL_WAVE_INTERVAL:
					slot["wave_acc"] = 0.0
					_spawn_wave(slot["pos"], RITUAL_WAVE_RING, RITUAL_WAVE_COUNT)
		MissionKind.TREASURE_RUNNER:
			var runners: Array = _living_targets(slot)
			if runners.is_empty():
				done = true
				success = true
			else:
				var r: Node = runners[0]
				_sync_progress(slot, 1.0 - float(r.get("health")) / maxf(float(r.get("max_health")), 1.0), 1.0)
		MissionKind.WANDERING_LIGHT:
			var lpos: Vector2 = VanScript.point_on_path(slot["route"], float(slot["progress"]))
			if _players_in_radius(lpos, LIGHT_RADIUS) > 0:
				slot["progress"] = minf(float(slot["distance"]), float(slot["progress"]) + LIGHT_SPEED * delta)
				slot["wave_acc"] = float(slot.get("wave_acc", 0.0)) + delta
				if slot["wave_acc"] >= LIGHT_WAVE_INTERVAL:
					slot["wave_acc"] = 0.0
					_spawn_wave(lpos, LIGHT_WAVE_RING, LIGHT_WAVE_COUNT)
			_sync_progress(slot, float(slot["progress"]), float(slot["distance"]))
			if float(slot["progress"]) >= float(slot["distance"]):
				done = true
				success = true
	if not done and slot["timer"] <= 0.0 and slot["kind"] != MissionKind.DEFEND_TREE:
		done = true
		success = false
	if done:
		_end_mission(slot_i, success)
		return
	_slots[slot_i] = slot


func _sync_progress(slot: Dictionary, value: float, target: float) -> void:
	if NetworkManager.should_throttle("wev_progress_%d" % int(slot["id"]), PROGRESS_SYNC_INTERVAL):
		return
	NetworkManager.broadcast_world_event_progress.rpc(slot["id"], value, target)


func _end_mission(slot_i: int, success: bool) -> void:
	var slot: Dictionary = _slots[slot_i]
	var reward_pos: Vector2 = slot.get("pos", Vector2.ZERO)
	var reward_radius: float = slot.get("radius", 99999.0)
	if success:
		var reward: int = CAPTURE_REWARD_GOLD
		match slot["kind"]:
			MissionKind.SECURE_AREA:
				reward = SECURE_REWARD_GOLD
			MissionKind.COLLECT:
				reward = COLLECT_REWARD_GOLD
				reward_radius = 999999.0
			MissionKind.ESCORT_VAN:
				reward = ESCORT_REWARD_GOLD
				reward_pos = slot.get("end_pos", reward_pos)
				reward_radius = ESCORT_PUSH_RADIUS * 2.0
			MissionKind.DEFEND_TREE:
				reward = TREE_REWARD_GOLD
			MissionKind.KILL_YOUR_COPY:
				reward = COPY_REWARD_GOLD
				reward_radius = 999999.0
			MissionKind.CLOSE_NESTS:
				reward = NEST_REWARD_GOLD
				reward_radius = NEST_RING_MAX + NEST_WAKE_RADIUS
			MissionKind.BREAK_RITUAL:
				reward = RITUAL_REWARD_GOLD
				reward_radius = RITUAL_WAKE_RADIUS
			MissionKind.TREASURE_RUNNER:
				reward = RUNNER_REWARD_GOLD
				reward_radius = 999999.0
			MissionKind.WANDERING_LIGHT:
				reward = LIGHT_REWARD_GOLD
				reward_pos = slot.get("end_pos", reward_pos)
				reward_radius = LIGHT_DARK_OUTER
		_grant_reward_to_zone_players(reward_pos, reward_radius, reward)
		_grant_shards_to_all_players()
	if slot["kind"] == MissionKind.BREAK_RITUAL and not success:
		var spawner: Node = get_tree().current_scene.get_node_or_null("EnemySpawner")
		if spawner and spawner.has_method("spawn_mission_elite"):
			spawner.call("spawn_mission_elite", slot["pos"])
		_spawn_wave(slot["pos"], RITUAL_WAVE_RING, RITUAL_FAIL_WAVE)
	_clear_mission_nodes(slot)
	NetworkManager.broadcast_world_event_completed.rpc(slot["id"], MISSION_KIND_NAMES[slot["kind"]], success)
	_slots[slot_i] = {"state": "cooldown", "timer": _rng.randf_range(COOLDOWN_MIN, COOLDOWN_MAX)}


func _clear_mission_nodes(slot: Dictionary) -> void:
	match slot["kind"]:
		MissionKind.DEFEND_TREE:
			GameManager.defend_tree_active = false
			GameManager.defend_tree_ref = null
			var tree: Variant = slot.get("tree")
			if is_instance_valid(tree):
				(tree as Node).queue_free()
		MissionKind.KILL_YOUR_COPY:
			for c in slot.get("copies", []):
				if is_instance_valid(c):
					c.queue_free()
	for t: Variant in slot.get("targets", []):
		if is_instance_valid(t) and (t as Node).get("is_dead") != true:
			(t as Node).call("vanish")


func _on_enemy_died(death_pos: Vector2) -> void:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return
	for i in range(SLOT_COUNT):
		var slot: Dictionary = _slots[i]
		if slot.get("state") != "active" or slot.get("kind") != MissionKind.SECURE_AREA:
			continue
		if death_pos.distance_to(slot["pos"]) > slot["radius"]:
			continue
		slot["progress"] = min(float(SECURE_KILL_TARGET), slot["progress"] + 1.0)
		_slots[i] = slot
		NetworkManager.broadcast_world_event_progress.rpc(slot["id"], slot["progress"], float(SECURE_KILL_TARGET))


func _on_item_collected(mission_id: int, item_index: int) -> void:
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		return
	for i in range(SLOT_COUNT):
		var slot: Dictionary = _slots[i]
		if slot.get("state") != "active" or slot.get("kind") != MissionKind.COLLECT or slot.get("id") != mission_id:
			continue
		var collected: Dictionary = slot.get("collected_set", {})
		if collected.has(item_index):
			return
		collected[item_index] = true
		slot["collected_set"] = collected
		slot["progress"] = float(collected.size())
		_slots[i] = slot
		NetworkManager.broadcast_world_event_progress.rpc(slot["id"], slot["progress"], float(slot["items_total"]))
		return


func _players_in_radius(pos: Vector2, radius: float) -> int:
	var n := 0
	for group_name in ["player", "remote_players"]:
		for p: Node in get_tree().get_nodes_in_group(group_name):
			if is_instance_valid(p) and p.get("is_dead") != true and p.get("in_limbo") != true and not _is_hadime_ghost(p) \
					and (p as Node2D).global_position.distance_to(pos) <= radius:
				n += 1
	return n


func _is_hadime_ghost(p: Node) -> bool:
	return p.has_method("is_hadime_ghost") and bool(p.call("is_hadime_ghost"))


func _grant_reward_to_zone_players(pos: Vector2, radius: float, gold: int) -> void:
	var any_player: Node = get_tree().get_first_node_in_group("player")
	for group_name in ["player", "remote_players"]:
		for p: Node in get_tree().get_nodes_in_group(group_name):
			if not is_instance_valid(p) or (p as Node2D).global_position.distance_to(pos) > radius or _is_hadime_ghost(p):
				continue
			var peer_id: int = int(p.get("peer_id")) if "peer_id" in p else 0
			if p == any_player or peer_id == 0 or peer_id == multiplayer.get_unique_id():
				GoldRewardFx.hold(get_tree(), gold, &"mission", pos)
			else:
				NetworkManager.grant_reward_gold.rpc_id(peer_id, gold, pos, "mission")


const MISSION_SHARD_REWARD := 5


func _grant_shards_to_all_players() -> void:
	if NetworkManager.is_multiplayer_active:
		if NetworkManager.is_host:
			NetworkManager.host_award_weapon_shards(MISSION_SHARD_REWARD)
		return
	GameManager.add_weapon_shards(MISSION_SHARD_REWARD)
	NetworkManager.show_weapon_shard_text(MISSION_SHARD_REWARD)


func _grant_chest_to_all_players() -> void:
	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	for p: Dictionary in NetworkManager.get_reward_participants():
		var peer_id: int = int(p["peer_id"])
		if not NetworkManager.is_multiplayer_active or peer_id == local_id:
			GameManager.add_pending_elite_chest()
			var node: Node = p["node"]
			var ft_scene: PackedScene = load("res://scenes/floating_text.tscn") as PackedScene
			if ft_scene and is_instance_valid(node) and node is Node2D:
				var ft: Node = ft_scene.instantiate()
				get_tree().current_scene.add_child(ft)
				ft.global_position = (node as Node2D).global_position + Vector2(-14, -52)
				if ft.has_method("setup"):
					ft.setup("+1 Elit Sandık (görev)", Color(0.85, 0.6, 1.0))
		else:
			NetworkManager.open_elite_chest_for_peer.rpc_id(peer_id)


func _player_count() -> int:
	return 1 + get_tree().get_nodes_in_group("remote_players").size()


func _pick_mission_position(kind: int) -> Vector2:
	var c: float = float(SPAWN_CLEARANCE.get(kind, 48.0))
	if MissionSpotsScript.active() and DUNGEON_ROOMY_KINDS.has(kind):
		var p: Vector2 = _random_map_position(maxf(c, DUNGEON_ROOMY_CLEARANCE))
		if p != Vector2.ZERO:
			return p
	return _random_map_position(c)


func _random_map_position(clearance: float = 48.0) -> Vector2:
	if MissionSpotsScript.active():
		return MissionSpotsScript.pick(_rng, clearance)
	var rect: Rect2 = GameManager.get_map_world_rect()
	if rect.size == Vector2.ZERO:
		return Vector2.ZERO
	var margin := 200.0
	for _attempt in range(80):
		var pos := Vector2(
			_rng.randf_range(rect.position.x + margin, rect.position.x + rect.size.x - margin),
			_rng.randf_range(rect.position.y + margin, rect.position.y + rect.size.y - margin))
		if GameManager.is_spawn_blocked_by_early_corner(pos):
			continue
		if GameManager.merchant_zone_active and GameManager.is_position_in_merchant_zone(pos):
			continue
		if not _is_area_clear(pos, clearance):
			continue
		return pos
	return Vector2.ZERO


func _is_area_clear(pos: Vector2, clearance: float) -> bool:
	if MissionSpotsScript.active():
		return MissionSpotsScript.is_area_open(pos, clearance)
	if GameManager.is_position_blocked_by_terrain(pos):
		return false
	var steps: int = int(ceil(clearance / CLEARANCE_SAMPLE_STEP))
	for ix in range(-steps, steps + 1):
		for iy in range(-steps, steps + 1):
			var off := Vector2(ix, iy) * CLEARANCE_SAMPLE_STEP
			if off.length() > clearance:
				continue
			if GameManager.is_position_blocked_by_terrain(pos + off):
				return false
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state if (is_inside_tree() and Engine.is_in_physics_frame()) else null
	if space != null and clearance > 0.0:
		var circle := CircleShape2D.new()
		circle.radius = clearance
		var params := PhysicsShapeQueryParameters2D.new()
		params.shape = circle
		params.transform = Transform2D(0.0, pos)
		params.collide_with_areas = false
		params.collide_with_bodies = true
		for hit: Dictionary in space.intersect_shape(params, 16):
			if hit.get("collider") is StaticBody2D:
				return false
	return true


func _is_path_clear(a: Vector2, b: Vector2, clearance: float) -> bool:
	var length: float = a.distance_to(b)
	var n: int = maxi(1, int(ceil(length / CLEARANCE_SAMPLE_STEP)))
	var dir: Vector2 = (b - a) / maxf(length, 0.001)
	var side: Vector2 = dir.orthogonal()
	for i in range(n + 1):
		var p: Vector2 = a.lerp(b, float(i) / float(n))
		for k in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			if _point_blocked(p + side * clearance * k):
				return false
	return _is_area_clear(b, clearance)


func _point_blocked(p: Vector2) -> bool:
	if MissionSpotsScript.active():
		return not MissionSpotsScript.is_reachable_world(p)
	return GameManager.is_position_blocked_by_terrain(p)


const COLLECT_MIN_SPACING := 160.0

func _map_scatter_positions(count: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var spacing: float = COLLECT_MIN_SPACING
	var tries := 0
	while out.size() < count and tries < count * 80:
		tries += 1
		if tries % (count * 10) == 0:
			spacing *= 0.5
		var pos: Vector2 = _random_map_position(COLLECT_ITEM_CLEARANCE)
		if pos == Vector2.ZERO:
			continue
		var ok := true
		for q in out:
			if q.distance_to(pos) < spacing:
				ok = false
				break
		if ok:
			out.append(pos)
	return out


func _scatter_positions(center: Vector2, radius: float, count: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var tries := 0
	while out.size() < count and tries < count * 12:
		tries += 1
		var ang: float = _rng.randf() * TAU
		var dist: float = sqrt(_rng.randf()) * radius
		var pos: Vector2 = center + Vector2(cos(ang), sin(ang)) * dist
		if not _is_area_clear(pos, COLLECT_ITEM_CLEARANCE):
			continue
		out.append(pos)
	return out


const ESCORT_ROUTE_ATTEMPTS := 20
const ESCORT_ROUTE_WIDE_CLEARANCE := 12.0

func _escort_route(start_pos: Vector2, min_dist: float = ESCORT_MIN_DISTANCE, max_dist: float = ESCORT_MAX_DISTANCE) -> PackedVector2Array:
	if MissionSpotsScript.active():
		for k: float in [1.0, 0.7, 0.45, 0.15]:
			var droute: PackedVector2Array = MissionSpotsScript.route_from(_rng, start_pos, min_dist * k, max_dist)
			if droute.size() >= 2:
				return droute
	var clearance: float = float(SPAWN_CLEARANCE[MissionKind.ESCORT_VAN])
	for min_len: float in [min_dist, min_dist * 0.7, min_dist * 0.45]:
		var narrow_route := PackedVector2Array()
		for _attempt in range(ESCORT_ROUTE_ATTEMPTS):
			var end_pos: Vector2 = _random_map_position(clearance)
			if end_pos == Vector2.ZERO:
				continue
			var straight: float = start_pos.distance_to(end_pos)
			if straight < min_len * 0.85 or straight > max_dist:
				continue
			var route := PackedVector2Array([start_pos])
			if EnemyPathingScript.line_blocked(start_pos, end_pos):
				var waypoints: PackedVector2Array = EnemyPathingScript.find_path(start_pos, end_pos)
				if waypoints.is_empty():
					continue
				route.append_array(waypoints)
			else:
				route.append(end_pos)
			var length: float = VanScript.path_length(route)
			if length < min_len or length > max_dist * 1.2:
				continue
			if length > start_pos.distance_to(route[route.size() - 1]) * ESCORT_MAX_DETOUR:
				continue
			if _route_clear(route, ESCORT_ROUTE_WIDE_CLEARANCE):
				return route
			if narrow_route.is_empty() and _route_clear(route, 0.0):
				narrow_route = route
		if not narrow_route.is_empty():
			return narrow_route
	return PackedVector2Array([start_pos, _escort_end_position(start_pos)])


func _route_clear(route: PackedVector2Array, clearance: float) -> bool:
	for i in range(route.size() - 1):
		if not _is_path_clear(route[i], route[i + 1], clearance):
			return false
	return true


func _escort_end_position(start_pos: Vector2) -> Vector2:
	var rect: Rect2 = GameManager.get_map_world_rect()
	for min_dist: float in [500.0, 300.0, 150.0]:
		for _attempt in range(16):
			var ang: float = _rng.randf() * TAU
			var dist: float = _rng.randf_range(min_dist, 900.0)
			var pos: Vector2 = start_pos + Vector2(cos(ang), sin(ang)) * dist
			if rect.size != Vector2.ZERO and not rect.grow(-150.0).has_point(pos):
				continue
			if not _is_path_clear(start_pos, pos, float(SPAWN_CLEARANCE[MissionKind.ESCORT_VAN])):
				continue
			return pos
	return start_pos + Vector2(500.0, 0.0)


func _escort_current_pos(slot: Dictionary) -> Vector2:
	return VanScript.point_on_path(slot["route"], float(slot["progress"]))


func _copy_weapon_keys_of(p: Node) -> Array:
	var keys: Array = []
	if p.is_in_group("player"):
		for entry in GameManager.owned_weapons:
			keys.append(str(entry.get("key", "")))
	elif "_weapon_keys" in p:
		for k in p.get("_weapon_keys"):
			keys.append(str(k))
	return keys


const COPY_TEAM_RADIUS := 70.0


func _spawn_copies(mission_id: int) -> Dictionary:
	var copies: Array = []
	var meta: Array = []
	var idx := 0
	var sources: Array = []
	for group_name in ["player", "remote_players"]:
		for p: Node in get_tree().get_nodes_in_group(group_name):
			if is_instance_valid(p) and p.get("is_dead") != true and not _is_hadime_ghost(p):
				sources.append(p)
	var center: Vector2 = _random_map_position(float(SPAWN_CLEARANCE[MissionKind.KILL_YOUR_COPY]))
	if center == Vector2.ZERO:
		return {"nodes": copies, "meta": meta}
	for i in sources.size():
		var p: Node = sources[i]
		var pos: Vector2 = center
		if sources.size() > 1:
			var spot: Vector2 = center + Vector2.RIGHT.rotated(TAU * float(i) / float(sources.size())) * COPY_TEAM_RADIUS
			if not GameManager.is_position_blocked_by_walls(spot):
				pos = spot
		var char_id: int = int(p.get("char_id")) if "char_id" in p else int(GameManager.selected_char_id)
		var spd: float = float(p.call("get_base_move_speed")) if p.has_method("get_base_move_speed") else Characters.BASE_MOVE_SPEED
		var maxhp_v: Variant = p.get("max_health")
		var maxhp: float = float(maxhp_v) if maxhp_v != null else 100.0
		var maxsh_v: Variant = p.get("item_shield_max")
		var maxsh: float = float(maxsh_v) if maxsh_v != null else 0.0
		var dmg_v: Variant = p.get("damage_bonus")
		var dmg: float = float(dmg_v) if dmg_v != null else COPY_BASE_DAMAGE
		var copy: CharacterBody2D = CopyScript.new()
		get_tree().current_scene.add_child(copy)
		copy.global_position = pos
		copy.setup(mission_id, idx, char_id, maxhp, maxsh, spd, dmg, true)
		copy.set("source_player", p)
		var weapon_keys: Array = _copy_weapon_keys_of(p)
		copy.set_weapon_keys(weapon_keys)
		copies.append(copy)
		meta.append({"char_id": char_id, "pos": pos, "weapons": weapon_keys, "max_hp": maxhp, "max_shield": maxsh})
		idx += 1
	return {"nodes": copies, "meta": meta}


func _place_ring(center: Vector2, count: int, r_min: float, r_max: float, clearance: float, min_spacing: float) -> PackedVector2Array:
	if MissionSpotsScript.active():
		var reject := func(p: Vector2) -> bool: return HideBrushScript.contains(get_tree(), p)
		var ds: PackedVector2Array = MissionSpotsScript.spots_around(_rng, center, count, r_min, r_max, clearance, min_spacing, reject)
		if ds.size() < count:
			ds = MissionSpotsScript.spots_around(_rng, center, count, r_min * 0.5, r_max, clearance, min_spacing * 0.6, reject)
		return ds
	var out := PackedVector2Array()
	var base_ang: float = _rng.randf() * TAU
	for i in range(count):
		for attempt in range(28):
			var loose: bool = attempt >= 14
			var ang: float = base_ang + TAU * float(i) / float(count) + _rng.randf_range(-0.45, 0.45) * (2.6 if loose else 1.0)
			var dist: float = _rng.randf_range(r_min, r_max) * (_rng.randf_range(0.55, 1.0) if loose else 1.0)
			var p: Vector2 = center + Vector2.RIGHT.rotated(ang) * dist
			if not _is_area_clear(p, clearance):
				continue
			if GameManager.merchant_zone_active and GameManager.is_position_in_merchant_zone(p):
				continue
			if HideBrushScript.contains(get_tree(), p):
				continue
			if not _is_path_clear(center, p, 0.0):
				continue
			var spaced := true
			for q: Vector2 in out:
				if q.distance_to(p) < min_spacing * (0.6 if loose else 1.0):
					spaced = false
					break
			if spaced:
				out.append(p)
				break
	return out


func _spawn_targets(slot: Dictionary, script: GDScript, spots: PackedVector2Array, hp: float, sh: float) -> void:
	var nodes: Array = []
	var meta: Array = []
	for i in range(spots.size()):
		var t: Node2D = script.new()
		get_tree().current_scene.add_child(t)
		t.global_position = spots[i]
		t.call("setup", int(slot["id"]), i, hp, sh, true)
		nodes.append(t)
		meta.append({"pos": spots[i], "hp": hp, "sh": sh})
	slot["targets"] = nodes
	slot["targets_meta"] = meta


func _living_targets(slot: Dictionary) -> Array:
	var out: Array = []
	for t: Variant in slot.get("targets", []):
		if is_instance_valid(t) and (t as Node).get("is_dead") != true:
			out.append(t)
	return out


func _refresh_targets_extra(slot: Dictionary) -> void:
	if not slot.has("targets"):
		return
	var meta: Array = (slot.get("targets_meta", []) as Array).duplicate(true)
	var nodes: Array = slot["targets"]
	for i in range(mini(meta.size(), nodes.size())):
		var t: Variant = nodes[i]
		var alive: bool = is_instance_valid(t) and (t as Node).get("is_dead") != true
		meta[i]["dead"] = not alive
		if alive:
			meta[i]["pos"] = (t as Node2D).global_position
			meta[i]["hp_ratio"] = float((t as Node).get("health")) / maxf(float((t as Node).get("max_health")), 1.0)
	var extra: Dictionary = slot.get("extra", {})
	extra["targets"] = meta
	slot["extra"] = extra


func _average_base_speed() -> float:
	var sum: float = 0.0
	var n: int = 0
	for group_name in ["player", "remote_players"]:
		for p: Node in get_tree().get_nodes_in_group(group_name):
			if is_instance_valid(p) and p.get("is_dead") != true and p.has_method("get_base_move_speed"):
				sum += float(p.call("get_base_move_speed"))
				n += 1
	return sum / float(n) if n > 0 else Characters.BASE_MOVE_SPEED


func _spawn_wave(center: Vector2, ring: float, count: int) -> int:
	var spawner: Node = get_tree().current_scene.get_node_or_null("EnemySpawner")
	if spawner and spawner.has_method("spawn_mission_wave"):
		return int(spawner.call("spawn_mission_wave", center, ring, count))
	return 0
