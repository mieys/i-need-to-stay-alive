extends RefCounted


const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const GlowScript := preload("res://scripts/boss_glow.gd")
const PembeWallScript := preload("res://scripts/pembe_wall.gd")
const MissionSpotsScript := preload("res://scripts/mission_spots.gd")
const CastleWavesScript := preload("res://scripts/castle_waves.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const BossSfxScript := preload("res://scripts/boss_sfx.gd")

enum S { HOVER, FIRE, BEAM, DASH_IN, STRIKE, DASH_OUT, HEAL }

const FIREBALL_DAMAGE := 200.0
const BEAM_DAMAGE := 100.0
const MELEE_DAMAGE := 150.0
const HOVER_DIST := 190.0
const HOVER_X_STRETCH := 1.4
const HOVER_UP_SQUASH := 1.5
const HOVER_SPEED := 150.0
const STRAFE_SPEED := 70.0
const MUZZLE := Vector2(0.0, -21.0)
const GLOW_RADIUS := 95.0
const LAND_PROBE := 72.0
const LAND_SLACK := 56.0
const LAND_TURNS: Array[float] = [0.6, -0.6, 1.2, -1.2, 1.8, -1.8, 2.5, -2.5]
const FIRE_RANGE := 560.0

const FIRE_CD_MIN := 5.0
const FIRE_CD_MAX := 7.0
const FIRE_COUNT := 10
const FIRE_COUNT_P2 := 14
const FIRE_GAP := 0.09
const FIRE_WINDUP := 0.4
const FIRE_SPEED := 300.0
const FIRE_SPREAD := 0.1
const FIRE_BLAST := 44.0
const BEAM_FIRST := 8.0
const BEAM_CD_MIN := 16.0
const BEAM_CD_MAX := 20.0
const BEAM_WARN := 1.2
const BEAM_SPIN := 10.0
const BEAM_HALF_ANGLE := 0.35
const BEAM_LENGTH := 820.0
const BEAM_TICK := 0.5
const MELEE_FIRST := 4.0
const MELEE_CD_MIN := 8.0
const MELEE_CD_MAX := 11.0
const DASH_SPEED := 620.0
const STRIKE_RANGE := 70.0
const STRIKE_HIT_AT := 0.2
const STRIKE_TIME := 0.55
const HEAL_CD_MIN := 24.0
const HEAL_CD_MAX := 32.0
const HEAL_TIME := 5.0
const HEAL_PER_SEC := 0.01
const PHASE2_AT := 0.5
const CD_MULT_P2 := 0.65

const LAIR_WAKE := 230.0
const LAIR_HIT_WAKE := 700.0
const LAIR_BOSS_LEASH := 260.0
const LAIR_TARGET_LEASH := 420.0
const LAIR_KITE_TIME := 6.0
const LAIR_KITE_DECAY := 0.5
const LAIR_GONE_TIME := 1.0
const LAIR_RETURN_SPEED := 280.0
const LAIR_HOME_SLACK := 40.0
const LAIR_SYNC := 3.0
const LAIR_BEAM_LENGTH := 420.0

const VOICE_STREAMS: Array[AudioStream] = [preload("res://assets/audio/boss/seytan_ses.wav"), preload("res://assets/audio/boss/seytan_yetenek.wav")]
const VOICE_DB: Array[float] = [-6.2, -3.8]
const VOICE_MAX_DISTANCE := 2200.0
const VOICE_MIN_GAP := 4.3
const VOICE_IDLE_MIN := 14.0
const VOICE_IDLE_MAX := 22.0

var e: Node2D = null
var _state: int = S.HOVER
var _t: float = 0.0
var _v: Vector2 = Vector2.ZERO
var _slot_ready: bool = false
var _fire_cd: float = 2.0
var _beam_cd: float = BEAM_FIRST
var _melee_cd: float = MELEE_FIRST
var _heal_cd: float = 10.0
var _phase2: bool = false
var _fired: int = 0
var _fire_count: int = FIRE_COUNT
var _fire_clock: float = 0.0
var _struck: bool = false
var _hover_sign: float = 1.0
var _glow: Node2D = null
var _voice_since: float = 999.0
var _voice_idle_cd: float = 0.0
var _wing_cd: float = 8.0
var _target: Node2D = null
var _land: Vector2 = Vector2.INF
var _lair: bool = false
var _home: Vector2 = Vector2.ZERO
var _engaged: bool = false
var _kite_t: float = 0.0
var _gone_t: float = 0.0
var _lair_sync: float = 0.0


func setup(owner_enemy: Node2D) -> void:
	e = owner_enemy
	e.set("no_body_block", true)
	_glow = GlowScript.attach(e, GLOW_RADIUS)
	_hover_sign = 1.0 if randf() < 0.5 else -1.0
	var spots: Array = MapProfilesScript.current().get("orman_boss_alanlari", []) if MapProfilesScript.castle_mode() else []
	if not spots.is_empty():
		_lair = true
		_home = spots[0]
		return
	if e.is_inside_tree():
		BossSfxScript.play_event(e, "demon_birth")
	else:
		e.tree_entered.connect(BossSfxScript.play_event.bind(e, "demon_birth"), CONNECT_ONE_SHOT)


func blocks_melee() -> bool:
	return true


func on_boss_event(data: Dictionary) -> void:
	match str(data.get("k", "")):
		"phase2":
			_set_look(true)
			BossSfxScript.play_event(e, "demon_phase2")
		"heal":
			if _glow != null and is_instance_valid(_glow):
				_glow.call("set_glow_color", Color(0.4, 1.0, 0.5) if bool(data.get("on", true)) else (Color(1.0, 0.3, 0.3) if _phase2 else Color(0.5, 0.4, 1.0)))
		"lair":
			_apply_lair_state(bool(data.get("on", false)))
		"lair_power":
			_apply_lair_power(data)
		"voice":
			_play_voice(clampi(int(data.get("v", 0)), 0, VOICE_STREAMS.size() - 1))


func lair_calm() -> bool:
	return _lair and not _engaged and e.global_position.distance_to(_home) <= LAIR_HOME_SLACK


func _apply_lair_state(on: bool) -> void:
	if on:
		e.add_to_group("boss")
	else:
		e.remove_from_group("boss")
	if on == _engaged:
		return
	_engaged = on
	_kite_t = 0.0
	_gone_t = 0.0
	if on:
		BossSfxScript.play_event(e, "demon_birth")
		return
	_set_look(false)
	_v = Vector2.ZERO
	_fire_cd = 2.0
	_beam_cd = BEAM_FIRST
	_melee_cd = MELEE_FIRST
	_heal_cd = 10.0
	_go(S.HOVER)


func _apply_lair_power(data: Dictionary) -> void:
	e.call("_ew_wake")
	var wave: int = int(data.get("w", 1))
	var dm: float = float(data.get("dm", 1.0))
	var dmg_ratio: float = dm / maxf(_dmg_mult(), 0.001)
	var reward_ratio: float = (10.0 + 9.0 * float(wave)) / (10.0 + 9.0 * float(maxi(int(e.get("_current_tier")), 1)))
	e.set("max_health", float(data.get("hp", e.get("max_health"))))
	e.set("item_shield_max", float(data.get("sh", e.get("item_shield_max"))))
	e.set("contact_damage", float(e.get("contact_damage")) * dmg_ratio)
	e.set("ranged_damage", float(e.get("ranged_damage")) * dmg_ratio)
	e.set_meta("boss_damage_mult", dm)
	e.set("_current_tier", wave)
	e.set("xp_value", roundf(float(e.get("xp_value")) * reward_ratio))
	e.set("gold_min", roundi(float(e.get("gold_min")) * reward_ratio))
	e.set("gold_max", roundi(float(e.get("gold_max")) * reward_ratio))
	_refill()


func _refill() -> void:
	e.call("_ew_wake")
	e.set("health", e.get("max_health"))
	e.set("item_shield_hp", e.get("item_shield_max"))
	e.emit_signal("health_changed", e.get("health"), e.get("max_health"))
	e.emit_signal("item_shield_changed", e.get("item_shield_hp"), e.get("item_shield_max"))


func _hurt() -> bool:
	return float(e.get("health")) < float(e.get("max_health")) - 0.5 or float(e.get("item_shield_hp")) < float(e.get("item_shield_max")) - 0.5


func _send_lair(on: bool) -> void:
	_lair_sync = LAIR_SYNC
	e.call("emit_ability_vfx", "boss_event", {"k": "lair", "on": on})


func _lair_tick(delta: float) -> bool:
	_lair_sync -= delta
	if _lair_sync <= 0.0:
		_send_lair(_engaged)
	var target: Node2D = _nearest_target()
	if not _engaged:
		_lair_rest(delta, target)
		return false
	_gone_t = _gone_t + delta if target == null else 0.0
	var dragged: bool = e.global_position.distance_to(_home) > LAIR_BOSS_LEASH \
			or (target != null and target.global_position.distance_to(_home) > LAIR_TARGET_LEASH)
	_kite_t = _kite_t + delta if dragged else maxf(0.0, _kite_t - delta * LAIR_KITE_DECAY)
	if _gone_t < LAIR_GONE_TIME and _kite_t < LAIR_KITE_TIME and CastleWavesScript.on_forest_island(e.global_position):
		return true
	_send_lair(false)
	_refill()
	return false


func _lair_rest(delta: float, target: Node2D) -> void:
	var off: Vector2 = _home - e.global_position
	if off.length() > 1.0:
		e.global_position = e.global_position.move_toward(_home, LAIR_RETURN_SPEED * delta)
		_face(off)
	var home_now: bool = off.length() <= LAIR_HOME_SLACK
	if home_now and target != null:
		var d: float = target.global_position.distance_to(_home)
		if d <= LAIR_WAKE or (d <= LAIR_HIT_WAKE and _hurt()):
			_send_lair(true)
			return
	if _hurt():
		_refill()


func _play_voice(kind: int) -> void:
	if e == null or not is_instance_valid(e) or not e.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = VOICE_STREAMS[kind]
	p.volume_db = VOICE_DB[kind]
	p.max_distance = VOICE_MAX_DISTANCE
	p.pitch_scale = randf_range(0.96, 1.04)
	p.finished.connect(p.queue_free)
	e.add_child(p)
	p.play()


func _sfx(event: String) -> void:
	e.call("emit_ability_vfx", "boss_event", {"k": "sfx", "s": event})


func _voice(ability: bool) -> void:
	if _voice_since < VOICE_MIN_GAP:
		return
	_voice_since = 0.0
	_voice_idle_cd = randf_range(VOICE_IDLE_MIN, VOICE_IDLE_MAX)
	e.call("emit_ability_vfx", "boss_event", {"k": "voice", "v": 1 if ability else 0})


func _set_look(p2: bool) -> void:
	_phase2 = p2
	for spr: CanvasItem in [e.get("frame_sprite"), e.get("anim_sprite")]:
		if spr != null:
			spr.self_modulate = Color(1.0, 0.82, 0.82) if p2 else Color.WHITE
	if _glow != null and is_instance_valid(_glow):
		_glow.call("set_glow_color", Color(1.0, 0.3, 0.3) if p2 else Color(0.5, 0.4, 1.0))


func process(delta: float, _player: Node2D, _dist: float) -> void:
	if not _prepare():
		return
	if _lair and not _lair_tick(delta):
		return
	_t += delta
	_check_phase()
	_voice_since += delta
	_voice_idle_cd -= delta
	_wing_cd -= delta
	if _wing_cd <= 0.0:
		_wing_cd = BossSfxScript.DEMON_WING_EVERY
		_sfx("demon_wing")
	if _voice_idle_cd <= 0.0 and _state == S.HOVER:
		_voice(false)
	var target: Node2D = _nearest_target()
	_target = target
	_fire_cd -= delta
	_beam_cd -= delta
	_melee_cd -= delta
	_heal_cd -= delta
	match _state:
		S.HOVER:
			_process_hover(delta, target)
		S.FIRE:
			_process_fire(delta, target)
		S.BEAM:
			_v = _v.move_toward(Vector2.ZERO, 600.0 * delta)
			_apply_motion(delta, false)
			if _t >= BEAM_WARN + BEAM_SPIN + 0.4:
				_go(S.HOVER)
		S.DASH_IN:
			_process_dash_in(delta, target)
		S.STRIKE:
			_process_strike(delta)
		S.DASH_OUT:
			_process_dash_out(delta, target)
		S.HEAL:
			_process_heal(delta)


func _prepare() -> bool:
	if e.get("is_dead") == true:
		return false
	var slot: int = int(e.get("_ew_slot")) if e.get("_ew_slot") != null else -1
	if slot < 0:
		return false
	if not _slot_ready:
		var world: Object = EnemyWorldBridgeScript.fog_world(e.get_tree())
		if world == null:
			return false
		world.set_dormant(slot, true)
		_slot_ready = true
	e.set("ability_move_lock", maxf(float(e.get("ability_move_lock")), 0.3))
	return true


func _go(state: int) -> void:
	_state = state
	_t = 0.0


func _check_phase() -> void:
	if _phase2:
		return
	var max_hp: float = float(e.get("max_health"))
	if max_hp > 0.0 and float(e.get("health")) <= max_hp * PHASE2_AT:
		e.call("emit_ability_vfx", "boss_event", {"k": "phase2"})
		_heal_cd = randf_range(6.0, 12.0)


func _cd_mult() -> float:
	return CD_MULT_P2 if _phase2 else 1.0


func _anim(anim_name: String, duration: float) -> void:
	e.call("emit_ability_vfx", "boss_event", {"k": "anim", "n": anim_name, "d": duration})


func _nearest_target() -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	for p in AbilitiesScript.damageable_players(e.get_tree()):
		var pn := p as Node2D
		if pn.get("is_indoors") == true or pn.get("is_downed") == true:
			continue
		if _lair and not CastleWavesScript.on_forest_island(pn.global_position):
			continue
		var d: float = pn.global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = pn
	return best


func _face(dir: Vector2) -> void:
	if dir.length() < 0.01:
		return
	var slot: int = int(e.get("_ew_slot"))
	var world: Object = EnemyWorldBridgeScript.fog_world(e.get_tree())
	if world != null and slot >= 0:
		world.set_face(slot, dir.normalized())


static func reachable(pos: Vector2) -> bool:
	if MissionSpotsScript.active() and MissionSpotsScript.reachable_count() > 0:
		return MissionSpotsScript.is_reachable_world(pos)
	return not GameManager.is_position_blocked_by_walls(pos)


static func hover_metric(off: Vector2) -> float:
	return Vector2(off.x / HOVER_X_STRETCH, off.y * (HOVER_UP_SQUASH if off.y < 0.0 else 1.0)).length()


func _toward_target(from: Vector2, to: Vector2) -> bool:
	if _lair or _target == null or not is_instance_valid(_target):
		return false
	return to.distance_to(_target.global_position) < from.distance_to(_target.global_position) - 0.01


func _steer(want: Vector2) -> Vector2:
	if want.length() < 1.0:
		return want
	var pos: Vector2 = e.global_position
	var dir: Vector2 = want.normalized()
	if reachable(pos + dir * LAND_PROBE) or _toward_target(pos, pos + dir * LAND_PROBE):
		return want
	for turn: float in LAND_TURNS:
		var d2: Vector2 = dir.rotated(turn)
		if reachable(pos + d2 * LAND_PROBE):
			return d2 * want.length()
	if _lair:
		return (_home - pos).normalized() * want.length()
	if _target != null and is_instance_valid(_target):
		return (_target.global_position - pos).normalized() * want.length()
	if _land != Vector2.INF:
		return (_land - pos).normalized() * want.length()
	return Vector2.ZERO


func _apply_motion(delta: float, face: bool = true) -> void:
	if _v.length() < 0.5:
		return
	var cur: Vector2 = e.global_position
	var next: Vector2 = cur + _v * delta
	var rect: Rect2 = GameManager.get_map_world_rect()
	if rect.size != Vector2.ZERO:
		next = Vector2(clampf(next.x, rect.position.x + 30.0, rect.end.x - 30.0), clampf(next.y, rect.position.y + 30.0, rect.end.y - 30.0))
	if _lair and not CastleWavesScript.on_forest_island(next):
		_v = Vector2.ZERO
		return
	if reachable(next):
		_land = next
	elif _land != Vector2.INF and next.distance_to(_land) > LAND_SLACK and next.distance_to(_land) > cur.distance_to(_land) and not _toward_target(cur, next):
		_v = Vector2.ZERO
		return
	e.global_position = next
	if face:
		_face(_v)


func _process_hover(delta: float, target: Node2D) -> void:
	if target == null:
		_v = _v.move_toward(Vector2.ZERO, 400.0 * delta)
		_apply_motion(delta)
		return
	var to_t: Vector2 = target.global_position - e.global_position
	var d: float = hover_metric(-to_t)
	var want: Vector2 = Vector2.ZERO
	if d > HOVER_DIST + 30.0:
		want = to_t.normalized() * HOVER_SPEED
	elif d < HOVER_DIST - 50.0:
		want = -to_t.normalized() * HOVER_SPEED * 0.8
	else:
		want = to_t.normalized().orthogonal() * STRAFE_SPEED * _hover_sign
	var steered: Vector2 = _steer(want)
	if want.length() > 1.0 and steered.dot(want) < 0.0 and d >= HOVER_DIST - 50.0:
		_hover_sign = -_hover_sign
	_v = _v.move_toward(steered, 500.0 * delta)
	_apply_motion(delta)
	if _t < 0.6:
		return
	if _phase2 and _heal_cd <= 0.0 and float(e.get("health")) < float(e.get("max_health")):
		_begin_heal()
	elif _beam_cd <= 0.0:
		_begin_beam(target)
	elif _melee_cd <= 0.0:
		_voice(true)
		_sfx("demon_rush")
		_go(S.DASH_IN)
	elif _fire_cd <= 0.0:
		_begin_fire()


func _begin_fire() -> void:
	_fire_cd = randf_range(FIRE_CD_MIN, FIRE_CD_MAX) * _cd_mult()
	_fire_count = FIRE_COUNT_P2 if _phase2 else FIRE_COUNT
	_fired = 0
	_fire_clock = 0.0
	_anim("cast", 0.75)
	_voice(true)
	_sfx("demon_fire")
	_go(S.FIRE)


func _process_fire(delta: float, target: Node2D) -> void:
	_v = _v.move_toward(Vector2.ZERO, 600.0 * delta)
	_apply_motion(delta)
	if _t < FIRE_WINDUP:
		return
	_fire_clock += delta
	while _fire_clock >= FIRE_GAP and _fired < _fire_count:
		_fire_clock -= FIRE_GAP
		_fired += 1
		_launch_fireball(target)
	if _fired >= _fire_count and _fire_clock >= 0.3:
		_go(S.HOVER)


func _launch_fireball(target: Node2D) -> void:
	var origin: Vector2 = e.global_position + MUZZLE
	var aim: Vector2 = Vector2.DOWN
	if target != null and is_instance_valid(target):
		aim = (target.global_position - origin).normalized()
	var dir: Vector2 = aim.rotated(randf_range(-FIRE_SPREAD, FIRE_SPREAD))
	var pos: Vector2 = origin + dir * 26.0
	var data: Dictionary = {"dir": dir, "speed": FIRE_SPEED, "life": FIRE_RANGE / FIRE_SPEED + 0.2, "range": FIRE_RANGE, "radius": 9.0, "blast": FIRE_BLAST}
	AbilitiesScript.spawn_world_fx(e.get_tree(), "demon_fire", pos, data, true, e, FIREBALL_DAMAGE * _dmg_mult())
	AbilitiesScript._broadcast_world_fx("demon_fire", pos, data)


func _begin_beam(target: Node2D) -> void:
	_beam_cd = randf_range(BEAM_CD_MIN, BEAM_CD_MAX) * _cd_mult()
	var origin: Vector2 = e.global_position + MUZZLE
	var angle: float = (target.global_position - e.global_position).angle() if target != null else randf() * TAU
	_face(Vector2.from_angle(angle))
	var data: Dictionary = {"angle": angle, "sign": 1.0 if randf() < 0.5 else -1.0, "half_angle": BEAM_HALF_ANGLE, "length": LAIR_BEAM_LENGTH if _lair else BEAM_LENGTH,
			"warn": BEAM_WARN, "spin_time": BEAM_SPIN, "tick": BEAM_TICK, "boss": int(e.get_meta("network_enemy_id", 0)), "oy": MUZZLE.y}
	AbilitiesScript.spawn_world_fx(e.get_tree(), "cosmic_beam", origin, data, true, e, BEAM_DAMAGE * _dmg_mult())
	AbilitiesScript._broadcast_world_fx("cosmic_beam", origin, data)
	_anim("cast", 0.75)
	_voice(true)
	_sfx("demon_beam")
	_go(S.BEAM)


func _process_dash_in(delta: float, target: Node2D) -> void:
	if target == null:
		_go(S.HOVER)
		return
	var to_t: Vector2 = target.global_position - e.global_position
	if to_t.length() <= STRIKE_RANGE or _t > 1.6:
		_struck = false
		_melee_cd = randf_range(MELEE_CD_MIN, MELEE_CD_MAX) * _cd_mult()
		e.call("_play_ability_attack_anim")
		_v = Vector2.ZERO
		_go(S.STRIKE)
		return
	_v = _v.move_toward(to_t.normalized() * DASH_SPEED, 1400.0 * delta)
	_apply_motion(delta)


func _process_strike(delta: float) -> void:
	_v = _v.move_toward(Vector2.ZERO, 1500.0 * delta)
	_apply_motion(delta)
	if not _struck and _t >= STRIKE_HIT_AT:
		_struck = true
		PembeWallScript.smash_around(e.get_tree(), e.global_position, STRIKE_RANGE)
		for p in AbilitiesScript.damageable_players(e.get_tree()):
			if e.global_position.distance_to((p as Node2D).global_position) <= STRIKE_RANGE + AbilitiesScript.TARGET_BODY_RADIUS + 14.0:
				AbilitiesScript.deal_special_damage(p, MELEE_DAMAGE * _dmg_mult(), e, "demonslash", true)
	if _t >= STRIKE_TIME:
		_go(S.DASH_OUT)


func _process_dash_out(delta: float, target: Node2D) -> void:
	if target == null:
		_go(S.HOVER)
		return
	var away: Vector2 = e.global_position - target.global_position
	if hover_metric(away) >= HOVER_DIST - 20.0 or _t > 1.2:
		_go(S.HOVER)
		return
	_v = _v.move_toward(_steer(away.normalized() * 420.0), 1000.0 * delta)
	_apply_motion(delta)


func _begin_heal() -> void:
	_heal_cd = randf_range(HEAL_CD_MIN, HEAL_CD_MAX)
	_anim("cast", 0.75)
	_voice(true)
	e.call("emit_ability_vfx", "boss_event", {"k": "heal", "on": true})
	_go(S.HEAL)


func _process_heal(delta: float) -> void:
	_v = _v.move_toward(Vector2.ZERO, 600.0 * delta)
	_apply_motion(delta)
	var max_hp: float = float(e.get("max_health"))
	e.set("health", minf(max_hp, float(e.get("health")) + max_hp * HEAL_PER_SEC * delta))
	e.emit_signal("health_changed", e.get("health"), max_hp)
	if _t >= HEAL_TIME:
		e.call("emit_ability_vfx", "boss_event", {"k": "heal", "on": false})
		_go(S.HOVER)


func on_owner_died() -> void:
	if not _lair or (NetworkManager.net_active(e) and not NetworkManager.is_host):
		return
	var spawner: Node = e.get_tree().get_first_node_in_group("enemy_spawner") if e.is_inside_tree() else null
	if spawner != null and spawner.has_method("forest_boss_killed"):
		spawner.call("forest_boss_killed")


func _dmg_mult() -> float:
	return float(e.get_meta("boss_damage_mult", 1.0))
