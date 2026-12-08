extends Node
class_name HouseSiege


signal collapsed_changed(is_collapsed: bool)
signal granny_hp_changed(hp: float, dead: bool)
signal attack_started

const MAX_HP := 300.0
const DRAIN_PER_SEC := 1.0
const GRACE_SECONDS := 10.0
const REGEN_PER_SEC := 0.125
const REOPEN_RATIO := 0.4
const COMBAT_RADIUS := 480.0
const COMBAT_CHECK_SECONDS := 1.0
const SYNC_SECONDS := 1.0
const GRANNY_MAX_HP := 100.0
const GRANNY_POS_SECONDS := 0.12
const BESIEGE_BASE := 6
const BESIEGE_PER_PLAYER := 2
const BESIEGE_TOPUP_SECONDS := 6.0
const BESIEGE_SPAWN_PER_TICK := 4
const BESIEGE_WAKE_RADIUS := 600.0
const BESIEGE_SPAWN_RING := Vector2(260.0, 420.0)
const BESIEGE_WALL_GAP := Vector2(10.0, 36.0)
const BESIEGE_GOAL_SPEED := 0.6
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")

const F_COLLAPSED := 1
const F_ATTACK := 2
const F_REGEN := 4

var hp: float = MAX_HP
var collapsed: bool = false
var under_attack: bool = false
var regenerating: bool = false
var granny_hp: float = GRANNY_MAX_HP
var granny_dead: bool = false

const SMITHY_INTERIOR_OFFSET: Vector2 = preload("res://scripts/weapon_shop.gd").INTERIOR_OFFSET
const SMITHY_INTERIOR_RADIUS: float = 3000.0

var _inside_time: Dictionary = {}
var _sync_acc: float = 0.0
var _combat_acc: float = 0.0
var _in_combat: bool = false
var test_combat: int = -1
var granny_net_pos: Vector2 = Vector2.INF
var house_rect: Rect2 = Rect2()
var _besiegers: Array[Node2D] = []
var _besiege_tick: float = 0.0
var _besiege_topup: float = 0.0
var _besieged_once: bool = false
var _besiege_fill_tries: int = 0
var _besiege_awake: bool = true
var _gpos_acc: float = 0.0


func _ready() -> void:
	name = "HouseSiege"
	if not NetworkManager.peer_needs_game_catchup.is_connected(_send_catchup):
		NetworkManager.peer_needs_game_catchup.connect(_send_catchup)


func ratio() -> float:
	return clampf(hp / MAX_HP, 0.0, 1.0)


func is_authority() -> bool:
	return not NetworkManager.is_multiplayer_active or NetworkManager.is_host


func _process(delta: float) -> void:
	if not is_authority():
		return
	_sync_granny_pos(delta)
	if GameManager.is_game_over or GameManager.invasion_pending:
		if under_attack or regenerating:
			under_attack = false
			regenerating = false
			_broadcast_state()
		_inside_time.clear()
		return
	var outside: Array = _living_players(false)
	step(delta, _living_players(true), outside)
	_tick_besiegers(delta, outside)


func step(delta: float, inside: Array, outside: Array) -> void:
	var live: Dictionary = {}
	var longest: float = 0.0
	for p: Node in inside:
		var id: int = p.get_instance_id()
		live[id] = true
		_inside_time[id] = float(_inside_time.get(id, 0.0)) + delta
		longest = maxf(longest, float(_inside_time[id]))
	for id in _inside_time.keys():
		if not live.has(id):
			_inside_time.erase(id)
	var was_attack: bool = under_attack
	var was_regen: bool = regenerating
	under_attack = not collapsed and longest >= GRACE_SECONDS
	regenerating = false
	if under_attack:
		hp = maxf(0.0, hp - DRAIN_PER_SEC * delta)
		if hp <= 0.0:
			_collapse_host()
			return
	elif inside.is_empty() and hp < MAX_HP:
		_combat_acc -= delta
		if _combat_acc <= 0.0:
			_combat_acc = COMBAT_CHECK_SECONDS
			_in_combat = _anyone_fighting(outside)
		if _in_combat:
			hp = minf(MAX_HP, hp + REGEN_PER_SEC * delta)
			regenerating = true
			if collapsed and hp >= MAX_HP * REOPEN_RATIO:
				_reopen_host()
				return
	if under_attack and not was_attack:
		attack_started.emit()
	_sync_acc += delta
	if was_attack != under_attack or was_regen != regenerating or _sync_acc >= SYNC_SECONDS:
		_broadcast_state()


