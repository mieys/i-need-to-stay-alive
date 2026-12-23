extends RefCounted


const MODE_HORN := 0
const MODE_STAMPEDE := 1
const MODE_SLAM := 2

const FINAL_ID := "minotaur9"
const FINAL_CD_MULT := 0.45
const FINAL_FIRST_CD := 1.0
const FINAL_WINDUP_MULT := 0.75
const FINAL_LANE_WIDTH := 120.0
const FINAL_STAMPEDE_LANE_WIDTH := 92.0
const FINAL_HORN_SPEED := 780.0
const FINAL_STAMPEDE_TOP_SPEED := 640.0
const FINAL_HORN_MAX_LEN := 760.0
const FINAL_DAMAGE_MULT := 1.6
const FINAL_FLING_DISTANCE := 270.0
const FINAL_STAMPEDE_CHANCE := 0.4
const FINAL_COMBO_MAX := 2
const FINAL_COMBO_WINDUP := 0.45
const FINAL_COMBO_RECOVER := 0.3
const SLAM_RADIUS := 250.0
const SLAM_WINDUP := 0.9
const SLAM_DAMAGE_MULT := 1.2
const SLAM_FLING_DISTANCE := 230.0
const SLAM_CHANCE := 0.3
const SLAM_CHANCE_CLOSE := 0.5
const SLAM_MAX_DIST := 320.0
const SLAM_SHAKE := 0.8

const RANGE_MIN := 90.0
const RANGE_MAX := 560.0
const CD_MIN := 2.6
const CD_MAX := 4.6
const FIRST_CD_MIN := 1.5
const FIRST_CD_MAX := 3.0
const STAMPEDE_CHANCE := 0.35
const STAMPEDE_MIN_DIST := 240.0

const WINDUP_TIME := 0.95
const AIM_LOCK_AT := 0.4
const STAMPEDE_STOP_TIME := 1.25

const LANE_WIDTH := 86.0
const CHARGE_SHAKE := 0.32
const IMPACT_SHAKE := 0.5
const HORN_SPEED := 640.0
const HORN_START_SPEED := 180.0
const HORN_EASE_TIME := 0.14
const HORN_OVERSHOOT := 170.0
const HORN_MIN_LEN := 360.0
const HORN_MAX_LEN := 620.0
const HORN_HOMING_DEG := 0.0
const HORN_HOMING_TIME := 0.35

const STAMPEDE_START_SPEED := 70.0
const STAMPEDE_TOP_SPEED := 520.0
const STAMPEDE_ACCEL := 300.0
const STAMPEDE_TURN_DEG := 0.0
const STAMPEDE_MAX_TIME := 3.6
const STAMPEDE_AFTER_HIT := 0.5
const STAMPEDE_RUN_LEN := 700.0
const STAMPEDE_LANE_WIDTH := 64.0

const RECOVER_TIME := 1.0
const RECOVER_WALL_TIME := 1.7
const ABORT_GAP_MSEC := 400

const PLAYER_HIT_RADIUS := 11.4
const HIT_MARGIN := 3.0
const FEET_OFFSET := 15.0 * EntityScale.BODY_REL
const HORN_DAMAGE_MULT := 1.3
const BROKE_WALL_DAMAGE_MULT := 0.7
const FLING_DISTANCE := 190.0
const FLING_STUN_TIME := 1.0
const FLING_SIDE_BIAS := 0.9
const WALL_MARGIN := 22.0
const FLING_WALL_MARGIN := 12.0
const STEP := 8.0
const NET_SPEED_CAP := 760.0

const POSE_NONE := 0
const POSE_CROUCH := 1
const POSE_CHARGE := 2
const POSE_RISE := 3

const WINDUP_SFX := "res://assets/audio/boss/minotaur_windup.wav"
const WINDUP_SFX_DB := -4.0
const HORN_SFX := "res://assets/audio/boss/minotaur_horn.wav"
const HORN_SFX_DB := -5.0
const HORN_SFX_PEAK := 0.34
const ATTACK_SFX := "res://assets/audio/boss/minotaur_attack.wav"
const ATTACK_SFX_DB := -7.0
const ATTACK_SFX_PEAK := 0.16
const STEP_SFX := "res://assets/audio/boss/minotaur_step_%d.wav"
const STEP_SFX_COUNT := 12
const STEP_SFX_DB := -11.0
const STEP_FRAMES := [2, 6]


