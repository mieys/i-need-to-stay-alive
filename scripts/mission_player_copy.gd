extends CharacterBody2D
class_name MissionPlayerCopy


const EnemyTime := preload("res://scripts/enemy_time.gd")
const RESIST_START := 0.50
const RESIST_PER_STEP := 0.01
const RESIST_STEP_SECONDS := 20.0
const RESIST_MAX := 0.95
const BASE_CRIT_CHANCE := 0.05
const BASE_CRIT_DAMAGE := 1.5
const LIFETIME := 150.0
const SYNC_INTERVAL := 0.15
const SHIELD_ABSORB_RATIO := 0.8
const SHIELD_REGEN_DELAY := 7.0
const SHIELD_REGEN_PER_SEC := 0.05

const MELEE_REACH := 62.0
const CHAKRAM_SAW_RATIO := 3.857
const UZUNKILIC_REACH := 115.0
const MIZRAK_REACH := 150.0
const DEFAULT_RANGED_RANGE := 260.0
const BOLT_SPEED := 340.0
const AIM_LEAD := 0.6

const REACTION_MIN := 0.25
const REACTION_MAX := 0.5
const PERCEPTION_JITTER := 20.0
const ACCEL := 650.0
const FAR_CHASE_DIST := 600.0
const MELEE_PREFERRED_DIST := 36.0
const MODE_APPROACH := 0
const MODE_STRAFE := 1
const MODE_HOLD := 2
const MODE_REPOSITION := 3
const ROUTE_REPLAN := 1.0
const ROUTE_WAYPOINT_REACHED := 12.0
const EnemyPathingScript: GDScript = preload("res://scripts/enemy_pathing.gd")

