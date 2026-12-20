extends RefCounted


const FIRST_SPAWN_DELAY := 1.2

const MAX_ACTIVE := 10
const MAX_ACTIVE_PER_EXTRA_PLAYER := 3
const SPAWN_INTERVAL_MIN := 0.55
const SPAWN_INTERVAL_MAX := 0.95
const LINE_INTERVAL_MIN := 9.0
const LINE_INTERVAL_MAX := 13.0
const FIRST_LINE_DELAY := 5.0
const LINE_COUNT_MIN := 4
const LINE_COUNT_MAX := 6
const LINE_SPACING_MIN := 100.0
const LINE_SPACING_MAX := 170.0
const LINE_DEPTH_JITTER := 45.0
const LINE_CENTER_JITTER := 60.0
const LINE_DISTANCE_MIN := 200.0
const LINE_DISTANCE_MAX := 280.0
const LINE_STAGGER_MIN := 0.08
const LINE_STAGGER_MAX := 0.45
const LINE_MIN_LIMB_GAP := 80.0
const SPITTER_CHANCE := 0.45

const LEAD_MIN := 150.0
const LEAD_MAX := 250.0
const LATERAL := 70.0
const STILL_SPEED := 40.0
const STILL_RING_MIN := 130.0
const STILL_RING_MAX := 230.0
const MIN_PLAYER_DIST := 95.0
const MIN_LIMB_SPACING := 96.0
const PLACE_TRIES := 20

const KIND_LASHER := 0
const KIND_SPITTER := 1
const FATE_BURST := 0
const FATE_RETREAT := 1
const LIMB_THRESHOLD := 5000.0
const RETREAT_FRACTION := 0.55
const FATE_RETREAT_CHANCE := 0.35
const LIFETIME_MIN := 5.0
const LIFETIME_MAX := 8.0
const LINE_LIFETIME_MIN := 8.0
const LINE_LIFETIME_MAX := 11.0
const HARD_BLOCK_RADIUS := 18.0
const EMERGE_TIME := 0.45
const HIDE_TIME := 0.85
const FIRST_ATTACK_DELAY := 0.5

const LASH_DAMAGE := 46.8
const LASH_RANGE := 104.0
const LASH_REACH := 112.0
const LASH_ANIM := 0.7
const LASH_STRIKE_AT := 0.33
const LASH_WARN_FROM := 0.0
const LASH_COOLDOWN := 1.1
const LASH_CONE_DOT := 0.0
const ACID_DAMAGE := 39.6
const SPIT_RANGE_MIN := 40.0
const SPIT_RANGE_MAX := 520.0
const SPIT_ANIM := 0.6
const SPIT_FIRE_AT := 0.30
const SPIT_COOLDOWN_MIN := 2.4
const SPIT_COOLDOWN_MAX := 3.4
const ACID_VOLLEY := 3
const ACID_VOLLEY_FAN_DEG := 13.0
const ACID_SPEED := 240.0
const ACID_RANGE := 620.0
const ACID_HIT_RADIUS := 11.0

const FACE_HOLD := 0.35
const FACE_AXIS_HYSTERESIS := 1.35
const ROW_DOWN := 0
const ROW_UP := 1
const ROW_LEFT := 2
const ROW_RIGHT := 3

const RUMBLE_MIN := 6.0
const RUMBLE_MAX := 10.0
const GROWL_MIN := 9.0
const GROWL_MAX := 15.0
const AMBIENT_MIN := 16.0
const AMBIENT_MAX := 26.0
const IDLE_SFX_MIN := 1.5
const IDLE_SFX_MAX := 4.5

const POSE_NONE := 0
const POSE_EMERGE := 11
const POSE_LASH := 12
const POSE_SPIT := 13
const POSE_HIDE := 14