func _living_players(want_inside: bool) -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	for p: Node2D in NpcActor.live_players(get_tree()):
		if p.get("is_downed") == true:
			continue
		if in_smithy(p):
			continue
		var inside: bool = bool(p.call("is_indoors_now")) if p.has_method("is_indoors_now") else p.get("is_indoors") == true
		if inside == want_inside:
			out.append(p)
	return out


static func in_smithy(p: Node) -> bool:
	return p is Node2D and (p as Node2D).global_position.distance_to(SMITHY_INTERIOR_OFFSET) < SMITHY_INTERIOR_RADIUS


static func in_house(p: Node) -> bool:
	if p == null or in_smithy(p):
		return false
	return bool(p.call("is_indoors_now")) if p.has_method("is_indoors_now") else p.get("is_indoors") == true


func _anyone_fighting(outside: Array) -> bool:
	if test_combat >= 0:
		return test_combat == 1
	if not is_inside_tree():
		return false
	for p: Node in outside:
		if not (p is Node2D):
			continue
		for e: Node in EnemyQueryScript.candidates(get_tree(), (p as Node2D).global_position, COMBAT_RADIUS):
			if is_instance_valid(e) and e.get("is_dead") != true:
				return true
	return false


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")


func _tick_besiegers(delta: float, outside: Array) -> void:
	if house_rect.size == Vector2.ZERO or not is_inside_tree():
		return
	_besiege_tick -= delta
	_besiege_topup -= delta
	if _besiege_tick > 0.0:
		return
	_besiege_tick = 0.5
	var alive: Array[Node2D] = []
	for e: Node2D in _besiegers:
		if is_instance_valid(e) and e.get("is_dead") != true and not e.is_queued_for_deletion():
			alive.append(e)
	_besiegers = alive
	var center: Vector2 = house_rect.get_center()
	var awake: bool = false
	for p: Node in outside:
		if p is Node2D and (p as Node2D).global_position.distance_to(center) <= BESIEGE_WAKE_RADIUS:
			awake = true
			break
	if (not _besieged_once or under_attack) and _besiege_topup <= 0.0:
		var want: int = BESIEGE_BASE + BESIEGE_PER_PLAYER * maxi(0, _player_count() - 1)
		var spawner: Node = get_tree().current_scene.get_node_or_null("EnemySpawner") if get_tree().current_scene != null else null
		if spawner != null and spawner.has_method("spawn_besieger"):
			var n: int = mini(want - _besiegers.size(), BESIEGE_SPAWN_PER_TICK)
			for i in n:
				var pos: Vector2 = besiege_spawn_point(center)
				if not pos.is_finite():
					continue
				var e: Node = spawner.call("spawn_besieger", pos)
				if e is Node2D:
					_besiegers.append(e)
			_besiege_fill_tries += 1
			_besieged_once = _besiegers.size() >= want or _besiege_fill_tries >= 6
			_besiege_topup = 0.5 if _besiegers.size() < want else BESIEGE_TOPUP_SECONDS
	var world: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if world == null:
		return
	for e: Node2D in _besiegers:
		var v: Variant = e.get("_ew_slot")
		var slot: int = int(v) if v != null else -1
		if slot < 0:
			continue
		var was_set: bool = e.has_meta("besiege_dormant")
		if awake:
			if not was_set or bool(e.get_meta("besiege_dormant")):
				world.call("set_goal", slot, 0.0, 0.0, 0.0)
				world.call("set_dormant", slot, false)
				e.set_meta("besiege_dormant", false)
			continue
		var t: float = float(e.get_meta("besiege_goal_t", 0.0)) - 0.5
		if not was_set or not bool(e.get_meta("besiege_dormant")) or t <= 0.0:
			world.call("set_dormant", slot, true)
			var g: Vector2 = wall_point()
			if g.is_finite():
				world.call("set_goal", slot, g.x, g.y, BESIEGE_GOAL_SPEED)
			e.set_meta("besiege_dormant", true)
			t = randf_range(3.0, 6.0)
		e.set_meta("besiege_goal_t", t)
	_besiege_awake = awake


func _player_count() -> int:
	return maxi(1, NetworkManager.lobby_players.size()) if NetworkManager.is_multiplayer_active else 1