const COPY_TINT_SHADER_CODE := """shader_type canvas_item;
void fragment() {
	// Godot 4: COLOR burada ZATEN doku x modulate - dokuyu ikinci kez çarpmak rengi mora değil siyaha çekiyordu.
	vec4 c = COLOR;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 shadow_ramp = mix(vec3(0.30, 0.12, 0.52), vec3(0.92, 0.80, 1.0), lum);
	COLOR = vec4(mix(c.rgb, shadow_ramp, 0.72), c.a);
}
"""
const PuppetScene: PackedScene = preload("res://scenes/remote_player.tscn")
const WEAPONS_OUT_DIST := 700.0
const HURT_ANIM_MIN_MSEC := 450
const DEATH_FADE_SECONDS := 0.7
const HIT_FLASH := Color(1.7, 1.7, 1.7, 1.0)
const RemotePlayerScript := preload("res://scripts/remote_player.gd")
const CharAnim := preload("res://scripts/char_anim.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageNumbersScript := preload("res://scripts/damage_numbers.gd")
const MELEE_KEYS := ["dagger", "pence", "topuz", "uzunkilic", "katana", "mizrak", "kalkan", "mincika"]

static func resist_at(game_time: float) -> float:
	var steps: int = int(floor(maxf(game_time, 0.0) / RESIST_STEP_SECONDS))
	return minf(RESIST_MAX, RESIST_START + float(steps) * RESIST_PER_STEP)


static func resist_now() -> float:
	return resist_at(GameManager.game_time)


var mission_id: int = 0
var copy_index: int = 0
var is_dead: bool = false
var is_boss: bool = false
var percent_hit_capped: bool = true
var _is_host_simulated: bool = true
var health: float = 100.0
var max_health: float = 100.0
var shield: float = 0.0
var max_shield: float = 0.0
var _no_damage_timer: float = 0.0
var damage_bonus: float = 10.0
var move_speed: float = 200.0
var _lifetime_left: float = LIFETIME
var _sync_timer: float = 0.0
var _target: Node2D = null
var source_player: Node2D = null
var _perceived_pos: Vector2 = Vector2.ZERO
var _has_perception: bool = false
var _reaction_timer: float = 0.0
var _target_vel: Vector2 = Vector2.ZERO
var _target_last_pos: Vector2 = Vector2.ZERO
var _mode: int = MODE_APPROACH
var _mode_timer: float = 0.0
var _strafe_sign: float = 1.0
var _reposition_point: Vector2 = Vector2.ZERO
var _preferred_dist: float = MELEE_PREFERRED_DIST
var _route: PackedVector2Array = PackedVector2Array()
var _route_index: int = 0
var _route_timer: float = 0.0
var _fallback_attack_timer: float = 0.0
const NET_SMOOTHING := 12.0
const NET_SNAP_DISTANCE := 200.0
var _facing: String = "down"
var _net_pos: Vector2 = Vector2.ZERO
var _has_net_pos: bool = false

var anim: AnimatedSprite2D = null
var _overhead_bar: Node2D = null
var _puppet: CharacterBody2D = null
var _sword_side: float = 1.0
var _last_crit: bool = false
var _hurt_msec: int = -100000
var _flash_tween: Tween = null
var _vanishing: bool = false
var _tint_material: ShaderMaterial = null
var _weapons: Array = []


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("mission_copies")
	collision_layer = 4
	collision_mask = 0
	var body_shape := CollisionShape2D.new()
	var body_circle := CircleShape2D.new()
	body_circle.radius = 16.0
	body_shape.shape = body_circle
	add_child(body_shape)
	_tint_material = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = COPY_TINT_SHADER_CODE
	_tint_material.shader = shader
	_overhead_bar = Node2D.new()
	_overhead_bar.set_script(preload("res://scripts/overhead_bar.gd"))
	add_child(_overhead_bar)
	_overhead_bar.visible = true
	_overhead_bar.call("set_offset", -30.0)
	_overhead_bar.call("set_health", health, max_health)
	_overhead_bar.call("set_shield", shield, max_shield)
	set_physics_process(true)
	NetworkManager.world_event_copy_state.connect(_on_net_state)
	NetworkManager.world_event_copy_damage_requested.connect(_on_remote_damage)
	NetworkManager.world_event_copy_knockback_requested.connect(_on_remote_knockback)
	NetworkManager.world_event_copy_swing.connect(_on_net_swing)


func setup(mid: int, idx: int, char_id: int, p_max_health: float, p_max_shield: float, p_speed: float,
		p_damage_bonus: float, simulated: bool) -> void:
	mission_id = mid
	copy_index = idx
	_is_host_simulated = simulated
	var base_hp: float = p_max_health if p_max_health >= 20.0 else 100.0
	max_health = base_hp
	health = max_health
	max_shield = maxf(p_max_shield, 0.0)
	shield = max_shield
	move_speed = p_speed
	damage_bonus = p_damage_bonus
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	if _overhead_bar:
		_overhead_bar.call("set_health", health, max_health)
		_overhead_bar.call("set_shield", shield, max_shield)
	_build_puppet(char_id)


func _build_puppet(char_id: int) -> void:
	if _puppet != null and is_instance_valid(_puppet):
		_puppet.queue_free()
	_puppet = PuppetScene.instantiate() as CharacterBody2D
	_puppet.set("char_id", char_id)
	_puppet.set("copy_mode", true)
	add_child(_puppet)
	move_child(_puppet, 0)
	for g: StringName in [&"player_ally", &"remote_players", &"remote_allies"]:
		_puppet.remove_from_group(g)
	_puppet.collision_layer = 0
	_puppet.collision_mask = 0
	var label: Variant = _puppet.get("name_label")
	if label is CanvasItem:
		(label as CanvasItem).visible = false
	var bar: Variant = _puppet.get("overhead_bar")
	if bar is CanvasItem:
		(bar as CanvasItem).visible = false
	anim = _puppet.get("anim") as AnimatedSprite2D
	if anim != null:
		anim.material = _tint_material
		anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if anim.sprite_frames != null and anim.sprite_frames.has_animation("idle_down"):
			anim.play("idle_down")


func set_weapon_keys(keys: Array) -> void:
	for w in _weapons:
		if is_instance_valid(w.get("snd")):
			(w["snd"] as Node).queue_free()
	_weapons.clear()
	if _puppet == null:
		return
	var valid: Array = []
	for k: Variant in keys:
		var key: String = str(k)
		if RemotePlayerScript.WEAPON_SCENES.get(key) != null and valid.size() < RemotePlayerScript.MAX_WEAPON_ICONS:
			valid.append(key)
	_puppet.call("update_weapon_visuals", valid, {})
	var icons: Array = _puppet.get("_weapon_icons")
	for i in range(mini(valid.size(), icons.size())):
		var key: String = str(valid[i])
		var root: Node = (RemotePlayerScript.WEAPON_SCENES[key] as PackedScene).instantiate()
		var interval: float = float(root.get("fire_rate")) if "fire_rate" in root else 1.0
		if key == "yay":
			interval /= 0.85
		interval /= GameManager.WEAPON_ATTACK_SPEED_MULT
		var ratio: float = float(root.get("card_damage_bonus_ratio")) if "card_damage_bonus_ratio" in root else 1.0
		if key == "pompali":
			ratio *= 3.0
		elif key == "boomerang":
			ratio *= CHAKRAM_SAW_RATIO
		var is_melee: bool = key in MELEE_KEYS
		var reach: float = MELEE_REACH
		if key == "uzunkilic":
			reach = UZUNKILIC_REACH
		elif key == "mizrak":
			reach = MIZRAK_REACH
		elif not is_melee:
			var ar: float = float(root.get("attack_range")) if "attack_range" in root else 0.0
			reach = ar * 0.9 if ar > 0.0 else DEFAULT_RANGED_RANGE
		var snd: Node = root.get_node_or_null("AttackSound")
		if snd != null:
			root.remove_child(snd)
			snd.owner = null
			add_child(snd)
		root.free()
		var icon: Node2D = icons[i] as Node2D
		if is_instance_valid(icon):
			icon.material = _tint_material
		interval = maxf(0.25, interval)
		_weapons.append({"icon": icon, "key": key, "melee": is_melee, "idx": i, "snd": snd,
			"interval": interval, "ratio": ratio, "reach": reach,
			"info": attack_info(key), "timer": randf_range(0.3, 1.0) * interval})
	_recompute_preferred_dist()


func _recompute_preferred_dist() -> void:
	var min_ranged: float = INF
	for w in _weapons:
		if not w["melee"]:
			min_ranged = minf(min_ranged, float(w["reach"]))
	_preferred_dist = clampf(min_ranged * 0.7, 110.0, 230.0) if min_ranged < INF else MELEE_PREFERRED_DIST


func _update_weapon_icons(_delta: float) -> void:
	if _puppet == null:
		return
	var target: Node2D = _target if (_target and is_instance_valid(_target)) else _find_nearest_player()
	var seen: bool = target != null and global_position.distance_to(target.global_position) <= WEAPONS_OUT_DIST
	_puppet.set("copy_aim_target", target if seen else null)
	_puppet.set_meta(WeaponFollowMath.META_SCAN, {"t": Time.get_ticks_msec(), "seen": seen,
		"focus": target.global_position if seen else null})


func _puppet_fire(slot: int, dir: Vector2, is_melee: bool, target_pos: Vector2, crit: bool) -> void:
	if _puppet == null or slot < 0 or slot >= _weapons.size():
		return
	var w: Dictionary = _weapons[slot]
	var key: String = str(w["key"])
	var reach: float = float(w["reach"])
	var data: Dictionary = {"slot_index": slot, "direction_x": dir.x, "direction_y": dir.y, "is_melee": is_melee,
		"attack_range": reach, "crit": crit, "target_pos_x": target_pos.x, "target_pos_y": target_pos.y}
	if is_melee:
		match key:
			"uzunkilic", "katana":
				_sword_side = -_sword_side
				data["sword_side"] = _sword_side
				data["sword_size"] = 1.0
				data["sword_speed"] = 1.0
			"dagger":
				data["dagger_speed"] = 1.0
				data["dagger_size"] = 1.0
			"topuz":
				data["topuz_speed"] = 1.0
				data["topuz_size"] = 1.0
			"pence":
				data["pence_speed"] = 1.0
				data["pence_size"] = 1.0
	_puppet.call("_animate_weapon_fire_full", data)
	var snd: Variant = w.get("snd")
	if is_instance_valid(snd):
		if (snd as Node).has_method("play_swing"):
			(snd as Node).call("play_swing")
		elif snd is AudioStreamPlayer2D:
			(snd as AudioStreamPlayer2D).pitch_scale = randf_range(0.9, 1.1)
			(snd as AudioStreamPlayer2D).play()


func _process_attacks(delta: float, target: Node2D, dist: float) -> void:
	if source_player and is_instance_valid(source_player):
		var db: Variant = source_player.get("damage_bonus")
		if db != null:
			damage_bonus = float(db)
	if _weapons.is_empty():
		_fallback_attack_timer -= delta
		if dist <= MELEE_REACH and _fallback_attack_timer <= 0.0:
			_fallback_attack_timer = 1.0
			_melee_hit(target, _weapon_hit_damage(1.0))
		return
	var shot_checked: bool = false
	var shot_clear: bool = false
	for w in _weapons:
		if not is_instance_valid(w["icon"]):
			continue
		w["timer"] = float(w["timer"]) - delta
		if float(w["timer"]) > 0.0 or dist > float(w["reach"]):
			continue
		if not w["melee"]:
			if not shot_checked:
				shot_checked = true
				shot_clear = not EnemyPathingScript.line_blocked(global_position, target.global_position)
			if not shot_clear:
				continue
		w["timer"] = float(w["interval"]) * _source_interval_mult() * randf_range(0.95, 1.1)
		var dmg: float = _weapon_hit_damage(float(w["ratio"]))
		var crit: bool = _last_crit
		var slot: int = int(w["idx"])
		if w["melee"]:
			var from_icon: Vector2 = (w["icon"] as Node2D).global_position
			var swing_dir: Vector2 = (target.global_position - from_icon).normalized()
			if swing_dir == Vector2.ZERO:
				swing_dir = Vector2.RIGHT
			_puppet_fire(slot, swing_dir, true, target.global_position, crit)
			_melee_hit(target, dmg)
			if NetworkManager.net_active(self):
				NetworkManager.broadcast_world_event_copy_swing.rpc(mission_id, copy_index, slot, swing_dir, target.global_position, crit)
		else:
			_fire_at(target, (w["icon"] as Node2D).global_position, dmg, w, crit)


func _weapon_hit_damage(ratio: float) -> float:
	var dmg: float = damage_bonus * ratio * (1.0 - resist_now())
	_last_crit = randf() < BASE_CRIT_CHANCE + _source_stat("crit_chance_bonus")
	if _last_crit:
		dmg *= BASE_CRIT_DAMAGE + _source_stat("crit_damage_bonus")
	return maxf(1.0, dmg)


func _source_interval_mult() -> float:
	if source_player and is_instance_valid(source_player) and source_player.has_method("get_attack_interval_mult"):
		return clampf(float(source_player.call("get_attack_interval_mult")), 0.1, 3.0)
	return 1.0


func _source_stat(prop: String) -> float:
	if source_player and is_instance_valid(source_player):
		var v: Variant = source_player.get(prop)
		if v != null:
			return float(v)
	return 0.0


func _melee_hit(target: Node2D, dmg: float) -> void:
	if target and is_instance_valid(target) and target.has_method("take_damage"):
		target.take_damage(dmg, self)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_process_dots(delta)
	if is_dead:
		return
	if not _is_host_simulated:
		if _has_net_pos:
			var before: Vector2 = global_position
			global_position = global_position.lerp(_net_pos, 1.0 - exp(-NET_SMOOTHING * delta))
			var near: Node2D = _find_nearest_player()
			var face: Vector2 = (near.global_position - global_position) * 0.001 if near else Vector2.ZERO
			_update_move_anim((global_position - before) / maxf(delta, 0.0001), face)
		_update_weapon_icons(delta)
		return
	_lifetime_left -= delta
	if _lifetime_left <= 0.0:
		_expire()
		return
	delta = EnemyTime.dt(delta)
	_process_shield_regen(delta)
	if not _target or not is_instance_valid(_target) or _target.get("is_dead") == true or _target.get("is_downed") == true \
			or GameManager.is_position_in_merchant_zone(_target.global_position):
		_target = _find_nearest_player()
		_has_perception = false
	if source_player and is_instance_valid(source_player) and source_player.has_method("get_base_move_speed"):
		move_speed = float(source_player.call("get_base_move_speed"))
	if Time.get_ticks_msec() < _slow_until_msec:
		move_speed *= 1.0 - _slow_pct
	var desired := Vector2.ZERO
	if _target and not _is_disabled_now():
		_track_target(delta)
		desired = _desired_direction(delta)
		_process_attacks(delta, _target, global_position.distance_to(_target.global_position))
	velocity = velocity.move_toward(desired * move_speed, ACCEL * delta)
	var walk_velocity: Vector2 = velocity
	velocity = (velocity + _knockback_velocity) * EnemyTime.scale
	_block_walls()
	move_and_slide()
	velocity = walk_velocity
	_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, Enemy.KNOCKBACK_DECAY * delta)
	_keep_out_of_merchant_zone()
	_clamp_to_map()
	var look: Vector2 = Vector2.ZERO
	if _target:
		look = (_target.global_position - global_position) * 0.001
	_update_move_anim(velocity, look)
	_update_weapon_icons(delta)
	_sync_timer -= EnemyTime.real(delta)
	if _sync_timer <= 0.0:
		_sync_timer = SYNC_INTERVAL
		if NetworkManager.net_active(self):
			NetworkManager.broadcast_world_event_copy_state.rpc(mission_id, copy_index, global_position, true,
				health / max_health, shield / maxf(max_shield, 0.001))


