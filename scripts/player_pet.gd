extends CharacterBody2D
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")


signal died

var max_health: float = 50.0
var health: float = 50.0
var speed: float = 150.0

const BASE_DAMAGE := 12.0
const FOX_STAT_RATIO := 1.0
const FOX_MAX_TARGETS := 3
const FOX_SPLASH_RATIO := 0.5
const FOCUS_RADIUS := 240.0
const LEASH_RADIUS := 360.0
const RETARGET_INTERVAL := 0.25
const SORTIE_SECTOR_HALF_DEG := 55.0
const SORTIE_PICK_HALF_DEG := 45.0
const SORTIE_PICK_WINDOWS := 12
const SORTIE_ALWAYS_RADIUS := 45.0
const SORTIE_END_EMPTY := 1.0
const SORTIE_MAX := 9.0
const SORTIE_SAME_DIR_DEG := 60.0
const SORTIE_COOLDOWN := 1.0
const SORTIE_REGROUP_RADIUS := 120.0
const SORTIE_PICK_INTERVAL := 0.1
const MELEE_RANGE := 34.0
const ATTACK_REACH_SLACK := 10.0
const COMBAT_SPEED_MULT := 2.2
const CHASE_SLOW_ZONE := 90.0
const ATTACK_RADIUS := 60.0
const ATTACK_ARC_DEG := 180.0
const SlashFxScene := preload("res://scenes/fx_dog_bite.tscn")
const ATTACK_INTERVAL := 1.0
const HEEL_BEHIND := 54.0
const HEEL_SIDE := 30.0
const HEEL_IDLE_RADIUS := 20.0
const HEEL_RESUME_RADIUS := 64.0
const HEEL_GAIN := 4.5
const FOLLOW_SPEED_CAP_MULT := 1.6
const OWNER_MOVING_SPEED := 25.0
const HEADING_SMOOTH := 5.0
const ACCEL := 2600.0
const WARP_DISTANCE := 480.0
const STUCK_WARP_SECONDS := 1.5
const IDLE_SPEED_MIN := 12.0
const WALK_SPEED_MAX := 130.0
const NET_FOLLOW_GAIN := 6.0
const NET_SLIDE_MIN_SPEED := 24.0
const NET_SLIDE_RANGE := 28.0
const NET_FACING_MIN_SPEED := 50.0
const NET_ACCEL := 4000.0
const NET_SNAP_DISTANCE := 260.0
var _heading: Vector2 = Vector2.DOWN
var _heel_active: bool = false
const PetFollowScript := preload("res://scripts/pet_follow.gd")
var _follow = PetFollowScript.new()
var _retarget_cd: float = 0.0
var _sortie_active: bool = false
var _sortie_dir: Vector2 = Vector2.ZERO
var _sortie_t: float = 0.0
var _sortie_empty_t: float = 0.0
var _sortie_cooldown: float = 0.0
var _stuck_t: float = 0.0
var _stuck_sample_t: float = 0.0
var _stuck_ref: Vector2 = Vector2.ZERO
var _ignored_id: int = 0
var _ignored_until_ms: int = 0
var _bite_left: float = 0.0
var _anim_hold: float = 0.0
var _speed_smooth: float = 0.0
const ANIM_HOLD := 0.14
const SPEED_SMOOTH_RATE := 9.0
var _net_velocity: Vector2 = Vector2.ZERO
var _net_last_ms: int = 0
var _net_last_dir: Vector2 = Vector2.ZERO

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var facing: String = "down"
const RUN_SPEED_THRESHOLD := 170.0
const DEATH_ANIM_DURATION := 0.9

var owner_player: Node2D = null
var is_dead: bool = false
var _attack_timer: float = 0.0
var _speed_line_timer: float = 0.0
const FxSpeedLineScene := preload("res://scenes/fx_speed_line.tscn")
var _focus_target: Node2D = null

var _temp_regen_rate: float = 0.0
var _temp_regen_timer: float = 0.0
var _temp_regen_source: Node2D = null
var _temp_regen_range: float = 0.0

