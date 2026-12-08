extends Node2D
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")

const EMERGE_FRAMES := preload("res://assets/fx/oakley/vine_emerge_frames.tres")
const FX_TEXEL := 1.212
const EMERGE_OFFSET := Vector2(0.0, -11.0 * FX_TEXEL)
const CASTER_FEET_OFFSET := Vector2(0.0, 30.0)
const NETWORK_STATE_THROTTLE := 0.2

const LAUNCH_DIST := 44.0
const LAUNCH_SPEED := 300.0
const LAUNCH_MIN_TIME := 0.1
const LAUNCH_MAX_TIME := 0.26
const LAUNCH_Z := 45
var _launch_from: Vector2 = Vector2.INF
var _launch_to: Vector2 = Vector2.ZERO
var _launch_t: float = 0.0
var _launch_dur: float = 0.0


static func launch_time(from: Vector2, to: Vector2) -> float:
	return clampf(from.distance_to(to) / LAUNCH_SPEED, LAUNCH_MIN_TIME, LAUNCH_MAX_TIME)


func set_launch(from: Vector2, to: Vector2) -> void:
	_launch_from = from
	_launch_to = to
	_launch_t = 0.0
	_launch_dur = launch_time(from, to)
	position = from
	_network_target_position = to


func is_launching() -> bool:
	return _launch_from != Vector2.INF

var network_instance_id: String = ""
var _is_network_visual: bool = false
var _network_target_position: Vector2 = Vector2.ZERO
var _network_target_point: Vector2 = Vector2.ZERO
var _network_has_target: bool = false

const SPEED := 110.0
const WANDER_SPEED := 55.0
const LIFETIME := 6.0
const HIT_RADIUS := 22.0
const ROOT_DURATION := 4.0
const BOSS_SLOW_PERCENT := 0.30
const DAMAGE_RATIO := 0.40
const RETARGET_SEARCH_RADIUS := 280.0
const TARGET_HIT_COOLDOWN := 1.5

var _damage_bonus: float = 0.0
var _damage_ratio: float = DAMAGE_RATIO
var _root_duration: float = ROOT_DURATION
var _boss_slow: float = BOSS_SLOW_PERCENT
var _vuln: float = 0.0
var _lifetime_remaining: float = LIFETIME
var _target: Node2D = null
var _visual: Node2D = null
var _recent_hits: Dictionary = {}
var _damaged: Dictionary = {}
var _wander_point: Vector2 = Vector2.ZERO
var _has_wander_point: bool = false


func setup(caster_damage_bonus: float, evo: Dictionary = {}, shared_damaged: Dictionary = {}) -> void:
	_damaged = shared_damaged
	_damage_bonus = caster_damage_bonus
	_damage_ratio = float(evo.get("damage_ratio", DAMAGE_RATIO))
	_root_duration = float(evo.get("root_duration", ROOT_DURATION))
	_boss_slow = float(evo.get("boss_slow", BOSS_SLOW_PERCENT))
	_vuln = float(evo.get("vuln", 0.0))


func _ready() -> void:
	z_index = 0
	if not _is_network_visual:
		add_to_group("oakley_vines")
	_visual = Node2D.new()
	_visual.set_script(preload("res://scripts/oakley_vine_visual.gd"))
	add_child(_visual)
	if _is_network_visual and _network_target_position == Vector2.ZERO:
		_network_target_position = position
	if is_launching():
		if (_launch_to - _launch_from).y > -8.0:
			z_index = LAUNCH_Z
	else:
		_spawn_ground_fx.call_deferred(EMERGE_FRAMES, &"burst", EMERGE_OFFSET)
	_pick_new_target()


func despawn() -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_visual) and _visual.has_method("shrink_head_away"):
		_visual.shrink_head_away()
	queue_free()


func _spawn_ground_fx(frames: SpriteFrames, anim: StringName, offset: Vector2) -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = frames
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.scale = Vector2.ONE * FX_TEXEL
	fx.z_index = 0
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position + offset
	fx.animation_finished.connect(fx.queue_free)
	fx.play(anim)


func mark_as_network_visual() -> void:
	_is_network_visual = true


func update_network_vine_state(pos: Vector2, target_pos: Vector2, has_target: bool) -> void:
	_network_target_position = pos
	_network_target_point = target_pos
	_network_has_target = has_target


func _process_launch(delta: float) -> bool:
	if not is_launching():
		return false
	_launch_t += delta
	var k: float = clampf(_launch_t / maxf(_launch_dur, 0.01), 0.0, 1.0)
	global_position = _launch_from.lerp(_launch_to, k)
	if k >= 1.0:
		_launch_from = Vector2.INF
		z_index = 0
		_spawn_ground_fx(EMERGE_FRAMES, &"burst", EMERGE_OFFSET)
	return true


func _process(delta: float) -> void:
	if _process_launch(delta):
		return
	if _is_network_visual:
		global_position = global_position.lerp(_network_target_position, min(1.0, delta * 12.0))
		_visual.points = PackedVector2Array([Vector2.ZERO, _network_target_point - global_position]) if _network_has_target else PackedVector2Array()
		return

	_lifetime_remaining -= delta
	if _lifetime_remaining <= 0.0:
		despawn()
		return

	for id in _recent_hits.keys():
		_recent_hits[id] -= delta
		if _recent_hits[id] <= 0.0:
			_recent_hits.erase(id)

	if not is_instance_valid(_target) or bool(_target.get("is_dead")):
		_pick_new_target()

	if is_instance_valid(_target):
		_has_wander_point = false
		var to_target: Vector2 = _target.global_position - global_position
		var dist: float = to_target.length()
		_visual.points = PackedVector2Array([Vector2.ZERO, to_target])
		if dist <= HIT_RADIUS:
			_on_hit()
			_broadcast_network_state()
			return
		global_position += (to_target / dist) * SPEED * delta
	else:
		_visual.points = PackedVector2Array()
		if not _has_wander_point or global_position.distance_to(_wander_point) < 12.0:
			_wander_point = global_position + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * randf_range(50.0, 120.0)
			_has_wander_point = true
		var to_wander: Vector2 = _wander_point - global_position
		if to_wander.length() > 1.0:
			global_position += to_wander.normalized() * WANDER_SPEED * delta
	_broadcast_network_state()


func _broadcast_network_state() -> void:
	if not NetworkManager.is_multiplayer_active or network_instance_id.is_empty():
		return
	if NetworkManager.should_throttle("oakleyvine_%s" % network_instance_id, NETWORK_STATE_THROTTLE):
		return
	var target_point: Vector2 = _target.global_position if is_instance_valid(_target) else global_position
	NetworkManager.broadcast_oakley_vine_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position, target_point, is_instance_valid(_target))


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
		if d < best_any_dist:
			best_any = e
			best_any_dist = d
		if not claimed.has(e.get_instance_id()) and d < best_dist:
			best = e
			best_dist = d
	_target = best if best != null else best_any


func _on_hit() -> void:
	if is_instance_valid(_target) and not bool(_target.get("is_dead")):
		if _target.has_method("take_damage") and not _damaged.has(_target.get_instance_id()):
			_damaged[_target.get_instance_id()] = true
			BalanceLogScript.tag(&"s:oakley_sarmasik")
			_target.call("take_damage", _damage_bonus * _damage_ratio)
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