func _process_shield_regen(delta: float) -> void:
	_no_damage_timer += delta
	if _no_damage_timer < SHIELD_REGEN_DELAY or shield >= max_shield:
		return
	shield = minf(max_shield, shield + max_shield * SHIELD_REGEN_PER_SEC * delta)
	if _overhead_bar:
		_overhead_bar.call("set_shield", shield, max_shield)


func _track_target(delta: float) -> void:
	var tp: Vector2 = _target.global_position
	if _has_perception:
		var inst_vel: Vector2 = (tp - _target_last_pos) / maxf(delta, 0.0001)
		if inst_vel.length() < 1000.0:
			_target_vel = _target_vel.lerp(inst_vel, clampf(delta * 6.0, 0.0, 1.0))
	_target_last_pos = tp
	_reaction_timer -= delta
	if not _has_perception or _reaction_timer <= 0.0:
		_reaction_timer = randf_range(REACTION_MIN, REACTION_MAX)
		_perceived_pos = tp + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * PERCEPTION_JITTER
		_has_perception = true


func _desired_direction(delta: float) -> Vector2:
	var to_t: Vector2 = _perceived_pos - global_position
	var dist: float = to_t.length()
	if dist < 0.5:
		return Vector2.ZERO
	var to_n: Vector2 = to_t / dist
	if EnemyPathingScript.line_blocked(global_position, _perceived_pos):
		var routed: Vector2 = _route_dir(delta)
		return routed if routed != Vector2.ZERO else to_n
	_route = PackedVector2Array()
	_mode_timer -= delta
	if dist > FAR_CHASE_DIST:
		_mode = MODE_APPROACH
		_mode_timer = 0.0
	elif _mode_timer <= 0.0 or _mode == MODE_APPROACH:
		_pick_mode(to_n)
	match _mode:
		MODE_HOLD:
			if dist < _preferred_dist * 0.5:
				return -to_n
			return Vector2.ZERO
		MODE_REPOSITION:
			var to_p: Vector2 = _reposition_point - global_position
			if to_p.length() < 14.0:
				_mode_timer = 0.0
				return Vector2.ZERO
			return to_p.normalized()
		MODE_STRAFE:
			var radial: float = clampf((dist - _preferred_dist) / 70.0, -1.0, 1.0)
			var tangent: Vector2 = to_n.orthogonal() * _strafe_sign
			return (to_n * radial + tangent * 0.85).normalized()
	return to_n