static func pick_mode(dist: float, roll: float) -> int:
	if dist >= STAMPEDE_MIN_DIST and roll < STAMPEDE_CHANCE:
		return MODE_STAMPEDE
	return MODE_HORN


static func pick_mode_final(dist: float, roll: float, roll_slam: float) -> int:
	if dist <= SLAM_MAX_DIST and roll_slam < SLAM_CHANCE:
		return MODE_SLAM
	if dist >= STAMPEDE_MIN_DIST and roll < FINAL_STAMPEDE_CHANCE:
		return MODE_STAMPEDE
	return MODE_HORN


static func horn_speed(t: float, final: bool = false) -> float:
	return lerpf(HORN_START_SPEED, FINAL_HORN_SPEED if final else HORN_SPEED, clampf(t / HORN_EASE_TIME, 0.0, 1.0))


static func stampede_speed(current: float, delta: float, final: bool = false) -> float:
	return move_toward(current, FINAL_STAMPEDE_TOP_SPEED if final else STAMPEDE_TOP_SPEED, STAMPEDE_ACCEL * delta)


static func horn_length(dist_to_target: float, final: bool = false) -> float:
	return clampf(dist_to_target + HORN_OVERSHOOT, HORN_MIN_LEN, FINAL_HORN_MAX_LEN if final else HORN_MAX_LEN)


static func lane_width(mode: int, final: bool) -> float:
	if mode == MODE_HORN:
		return FINAL_LANE_WIDTH if final else LANE_WIDTH
	return FINAL_STAMPEDE_LANE_WIDTH if final else STAMPEDE_LANE_WIDTH


static func slam_hit(player_pos: Vector2, boss_pos: Vector2) -> bool:
	return player_pos.distance_to(boss_pos) <= SLAM_RADIUS + PLAYER_HIT_RADIUS


static func turn_toward(dir: Vector2, target_dir: Vector2, max_angle: float) -> Vector2:
	if target_dir.length() < 0.001:
		return dir
	var diff: float = wrapf(target_dir.angle() - dir.angle(), -PI, PI)
	return dir.rotated(clampf(diff, -max_angle, max_angle)).normalized()


static func segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var len2: float = ab.length_squared()
	if len2 < 0.0001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func fling_direction(charge_dir: Vector2, boss_pos: Vector2, player_pos: Vector2) -> Vector2:
	var fwd: Vector2 = charge_dir.normalized() if charge_dir.length() > 0.001 else Vector2.RIGHT
	var side: Vector2 = fwd.orthogonal()
	var offset: float = (player_pos - boss_pos).dot(side)
	var sgn: float = -1.0 if offset < 0.0 else 1.0
	return (fwd + side * sgn * FLING_SIDE_BIAS).normalized()


static func clip_travel(from: Vector2, dir: Vector2, max_len: float, blocked: Callable, margin: float = WALL_MARGIN, step: float = STEP) -> float:
	var d: Vector2 = dir.normalized()
	var s: float = step
	while s <= max_len + 0.001:
		if bool(blocked.call(from + d * (s + margin))):
			return maxf(s - step, 0.0)
		s += step
	return max_len


static func clip_fling_distance(from: Vector2, dir: Vector2, desired: float, blocked: Callable) -> float:
	return clip_travel(from, dir, desired, blocked, FLING_WALL_MARGIN, 6.0)


static func step_blocked(a: Vector2, b: Vector2, blocked: Callable, margin: float = WALL_MARGIN) -> bool:
	var d: Vector2 = b - a
	if d.length() < 0.001:
		return false
	var u: Vector2 = d.normalized()
	if bool(blocked.call(b + u * margin)):
		return true
	return bool(blocked.call(a + d * 0.5 + u * margin))


static func fling_speed(distance: float, decay: float) -> float:
	return sqrt(maxf(2.0 * decay * distance, 0.0))
