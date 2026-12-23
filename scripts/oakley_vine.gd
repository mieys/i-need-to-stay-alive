extends Node2D
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const CrowdGuardScript := preload("res://scripts/crowd_guard.gd")

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")

const EntangleScript := preload("res://scripts/fx_oakley_entangle.gd")
const VisualScript := preload("res://scripts/oakley_vine_visual.gd")
const NETWORK_STATE_THROTTLE := 0.12

var network_instance_id: String = ""
var _is_network_visual: bool = false
var _network_target_position: Vector2 = Vector2.ZERO

const SPEED := 110.0
const WANDER_SPEED := 55.0
const CYCLE := 6.0
const REACH := 340.0
const LEASH := 310.0
const RESPROUT_MIN := 40.0
const RESPROUT_DELAY := 0.12
const TOUCH_MIN := 8.0
const TOUCH_BODY_RATIO := 0.45
const NEAR_DIST := 34.0
const NEAR_GIVE_UP := 0.5
const TURN := 6.5
const TURN_NEAR := 20.0
const ROOT_DURATION := 2.0
const BOSS_SLOW_PERCENT := 0.30
const DAMAGE_RATIO := 0.35
const TICK_INTERVAL := 1.0
const RETARGET_SEARCH_RADIUS := 280.0
const TARGET_HIT_COOLDOWN := 1.5

var _damage_bonus: float = 0.0
var _damage_ratio: float = DAMAGE_RATIO
var _root_duration: float = ROOT_DURATION
var _boss_slow: float = BOSS_SLOW_PERCENT
var _vuln: float = 0.0
var _target: Node2D = null
var _visual: Node2D = null
var _recent_hits: Dictionary = {}
var _damaged: Dictionary = {}
var _bound: Dictionary = {}
var _owner_player: Node2D = null
var _channeled: bool = false
var _heading: float = 0.0
var _dist: float = 0.0
var _phase: float = 0.0
var _near_time: float = 0.0
var _delay: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _sprouts: int = 0
var _net_base: String = ""


func setup(caster_damage_bonus: float, evo: Dictionary = {}, shared_damaged: Dictionary = {}) -> void:
	_damaged = shared_damaged
	_damage_bonus = caster_damage_bonus
	_damage_ratio = float(evo.get("damage_ratio", DAMAGE_RATIO))
	_root_duration = float(evo.get("root_duration", ROOT_DURATION))
	_boss_slow = float(evo.get("boss_slow", BOSS_SLOW_PERCENT))
	_vuln = float(evo.get("vuln", 0.0))


func set_start(from: Vector2, toward: Vector2, delay: float, owner_player: Node2D = null) -> void:
	position = from
	_start = from
	_network_target_position = from
	_heading = (toward - from).angle()
	_delay = delay
	_owner_player = owner_player
	_channeled = owner_player != null


func _ready() -> void:
	z_index = 0
	_phase = randf() * TAU
	if not _is_network_visual:
		add_to_group("oakley_vines")
	_visual = VisualScript.new()
	add_child(_visual)
	if _is_network_visual and _network_target_position == Vector2.ZERO:
		_network_target_position = position
	if not _is_network_visual:
		_pick_new_target()


func despawn() -> void:
	if is_queued_for_deletion():
		return
	_release_visual()
	queue_free()


func _release_visual() -> void:
	if not is_instance_valid(_visual) or _visual.size() == 0 or not is_inside_tree() or get_tree().current_scene == null:
		return
	var v: Node2D = _visual
	_visual = null
	remove_child(v)
	v.z_index = z_index
	if has_meta(&"limbo_peer"):
		v.set_meta(&"limbo_peer", get_meta(&"limbo_peer"))
	get_tree().current_scene.add_child(v)
	v.global_position = global_position
	v.visible = visible
	v.retract()


func _resprout() -> void:
	_release_visual()
	if not is_instance_valid(_visual):
		_visual = VisualScript.new()
		add_child(_visual)
	global_position = _start
	_dist = 0.0
	_near_time = 0.0
	_delay = RESPROUT_DELAY
	_phase = randf() * TAU
	_pick_new_target()
	if is_instance_valid(_target):
		_heading = (_target.global_position - _start).angle() + randf_range(-0.5, 0.5)
	if network_instance_id.is_empty() or not NetworkManager.net_active(self):
		return
	var my_peer: int = multiplayer.get_unique_id()
	if _net_base.is_empty():
		_net_base = network_instance_id
	_sprouts += 1
	NetworkManager.broadcast_oakley_vine_despawn.rpc(my_peer, network_instance_id)
	network_instance_id = "%s_%d" % [_net_base, _sprouts]
	NetworkManager.broadcast_oakley_vine_spawn.rpc(my_peer, network_instance_id, _start, _start + Vector2.from_angle(_heading) * 40.0, RESPROUT_DELAY)


func mark_as_network_visual() -> void:
	_is_network_visual = true


func update_network_vine_state(pos: Vector2) -> void:
	_network_target_position = pos


func _process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	if _channeled and not (is_instance_valid(_owner_player) and bool(_owner_player.call("oakley_channeling"))):
		despawn()
		return
	if not _is_network_visual:
		_tick_bound(delta)
	if _delay > 0.0:
		_delay -= delta
		return
	if _visual.size() == 0:
		_visual.advance(global_position)
	if _is_network_visual:
		var gap: float = global_position.distance_to(_network_target_position)
		global_position = global_position.move_toward(_network_target_position, maxf(SPEED, gap * 6.0) * delta)
		_visual.advance(global_position)
		return

	for id in _recent_hits.keys():
		_recent_hits[id] -= delta
		if _recent_hits[id] <= 0.0:
			_recent_hits.erase(id)

	if not is_instance_valid(_target) or bool(_target.get("is_dead")):
		_pick_new_target()
	_crawl(delta)
	_visual.advance(global_position)
	_broadcast_network_state()