func _pick_mode(to_n: Vector2) -> void:
	var r: float = randf()
	var melee_only: bool = _preferred_dist <= MELEE_PREFERRED_DIST
	if r < (0.6 if melee_only else 0.5):
		_mode = MODE_STRAFE
		_mode_timer = randf_range(1.0, 2.6)
		if randf() < 0.55:
			_strafe_sign = -_strafe_sign
	elif r < (0.75 if melee_only else 0.72):
		_mode = MODE_HOLD
		_mode_timer = randf_range(0.35, 0.9)
	else:
		_mode = MODE_REPOSITION
		_mode_timer = randf_range(1.0, 2.0)
		var ang: float = (-to_n).angle() + randf_range(0.7, 1.75) * (1.0 if randf() < 0.5 else -1.0)
		var d: float = _preferred_dist * randf_range(0.85, 1.2)
		_reposition_point = _perceived_pos + Vector2.from_angle(ang) * d
		if GameManager.is_position_blocked_by_walls(_reposition_point):
			_mode = MODE_STRAFE


func _route_dir(delta: float) -> Vector2:
	_route_timer -= delta
	if (_route.is_empty() or _route_timer <= 0.0) and EnemyPathingScript.can_request():
		_route = EnemyPathingScript.find_path(global_position, _perceived_pos)
		_route_index = 0
		_route_timer = ROUTE_REPLAN
	while _route_index < _route.size() and global_position.distance_to(_route[_route_index]) < ROUTE_WAYPOINT_REACHED:
		_route_index += 1
	if _route_index >= _route.size():
		return Vector2.ZERO
	return (_route[_route_index] - global_position).normalized()


func _block_walls() -> void:
	if velocity.length_squared() < 0.01 or GameManager.is_position_blocked_by_walls(global_position):
		return
	var probe: float = 12.0
	if velocity.x != 0.0 and GameManager.is_position_blocked_by_walls(global_position + Vector2(signf(velocity.x) * probe, 0.0)):
		velocity.x = 0.0
		_strafe_sign = -_strafe_sign
	if velocity.y != 0.0 and GameManager.is_position_blocked_by_walls(global_position + Vector2(0.0, signf(velocity.y) * probe)):
		velocity.y = 0.0
		_strafe_sign = -_strafe_sign


