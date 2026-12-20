extends Node

const ScenesScript := preload("res://scripts/showcase_scenes.gd")
const KorsanLeapScript := preload("res://scripts/korsan_leap.gd")
const CadiMathScript := preload("res://scripts/cadi_math.gd")
const EnemyAim := preload("res://scripts/enemy_aim.gd")
const PembeMathScript := preload("res://scripts/pembe_math.gd")

enum Mode { CHAR, WEAPON, PET, SPIRIT, IDLE }

const START_WAIT := 0.7
const FACE_TIME := 0.08
const HOME_TOLERANCE := 4.0
const HOME_SOFT := 24.0
const FORWARD_STOP := 30.0
const HOME_MAX_TIME := 1.6
const TRIGGER_MAX := 5.0
const ACTIVE_MIN := 1.4
const ACTIVE_MAX := 4.5
const AFTER_SKILL := 0.6
const LOOP_PAUSE := 1.2
const HOLD_SEC := 0.9
const SPIRIT_EVERY := 4.0
const SAFE_HP := 0.3
const SAFE_REFILL := 0.7
const CIRCLE_R := 36.0
const CIRCLE_LEAD := 0.9
const STEP_BACK_SEC := 0.45

var mode: int = Mode.CHAR
var slots: Array = ["skill", "skill2", "skill3"]
var char_id: int = 0
var set_idx: int = 0
var player: Node2D = null
var foes: Node = null
var ally: Node2D = null
var dummies: Array = []
var home: Vector2 = Vector2.ZERO
var face_dir: Vector2 = Vector2.RIGHT
var spirit: String = ""
var pet: String = ""
var weapon_entry: Dictionary = {}

var _move: Vector2 = Vector2.ZERO
var _press_frame: Dictionary = {}
var _held_until: Dictionary = {}
var _step: int = 0
var _slot_i: int = 0
var _t: float = 0.0
var _pressed_again: bool = false
var _cfg: Dictionary = {}
var _face: Vector2 = Vector2.RIGHT
var _presses_left: int = 0
var _next_press_t: float = 0.0
var _shield_set: bool = false
var _aim_vec: Vector2 = Vector2.ZERO
var _aim_frame: int = -1
var _scene_done: bool = false


func move_vector() -> Vector2:
	if mode == Mode.CHAR and Engine.get_physics_frames() == _aim_frame:
		return _aim_vec
	return _move


func just_pressed(action: StringName) -> bool:
	return int(_press_frame.get(String(action), -1)) == Engine.get_physics_frames()


func held(action: StringName) -> bool:
	return Time.get_ticks_msec() < int(_held_until.get(String(action), 0))


func spirit_id() -> String:
	return spirit


func pet_kind() -> String:
	return pet


func _ready() -> void:
	process_physics_priority = -10