var network_instance_id: String = ""
var _is_network_visual: bool = false
var _network_target_position: Vector2 = Vector2.ZERO
var _network_state_received: bool = false
var _matthew_shield_form: bool = false
var _matthew_shield_owner: Node2D = null
const MATTHEW_SHIELD_ARRIVAL_DISTANCE := 18.0


const SHADOW_RADIUS := Vector2(10.5, 3.6)
const SHADOW_Y := 9.5


func _ready() -> void:
	GroundShadow.apply_to(get_node_or_null("Shadow") as Node2D, {"ground_shadow": SHADOW_RADIUS, "ground_shadow_y": SHADOW_Y})
	EntityScale.shrink(anim, get_node_or_null("CollisionShape2D"))
	_follow.comfort_radius = 46.0
	_follow.start_radius = 80.0
	collision_layer = 0
	collision_mask = 0
	if anim:
		anim.play("idle_" + facing)


func setup_from_player(player: Node) -> void:
	owner_player = player
	health = max_health
	if "speed" in player:
		speed = player.speed * 1.1


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_bite_left = maxf(0.0, _bite_left - delta)
	_anim_hold = maxf(0.0, _anim_hold - delta)
	_speed_smooth = lerpf(_speed_smooth, velocity.length(), minf(1.0, delta * SPEED_SMOOTH_RATE))
	if _matthew_shield_form:
		_process_matthew_shield_form(delta)
		return
	if _is_network_visual:
		_process_network_visual(delta)
		return
	if _dash_strike_active:
		return
	_update_focus_target(delta)
	_process_movement(delta)
	_process_attack(delta)
	_process_temp_regen(delta)
	_update_animation()
	_broadcast_network_state()

	if owner_player and is_instance_valid(owner_player) and owner_player.has_method("is_skill2_active") and owner_player.has_method("get_skill2_id"):
		if owner_player.is_skill2_active() and owner_player.get_skill2_id() == 21 and velocity.length() > 20.0:
			_speed_line_timer -= delta
			if _speed_line_timer <= 0.0:
				_speed_line_timer = 0.05
				_spawn_speed_line(velocity)


func begin_matthew_shield_form(owner: Node2D) -> void:
	_stop_dash()
	_matthew_shield_form = true
	_matthew_shield_owner = owner
	_focus_target = null
	_sortie_active = false
	_in_melee_stance = false
	_set_body_visible(true)


func _block_movement_into_terrain() -> void:
	if velocity.length() < 0.1:
		return
	var probe_dist: float = 10.0
	if velocity.x != 0.0:
		var probe_x: Vector2 = global_position + Vector2(sign(velocity.x) * probe_dist, 0.0)
		if GameManager.is_position_blocked_by_terrain(probe_x):
			velocity.x = 0.0
	if velocity.y != 0.0:
		var probe_y: Vector2 = global_position + Vector2(0.0, sign(velocity.y) * probe_dist)
		if GameManager.is_position_blocked_by_terrain(probe_y):
			velocity.y = 0.0


func _process_matthew_shield_form(delta: float) -> void:
	if not _matthew_shield_owner or not is_instance_valid(_matthew_shield_owner):
		return
	var to_owner: Vector2 = _matthew_shield_owner.global_position - global_position
	if to_owner.length() > MATTHEW_SHIELD_ARRIVAL_DISTANCE:
		velocity = to_owner.normalized() * speed * COMBAT_SPEED_MULT * 1.35
		_block_movement_into_terrain()
		move_and_slide()
		_update_facing(to_owner)
		if anim and anim.animation != "run_" + facing:
			anim.play("run_" + facing)
	else:
		velocity = Vector2.ZERO
		global_position = _matthew_shield_owner.global_position
		_set_body_visible(false)


func end_matthew_shield_form() -> void:
	_matthew_shield_form = false
	_matthew_shield_owner = null
	velocity = Vector2.ZERO
	if owner_player and is_instance_valid(owner_player):
		global_position = owner_player.global_position + Vector2(48.0, 0.0)
	_set_body_visible(true)
	if anim:
		anim.play("idle_" + facing)


