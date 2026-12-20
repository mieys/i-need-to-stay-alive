extends Node


const ChampionScript := preload("res://scripts/kale_sampiyon.gd")
const AllyTowerScript := preload("res://scripts/ally_tower.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const Loc := preload("res://scripts/localization.gd")

const GROUP := &"koridor_savasi"
const FIRST_SPAWN := 20.0
const SYNC_SECONDS := 1.0
const OBJECTIVE_EVERY := Vector2(70.0, 110.0)
const OBJECTIVE_SECONDS := 40.0
const RUNE_POWER := 0.08
const RUNE_POWER_GREAT := 0.16
const RUNE_POWER_CAP := 0.64
const PHASE_VICTORY := 1
const NOTICE_DOWN := "down"
const NOTICE_RUNE := "rune"
const NOTICE_TOWER := "tower"

static var pending: Dictionary = {}

var slots: Array[Dictionary] = []
var tier: int = 1
var rune_power: float = 0.0
var _sync: float = 0.0
var _objective: float = OBJECTIVE_EVERY.x
var _towers_down: int = 0


static func spawn_for_map(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null or get_mgr(tree) != null:
		return null
	if not MapProfilesScript.castle_mode() or MapProfilesScript.creature_lanes().is_empty():
		return null
	var m: Node = (load("res://scripts/koridor_savasi.gd") as GDScript).new()
	m.name = "KoridorSavasi"
	tree.current_scene.add_child(m)
	if not pending.is_empty():
		m.call("apply_state", pending)
		pending = {}
	return m


static func get_mgr(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(GROUP) if tree != null else null


static func is_authority() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


static func split_lanes(solo: int, pair_lane: int) -> Array[int]:
	var out: Array[int] = []
	for i in ChampionScript.IDS.size():
		out.append(1 - pair_lane if i == solo else pair_lane)
	return out


func _enter_tree() -> void:
	add_to_group(GROUP)


func _init() -> void:
	var lanes: Array[int] = split_lanes(randi() % ChampionScript.IDS.size(), randi() % 2)
	for i in ChampionScript.IDS.size():
		slots.append({"node": null, "left": FIRST_SPAWN, "lane": lanes[i]})


func champion(i: int) -> Node2D:
	var n: Variant = slots[i]["node"]
	if n == null or not is_instance_valid(n) or (n as Node).get("is_dead") == true or (n as Node).is_queued_for_deletion():
		return null
	return n as Node2D


func _physics_process(delta: float) -> void:
	if GameManager.is_game_over or not is_authority():
		return
	step(delta)


func step(delta: float) -> void:
	var spawner: Node = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner != null and int(spawner.call("get_run_phase")) == PHASE_VICTORY:
		_dismiss_all()
		return
	var now_tier: int = int(spawner.call("_current_tier")) if spawner != null else 1
	var changed: bool = false
	if now_tier != tier:
		_set_tier(now_tier)
		changed = true
	for i in slots.size():
		if champion(i) != null:
			continue
		slots[i]["left"] = float(slots[i]["left"]) - delta
		if float(slots[i]["left"]) <= 0.0:
			_spawn(i, ChampionScript.home_point() + Vector2(0.0, -34.0 + 34.0 * float(i)))
			changed = true
	_tick_objective(delta)
	var down: int = _count_towers_down()
	if down != _towers_down:
		if down > _towers_down:
			_notice(NOTICE_TOWER, 0, down)
		_towers_down = down
		changed = true
	_sync -= delta
	if changed or _sync <= 0.0:
		_sync = SYNC_SECONDS
		_send_state()


func _player_count() -> int:
	var n: int = get_tree().get_nodes_in_group("player").size() + get_tree().get_nodes_in_group("remote_players").size()
	return maxi(n, 1)


func _spawn(i: int, at: Vector2) -> Node2D:
	var node: Node2D = ChampionScript.new()
	node.set("champion_id", ChampionScript.IDS[i])
	node.name = "Sampiyon_%d" % i
	get_tree().current_scene.add_child(node, true)
	node.global_position = at
	node.call("setup_champion", i, tier, _player_count(), is_authority(), rune_power)
	node.set("lane", int(slots[i]["lane"]))
	slots[i]["node"] = node
	slots[i]["left"] = 0.0
	return node


func _set_tier(value: int) -> void:
	tier = maxi(value, 1)
	var lanes: Array[int] = split_lanes(randi() % ChampionScript.IDS.size(), randi() % 2)
	for i in slots.size():
		slots[i]["lane"] = lanes[i]
		var c: Node2D = champion(i)
		if c != null:
			c.set("lane", lanes[i])
			c.call("set_power", tier, rune_power)


func champion_died(i: int) -> void:
	if i < 0 or i >= slots.size():
		return
	slots[i]["node"] = null
	slots[i]["left"] = ChampionScript.respawn_seconds(tier)
	_notice(NOTICE_DOWN, i, int(ChampionScript.respawn_seconds(tier)))
	_sync = 0.0


func champions_took_rune(great: bool) -> void:
	rune_power = minf(rune_power + (RUNE_POWER_GREAT if great else RUNE_POWER), RUNE_POWER_CAP)
	for i in slots.size():
		var c: Node2D = champion(i)
		if c != null:
			c.call("set_power", tier, rune_power)
			c.set("objective_left", 0.0)
	_notice(NOTICE_RUNE, 0, 1 if great else 0)
	_sync = 0.0


func _tick_objective(delta: float) -> void:
	_objective -= delta
	if _objective > 0.0:
		return
	_objective = randf_range(OBJECTIVE_EVERY.x, OBJECTIVE_EVERY.y)
	send_to_rune()


func send_to_rune() -> bool:
	var runes: Node = get_tree().get_first_node_in_group(&"rune_pads_mgr")
	if runes == null:
		return false
	var free: Array = (runes.get("pads") as Array).filter(func(p: Dictionary) -> bool: return float(p["rest"]) <= 0.0)
	var alive: Array = []
	for i in slots.size():
		var c: Node2D = champion(i)
		if c != null and str(c.get("state")) != "retreat":
			alive.append(c)
	if free.is_empty() or alive.is_empty():
		return false
	var pick: Node2D = alive[randi() % alive.size()]
	var best: Dictionary = free[0]
	for p: Dictionary in free:
		if pick.global_position.distance_to(p["pos"]) < pick.global_position.distance_to(best["pos"]):
			best = p
	for c: Node2D in alive:
		if int(c.get("lane")) != int(pick.get("lane")):
			continue
		c.set("objective", best["pos"] + Vector2(randf_range(-24.0, 24.0), -12.0))
		c.set("objective_left", OBJECTIVE_SECONDS)
	return true


func _count_towers_down() -> int:
	var n: int = 0
	for t: Node in get_tree().get_nodes_in_group(AllyTowerScript.GROUP):
		if t.get("is_dead") == true:
			n += 1
	return n


func _dismiss_all() -> void:
	var changed: bool = false
	for i in slots.size():
		var c: Node2D = champion(i)
		if c != null:
			c.call("vanish")
			changed = true
		slots[i]["node"] = null
		slots[i]["left"] = minf(maxf(float(slots[i]["left"]), 0.1), FIRST_SPAWN) if not changed else FIRST_SPAWN
	if changed:
		_send_state()


func take_host_role() -> void:
	for i in slots.size():
		var c: Node2D = champion(i)
		if c != null:
			c.call("take_host_role")
	_towers_down = _count_towers_down()


func state() -> Dictionary:
	var list: Array = []
	for i in slots.size():
		var c: Node2D = champion(i)
		if c == null:
			list.append([false, int(slots[i]["lane"]), float(slots[i]["left"])])
		else:
			list.append([true, int(slots[i]["lane"]), 0.0, c.global_position, float(c.get("max_health")), float(c.get("health")), float(c.get("shield"))])
	var towers: Array = []
	for t: Node in get_tree().get_nodes_in_group(AllyTowerScript.GROUP):
		towers.append([int(t.get("index")), float(t.get("health")), int(t.get("level"))])
	return {"tier": tier, "rune": rune_power, "champions": list, "towers": towers}


func apply_state(data: Dictionary) -> void:
	tier = maxi(int(data.get("tier", 1)), 1)
	rune_power = clampf(float(data.get("rune", 0.0)), 0.0, RUNE_POWER_CAP)
	var list: Array = data.get("champions", [])
	for i in mini(list.size(), slots.size()):
		var row: Array = list[i]
		slots[i]["lane"] = int(row[1])
		var c: Node2D = champion(i)
		if not bool(row[0]):
			slots[i]["left"] = float(row[2])
			if c != null and not is_authority():
				c.call("vanish")
				slots[i]["node"] = null
			continue
		if c == null:
			c = _spawn(i, row[3])
			c.set("tier", tier)
			c.call("set_values", float(row[4]), float(row[5]), float(row[6]))
		else:
			c.set("tier", tier)
			c.set("lane", int(row[1]))
			c.call("set_values", float(row[4]), float(row[5]), float(row[6]))
	for row: Array in data.get("towers", []):
		for t: Node in get_tree().get_nodes_in_group(AllyTowerScript.GROUP):
			if int(t.get("index")) == int(row[0]):
				t.call("set_level", int(row[2]))
				t.call("set_health_value", float(row[1]))


func _send_state() -> void:
	if not is_authority() or not NetworkManager.net_active(self):
		return
	var data: Dictionary = state()
	for t: int in NetworkManager.main_rpc_targets():
		NetworkManager._rpc_lane_war_state.rpc_id(t, data)


func send_state_to(peer_id: int) -> void:
	if is_authority() and NetworkManager.net_active(self):
		NetworkManager._rpc_lane_war_state.rpc_id(peer_id, state())


func play_anim(i: int, anim: String, duration: float, row: int) -> void:
	if i < 0 or i >= slots.size():
		return
	var c: Node2D = champion(i)
	if c != null:
		c.call("play_anim", anim, duration, row)


func _notice(kind: String, who: int, value: int) -> void:
	show_notice(kind, who, value)
	if NetworkManager.net_active(self):
		for t: int in NetworkManager.main_rpc_targets():
			NetworkManager._rpc_lane_war_notice.rpc_id(t, kind, who, value)


static func notice_text(kind: String, who: int, value: int) -> String:
	match kind:
		NOTICE_DOWN:
			var id: String = ChampionScript.IDS[clampi(who, 0, ChampionScript.IDS.size() - 1)]
			return Loc.t("%s düştü! %d sn sonra döner.") % [Loc.t(str(ChampionScript.NAMES[id])), value]
		NOTICE_RUNE:
			return Loc.t("Kardeşler bir rün ele geçirdi ve güçlendi!")
		NOTICE_TOWER:
			return Loc.t("Bir kulen yıkıldı!")
	return ""


func show_notice(kind: String, who: int, value: int) -> void:
	var scene: Node = get_tree().current_scene if is_inside_tree() else null
	if scene != null and scene.has_method("_show_banner_notice"):
		scene.call("_show_banner_notice", "ok" if kind == NOTICE_DOWN else "tier", notice_text(kind, who, value), "", 3.0)