func _press(action: String, hold: float = HOLD_SEC) -> void:
	if is_instance_valid(player):
		player.set("item_shield_hp", player.get("item_shield_max"))
	_press_frame[action] = Engine.get_physics_frames() + 1
	_aim_vec = _aim_dir()
	_aim_frame = Engine.get_physics_frames() + 1
	_held_until[action] = Time.get_ticks_msec() + int(hold * 1000.0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		_move = Vector2.ZERO
		return
	_keep_alive()
	_t += delta
	match mode:
		Mode.CHAR:
			_tick_char()
		Mode.SPIRIT:
			_tick_spirit()
		_:
			_tick_idle()


func _keep_alive() -> void:
	var mh: float = float(player.get("max_health"))
	if mh > 0.0 and float(player.get("health")) < mh * SAFE_HP:
		player.set("health", mh * SAFE_REFILL)


func _tick_idle() -> void:
	_move = _toward_home()
	if _move == Vector2.ZERO and str(player.get("facing")) != _facing_name(face_dir):
		_move = face_dir * 0.2


func _tick_spirit() -> void:
	_tick_idle()
	if _t < SPIRIT_EVERY and _step > 0:
		return
	_step = 1
	_t = 0.0
	if str(player.get("spirit_state")) == "cooldown":
		player.set("spirit_timer", 0.0)
	_press("skill4")


func _tick_char() -> void:
	if is_instance_valid(ally):
		ally.set("guarded", not (ScenesScript.needs_ally(_cfg) and (_step == 4 or (_step == 3 and _t >= FACE_TIME))))
	match _step:
		0:
			_move = Vector2.ZERO
			if _t >= START_WAIT:
				_next(1)
		1:
			if not _slot_available(slots[_slot_i]):
				_advance_slot()
				return
			_cfg = ScenesScript.for_slot(char_id, slots[_slot_i], set_idx)
			_apply_scene()
			_sync_weapon(slots[_slot_i])
			_move = _toward_home()
			if _move == Vector2.ZERO or _t >= HOME_MAX_TIME:
				_move = Vector2.ZERO
				_prepare()
				_next(2)
		2:
			_move = Vector2.ZERO
			if _triggered() or _t >= TRIGGER_MAX:
				_face = _aim_dir()
				_next(3)
		3:
			_move = _face
			if _t >= FACE_TIME:
				_move = Vector2.ZERO
				_ready_slot(slots[_slot_i])
				_press(slots[_slot_i], float(_cfg.get("tut", HOLD_SEC)))
				_presses_left = int(_cfg.get("tekrar", 1)) - 1
				_next_press_t = float(_cfg.get("sure", 1.5)) / float(maxi(1, int(_cfg.get("tekrar", 1))))
				_pressed_again = false
				_shield_set = false
				_next(4)
		4:
			_tick_active()
		5:
			_move = Vector2.ZERO if str(_cfg.get("hareket", "")) == "cekil" else _toward_home()
			if _t >= AFTER_SKILL:
				_advance_slot()
		6:
			_move = _toward_home()
			if _t >= LOOP_PAUSE:
				_slot_i = 0
				_scene_done = false
				_next(1)


func _tick_active() -> void:
	var slot: String = slots[_slot_i]
	var sure: float = float(_cfg.get("sure", 0.0))
	_move = _pattern(str(_cfg.get("hareket", "dur")), sure)
	if not _shield_set and _cfg.has("kalkan") and _t >= 0.1:
		_shield_set = true
		player.set("item_shield_hp", float(player.get("item_shield_max")) * float(_cfg["kalkan"]))
	if _presses_left > 0 and _t >= _next_press_t:
		_presses_left -= 1
		_next_press_t += float(_cfg.get("sure", 1.5)) / float(maxi(1, int(_cfg.get("tekrar", 1))))
		_ready_slot(slot)
		_press(slot)
	var st: String = _slot_state(slot)
	var again: bool = bool(_cfg.get("ikinci", false)) and not _pressed_again
	if sure > 0.0:
		if _t >= maxf(sure, ACTIVE_MIN):
			if again:
				_pressed_again = true
				_press(slot)
			_end_active()
	elif (_t >= ACTIVE_MIN and st != "active") or _t >= ACTIVE_MAX:
		if again and st == "active":
			_pressed_again = true
			_press(slot)
		_end_active()


func _end_active() -> void:
	_move = Vector2.ZERO
	_next(5)


func _pattern(kind: String, sure: float) -> Vector2:
	var span: float = sure if sure > 0.0 else 2.0
	match kind:
		"ileri":
			if _t >= span * 0.6:
				return _toward_home()
			var e: Node2D = _nearest_target()
			if e == null:
				return face_dir
			var to: Vector2 = e.global_position - player.global_position
			if to.length() <= FORWARD_STOP or to.dot(_face) <= 0.0:
				return Vector2.ZERO
			return to.normalized()
		"geri":
			return Vector2(-1.0, 0.25).normalized() if _t < span else Vector2.ZERO
		"dolas":
			if _t >= span:
				return _toward_home()
			var rel: Vector2 = player.global_position - home
			var a: float = rel.angle() if rel.length() > 1.0 else 0.0
			var target: Vector2 = home + Vector2.from_angle(a + CIRCLE_LEAD) * CIRCLE_R
			var d: Vector2 = target - player.global_position
			return d.normalized() if d.length() > 0.5 else Vector2.ZERO
		"hedef":
			return _aim_dir() if _t < span else Vector2.ZERO
		"cekil":
			return -face_dir if _t < STEP_BACK_SEC else Vector2.ZERO
	return Vector2.ZERO


func _prepare() -> void:
	var mh: float = float(player.get("max_health"))
	if _cfg.has("yara") and mh > 0.0:
		player.set("health", mh * float(_cfg["yara"]))
	if is_instance_valid(ally) and ally.has_method("wound"):
		ally.call("wound", float(_cfg.get("m_yara", 1.0)), 1.0 if not _cfg.has("m_yara") else 0.5)
	if _cfg.has("ruh") and "necro_souls" in player:
		player.set("necro_souls", maxi(int(player.get("necro_souls")), int(_cfg["ruh"])))


func _apply_scene() -> void:
	if _scene_done:
		return
	_scene_done = true
	var plan: Dictionary = ScenesScript.scene_of(_cfg)
	var host: Node = get_parent()
	for d: Variant in dummies:
		if not is_instance_valid(d):
			continue
		var inside: bool = (d as Node).get_parent() != null
		if bool(plan["kukla"]) and not inside and host != null:
			host.add_child(d as Node)
		elif not bool(plan["kukla"]) and inside:
			(d as Node).get_parent().remove_child(d as Node)
	if is_instance_valid(ally) and ally.has_method("appear"):
		ally.call("appear", ScenesScript.needs_ally(_cfg))
	if foes != null and is_instance_valid(foes):
		foes.call("set_scene", plan["foes"], float(plan["hp"]))


func _exit_tree() -> void:
	for d: Variant in dummies:
		if is_instance_valid(d) and (d as Node).get_parent() == null:
			(d as Node).free()


func _triggered() -> bool:
	var r: float = float(_cfg.get("yakin", 0.0))
	if r <= 0.0 or foes == null or not is_instance_valid(foes):
		return true
	var focus: Vector2 = player.global_position
	if ScenesScript.needs_ally(_cfg) and is_instance_valid(ally):
		focus = ally.global_position
	return float(foes.call("nearest_dist", focus)) <= r


func _aim_dir() -> Vector2:
	var e: Node2D = _nearest_target()
	if e == null:
		return face_dir
	var d: Vector2 = EnemyAim.point(e) - player.global_position
	return d.normalized() if d.length() > 1.0 else face_dir


func _nearest_foe() -> Node2D:
	if foes == null or not is_instance_valid(foes):
		return null
	return foes.call("nearest", player.global_position) as Node2D


func _nearest_target() -> Node2D:
	var e: Node2D = _nearest_foe()
	if e != null or not is_instance_valid(player):
		return e
	var best_d: float = INF
	for d: Variant in dummies:
		if is_instance_valid(d) and (d as Node2D).is_inside_tree():
			var dd: float = player.global_position.distance_squared_to((d as Node2D).global_position)
			if dd < best_d:
				best_d = dd
				e = d
	return e


func _next(step: int) -> void:
	_step = step
	_t = 0.0


func _advance_slot() -> void:
	_scene_done = false
	_slot_i += 1
	if _slot_i >= slots.size():
		_slot_i = 0
		_next(6)
	else:
		_next(1)


func _slot_available(slot: String) -> bool:
	if slot == "skill3" and int(player.call("get_skill3_id")) == 0:
		return false
	if slot == "skill2" and int(player.call("get_skill2_id")) == 0:
		return false
	return bool(player.call("is_skill_slot_unlocked", slot))


func _slot_state(slot: String) -> String:
	return str(player.get({"skill": "skill_state", "skill2": "skill2_state", "skill3": "skill3_state"}[slot]))


func _ready_slot(slot: String) -> void:
	player.call("_evo_reset_cooldown", slot)
	if "_buyucu_variation_cooldowns" in player:
		var cds: Array = player.get("_buyucu_variation_cooldowns")
		for i in range(cds.size()):
			cds[i] = 0.0
		player.set("_buyucu_variation_cooldowns", cds)
	for v: String in _charge_caps():
		if v in player:
			player.set(v, maxi(int(player.get(v)), int(_charge_caps()[v])))


func _charge_caps() -> Dictionary:
	return {
		"korsan_bomb_charges": 3,
		"korsan_leap_charges": KorsanLeapScript.MAX_CHARGES,
		"assasin_dash2_charges": 2,
		"cadi_r_charges": CadiMathScript.R_MAX_CHARGES,
		"pembe_q_charges": PembeMathScript.Q_MAX_CHARGES,
	}


func _sync_weapon(slot: String) -> void:
	if weapon_entry.is_empty() or player == null or not is_instance_valid(player):
		return
	var want: bool = ScenesScript.wants_weapon(char_id, slot)
	var has: bool = not GameManager.owned_weapons.is_empty()
	if want and not has:
		player.call("return_weapon_from_stand", weapon_entry.duplicate(true))
	elif has and not want:
		player.call("take_weapon_for_stand", 0)


func _toward_home() -> Vector2:
	var spot: Vector2 = home + (_cfg.get("yer", Vector2.ZERO) as Vector2) if mode == Mode.CHAR else home
	var d: Vector2 = spot - player.global_position
	var dist: float = d.length()
	if dist <= HOME_TOLERANCE:
		return Vector2.ZERO
	if dist < HOME_SOFT:
		return d / HOME_SOFT
	return d / dist


func _facing_name(v: Vector2) -> String:
	if absf(v.x) >= absf(v.y):
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"
