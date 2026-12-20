extends RefCounted


const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const PembeWallScript := preload("res://scripts/pembe_wall.gd")
const BossSfxScript := preload("res://scripts/boss_sfx.gd")

const GAZE_FIRST := 3.0
const GAZE_CD_MIN := 6.0
const GAZE_CD_MAX := 8.0
const GAZE_MAX_RANGE := 820.0
const GAZE_LENGTH := 760.0
const GAZE_WIDTH := 26.0
const GAZE_BEAMS := 7
const GAZE_FAN_DEG := 100.0
const GAZE_BEAMS_P2 := 9
const GAZE_FAN_DEG_P2 := 130.0
const GAZE_RING_BEAMS := 16
const GAZE_RING_EVERY := 3
const GAZE_WARN := 0.9
const GAZE_FIRE := 0.3
const GAZE_DAMAGE := 240.0
const GAZE_SECOND_DELAY := 0.75
const GAZE_ANIM_LEAD := 0.33
const EYE := Vector2(0.0, -36.0)

const SNAKE_RANGE := 170.0
const SNAKE_CONE_DEG := 80.0
const SNAKE_DAMAGE := 200.0
const SNAKE_FIRST := 2.0
const SNAKE_CD := 3.2
const SNAKE_HIT_AT := 0.38
const SNAKE_BUSY := 0.7

const DASH_FIRST := 6.0
const DASH_CD_MIN := 7.0
const DASH_CD_MAX := 9.0
const DASH_MIN_RANGE := 420.0
const DASH_WINDUP := 0.35
const DASH_TIME := 1.1
const DASH_MULT := 3.2
const DASH_MULT_P2 := 3.8
const DASH_ARRIVE := 130.0

const PHASE2_RATIO := 0.5
const PHASE2_CD_MULT := 0.65

var e: Node2D = null
var _gaze_cd: float = GAZE_FIRST
var _snake_cd: float = SNAKE_FIRST
var _dash_cd: float = DASH_FIRST
var _busy: float = 0.0
var _queue: Array = []
var _gaze_count: int = 0
var _dash_left: float = 0.0
var _p2_sounded: bool = false


func setup(owner_enemy: Node2D) -> void:
	e = owner_enemy
	if e.is_inside_tree():
		BossSfxScript.play_event(e, "medusa_birth")
	else:
		e.tree_entered.connect(BossSfxScript.play_event.bind(e, "medusa_birth"), CONNECT_ONE_SHOT)


func _sfx(event: String) -> void:
	e.call("emit_ability_vfx", "boss_event", {"k": "sfx", "s": event})


func process(delta: float, player: Node2D, dist: float) -> void:
	_run_queue(delta)
	if not _p2_sounded and _phase2():
		_p2_sounded = true
		_sfx("medusa_phase2")
	if _dash_left > 0.0:
		_dash_left -= delta
		if _dash_left <= 0.0 or (_valid_target(player) and dist <= DASH_ARRIVE):
			_end_dash()
			_snake_cd = 0.0
		else:
			return
	if _busy > 0.0:
		_busy -= delta
		return
	_gaze_cd -= delta
	_snake_cd -= delta
	_dash_cd -= delta
	if not _valid_target(player):
		return
	if _snake_cd <= 0.0 and dist <= SNAKE_RANGE:
		_begin_snake(player)
		return
	if _gaze_cd <= 0.0 and dist <= GAZE_MAX_RANGE:
		if bool(e.call("_has_line_of_sight", player)):
			_begin_gaze(player)
			return
		_gaze_cd = 0.5
	if _dash_cd <= 0.0 and dist >= DASH_MIN_RANGE:
		_begin_dash()


func _phase2() -> bool:
	var total: float = float(e.get("max_health")) + float(e.get("item_shield_max"))
	if total <= 0.0:
		return false
	return (float(e.get("health")) + float(e.get("item_shield_hp"))) / total <= PHASE2_RATIO


func _haste() -> float:
	return PHASE2_CD_MULT if _phase2() else 1.0


func _dmg(v: float) -> float:
	return v * float(e.get_meta("boss_damage_mult", 1.0))


func _run_queue(delta: float) -> void:
	var i: int = 0
	while i < _queue.size():
		_queue[i]["t"] = float(_queue[i]["t"]) - delta
		if float(_queue[i]["t"]) <= 0.0:
			var fn: Callable = _queue[i]["fn"]
			_queue.remove_at(i)
			if e != null and is_instance_valid(e) and e.get("is_dead") != true:
				fn.call()
		else:
			i += 1


func _after(seconds: float, fn: Callable) -> void:
	_queue.append({"t": seconds, "fn": fn})