func besiege_spawn_point(center: Vector2) -> Vector2:
	if preload("res://scripts/map_profiles.gd").creatures_from_outside():
		var spawner: Node = get_tree().current_scene.get_node_or_null("EnemySpawner") if get_tree().current_scene != null else null
		if spawner != null and spawner.has_method("outside_spawn_point"):
			return spawner.call("outside_spawn_point", center, BESIEGE_SPAWN_RING.x, BESIEGE_SPAWN_RING.y)
		return Vector2.INF
	for i in 16:
		var p: Vector2 = center + Vector2.from_angle(randf() * TAU) * randf_range(BESIEGE_SPAWN_RING.x, BESIEGE_SPAWN_RING.y)
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return Vector2.INF


func wall_point() -> Vector2:
	var r: Rect2 = house_rect
	for i in 16:
		var gap: float = randf_range(BESIEGE_WALL_GAP.x, BESIEGE_WALL_GAP.y)
		var side: int = randi() % 4
		var p: Vector2
		match side:
			0: p = Vector2(randf_range(r.position.x, r.end.x), r.position.y - gap)
			1: p = Vector2(randf_range(r.position.x, r.end.x), r.end.y + gap)
			2: p = Vector2(r.position.x - gap, randf_range(r.position.y, r.end.y))
			_: p = Vector2(r.end.x + gap, randf_range(r.position.y, r.end.y))
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return Vector2.INF


func besieger_count() -> int:
	return _besiegers.size()


func _collapse_host() -> void:
	hp = 0.0
	under_attack = false
	regenerating = false
	_inside_time.clear()
	_apply_collapsed(true)


func _reopen_host() -> void:
	under_attack = false
	_apply_collapsed(false)


func _flags() -> int:
	return (F_COLLAPSED if collapsed else 0) | (F_ATTACK if under_attack else 0) | (F_REGEN if regenerating else 0)


func _broadcast_state() -> void:
	_sync_acc = 0.0
	if not NetworkManager.is_multiplayer_active or not NetworkManager.is_host:
		return
	var f: int = _flags()
	for pid in NetworkManager.game_ready_peers():
		_rpc_state.rpc_id(int(pid), hp, f)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_state(new_hp: float, flags: int) -> void:
	if not NetworkManager._from_host():
		return
	apply_state(new_hp, flags)


func apply_state(new_hp: float, flags: int) -> void:
	hp = clampf(new_hp, 0.0, MAX_HP)
	var was_attack: bool = under_attack
	under_attack = (flags & F_ATTACK) != 0
	regenerating = (flags & F_REGEN) != 0
	if under_attack and not was_attack:
		attack_started.emit()
	var c: bool = (flags & F_COLLAPSED) != 0
	if c != collapsed:
		_apply_collapsed(c)


func _apply_collapsed(c: bool) -> void:
	if c == collapsed:
		return
	collapsed = c
	if c:
		hp = 0.0
	if is_authority():
		_broadcast_state()
	collapsed_changed.emit(c)


func granny_damage(amount: float) -> void:
	if not is_authority() or granny_dead or amount <= 0.0:
		return
	_set_granny(maxf(0.0, granny_hp - amount), granny_hp - amount <= 0.0)
	if NetworkManager.is_multiplayer_active:
		for pid in NetworkManager.game_ready_peers():
			_rpc_granny.rpc_id(int(pid), granny_hp, granny_dead)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_granny(new_hp: float, dead: bool) -> void:
	if not NetworkManager._from_host():
		return
	_set_granny(new_hp, dead)


func _set_granny(new_hp: float, dead: bool) -> void:
	if granny_dead:
		return
	granny_hp = clampf(new_hp, 0.0, GRANNY_MAX_HP)
	if dead:
		granny_dead = true
		granny_hp = 0.0
		GameManager.babaanne_dead = true
	granny_hp_changed.emit(granny_hp, granny_dead)


func _sync_granny_pos(delta: float) -> void:
	if not NetworkManager.is_multiplayer_active or not NetworkManager.is_host:
		return
	var g: Node2D = GameManager.babaanne_target
	if not is_instance_valid(g) or not g.has_method("feet_world"):
		return
	_gpos_acc += delta
	if _gpos_acc < GRANNY_POS_SECONDS:
		return
	_gpos_acc = 0.0
	var p: Vector2 = g.call("feet_world")
	for pid in NetworkManager.game_ready_peers():
		_rpc_granny_pos.rpc_id(int(pid), p)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_granny_pos(p: Vector2) -> void:
	if not NetworkManager._from_host():
		return
	granny_net_pos = p


func _send_catchup(peer_id: int) -> void:
	if not is_inside_tree() or not NetworkManager.is_host:
		return
	_rpc_state.rpc_id(peer_id, hp, _flags())
	_rpc_granny.rpc_id(peer_id, granny_hp, granny_dead)