func _keep_out_of_merchant_zone() -> void:
	if not GameManager.merchant_zone_active:
		return
	var from_center: Vector2 = global_position - GameManager.merchant_zone_pos
	var dist: float = from_center.length()
	if dist >= GameManager.MERCHANT_ZONE_RADIUS:
		return
	var out_dir: Vector2 = from_center / dist if dist > 0.5 else Vector2.RIGHT
	global_position = GameManager.merchant_zone_pos + out_dir * (GameManager.MERCHANT_ZONE_RADIUS + 1.0)


func _clamp_to_map() -> void:
	var rect: Rect2 = GameManager.get_map_world_rect()
	if rect.size == Vector2.ZERO:
		return
	global_position = global_position.clamp(rect.position, rect.end)


const BoltScript := preload("res://scripts/mission_copy_bolt.gd")


func _update_move_anim(move: Vector2, face: Vector2 = Vector2.ZERO) -> void:
	if anim == null or anim.sprite_frames == null or is_dead:
		return
	var moving: bool = move.length() > 5.0
	var look: Vector2 = move if moving else face
	if look.length() > 0.0001:
		_facing = CharAnim.steer_facing(_facing, look) if moving else CharAnim.facing_of(look)
	if CharAnim.is_action_anim(String(anim.animation)) and anim.is_playing():
		anim.speed_scale = 1.0
		return
	var prefix: String = "walk_" if moving else "idle_"
	var clip: String = prefix + _facing
	if not anim.sprite_frames.has_animation(clip):
		clip = ("run_" if moving else "idle_") + _facing
	if anim.sprite_frames.has_animation(clip) and anim.animation != StringName(clip):
		anim.play(clip)
	anim.speed_scale = clampf(move.length() / Characters.BASE_MOVE_SPEED, 0.7, 1.25) if moving else 1.0


func _play_hurt() -> void:
	if anim == null or anim.sprite_frames == null:
		return
	var now: int = Time.get_ticks_msec()
	if now - _hurt_msec < HURT_ANIM_MIN_MSEC:
		return
	var clip: String = CharAnim.pick(anim.sprite_frames, ["hurt_" + _facing])
	if clip == "":
		return
	_hurt_msec = now
	anim.speed_scale = 1.0
	anim.play(clip)


func _flash_hit() -> void:
	if anim == null:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	anim.modulate = HIT_FLASH
	_flash_tween = create_tween()
	_flash_tween.tween_property(anim, "modulate", Color.WHITE, 0.14)


func _fire_at(target: Node2D, from_pos: Vector2, dmg: float, w: Dictionary = {}, crit: bool = false) -> void:
	var key: String = str(w.get("key", ""))
	var info: Dictionary = w.get("info", {})
	var slot: int = int(w.get("idx", -1))
	var tp: Vector2 = target.global_position
	if info.get("beam") != null:
		var beam_dir: Vector2 = (tp - from_pos).normalized() if tp.distance_to(from_pos) > 1.0 else Vector2.RIGHT
		_puppet_fire(slot, beam_dir, false, tp, crit)
		_melee_hit(target, dmg)
		spawn_bolt(from_pos, tp, 0.0, self, true, key)
		if NetworkManager.net_active(self):
			NetworkManager.broadcast_world_event_copy_bolt.rpc(from_pos, tp, key)
			NetworkManager.broadcast_world_event_copy_swing.rpc(mission_id, copy_index, slot, beam_dir, tp, crit)
		return
	var speed: float = float(info.get("speed", BOLT_SPEED))
	var t_flight: float = from_pos.distance_to(tp) / maxf(speed, 1.0)
	var aim: Vector2 = tp + _target_vel * t_flight * AIM_LEAD
	var dir: Vector2 = (aim - from_pos).normalized() if aim.distance_to(from_pos) > 1.0 else Vector2.RIGHT
	var end_pos: Vector2 = from_pos + dir * (from_pos.distance_to(aim) + 140.0)
	_puppet_fire(slot, dir, false, aim, crit)
	spawn_bolt(from_pos, end_pos, dmg, self, false, key)
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_world_event_copy_bolt.rpc(from_pos, end_pos, key)
		NetworkManager.broadcast_world_event_copy_swing.rpc(mission_id, copy_index, slot, dir, aim, crit)


static var _attack_info_cache: Dictionary = {}


static func attack_info(key: String) -> Dictionary:
	if _attack_info_cache.has(key):
		return _attack_info_cache[key]
	var info: Dictionary = {}
	var scene: PackedScene = RemotePlayerScript.WEAPON_SCENES.get(key)
	if scene != null:
		var root: Node = scene.instantiate()
		info = {"proj": null, "speed": BOLT_SPEED, "scale": 1.0, "rot": 0.0, "beam": null}
		var ps: Variant = root.get("projectile_scene") if "projectile_scene" in root else null
		if ps is PackedScene:
			info["proj"] = ps
			var p: Node = (ps as PackedScene).instantiate()
			if "speed" in p and float(p.get("speed")) > 0.0:
				info["speed"] = float(p.get("speed"))
			var imp: Variant = p.get("impact_scene") if "impact_scene" in p else null
			var imp_sounds: Variant = p.get("impact_sounds") if "impact_sounds" in p else null
			if imp is PackedScene or (imp_sounds is Array and not (imp_sounds as Array).is_empty()):
				info["impact"] = {"scene": imp if imp is PackedScene else null,
					"scale": float(p.get("impact_scale")) if "impact_scale" in p else 1.0,
					"offset": Vector2(p.get("impact_offset")) if "impact_offset" in p else Vector2.ZERO,
					"face": bool(p.get("impact_face_direction")) if "impact_face_direction" in p else false,
					"max_alive": int(p.get("impact_max_alive")) if "impact_max_alive" in p else 0,
					"sounds": (imp_sounds as Array) if imp_sounds is Array else [],
					"db": float(p.get("impact_sound_volume_db")) if "impact_sound_volume_db" in p else -8.79}
			p.free()
			if "ranged_projectile_scale_mult" in root:
				info["scale"] = float(root.get("ranged_projectile_scale_mult"))
			if "ranged_projectile_rotation_offset" in root:
				info["rot"] = float(root.get("ranged_projectile_rotation_offset"))
		var bs: Variant = root.get("beam_scene") if "beam_scene" in root else null
		if bs is PackedScene:
			info["beam"] = bs
		root.free()
	_attack_info_cache[key] = info
	return info