func _set_body_visible(v: bool) -> void:
	if anim:
		anim.visible = v
	var sh: CanvasItem = get_node_or_null("Shadow") as CanvasItem
	if sh:
		sh.visible = v


func mark_as_network_visual() -> void:
	_is_network_visual = true


const FACINGS := ["down", "left", "right", "up"]


func update_network_pet_state(pos: Vector2, is_attacking: bool, sprite_row: int = -1, dash: bool = false) -> void:
	var now_ms: int = Time.get_ticks_msec()
	if _net_last_ms > 0 and not dash:
		var dt: float = float(now_ms - _net_last_ms) / 1000.0
		if dt > 0.03 and dt < 1.0:
			var step: Vector2 = pos - _network_target_position
			_net_velocity = Vector2.ZERO if step.length() < 1.0 else _net_velocity.lerp(step / dt, 0.6)
			if _net_velocity.length() > NET_SLIDE_MIN_SPEED:
				_net_last_dir = _net_velocity.normalized()
	elif dash:
		_net_velocity = Vector2.ZERO
	_net_last_ms = now_ms
	_network_target_position = pos
	_network_state_received = true
	if dash:
		dash_to(pos)
	elif is_attacking:
		if sprite_row >= 0 and sprite_row < FACINGS.size():
			facing = FACINGS[sprite_row]
		_play_bite()


func _process_network_visual(delta: float) -> void:
	if _dash_moving:
		return
	if not _network_state_received:
		velocity = Vector2.ZERO
		_update_animation()
		return
	var to_target: Vector2 = _network_target_position - global_position
	if to_target.length() > NET_SNAP_DISTANCE:
		global_position = _network_target_position
		velocity = Vector2.ZERO
	else:
		var desired: Vector2 = _net_velocity + to_target * NET_FOLLOW_GAIN
		if to_target.length() < 6.0 and _net_velocity.length() < IDLE_SPEED_MIN * 2.0:
			desired = Vector2.ZERO
		if to_target.length() < NET_SLIDE_RANGE and _net_velocity.length() < NET_SLIDE_MIN_SPEED and to_target.dot(_net_last_dir) < 0.0:
			desired = Vector2.ZERO
			global_position = global_position.lerp(_network_target_position, minf(1.0, delta * 10.0))
		velocity = velocity.move_toward(desired, NET_ACCEL * delta)
		global_position += velocity * delta
		if velocity.length() > NET_FACING_MIN_SPEED and _bite_left <= 0.0:
			_update_facing(velocity)
	_update_animation()


func _broadcast_network_state() -> void:
	if not NetworkManager.net_active(self) or network_instance_id.is_empty():
		return
	if NetworkManager.should_throttle("petpos_%s" % network_instance_id, 0.15):
		return
	NetworkManager.broadcast_pet_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position, false, -1.0, -1.0, -1, false)


const DASH_HOP_TIME := 0.09
const DASH_AFTERIMAGE_INTERVAL := 0.02
const FoxAfterimageScene := preload("res://scenes/fx_matthew_fox_afterimage.tscn")
const DashLinesScript := preload("res://scripts/fx_matthew_dash_lines.gd")
var _dash_tween: Tween = null
var _dash_moving: bool = false
var _afterimage_timer: float = 0.0
var _dash_lines: Node2D = null


