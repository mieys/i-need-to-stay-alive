extends RefCounted


const PREP_SECONDS := 60.0
const WEAPON_MULT := 0.4
const SKILL_MULT := 1.0
const AREA_MULT := 0.7
const DOT_MULT := 0.5
const CC_MULT := 0.5
const CC_MAX_SECONDS := 1.5
const HIT_CAP_FRACTION := 0.25
const MAX_HIT_RANGE := 1100.0

static var match_running: bool = false
static var match_start_msec: int = 0


static func begin_match() -> void:
	match_running = true
	match_start_msec = Time.get_ticks_msec()


static func end_match() -> void:
	match_running = false
	match_start_msec = 0
	cc_reset()
	last_combat_msec = -100000
	respawn_protect_pending = false
	respawn_protect_until_msec = 0


static var _prep_seconds: float = -1.0


static func prep_seconds() -> float:
	if _prep_seconds < 0.0:
		var env: String = preload("res://scripts/security/security_guard.gd").dev_env("PVP_PREP")
		_prep_seconds = float(env) if env.is_valid_float() else PREP_SECONDS
	return _prep_seconds


static func prep_left(now_msec: int, start_msec: int) -> float:
	return maxf(0.0, prep_seconds() - float(now_msec - start_msec) / 1000.0)


static func prep_left_now() -> float:
	if not match_running:
		return 0.0
	return prep_left(Time.get_ticks_msec(), match_start_msec)


static func fighting() -> bool:
	return match_running and prep_left_now() <= 0.0


static func is_weapon_source(bl_src: String) -> bool:
	return bl_src.begins_with("w:")


static func outgoing(amount: float, bl_src: String, is_area: bool, is_dot: bool) -> float:
	if amount <= 0.0 or is_nan(amount):
		return 0.0
	var mult: float = WEAPON_MULT if is_weapon_source(bl_src) else SKILL_MULT
	if is_dot:
		mult *= DOT_MULT
	elif is_area:
		mult *= AREA_MULT
	return amount * mult


static func incoming_cap(amount: float, max_health: float, max_shield: float) -> float:
	if amount <= 0.0 or is_nan(amount):
		return 0.0
	var max_total: float = maxf(0.0, max_health) + maxf(0.0, max_shield)
	if max_total <= 0.0:
		return amount
	return minf(amount, max_total * HIT_CAP_FRACTION)


static func cc_seconds(duration: float) -> float:
	return clampf(duration * CC_MULT, 0.0, CC_MAX_SECONDS)


const CC_WINDOW_MSEC := 15000
const CC_SAME_APPLICATION_MSEC := 1000
const CC_IMMUNITY_MSEC := 3000
static var _cc_stamps: Array[int] = []
static var _cc_immune_until: int = 0
static var _cc_last_msec: int = -100000
static var _cc_last_scale: float = 1.0


static func cc_register(duration: float, now_msec: int = -1) -> float:
	if now_msec < 0:
		now_msec = Time.get_ticks_msec()
	if now_msec < _cc_immune_until:
		return 0.0
	if now_msec - _cc_last_msec < CC_SAME_APPLICATION_MSEC:
		return cc_seconds(duration) * _cc_last_scale
	var keep: Array[int] = []
	for t in _cc_stamps:
		if now_msec - t <= CC_WINDOW_MSEC:
			keep.append(t)
	_cc_stamps = keep
	var scale: float = 1.0 if _cc_stamps.is_empty() else (0.5 if _cc_stamps.size() == 1 else 0.25)
	var secs: float = cc_seconds(duration) * scale
	_cc_stamps.append(now_msec)
	_cc_last_msec = now_msec
	_cc_last_scale = scale
	if _cc_stamps.size() >= 3:
		_cc_immune_until = now_msec + int(secs * 1000.0) + CC_IMMUNITY_MSEC
		_cc_stamps.clear()
	return secs


static func cc_reset() -> void:
	_cc_stamps.clear()
	_cc_immune_until = 0
	_cc_last_msec = -100000
	_cc_last_scale = 1.0


const DEATH_BASE_SECONDS := 10.0
const DEATH_PER_TIER_SECONDS := 2.0
const KILL_GOLD_BASE := 60
const KILL_GOLD_PER_TIER := 20
const KILL_GOLD_PER_STREAK := 15
const KILL_GOLD_MAX_STREAK := 5
const RESPAWN_PROTECT_MSEC := 3000
const COMBAT_SECONDS := 6.0
const KILL_CREDIT_MSEC := 8000
const BOSS_BUFF_SECONDS := 180.0
const BOSS_BUFF_ATTACK_SPEED := 0.2

static var last_combat_msec: int = -100000
static var respawn_protect_pending: bool = false
static var respawn_protect_until_msec: int = 0


static func death_seconds(tier: int) -> float:
	var env: String = preload("res://scripts/security/security_guard.gd").dev_env("PVP_DEATH")
	if env.is_valid_float():
		return float(env)
	return DEATH_BASE_SECONDS + DEATH_PER_TIER_SECONDS * float(clampi(tier, 1, 10))


static func kill_gold(tier: int, victim_streak: int) -> int:
	return KILL_GOLD_BASE + KILL_GOLD_PER_TIER * clampi(tier, 1, 10) + KILL_GOLD_PER_STREAK * clampi(victim_streak, 0, KILL_GOLD_MAX_STREAK)


static func note_combat(now_msec: int = -1) -> void:
	last_combat_msec = Time.get_ticks_msec() if now_msec < 0 else now_msec


static func in_combat(now_msec: int = -1) -> bool:
	if not match_running:
		return false
	var now: int = Time.get_ticks_msec() if now_msec < 0 else now_msec
	return float(now - last_combat_msec) / 1000.0 < COMBAT_SECONDS


static func begin_respawn_protection() -> void:
	respawn_protect_pending = true
	respawn_protect_until_msec = 0


static func respawn_protected(in_base: bool, now_msec: int = -1) -> bool:
	var now: int = Time.get_ticks_msec() if now_msec < 0 else now_msec
	if respawn_protect_pending:
		if in_base:
			return true
		respawn_protect_pending = false
		respawn_protect_until_msec = now + RESPAWN_PROTECT_MSEC
	return now < respawn_protect_until_msec


static func eliminated_winner(team_of: Dictionary, peers: Array, dead: Dictionary) -> int:
	var alive: Array[int] = [0, 0]
	var total: Array[int] = [0, 0]
	for p in peers:
		var t: int = clampi(int(team_of.get(int(p), 0)), 0, 1)
		total[t] += 1
		if not dead.has(int(p)):
			alive[t] += 1
	var lost: Array[int] = []
	for t in 2:
		if total[t] > 0 and alive[t] == 0:
			lost.append(t)
	if lost.size() == 1:
		return 1 - lost[0]
	if lost.size() == 2:
		return -2
	if total[0] == 0 and total[1] > 0:
		return 1
	if total[1] == 0 and total[0] > 0:
		return 0
	return -1
