extends RefCounted


const MathScript := preload("res://scripts/minotaur_math.gd")
const PembeWallScript := preload("res://scripts/pembe_wall.gd")

enum Phase { CHASE, WINDUP, CHARGE, RECOVER }

var e: Node2D = null
var phase: int = Phase.CHASE
var mode: int = MathScript.MODE_HORN

var _cd: float = 0.0
var _t: float = 0.0
var _dir: Vector2 = Vector2.DOWN
var _speed: float = 0.0
var _planned_length: float = 0.0
var _travel_left: float = 0.0
var _lane_shown: bool = false
var _lane_clipped: bool = false
var _recover_time: float = MathScript.RECOVER_TIME
var _hit_ids: Dictionary = {}
var _hit_count: int = 0
var _first_hit_t: float = -1.0
var _broke_wall: bool = false
var _pose: int = MathScript.POSE_NONE
var _last_process_msec: int = 0
var forced_mode: int = -1
var _final: bool = false
var _final_checked: bool = false
var _combo_left: int = 0
var _combo_next: bool = false
var _last_mode: int = -1


func _detect_final() -> void:
	if _final_checked:
		return
	var id: String = str(e.get_meta("creature_id", ""))
	if id == "":
		return
	_final_checked = true
	_final = id == MathScript.FINAL_ID
	if _final:
		_cd = MathScript.FINAL_FIRST_CD


func _cd_roll() -> float:
	var cd: float = randf_range(MathScript.CD_MIN, MathScript.CD_MAX)
	return cd * MathScript.FINAL_CD_MULT if _final else cd


func setup(owner_enemy: Node2D) -> void:
	e = owner_enemy
	_cd = randf_range(MathScript.FIRST_CD_MIN, MathScript.FIRST_CD_MAX)
	_last_process_msec = Time.get_ticks_msec()


func blocks_melee() -> bool:
	return phase != Phase.CHASE


func process(delta: float, player: Node2D, dist: float) -> void:
	_detect_final()
	var now: int = Time.get_ticks_msec()
	if phase != Phase.CHASE and now - _last_process_msec > MathScript.ABORT_GAP_MSEC:
		_abort()
	_last_process_msec = now
	match phase:
		Phase.CHASE:
			_process_chase(delta, player, dist)
		Phase.WINDUP:
			_process_windup(delta, player)
		Phase.CHARGE:
			_process_charge(delta, player)
		Phase.RECOVER:
			_process_recover(delta)


func _process_chase(delta: float, player: Node2D, dist: float) -> void:
	_cd -= delta
	if _cd > 0.0:
		return
	if not _valid_target(player) or dist > MathScript.RANGE_MAX:
		return
	if dist < MathScript.RANGE_MIN and not _final:
		return
	if not bool(e.call("_has_line_of_sight", player)):
		_cd = 0.4
		return
	_begin_windup(player, dist)


func _begin_windup(player: Node2D, dist: float) -> void:
	if forced_mode >= 0:
		mode = forced_mode
	elif _combo_next:
		mode = MathScript.MODE_HORN
	elif _final:
		var slam_roll: float = 1.0 if _last_mode == MathScript.MODE_SLAM else (randf() * (MathScript.SLAM_CHANCE / MathScript.SLAM_CHANCE_CLOSE) if dist < MathScript.RANGE_MIN else randf())
		mode = MathScript.pick_mode_final(dist, randf(), slam_roll)
		_last_mode = mode
	else:
		mode = MathScript.pick_mode(dist, randf())
	phase = Phase.WINDUP
	_t = 0.0
	_lane_shown = false
	_dir = (player.global_position - e.global_position).normalized()
	_hit_ids.clear()
	_hit_count = 0
	_first_hit_t = -1.0
	_broke_wall = false
	_set_pose(MathScript.POSE_CROUCH)
	_lock(0.4)


func _windup_time() -> float:
	if mode == MathScript.MODE_SLAM:
		return MathScript.SLAM_WINDUP
	if _combo_next:
		return MathScript.FINAL_COMBO_WINDUP
	var base: float = MathScript.STAMPEDE_STOP_TIME if mode == MathScript.MODE_STAMPEDE else MathScript.WINDUP_TIME
	return base * MathScript.FINAL_WINDUP_MULT if _final else base


func _warn_time() -> float:
	return minf(MathScript.WINDUP_TIME - MathScript.AIM_LOCK_AT, _windup_time() - 0.15)


func _process_windup(delta: float, player: Node2D) -> void:
	_t += delta
	_lock(0.25)
	if mode == MathScript.MODE_SLAM:
		if _t >= _windup_time():
			_do_slam()
		return
	var lock_at: float = _windup_time() - _warn_time()
	if _t < lock_at:
		if _valid_target(player):
			_dir = (player.global_position - e.global_position).normalized()
	elif not _lane_shown:
		_lane_shown = true
		_show_lane(player)
	e.call("_update_facing", _dir)
	if _t >= _windup_time():
		_begin_charge()