static func spawn_bolt(from_pos: Vector2, to_pos: Vector2, damage: float, source: Node2D, cosmetic: bool, key: String = "") -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var info: Dictionary = attack_info(key) if key != "" else {}
	if info.get("beam") != null:
		_spawn_beam_fx(info["beam"] as PackedScene, from_pos, to_pos)
		return
	var visual: Dictionary = {}
	if info.get("proj") != null:
		visual = {"proj": info["proj"], "speed": info["speed"], "scale": info["scale"], "rot": info["rot"], "impact": info.get("impact", {})}
	var bolt := Node2D.new()
	bolt.set_script(BoltScript)
	bolt.call("setup", from_pos, to_pos, damage, source, cosmetic, visual)
	tree.current_scene.add_child(bolt)
	bolt.global_position = from_pos


const BEAM_FX_SECONDS := 0.45


static func _spawn_beam_fx(scene: PackedScene, from_pos: Vector2, to_pos: Vector2) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var fx: Node2D = scene.instantiate() as Node2D
	if fx == null:
		return
	tree.current_scene.add_child(fx)
	if fx.has_method("setup_network"):
		fx.call("setup_network", to_pos, {"from_pos": from_pos})
	var beam: WeakRef = weakref(fx)
	tree.create_timer(BEAM_FX_SECONDS).timeout.connect(func() -> void:
		var live: Node = beam.get_ref()
		if live != null:
			live.queue_free())


func _find_nearest_player() -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	for group_name in ["player", "remote_players"]:
		for p: Node in get_tree().get_nodes_in_group(group_name):
			if not is_instance_valid(p) or p.get("is_dead") == true or p.get("is_downed") == true:
				continue
			if GameManager.is_position_in_merchant_zone((p as Node2D).global_position):
				continue
			var d: float = global_position.distance_to((p as Node2D).global_position)
			if d < best_d:
				best_d = d
				best = p
	return best


func take_damage(amount: float, is_crit: bool = false, _shield_pen_percent: float = 0.0, is_area: bool = false) -> void:
	var bl_src: String = BalanceLogScript.take_src()
	if is_dead:
		return
	_credit_local_dealer(amount * (1.0 - resist_now()), is_crit, is_area, bl_src)
	if not _is_host_simulated:
		if NetworkManager.net_active(self):
			NetworkManager.request_world_event_copy_damage.rpc_id(NetworkManager._host_peer_id(), mission_id, copy_index, amount)
		return
	_apply_hit(amount)


func _apply_hit(amount: float) -> void:
	if is_dead:
		return
	var dmg: float = amount * (1.0 - resist_now())
	_no_damage_timer = 0.0
	if shield > 0.0:
		var absorbed: float = minf(shield, dmg * SHIELD_ABSORB_RATIO)
		shield -= absorbed
		dmg -= absorbed
	health = max(0.0, health - dmg)
	if _overhead_bar:
		_overhead_bar.call("set_health", health, max_health)
		_overhead_bar.call("set_shield", shield, max_shield)
	if health <= 0.0:
		_die()
	else:
		_play_hurt()
		_flash_hit()


func _credit_local_dealer(shown: float, is_crit: bool, is_area: bool, bl_src: String) -> void:
	if shown <= 0.0:
		return
	var dealer: Node = get_tree().get_first_node_in_group("player")
	if dealer:
		if "match_damage_dealt" in dealer:
			dealer.match_damage_dealt += shown
			BalanceLogScript.on_hit(bl_src, shown, is_crit)
		if dealer.has_method("on_dealer_hit"):
			dealer.on_dealer_hit(shown, is_area)
	_spawn_damage_number(shown, is_crit)


const DMG_SPAWN_OFFSET := Vector2(0, -36)
const DMG_MAX_LIVE := 5
var _dmg_ids: Array[int] = []


func _spawn_damage_number(amount: float, is_crit: bool) -> void:
	if not UISound.damage_number_allowed(is_crit):
		return
	var dn = DamageNumbersScript.get_instance(get_tree())
	if dn == null:
		return
	var kind: int = DamageNumbersScript.KIND_CRIT if is_crit else DamageNumbersScript.KIND_HIT
	dn.spawn_hit(self, global_position + DMG_SPAWN_OFFSET, int(round(amount)), kind, _dmg_ids, DMG_MAX_LIVE, max_health)


const ELEMENT_DOT_TICK := 1.0
const BLEED_FOREVER := 9999.0
var _dots: Dictionary = {}
var _dot_timer: float = ELEMENT_DOT_TICK
var _stun_until_msec: int = 0
var _frozen_until_msec: int = 0
var _refreeze_ready_msec: int = 0
var _slow_pct: float = 0.0
var _slow_until_msec: int = 0