func dash_to(dest: Vector2) -> void:
	var travel: Vector2 = dest - global_position
	if travel.length() > 0.5:
		_update_facing(travel)
	_set_body_visible(true)
	if anim:
		anim.play("run_" + facing)
	if _dash_tween and _dash_tween.is_valid():
		_dash_tween.kill()
	velocity = Vector2.ZERO
	_dash_moving = true
	_afterimage_timer = DASH_AFTERIMAGE_INTERVAL
	_spawn_afterimage()
	if not is_instance_valid(_dash_lines):
		_dash_lines = DashLinesScript.new()
		add_child(_dash_lines)
		move_child(_dash_lines, 0)
	_dash_lines.call("start", travel)
	_dash_tween = create_tween()
	_dash_tween.tween_property(self, "global_position", dest, DASH_HOP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_dash_tween.finished.connect(_on_dash_finished)
	if not _is_network_visual and NetworkManager.net_active(self) and not network_instance_id.is_empty():
		NetworkManager.broadcast_pet_state.rpc(multiplayer.get_unique_id(), network_instance_id, dest, false, -1.0, -1.0, -1, true)


func _on_dash_finished() -> void:
	_dash_moving = false
	if is_instance_valid(_dash_lines):
		_dash_lines.call("stop")


func _stop_dash() -> void:
	if _dash_tween and _dash_tween.is_valid():
		_dash_tween.kill()
	_on_dash_finished()


func _process(delta: float) -> void:
	if not _dash_moving:
		return
	_afterimage_timer -= delta
	if _afterimage_timer <= 0.0:
		_afterimage_timer = DASH_AFTERIMAGE_INTERVAL
		_spawn_afterimage()


func _spawn_afterimage() -> void:
	if not anim or not is_inside_tree():
		return
	var ghost: Sprite2D = FoxAfterimageScene.instantiate() as Sprite2D
	get_tree().current_scene.add_child(ghost)
	ghost.global_position = anim.global_position
	ghost.call("setup", anim)


var _dash_strike_active: bool = false


func begin_dash_strike() -> void:
	_bite_left = 0.0
	_dash_strike_active = true
	_focus_target = null
	_sortie_active = false
	_in_melee_stance = false
	velocity = Vector2.ZERO


func end_dash_strike() -> void:
	_stop_dash()
	_dash_strike_active = false


func _focus_target_ok() -> bool:
	return is_instance_valid(_focus_target) and _focus_target.get("is_dead") != true


func _update_focus_target(delta: float) -> void:
	_sortie_cooldown = maxf(0.0, _sortie_cooldown - delta)
	if not is_instance_valid(_focus_target) or not _focus_target_ok():
		_focus_target = null
	if not _owner_ok():
		return
	if _owner_in_safe_zone():
		_end_sortie(0.0)
		return
	if _sortie_active:
		_update_sortie(delta)
		return
	_retarget_cd -= delta
	if _retarget_cd > 0.0 or _sortie_cooldown > 0.0:
		return
	_retarget_cd = RETARGET_INTERVAL
	if global_position.distance_to(owner_player.global_position) > SORTIE_REGROUP_RADIUS:
		return
	var dir: Vector2 = _choose_sortie_dir()
	if dir == Vector2.ZERO:
		return
	_sortie_active = true
	_sortie_dir = dir
	_sortie_t = 0.0
	_sortie_empty_t = 0.0
	_focus_target = _pick_sortie_target()


func _update_sortie(delta: float) -> void:
	_sortie_t += delta
	if global_position.distance_to(owner_player.global_position) > LEASH_RADIUS:
		_end_sortie(SORTIE_COOLDOWN)
		return
	if _sortie_t >= SORTIE_MAX:
		var nd: Vector2 = _choose_sortie_dir()
		if nd == Vector2.ZERO or absf(_sortie_dir.angle_to(nd)) > deg_to_rad(SORTIE_SAME_DIR_DEG):
			_end_sortie(SORTIE_COOLDOWN)
			return
		_sortie_t = 0.0
	if _focus_target_ok() and _in_sortie_sector(_focus_target):
		_sortie_empty_t = 0.0
		return
	_focus_target = null
	_retarget_cd -= delta
	if _retarget_cd <= 0.0:
		_retarget_cd = SORTIE_PICK_INTERVAL
		_focus_target = _pick_sortie_target()
	if _focus_target != null:
		_sortie_empty_t = 0.0
		return
	_sortie_empty_t += delta
	if _sortie_empty_t >= SORTIE_END_EMPTY:
		_end_sortie(SORTIE_COOLDOWN)


func _end_sortie(cooldown: float) -> void:
	_sortie_active = false
	_focus_target = null
	_in_melee_stance = false
	_sortie_cooldown = cooldown
	_retarget_cd = 0.0


func _in_sortie_sector(e: Node2D) -> bool:
	var v: Vector2 = e.global_position - owner_player.global_position
	var d: float = v.length()
	if d > LEASH_RADIUS:
		return false
	if d < SORTIE_ALWAYS_RADIUS:
		return true
	return absf(_sortie_dir.angle_to(v)) <= deg_to_rad(SORTIE_SECTOR_HALF_DEG)


func _pick_sortie_target() -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	var now_ms: int = Time.get_ticks_msec()
	for e in EnemyQueryScript.candidates(get_tree(), owner_player.global_position, LEASH_RADIUS + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if _ignored_id == e.get_instance_id() and now_ms < _ignored_until_ms:
			continue
		if not _in_sortie_sector(e):
			continue
		var d: float = global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _choose_sortie_dir() -> Vector2:
	var o: Vector2 = owner_player.global_position
	var vs: Array[Vector2] = []
	var now_ms: int = Time.get_ticks_msec()
	for e in EnemyQueryScript.candidates(get_tree(), o, FOCUS_RADIUS + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if _ignored_id == e.get_instance_id() and now_ms < _ignored_until_ms:
			continue
		var v: Vector2 = e.global_position - o
		if v.length() <= FOCUS_RADIUS:
			vs.append(v)
	if vs.is_empty():
		return Vector2.ZERO
	var best_score: float = -INF
	var best_dir: Vector2 = Vector2.ZERO
	for i in range(SORTIE_PICK_WINDOWS):
		var center: float = TAU * float(i) / float(SORTIE_PICK_WINDOWS)
		var sum: Vector2 = Vector2.ZERO
		var cnt: int = 0
		var nearest: float = INF
		for v in vs:
			if absf(angle_difference(center, v.angle())) <= deg_to_rad(SORTIE_PICK_HALF_DEG):
				sum += v.normalized()
				cnt += 1
				nearest = minf(nearest, v.length())
		if cnt == 0:
			continue
		var score: float = float(cnt) * 1000.0 - nearest
		if score > best_score:
			best_score = score
			best_dir = sum.normalized() if sum.length() > 0.01 else Vector2.from_angle(center)
	return best_dir


const MELEE_STOP_RANGE := MELEE_RANGE
const MELEE_RESUME_CHASE_RANGE := MELEE_RANGE * 1.6
var _in_melee_stance: bool = false


func _owner_velocity() -> Vector2:
	if _owner_ok() and "velocity" in owner_player:
		return owner_player.get("velocity") as Vector2
	return Vector2.ZERO


func _base_speed() -> float:
	if _owner_ok() and "speed" in owner_player:
		return float(owner_player.get("speed")) * 1.1
	return speed


func _process_movement(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	if _focus_target_ok():
		desired = _chase_velocity(_focus_target)
	else:
		_in_melee_stance = false
		desired = _follow_velocity(delta)
	velocity = velocity.move_toward(desired, ACCEL * delta)
	if velocity.length() > 1.0:
		_block_movement_into_terrain()
		move_and_slide()
		if not _in_melee_stance and velocity.length() > IDLE_SPEED_MIN:
			_update_facing(velocity)
	_check_stuck(delta, desired.length() > 80.0)


func _chase_velocity(tgt: Node2D) -> Vector2:
	var to_t: Vector2 = tgt.global_position - global_position
	var dist: float = to_t.length()
	if _in_melee_stance:
		if dist > MELEE_RESUME_CHASE_RANGE:
			_in_melee_stance = false
	elif dist <= MELEE_STOP_RANGE:
		_in_melee_stance = true
	if _in_melee_stance:
		_update_facing(to_t)
		return Vector2.ZERO
	var spd: float = _base_speed() * COMBAT_SPEED_MULT * _get_speed_mult()
	spd *= clampf((dist - MELEE_STOP_RANGE * 0.5) / CHASE_SLOW_ZONE, 0.35, 1.0)
	return to_t.normalized() * spd


func _follow_velocity(delta: float) -> Vector2:
	if not _owner_ok():
		return Vector2.ZERO
	var o: Vector2 = owner_player.global_position
	if global_position.distance_to(o) > WARP_DISTANCE:
		_warp_to_heel()
		return Vector2.ZERO
	var ov: Vector2 = _owner_velocity()
	if ov.length() > OWNER_MOVING_SPEED:
		_heading = _heading.lerp(ov.normalized(), minf(1.0, delta * HEADING_SMOOTH))
		_heading = _heading.normalized() if _heading.length() > 0.05 else ov.normalized()
	var cap: float = _base_speed() * FOLLOW_SPEED_CAP_MULT * _get_speed_mult()
	return _follow.ground_velocity(global_position, o, delta, cap)


func _heel_point() -> Vector2:
	var o: Vector2 = owner_player.global_position
	var p: Vector2 = o - _heading * HEEL_BEHIND + _heading.orthogonal() * HEEL_SIDE
	if GameManager.is_position_blocked_by_terrain(p):
		return o
	return p


func _warp_to_heel() -> void:
	if not _owner_ok():
		return
	var dest: Vector2 = _heel_point()
	global_position = dest
	velocity = Vector2.ZERO
	_heel_active = false
	_follow.active = false
	_stuck_t = 0.0
	if not _is_network_visual and NetworkManager.net_active(self) and not network_instance_id.is_empty():
		NetworkManager.broadcast_pet_state.rpc(multiplayer.get_unique_id(), network_instance_id, dest, false, -1.0, -1.0, -1, true)


func _check_stuck(delta: float, wants_move: bool) -> void:
	_stuck_sample_t += delta
	if _stuck_sample_t < 0.5:
		return
	var moved: float = global_position.distance_to(_stuck_ref)
	_stuck_ref = global_position
	_stuck_sample_t = 0.0
	if wants_move and moved < 14.0:
		_stuck_t += 0.5
	else:
		_stuck_t = 0.0
		return
	if _stuck_t < STUCK_WARP_SECONDS:
		return
	_stuck_t = 0.0
	if _focus_target_ok():
		_ignored_id = _focus_target.get_instance_id()
		_ignored_until_ms = Time.get_ticks_msec() + 3000
		_focus_target = null
		_in_melee_stance = false
	elif _owner_ok() and global_position.distance_to(owner_player.global_position) > 140.0:
		_warp_to_heel()


func _update_facing(direction: Vector2) -> void:
	if direction.length() < 0.1:
		return
	var ax: float = abs(direction.x)
	var ay: float = abs(direction.y)
	if ax > ay * 1.3:
		facing = "right" if direction.x > 0 else "left"
	elif ay > ax * 1.3:
		facing = "up" if direction.y < 0 else "down"


func _update_animation() -> void:
	if not anim:
		return
	var current: String = String(anim.animation)
	if current.begins_with("death") and anim.is_playing():
		return
	if _bite_left > 0.0 and current.begins_with("bite"):
		return
	var cur_prefix: String = current.get_slice("_", 0) + "_"
	var moving_clip: bool = cur_prefix == "walk_" or cur_prefix == "run_"
	var spd: float = _speed_smooth
	var want_prefix: String = "idle_"
	if spd > (IDLE_SPEED_MIN * 0.5 if moving_clip else IDLE_SPEED_MIN * 1.6):
		var run_threshold: float = WALK_SPEED_MAX * (0.8 if cur_prefix == "run_" else 1.1)
		want_prefix = "run_" if spd > run_threshold else "walk_"
	if want_prefix != cur_prefix and (cur_prefix == "idle_" or moving_clip):
		if _anim_hold > 0.0:
			want_prefix = cur_prefix
		else:
			_anim_hold = ANIM_HOLD
	var target_anim: String = want_prefix + facing
	if anim.animation != target_anim:
		anim.play(target_anim)


func _process_attack(delta: float) -> void:
	_attack_timer -= delta * _get_attack_speed_mult() * _owner_attack_speed_mult()
	if _attack_timer > 0.0:
		return
	if _owner_ok() and owner_player.get("is_dead") == true:
		return
	if _owner_in_safe_zone():
		return
	if not _focus_target_ok():
		return
	var to_target: Vector2 = _focus_target.global_position - global_position
	if to_target.length() > MELEE_RANGE + ATTACK_REACH_SLACK:
		return
	_attack_timer = ATTACK_INTERVAL
	var attack_dir: Vector2 = to_target.normalized() if to_target.length() > 0.1 else Vector2.DOWN
	_update_facing(attack_dir)
	_play_bite()
	_do_cone_attack(attack_dir)
	_spawn_slash_fx(attack_dir)
	_broadcast_bite()


func _do_cone_attack(attack_dir: Vector2) -> void:
	var base_dmg: float = _owner_attack_power() * FOX_STAT_RATIO
	var targets: Array = cone_targets(attack_dir)
	var primary: Node = _focus_target if (_focus_target != null and targets.has(_focus_target)) else (targets[0] if not targets.is_empty() else null)
	for e in targets:
		var is_crit: bool = randf() < _crit_chance()
		var share: float = 1.0 if e == primary else FOX_SPLASH_RATIO
		BalanceLogScript.tag(&"s:matthew_kopek")
		e.take_damage(base_dmg * share * (_crit_damage_mult() if is_crit else 1.0), is_crit)
		if _owner_ok() and owner_player.has_method("matthew_fox_stun_time"):
			var stun_t: float = float(owner_player.call("matthew_fox_stun_time"))
			if stun_t > 0.0 and e.has_method("apply_stun"):
				e.apply_stun(stun_t)


func cone_targets(attack_dir: Vector2) -> Array:
	var found: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), global_position, ATTACK_RADIUS + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var to_enemy: Vector2 = e.global_position - global_position
		var dist: float = to_enemy.length()
		if dist > ATTACK_RADIUS:
			continue
		if dist > 0.1:
			var angle: float = abs(attack_dir.angle_to(to_enemy.normalized()))
			if angle > deg_to_rad(ATTACK_ARC_DEG * 0.5):
				continue
		if e.has_method("take_damage"):
			found.append([dist, e])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if found.size() > FOX_MAX_TARGETS:
		found.resize(FOX_MAX_TARGETS)
	var out: Array = []
	for pair: Array in found:
		out.append(pair[1])
	return out


func _spawn_slash_fx(attack_dir: Vector2) -> void:
	var pos: Vector2 = global_position + attack_dir * (ATTACK_RADIUS * 0.5)
	var rot: float = attack_dir.angle()
	_spawn_claw_slash_at(pos, rot)
	if NetworkManager.net_active(self) and not network_instance_id.is_empty():
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "muzzle_flash", pos, {
			"scene_path": SlashFxScene.resource_path,
			"rotation": rot,
		})


func _play_bite() -> void:
	if not anim or not anim.sprite_frames:
		return
	var clip: String = "bite_" + facing
	if not anim.sprite_frames.has_animation(clip):
		return
	anim.play(clip)
	_bite_left = float(anim.sprite_frames.get_frame_count(clip)) / maxf(0.1, anim.sprite_frames.get_animation_speed(clip))


func _broadcast_bite() -> void:
	if _is_network_visual or not NetworkManager.net_active(self) or network_instance_id.is_empty():
		return
	NetworkManager.broadcast_pet_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position, true, -1.0, -1.0, FACINGS.find(facing), false)


func _spawn_claw_slash_at(pos: Vector2, rot: float) -> void:
	var fx: Node2D = SlashFxScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	fx.rotation = rot


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	health = min(max_health, health + amount)


func set_temp_heal_regen(rate: float, duration: float, source: Node2D, max_range: float) -> void:
	_temp_regen_rate = rate
	_temp_regen_timer = duration
	_temp_regen_source = source
	_temp_regen_range = max_range


func _process_temp_regen(delta: float) -> void:
	if _temp_regen_timer <= 0.0:
		return
	_temp_regen_timer -= delta
	if _temp_regen_source and is_instance_valid(_temp_regen_source):
		if global_position.distance_to(_temp_regen_source.global_position) <= _temp_regen_range:
			heal(_temp_regen_rate * delta)


func take_damage(_amount: float, _source: Node2D = null) -> void:
	pass


func die() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	died.emit()
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("death_" + facing):
		anim.play("death_" + facing)
		get_tree().create_timer(DEATH_ANIM_DURATION).timeout.connect(func(): if is_instance_valid(self): queue_free())
	else:
		queue_free()


func _get_speed_mult() -> float:
	if owner_player and is_instance_valid(owner_player) and owner_player.has_method("is_skill2_active") and owner_player.has_method("get_skill2_id"):
		if owner_player.is_skill2_active() and owner_player.get_skill2_id() == 21:
			if owner_player.has_method("matthew_haste_bonus"):
				return 1.0 + float(owner_player.call("matthew_haste_bonus", "move", true))
			return 1.15
	return 1.0


func _owner_ok() -> bool:
	return owner_player != null and is_instance_valid(owner_player)


func _owner_in_safe_zone() -> bool:
	if _owner_ok() and (HouseSiege.muted(owner_player, self) or HideBrushScript.is_hidden(owner_player)):
		return true
	if not _owner_ok():
		return false
	if owner_player.has_method("is_safe_zone_frozen"):
		return owner_player.is_safe_zone_frozen()
	return owner_player.get("is_in_merchant_zone") == true


func _owner_attack_power() -> float:
	if _owner_ok() and "damage_bonus" in owner_player:
		return maxf(1.0, float(owner_player.get("damage_bonus")))
	return BASE_DAMAGE / FOX_STAT_RATIO


func _owner_attack_speed_mult() -> float:
	if _owner_ok() and owner_player.has_method("get_attack_speed_bonus_percent"):
		return maxf(0.1, 1.0 + float(owner_player.call("get_attack_speed_bonus_percent")) / 100.0 * FOX_STAT_RATIO)
	return 1.0


func _owner_const(n: String, fallback: float) -> float:
	var sc: Script = owner_player.get_script() if _owner_ok() else null
	if sc == null:
		return fallback
	return float(sc.get_script_constant_map().get(n, fallback))


func _crit_chance() -> float:
	if _owner_ok() and "crit_chance_bonus" in owner_player:
		return clampf((_owner_const("ABILITY_BASE_CRIT_CHANCE", 0.05) + float(owner_player.get("crit_chance_bonus"))) * FOX_STAT_RATIO, 0.0, 1.0)
	return 0.0


func _crit_damage_mult() -> float:
	if _owner_ok() and "crit_damage_bonus" in owner_player:
		return (_owner_const("ABILITY_BASE_CRIT_DAMAGE", 1.5) + float(owner_player.get("crit_damage_bonus"))) * FOX_STAT_RATIO
	return 1.5


func _get_attack_speed_mult() -> float:
	if owner_player and is_instance_valid(owner_player) and owner_player.has_method("is_skill2_active") and owner_player.has_method("get_skill2_id"):
		if owner_player.is_skill2_active() and owner_player.get_skill2_id() == 21:
			if owner_player.has_method("matthew_haste_bonus"):
				return 1.0 + float(owner_player.call("matthew_haste_bonus", "attack", true))
			return 1.40
	return 1.0


func _spawn_speed_line(dir: Vector2) -> void:
	if not FxSpeedLineScene:
		return
	var fx := FxSpeedLineScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	var offset := Vector2(randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))
	fx.global_position = global_position + offset
	fx.setup(dir, Color(1.0, 0.75, 0.15, 0.75))