func _show_lane(player: Node2D) -> void:
	var horn: bool = mode == MathScript.MODE_HORN
	var length: float
	if horn:
		var dist_to: float = e.global_position.distance_to(player.global_position) if _valid_target(player) else MathScript.HORN_MIN_LEN
		length = MathScript.horn_length(dist_to, _final)
	else:
		length = MathScript.STAMPEDE_RUN_LEN
	var clipped: float = MathScript.clip_travel(e.global_position, _dir, length, _blocked_cb())
	_lane_clipped = clipped < length - 0.5
	length = clipped
	_planned_length = length
	var warn: float = _warn_time()
	var data: Dictionary = {"dir": _dir, "length": length, "width": MathScript.lane_width(mode, _final),
			"warn": warn, "mode": mode}
	_abilities_script().spawn_synced_world_fx(e.get_tree(), "charge_lane", e.global_position, data, e)


func _begin_charge() -> void:
	var horn: bool = mode == MathScript.MODE_HORN
	if _planned_length < 60.0:
		_end_charge(true)
		return
	phase = Phase.CHARGE
	_t = 0.0
	_speed = MathScript.HORN_START_SPEED if horn else MathScript.STAMPEDE_START_SPEED
	_travel_left = _planned_length
	_set_pose(MathScript.POSE_CHARGE)


func _process_charge(delta: float, player: Node2D) -> void:
	_t += delta
	var horn: bool = mode == MathScript.MODE_HORN
	var toward: Vector2 = Vector2.ZERO
	if _valid_target(player):
		toward = (player.global_position - e.global_position).normalized()
	if horn:
		_speed = MathScript.horn_speed(_t, _final)
		if _t < MathScript.HORN_HOMING_TIME:
			_dir = MathScript.turn_toward(_dir, toward, deg_to_rad(MathScript.HORN_HOMING_DEG) * delta)
	else:
		_speed = MathScript.stampede_speed(_speed, delta, _final)
		_dir = MathScript.turn_toward(_dir, toward, deg_to_rad(MathScript.STAMPEDE_TURN_DEG) * delta)
	var step: float = minf(_speed * delta, _travel_left)
	var from: Vector2 = e.global_position
	var to: Vector2 = from + _dir * step
	if MathScript.step_blocked(from, to, _blocked_cb()):
		_end_charge(true)
		return
	e.global_position = to
	e.call("_update_facing", _dir)
	_lock(0.25)
	if PembeWallScript.smash_path(e.get_tree(), from, to, _hit_radius()):
		_broke_wall = true
		_emit_vfx("minotaur_impact", {"pos": to + _dir * 28.0, "dir": -_dir, "power": 0.6})
	_check_hits(from, to)
	_travel_left -= step
	if horn:
		if _travel_left <= 0.5:
			_end_charge(false)
	else:
		if _first_hit_t < 0.0 and _hit_count > 0:
			_first_hit_t = _t
		if _travel_left <= 0.5:
			_end_charge(_lane_clipped)
		elif _t >= MathScript.STAMPEDE_MAX_TIME or (_first_hit_t >= 0.0 and _t - _first_hit_t >= MathScript.STAMPEDE_AFTER_HIT):
			_end_charge(false)


func _hit_radius() -> float:
	var lane_w: float = MathScript.lane_width(mode, _final)
	return lane_w * 0.5 + MathScript.HIT_MARGIN


func _check_hits(from: Vector2, to: Vector2) -> void:
	var radius: float = _hit_radius()
	for p: Node in _abilities_script().damageable_players(e.get_tree()):
		if not is_instance_valid(p) or not (p is Node2D):
			continue
		var id: int = p.get_instance_id()
		if _hit_ids.has(id):
			continue
		if p.get("is_indoors") == true or p.get("is_in_merchant_zone") == true or p.get("is_downed") == true:
			continue
		if MathScript.segment_distance((p as Node2D).global_position + Vector2(0.0, MathScript.FEET_OFFSET), from, to) > radius:
			continue
		_hit_ids[id] = true
		_hit_player(p as Node2D)


func _hit_player(p: Node2D) -> void:
	_hit_count += 1
	var dmg: float = float(e.get("contact_damage")) * MathScript.HORN_DAMAGE_MULT
	if _final:
		dmg *= MathScript.FINAL_DAMAGE_MULT / MathScript.HORN_DAMAGE_MULT
	if _broke_wall:
		dmg *= MathScript.BROKE_WALL_DAMAGE_MULT
	_abilities_script().deal_special_damage(p, dmg, e, "minotaur", true)
	var fling: Vector2 = MathScript.fling_direction(_dir, e.global_position, p.global_position)
	_fling_player(p, fling, MathScript.FINAL_FLING_DISTANCE if _final else MathScript.FLING_DISTANCE)
	_emit_vfx("minotaur_impact", {"pos": p.global_position, "dir": fling, "power": 0.45})