func apply_element(kind: String, p: Dictionary) -> void:
	if is_dead:
		return
	var now: int = Time.get_ticks_msec()
	match kind:
		"burn":
			_add_dot("burn", float(p.get("tick", 1.0)), 1, maxi(1, int(p.get("max_stacks", 1))), float(p.get("dur", 3.0)), now)
		"poison":
			_add_dot("poison", float(p.get("dps", 1.0)), clampi(int(p.get("stacks", 1)), 1, 50), 50, float(p.get("dur", 10.0)), now)
		"bleed":
			_add_dot("bleed", float(p.get("tick", 1.0)), maxi(1, int(p.get("stacks", 1))), maxi(1, int(p.get("cap", 10))), BLEED_FOREVER, now)
		"freeze":
			var lockout: float = float(p.get("lockout", 0.0))
			if lockout <= 0.0 or now >= _refreeze_ready_msec:
				_frozen_until_msec = maxi(_frozen_until_msec, now + int(float(p.get("dur", 1.5)) * 1000.0))
				if lockout > 0.0:
					_refreeze_ready_msec = _frozen_until_msec + int(lockout * 1000.0)
		"stun":
			_stun_until_msec = maxi(_stun_until_msec, now + int(float(p.get("dur", 0.5)) * 1000.0))
		"slow":
			_slow_pct = clampf(float(p.get("pct", 0.3)), 0.0, 0.9)
			_slow_until_msec = now + int(float(p.get("dur", 1.5)) * 1000.0)
		"knock":
			apply_knockback_distance(Vector2(p.get("dir", Vector2.RIGHT)), float(p.get("dist", 0.0)))


func _add_dot(kind: String, per: float, add: int, cap: int, dur: float, now: int) -> void:
	var d: Dictionary = _dots.get(kind, {"per": per, "stacks": 0, "until": 0})
	if int(d["until"]) < now:
		d["stacks"] = 0
	d["per"] = maxf(float(d["per"]), per)
	d["stacks"] = mini(cap, int(d["stacks"]) + add)
	d["until"] = maxi(int(d["until"]), now + int(dur * 1000.0))
	_dots[kind] = d


func _process_dots(delta: float) -> void:
	if _dots.is_empty():
		return
	_dot_timer -= delta
	if _dot_timer > 0.0:
		return
	_dot_timer = ELEMENT_DOT_TICK
	var now: int = Time.get_ticks_msec()
	var total: float = 0.0
	for kind in _dots.keys():
		var d: Dictionary = _dots[kind]
		if int(d["until"]) < now:
			_dots.erase(kind)
			continue
		total += float(d["per"]) * int(d["stacks"])
	if total > 0.0:
		take_damage(total, false, 0.0, true)


func _is_disabled_now() -> bool:
	var now: int = Time.get_ticks_msec()
	return now < _stun_until_msec or now < _frozen_until_msec


func is_burning() -> bool:
	return _dots.has("burn") and int(_dots["burn"]["until"]) >= Time.get_ticks_msec()


func is_poisoned() -> bool:
	return _dots.has("poison") and int(_dots["poison"]["until"]) >= Time.get_ticks_msec()


func is_frozen_now() -> bool:
	return Time.get_ticks_msec() < _frozen_until_msec


var mark_stacks: int = 0
var _mark_until_msec: int = 0


func apply_burn(tick_damage: float, duration: float) -> void:
	apply_element("burn", {"tick": tick_damage, "dur": duration})


func apply_poison(dps_per_stack: float, max_stacks: float, duration: float) -> void:
	apply_element("poison", {"dps": dps_per_stack, "dur": duration, "stacks": 1})


func apply_bee_poison(tick_damage_per_stack: float, _plague: bool = false) -> void:  ## enemy.gd ile aynı imza (Oakley arı muhafızı 2 argümanla çağırır, madde 1305)
	apply_element("poison", {"dps": tick_damage_per_stack, "dur": 5.0, "stacks": 1})


func apply_bleed(tick_damage_per_stack: float, stacks_to_add: int, max_stacks: int) -> void:
	apply_element("bleed", {"tick": tick_damage_per_stack, "stacks": stacks_to_add, "cap": max_stacks})


func apply_slow(percent: float, duration: float, _allow_boss: bool = false) -> void:
	apply_element("slow", {"pct": minf(percent, 0.8), "dur": duration})


func apply_frost_slow(percent: float, duration: float) -> void:
	apply_element("slow", {"pct": minf(percent, 0.8), "dur": duration})


func apply_chill(_stacks_to_add: int) -> void:
	apply_element("slow", {"pct": 0.15, "dur": Enemy.CHILL_DURATION})


func apply_stun(duration: float) -> void:
	apply_element("stun", {"dur": duration})


func apply_freeze_full(duration: float, _allow_boss: bool = false) -> void:
	apply_element("freeze", {"dur": duration})


func apply_madness(_duration: float) -> void:
	pass


func apply_root(duration: float, _style: int = 0) -> void:
	apply_element("slow", {"pct": 0.9, "dur": duration})


func apply_skill_push(dir: Vector2, distance: float, _ult: bool = false) -> void:
	apply_knockback_distance(dir, distance)


func apply_element_host(kind: String, p: Dictionary, _attacker_peer: int) -> void:
	apply_element(kind, p)


func apply_fear(_source_pos: Vector2, _duration: float = 0.0) -> void:
	pass


func apply_fear_wander(_duration: float, _affect_boss: bool = false) -> void:
	pass


func apply_taunt(_duration: float, _taunter: Node2D = null) -> void:
	pass


func set_ability_invisible(_on: bool) -> void:
	pass


func is_shocked() -> bool:
	return false


func apply_mark_stack(max_stacks: int) -> void:
	if is_dead:
		return
	if Time.get_ticks_msec() > _mark_until_msec:
		mark_stacks = 0
	mark_stacks = mini(mark_stacks + Enemy.MARK_STACKS_PER_HIT, max_stacks)
	_mark_until_msec = Time.get_ticks_msec() + int(Enemy.MARK_DURATION * 1000.0)