static func face_row(dir: Vector2, current_row: int) -> int:
	if dir.length() < 0.1:
		return current_row
	var ax: float = absf(dir.x)
	var ay: float = absf(dir.y)
	var horizontal: bool
	if current_row == ROW_LEFT or current_row == ROW_RIGHT:
		horizontal = ax * FACE_AXIS_HYSTERESIS >= ay
	elif current_row == ROW_UP or current_row == ROW_DOWN:
		horizontal = ax >= ay * FACE_AXIS_HYSTERESIS
	else:
		horizontal = ax > ay
	if horizontal:
		return ROW_RIGHT if dir.x > 0.0 else ROW_LEFT
	return ROW_DOWN if dir.y > 0.0 else ROW_UP


static func row_dir(row: int) -> Vector2:
	match row:
		ROW_UP:
			return Vector2.UP
		ROW_LEFT:
			return Vector2.LEFT
		ROW_RIGHT:
			return Vector2.RIGHT
	return Vector2.DOWN


static func pick_kind(roll: float) -> int:
	return KIND_SPITTER if roll < SPITTER_CHANCE else KIND_LASHER


static func pick_fate(roll: float) -> int:
	return FATE_RETREAT if roll < FATE_RETREAT_CHANCE else FATE_BURST


static func smooth_velocity(prev: Vector2, last_pos: Vector2, pos: Vector2, dt: float, k: float = 0.25) -> Vector2:
	if dt <= 0.0:
		return prev
	return prev.lerp((pos - last_pos) / dt, clampf(k, 0.0, 1.0))


static func path_cut_position(pos: Vector2, vel: Vector2, lead: float, lateral: float, angle: float, ring: float) -> Vector2:
	if vel.length() > STILL_SPEED:
		var d: Vector2 = vel.normalized()
		return pos + d * lead + d.orthogonal() * lateral
	return pos + Vector2.from_angle(angle) * ring


static func scattered_line(pos: Vector2, dir: Vector2, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	var perp: Vector2 = d.orthogonal()
	var count: int = rng.randi_range(LINE_COUNT_MIN, LINE_COUNT_MAX)
	var base: Vector2 = pos + d * rng.randf_range(LINE_DISTANCE_MIN, LINE_DISTANCE_MAX) + perp * rng.randf_range(-LINE_CENTER_JITTER, LINE_CENTER_JITTER)
	var offsets: Array[float] = []
	var at: float = 0.0
	for i in range(count):
		offsets.append(at)
		at += rng.randf_range(LINE_SPACING_MIN, LINE_SPACING_MAX)
	var mid: float = (offsets[count - 1] + offsets[0]) * 0.5
	var spots: Array[Vector2] = []
	for i in range(count):
		spots.append(base + perp * (offsets[i] - mid) + d * rng.randf_range(-LINE_DEPTH_JITTER, LINE_DEPTH_JITTER))
	for i in range(count - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2 = spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	var out: Array[Dictionary] = []
	var t: float = 0.0
	for i in range(count):
		out.append({"pos": spots[i], "delay": t})
		t += rng.randf_range(LINE_STAGGER_MIN, LINE_STAGGER_MAX)
	return out


static func spawn_ok(p: Vector2, players: Array, limbs: Array, blocked: Callable, min_limb_spacing: float = MIN_LIMB_SPACING) -> bool:
	if bool(blocked.call(p)):
		return false
	for q in players:
		if p.distance_to(q as Vector2) < MIN_PLAYER_DIST:
			return false
	for l in limbs:
		if p.distance_to(l as Vector2) < min_limb_spacing:
			return false
	return true


static func volley_angles() -> Array[float]:
	var out: Array[float] = []
	for i in range(ACID_VOLLEY):
		out.append((float(i) - float(ACID_VOLLEY - 1) * 0.5) * deg_to_rad(ACID_VOLLEY_FAN_DEG))
	return out


static func max_active(player_count: int) -> int:
	return MAX_ACTIVE + MAX_ACTIVE_PER_EXTRA_PLAYER * maxi(0, player_count - 1)


static func lash_hits(limb_pos: Vector2, aim: Vector2, player_pos: Vector2) -> bool:
	var to_p: Vector2 = player_pos - limb_pos
	if to_p.length() > LASH_REACH:
		return false
	if to_p.length() < 8.0:
		return true
	return to_p.normalized().dot(aim.normalized()) > LASH_CONE_DOT