func _fling_player(p: Node2D, fling: Vector2, distance: float) -> void:
	if p.is_in_group("remote_players"):
		var peer_id: int = int(p.get("peer_id"))
		if peer_id > 0:
			NetworkManager.forward_player_fling_to_peer.rpc_id(peer_id, fling, distance)
	elif p.has_method("apply_boss_fling"):
		p.call("apply_boss_fling", fling, distance)


func _do_slam() -> void:
	var center: Vector2 = e.global_position
	for p: Node in _abilities_script().damageable_players(e.get_tree()):
		if not is_instance_valid(p) or not (p is Node2D):
			continue
		if p.get("is_indoors") == true or p.get("is_in_merchant_zone") == true or p.get("is_downed") == true:
			continue
		var pos: Vector2 = (p as Node2D).global_position + Vector2(0.0, MathScript.FEET_OFFSET)
		if not MathScript.slam_hit(pos, center):
			continue
		_abilities_script().deal_special_damage(p, float(e.get("contact_damage")) * MathScript.SLAM_DAMAGE_MULT, e, "minotaur", true)
		var away: Vector2 = (pos - center).normalized() if pos.distance_to(center) > 1.0 else Vector2.DOWN
		_fling_player(p as Node2D, away, MathScript.SLAM_FLING_DISTANCE)
	for k in 3:
		_emit_vfx("minotaur_impact", {"pos": center + Vector2.from_angle(TAU * float(k) / 3.0) * MathScript.SLAM_RADIUS * 0.6, "dir": Vector2.DOWN, "power": 1.0})
	_emit_vfx("minotaur_impact", {"pos": center, "dir": Vector2.DOWN, "power": 1.0})
	phase = Phase.RECOVER
	_t = 0.0
	_recover_time = MathScript.RECOVER_TIME
	_set_pose(MathScript.POSE_RISE)


func _end_charge(by_wall: bool) -> void:
	phase = Phase.RECOVER
	_t = 0.0
	_recover_time = MathScript.RECOVER_WALL_TIME if by_wall else MathScript.RECOVER_TIME
	if _final and not by_wall and mode == MathScript.MODE_HORN:
		if _combo_next:
			_combo_left -= 1
		else:
			_combo_left = MathScript.FINAL_COMBO_MAX
		_combo_next = _combo_left > 0
		if _combo_next:
			_recover_time = MathScript.FINAL_COMBO_RECOVER
	else:
		_combo_next = false
		_combo_left = 0
	_set_pose(MathScript.POSE_RISE)
	if by_wall:
		_emit_vfx("minotaur_impact", {"pos": e.global_position + _dir * 28.0, "dir": -_dir, "power": 0.6})


func _process_recover(delta: float) -> void:
	_t += delta
	_lock(0.25)
	if _t >= _recover_time:
		_finish(0.0 if _combo_next else _cd_roll())


func _finish(next_cd: float) -> void:
	phase = Phase.CHASE
	_cd = next_cd
	_set_pose(MathScript.POSE_NONE)
	e.set("ability_move_lock", 0.0)


func _abort() -> void:
	if phase == Phase.CHASE:
		return
	_combo_next = false
	_combo_left = 0
	_finish(1.0)


func _valid_target(player: Node2D) -> bool:
	return player != null and is_instance_valid(player) and player.get("is_dead") != true


func _lock(seconds: float) -> void:
	e.set("ability_move_lock", maxf(float(e.get("ability_move_lock")), seconds))


var blocked_override: Callable = Callable()


func _blocked_cb() -> Callable:
	if blocked_override.is_valid():
		return blocked_override
	return func(p: Vector2) -> bool: return GameManager.is_position_blocked_by_walls(p)


func _set_pose(pose: int) -> void:
	_pose = pose
	var cap: float = MathScript.NET_SPEED_CAP if pose == MathScript.POSE_CHARGE else 0.0
	var data: Dictionary = {"pose": pose, "cap": cap}
	if pose == MathScript.POSE_CROUCH:
		data["w"] = _windup_time()
	elif pose == MathScript.POSE_CHARGE:
		data["m"] = mode
	_emit_vfx("minotaur_pose", data)


func _emit_vfx(kind: String, data: Dictionary) -> void:
	e.call("on_ability_vfx", kind, data)
	if NetworkManager.net_active_scene() and NetworkManager.is_host:
		var net_id: int = int(e.get_meta("network_enemy_id", 0))
		if net_id > 0:
			NetworkManager.broadcast_enemy_vfx.rpc(net_id, kind, data)


static func _abilities_script() -> GDScript:
	return load("res://scripts/enemy_abilities.gd")
