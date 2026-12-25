extends RefCounted


const CHAR_ID := 17
const Q_SKILL_ID := 57
const E_SKILL_ID := 58
const R_SKILL_ID := 59

const Q_HEALTH_COST := 0.04
const R_HEALTH_COST := 0.08
const E_HEALTH_COST := 0.04

const FEET_LOCAL := Vector2(0, 30)

const PASSIVE_TICK := 1.0
const PASSIVE_MISSING_HEAL := 0.015

const Q_DURATION := 6.0
const Q_COOLDOWN := 16.0
const EVO_Q4_COOLDOWN := 12.0
const Q_TAUNT_RADIUS := 300.0
const EVO_Q1_RADIUS_MULT := 1.3
const Q_RETAUNT_INTERVAL := 1.0
const Q_BURST_MULT_BASE := 0.5
const Q_BURST_MULT_PER_LEVEL := 0.14
const Q_BURST_MULT_MAX := 4.0
const EVO_Q2_BURST_SCALE := 1.25
const Q_BURST_RADIUS := 220.0
const EVO_Q3_DAMAGE_TAKEN_MULT := 0.8
const EVO_QF_STUN := 2.0
const EVO_QF_HEAL_OF_STORED := 0.25

const E_DURATION := 3.5
const EVO_E2_DURATION := 5.0
const E_COOLDOWN := 8.0
const EVO_E4_COOLDOWN := 5.5
const BULL_SPEED := 150.0
const BULL_MULT_MIN := 0.6
const BULL_MULT_MAX := 1.2
const BULL_TURN := 210.0
const BULL_GRIP := 6.0
const BULL_STEER := 10.0
const BULL_ACCEL := 3.2
const BULL_START_SPEED := 70.0
const BULL_CAPACITY := 16
const EVO_E1_CAPACITY := 26
const BULL_WALL_LOSS := 0.55
const BULL_WALL_GRACE := 0.2
const BULL_STOP_GUARD := 0.5
const BULL_SLAM_DELAY := 0.17
const BULL_SLAM_STUN := 0.6
const BULL_WALL_STUN := 2.0
const EVO_E3_STUN := 1.0
const EVO_E3_SLING_MULT := 2.0
const EVO_EF_HEAL_PER := 0.01
const BULL_TOUCH_AP := 0.20
const BULL_TOUCH_HP := 0.04
const BULL_FLING_AP := 0.40
const BULL_FLING_HP := 0.08
const BULL_SLAM_AP := 0.80
const BULL_SLAM_HP := 0.15
const BULL_SLAM_SHIELD := 0.06
const BULL_WEIGHT_BONUS := 0.05
const BULL_WALL_MULT := 1.5
const BULL_SLAM_RADIUS := 52.0
const BULL_RADIUS_PER_WEIGHT := 2.6
const BULL_RADIUS_WEIGHT_MAX := 24

const R_DURATION := 15.0
const R_COOLDOWN := 110.0
const R_MAX_HP_BONUS := 0.25
const R_REGEN_OF_MAX := 0.05
const R_TICK := 1.0
const EVO_R1_DAMAGE_TAKEN_MULT := 0.85
const EVO_R2_MOVE_BONUS := 0.20
const EVO_RF_INSTANT_HEAL := 0.25

const ACTION_ROAR := "roar_"
const ACTION_POWER := "power_"
const ACTION_SLAM := "slam_"
const ROAR_ROOT_TIME := 0.45
const POWER_ROOT_TIME := 0.6
const SLAM_ROOT_TIME := 0.45


static func is_demirci(char_id: int) -> bool:
	return char_id == CHAR_ID


static func passive_heal(health: float, max_health: float) -> float:
	return maxf(0.0, max_health - health) * PASSIVE_MISSING_HEAL


static func q_burst_mult(level: int, has_q2: bool) -> float:
	var m: float = minf(Q_BURST_MULT_MAX, Q_BURST_MULT_BASE + Q_BURST_MULT_PER_LEVEL * float(maxi(level, 1) - 1))
	return m * (EVO_Q2_BURST_SCALE if has_q2 else 1.0)


static func q_burst_damage(stored: float, level: int, has_q2: bool) -> float:
	return maxf(0.0, stored) * q_burst_mult(level, has_q2)


static func q_taunt_radius(has_q1: bool) -> float:
	return Q_TAUNT_RADIUS * (EVO_Q1_RADIUS_MULT if has_q1 else 1.0)


static func bull_capacity(has_e1: bool) -> int:
	return EVO_E1_CAPACITY if has_e1 else BULL_CAPACITY


static func bull_slam_radius(weight: int) -> float:
	return BULL_SLAM_RADIUS + float(mini(weight, BULL_RADIUS_WEIGHT_MAX)) * BULL_RADIUS_PER_WEIGHT


static func bull_damage(kind: StringName, ap: float, max_health: float, shield_max: float, weight: float, wall: bool, has_e3: bool) -> float:
	match kind:
		&"slam":
			return (ap * BULL_SLAM_AP + max_health * BULL_SLAM_HP + shield_max * BULL_SLAM_SHIELD) \
					* (1.0 + weight * BULL_WEIGHT_BONUS) * (BULL_WALL_MULT if wall else 1.0)
		&"fling", &"knock":
			return (ap * BULL_FLING_AP + max_health * BULL_FLING_HP) * (EVO_E3_SLING_MULT if has_e3 else 1.0)
	return ap * BULL_TOUCH_AP + max_health * BULL_TOUCH_HP


static func bull_turn_rate(weight: int) -> float:
	return deg_to_rad(BULL_TURN) / (1.0 + float(weight) * 0.018)


static func bull_speed(weight: int) -> float:
	return BULL_SPEED * (1.0 - minf(0.25, float(weight) * 0.008))


static func bull_steer(st: Dictionary, input: Vector2, weight: int, speed_mult: float, delta: float) -> void:
	var a: float = float(st["a"])
	var w: float = float(st["w"])
	var want: float = 0.0
	if input.length() > 0.2:
		var d: float = angle_difference(a, input.angle())
		if absf(absf(d) - PI) < 0.12:
			d = -PI if w < 0.0 else PI
		var top: float = bull_turn_rate(weight)
		want = clampf(d * 5.0, -top, top)
	w += (want - w) * (1.0 - exp(-BULL_STEER * delta))
	a = wrapf(a + w * delta, -PI, PI)
	var head: Vector2 = Vector2.from_angle(a)
	var side := Vector2(-head.y, head.x)
	var v: Vector2 = st["v"]
	var fwd: float = v.dot(head)
	fwd += (bull_speed(weight) * speed_mult - fwd) * (1.0 - exp(-BULL_ACCEL * delta))
	st["a"] = a
	st["w"] = w
	st["v"] = head * fwd + side * v.dot(side) * exp(-BULL_GRIP * delta)


static func r_regen(max_health: float) -> float:
	return max_health * R_REGEN_OF_MAX