func _crawl(delta: float) -> void:
	var speed: float = WANDER_SPEED
	var turn: float = TURN
	var want: float = _heading + sin(_dist * 0.06 + _phase) * 0.5
	if is_instance_valid(_target):
		var to_target: Vector2 = _target.global_position + Vector2(0.0, EntangleScript.feet_y(_target) + 1.0) - global_position
		var dist: float = to_target.length()
		_near_time = _near_time + delta if dist < NEAR_DIST else 0.0
		if dist <= _touch_dist(_target) or _near_time > NEAR_GIVE_UP:
			_near_time = 0.0
			_on_hit()
			return
		if _channeled and (_dist >= REACH or (_dist > RESPROUT_MIN and _dist + dist > REACH)):
			_resprout()
			return
		speed = SPEED
		want = to_target.angle() + sin(_dist * 0.085 + _phase) * minf(0.7, maxf(0.0, dist - 20.0) / 90.0)
		if dist < NEAR_DIST:
			turn = TURN_NEAR
	else:
		_near_time = 0.0
		if _channeled and _dist >= REACH:
			return
		if is_instance_valid(_owner_player):
			var back: Vector2 = _owner_player.global_position - global_position
			if back.length() > LEASH * 0.6:
				want = back.angle()
	_heading += clampf(angle_difference(_heading, want), -turn * delta, turn * delta)
	global_position += Vector2.from_angle(_heading) * speed * delta
	_dist += speed * delta


static func _touch_dist(e: Node2D) -> float:
	var r: Variant = e.get("_body_radius")
	return maxf(TOUCH_MIN, (float(r) if r != null else 0.0) * TOUCH_BODY_RATIO)


func _broadcast_network_state() -> void:
	if not NetworkManager.net_active(self) or network_instance_id.is_empty():
		return
	if NetworkManager.should_throttle("oakleyvine_%s" % network_instance_id, NETWORK_STATE_THROTTLE):
		return
	NetworkManager.broadcast_oakley_vine_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position)


static func _already_bound(e: Node) -> bool:
	if e.get("is_rooted") == true:
		return true
	var fx: Variant = e.get("_entangle_fx")
	return fx != null and is_instance_valid(fx)


func _pick_new_target() -> void:
	var claimed: Dictionary = {}
	for other in get_tree().get_nodes_in_group("oakley_vines"):
		if other == self or not is_instance_valid(other):
			continue
		var other_target: Variant = other.get("_target")
		if other_target != null and is_instance_valid(other_target):
			claimed[(other_target as Node).get_instance_id()] = true
	var best: Node2D = null
	var best_dist: float = INF
	var best_any: Node2D = null
	var best_any_dist: float = INF
	for e in EnemyQueryScript.candidates(get_tree(), global_position, RETARGET_SEARCH_RADIUS + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if _recent_hits.has(e.get_instance_id()):
			continue
		if not VisionFogScript.can_target(e):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d > RETARGET_SEARCH_RADIUS:
			continue
		if is_instance_valid(_owner_player) and _owner_player.global_position.distance_to(e.global_position) > LEASH:
			continue
		if _already_bound(e):
			d += RETARGET_SEARCH_RADIUS
		if d < best_any_dist:
			best_any = e
			best_any_dist = d
		if not claimed.has(e.get_instance_id()) and d < best_dist:
			best = e
			best_dist = d
	_target = best if best != null else best_any


func _tick_bound(delta: float) -> void:
	if _bound.is_empty():
		return
	for id in _bound.keys():
		var entry: Dictionary = _bound[id]
		var e: Node2D = entry["e"] as Node2D
		if not is_instance_valid(e) or bool(e.get("is_dead")):
			_bound.erase(id)
			continue
		entry["left"] = float(entry["left"]) - delta
		entry["t"] = float(entry["t"]) - delta
		if float(entry["t"]) <= 0.0:
			entry["t"] = float(entry["t"]) + TICK_INTERVAL
			BalanceLogScript.tag(&"s:oakley_sarmasik")
			CrowdGuardScript.strike(e, _bound.size() > 1, _damage_bonus * _damage_ratio, false)
		if float(entry["left"]) <= 0.0:
			_bound.erase(id)


func _on_hit() -> void:
	if is_instance_valid(_target) and not bool(_target.get("is_dead")):
		if _target.has_method("take_damage") and not _damaged.has(_target.get_instance_id()):
			_damaged[_target.get_instance_id()] = true
			_bound[_target.get_instance_id()] = {"e": _target, "left": _root_duration, "t": TICK_INTERVAL}
		var is_boss: bool = bool(_target.get("is_boss"))
		if is_boss:
			if _target.has_method("apply_slow"):
				BalanceLogScript.on_cc("s:oakley_sarmasik", "slow", _target, _root_duration)
				_target.call("apply_slow", _boss_slow, _root_duration, true)
		else:
			if _target.has_method("apply_root"):
				BalanceLogScript.on_cc("s:oakley_sarmasik", "root", _target, _root_duration)
				_target.call("apply_root", _root_duration)
		if _vuln > 0.0 and _target.has_method("apply_element"):
			_target.call("apply_element", "vuln", {"pct": _vuln, "dur": _root_duration})
		_recent_hits[_target.get_instance_id()] = TARGET_HIT_COOLDOWN
	_target = null