func _valid_target(player: Node2D) -> bool:
	return player != null and is_instance_valid(player) and player.get("is_dead") != true


func _anim(anim_name: String, duration: float) -> void:
	e.call("emit_ability_vfx", "boss_event", {"k": "anim", "n": anim_name, "d": duration})


func _lock(seconds: float) -> void:
	e.set("ability_move_lock", maxf(float(e.get("ability_move_lock")), seconds))
	e.set("_ranged_timer", maxf(float(e.get("_ranged_timer")), seconds))


func handle_melee_hit(target: Node) -> bool:
	AbilitiesScript.deal_special_damage(target, float(e.get("contact_damage")), e, "medusa_snake")
	return true


func _begin_gaze(player: Node2D) -> void:
	_gaze_count += 1
	_gaze_cd = randf_range(GAZE_CD_MIN, GAZE_CD_MAX) * _haste()
	var p2: bool = _phase2()
	var ring: bool = p2 and _gaze_count % GAZE_RING_EVERY == 0
	var total: float = GAZE_WARN + GAZE_FIRE + (GAZE_SECOND_DELAY if p2 else 0.0) + 0.2
	_busy = total
	_lock(total)
	_fire_gaze(player, ring)
	if p2 and not ring:
		_after(GAZE_SECOND_DELAY, _fire_gaze.bind(weakref(player), false))


func _fire_gaze(target: Variant, ring: bool) -> void:
	var p: Node2D = null
	if target is WeakRef:
		p = (target as WeakRef).get_ref() as Node2D
	else:
		p = target as Node2D
	var origin: Vector2 = e.global_position + EYE
	var angles: Array = []
	if ring:
		var base: float = randf() * TAU
		for k in GAZE_RING_BEAMS:
			angles.append(base + TAU * float(k) / float(GAZE_RING_BEAMS))
	else:
		var aim: float = (p.global_position - origin).angle() if _valid_target(p) else randf() * TAU
		var n: int = GAZE_BEAMS_P2 if _phase2() else GAZE_BEAMS
		var fan: float = deg_to_rad(GAZE_FAN_DEG_P2 if _phase2() else GAZE_FAN_DEG)
		for k in n:
			var t: float = 0.0 if n <= 1 else float(k) / float(n - 1) - 0.5
			angles.append(aim + fan * t)
	var data: Dictionary = {"angles": angles, "length": GAZE_LENGTH, "width": GAZE_WIDTH, "warn": GAZE_WARN, "fire": GAZE_FIRE}
	_sfx("medusa_gaze")
	AbilitiesScript.spawn_world_fx(e.get_tree(), "medusa_gaze", origin, data, true, e, _dmg(GAZE_DAMAGE))
	AbilitiesScript._broadcast_world_fx("medusa_gaze", origin, data)
	_after(maxf(GAZE_WARN - GAZE_ANIM_LEAD, 0.0), _anim.bind("gaze", 0.8))


func _begin_snake(player: Node2D) -> void:
	_snake_cd = SNAKE_CD * _haste()
	_busy = SNAKE_BUSY
	_lock(SNAKE_BUSY)
	_anim("snake", 0.7)
	_sfx("medusa_bite")
	var dir: Vector2 = (player.global_position - e.global_position).normalized()
	_after(SNAKE_HIT_AT, _snake_hit.bind(dir))


func _snake_hit(dir: Vector2) -> void:
	var half: float = deg_to_rad(SNAKE_CONE_DEG) * 0.5
	PembeWallScript.smash_around(e.get_tree(), e.global_position, SNAKE_RANGE, dir, half)
	for p in AbilitiesScript.damageable_players(e.get_tree()):
		var to: Vector2 = (p as Node2D).global_position - e.global_position
		if to.length() > SNAKE_RANGE + AbilitiesScript.TARGET_BODY_RADIUS:
			continue
		if to.length() > 24.0 and absf(dir.angle_to(to)) > half:
			continue
		AbilitiesScript.deal_special_damage(p, _dmg(SNAKE_DAMAGE), e, "medusa_snake", true)


func _begin_dash() -> void:
	_dash_cd = randf_range(DASH_CD_MIN, DASH_CD_MAX) * _haste()
	_busy = DASH_WINDUP
	_lock(DASH_WINDUP)
	_sfx("medusa_dash")
	_after(DASH_WINDUP, _dash_go)


func _dash_go() -> void:
	e.set("ability_move_lock", 0.0)
	e.set("_ranged_timer", 0.0)
	e.call("set_gate_rush", DASH_MULT_P2 if _phase2() else DASH_MULT)
	_dash_left = DASH_TIME


func _end_dash() -> void:
	_dash_left = 0.0
	e.call("set_gate_rush", 1.0)