func get_mark_damage_mult() -> float:
	if Time.get_ticks_msec() > _mark_until_msec:
		mark_stacks = 0
	return 1.0 + mark_stacks * Enemy.MARK_PERCENT_PER_STACK


func try_shaman_weapon_burn() -> bool:
	var dealer: Node = get_tree().get_first_node_in_group("player")
	if not (dealer and "damage_bonus" in dealer and dealer is Node2D):
		return false
	for totem in get_tree().get_nodes_in_group("shaman_totems"):
		if not is_instance_valid(totem) or not (totem is Node2D):
			continue
		var totem_r: float = float(totem.get("totem_radius")) if "totem_radius" in totem else 0.0
		if totem_r > 0.0 and (totem as Node2D).global_position.distance_to((dealer as Node2D).global_position) <= totem_r:
			apply_burn(float(dealer.damage_bonus) * 0.10, 3.0)
			return true
	return false


func take_damage_host(amount: float, _is_crit: bool, _shield_pen_percent: float, _attacker_id: int = 0) -> void:
	_apply_hit(amount)


func get_overhead_bar_offset() -> float:
	return -30.0


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_world_event_copy_state.rpc(mission_id, copy_index, global_position, false, 0.0, 0.0)
	_vanish(true)


func _expire() -> void:
	if is_dead:
		return
	is_dead = true
	if NetworkManager.net_active(self):
		NetworkManager.broadcast_world_event_copy_state.rpc(mission_id, copy_index, global_position, false, 0.0, 0.0)
	_vanish(false)


func _vanish(play_death: bool) -> void:
	if _vanishing:
		return
	_vanishing = true
	is_dead = true
	set_physics_process(false)
	remove_from_group("enemies")
	remove_from_group("mission_copies")
	collision_layer = 0
	if _overhead_bar:
		_overhead_bar.visible = false
	if _puppet == null or not is_instance_valid(_puppet):
		queue_free()
		return
	_puppet.set("copy_aim_target", null)
	_puppet.set_meta(WeaponFollowMath.META_SCAN, {"t": Time.get_ticks_msec(), "seen": false, "focus": null})
	if play_death and anim != null and anim.sprite_frames != null:
		var clip: String = CharAnim.pick(anim.sprite_frames, ["death_" + _facing, "downed_" + _facing])
		if clip != "":
			anim.speed_scale = 1.0
			anim.play(clip)
	var tw := create_tween()
	tw.tween_interval(DEATH_FADE_SECONDS * 0.4 if play_death else 0.0)
	tw.tween_property(_puppet, "modulate:a", 0.0, DEATH_FADE_SECONDS)
	tw.tween_callback(queue_free)


func _on_net_swing(mid: int, idx: int, slot: int, dir: Vector2, target_pos: Vector2, crit: bool) -> void:
	if _is_host_simulated or is_dead or mid != mission_id or idx != copy_index:
		return
	if slot < 0 or slot >= _weapons.size():
		return
	_puppet_fire(slot, dir, bool(_weapons[slot]["melee"]), target_pos, crit)


var _knockback_velocity: Vector2 = Vector2.ZERO
var _last_knockback_msec: int = -100000

func apply_knockback_distance(dir: Vector2, distance: float) -> void:
	if distance <= 0.0 or is_dead:
		return
	if not _is_host_simulated:
		if NetworkManager.net_active(self):
			NetworkManager.request_world_event_copy_knockback.rpc_id(NetworkManager._host_peer_id(), mission_id, copy_index, dir, distance)
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	var now_msec: int = Time.get_ticks_msec()
	var repeat_mult: float = Enemy.KNOCKBACK_REPEAT_MULT if (now_msec - _last_knockback_msec) < int(Enemy.KNOCKBACK_REPEAT_WINDOW * 1000.0) else 1.0
	_last_knockback_msec = now_msec
	var v0: float = sqrt(2.0 * Enemy.KNOCKBACK_DECAY * minf(distance * Enemy.KNOCKBACK_DISTANCE_MULT * repeat_mult, Enemy.KNOCKBACK_DISTANCE_MAX))
	var along: float = _knockback_velocity.dot(d)
	if along < v0:
		_knockback_velocity += d * (v0 - maxf(along, 0.0))


func apply_knockback_force(dir: Vector2, force: float) -> void:
	if force <= 0.0 or is_dead or not _is_host_simulated:
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	_knockback_velocity += d * force
	if _knockback_velocity.length() > Enemy.KNOCKBACK_MAX_SPEED:
		_knockback_velocity = _knockback_velocity.normalized() * Enemy.KNOCKBACK_MAX_SPEED


func _on_remote_knockback(mid: int, idx: int, dir: Vector2, distance: float) -> void:
	if not _is_host_simulated or mid != mission_id or idx != copy_index:
		return
	apply_knockback_distance(dir, distance)


func _on_remote_damage(mid: int, idx: int, amount: float) -> void:
	if not _is_host_simulated or mid != mission_id or idx != copy_index:
		return
	_apply_hit(amount)


func _on_net_state(mid: int, idx: int, pos: Vector2, alive: bool, health_ratio: float, shield_ratio: float) -> void:
	if _is_host_simulated or mid != mission_id or idx != copy_index:
		return
	if not alive:
		_vanish(true)
		return
	if not _has_net_pos or global_position.distance_to(pos) > NET_SNAP_DISTANCE:
		global_position = pos
	_net_pos = pos
	_has_net_pos = true
	health = max_health * clampf(health_ratio, 0.0, 1.0)
	shield = max_shield * clampf(shield_ratio, 0.0, 1.0)
	if _overhead_bar:
		_overhead_bar.call("set_health", health, max_health)
		_overhead_bar.call("set_shield", shield, max_shield)
