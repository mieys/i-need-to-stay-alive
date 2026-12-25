extends RefCounted


const COUNT := 9
const LIFE := 12.0
const MAX_ON_GROUND := 26
const FAR_DROP := 620.0
const BAND_HALF_WIDTH := 62.0
const BAND_HALF_DEPTH := 23.0
const MIN_GAP := 18.0
const LEAD_RATIO := 0.45
const LEAD_MIN := 16.0
const LEAD_MAX := 44.0
const CLUSTER_RADIUS := 48.0
const CLUSTER_SAMPLES := 10
const RING_COUNT := 13
const RING_IN := 52.0
const RING_OUT := 78.0
const GROUND_Y := 0.85
const FLINCH_TIME := 0.24
const FLINCH_LIFT := 6.0
const FLINCH_TILT := 0.17
const FLINCH_REST := 0.7
const LIMP_PERIOD := 0.52
const LIMP_LIFT := 4.0
const LIMP_TILT := 0.1


static func lead_point(origin: Vector2, foe: Vector2) -> Vector2:
	var to_origin: Vector2 = origin - foe
	var d: float = to_origin.length()
	if d < 1.0:
		return foe
	return foe + to_origin / d * clampf(d * LEAD_RATIO, LEAD_MIN, LEAD_MAX)


static func band(origin: Vector2, center: Vector2, count: int, seed_value: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var u: Vector2 = (origin - center).normalized() if origin.distance_squared_to(center) > 1.0 else Vector2.RIGHT
	var side := Vector2(-u.y, u.x)
	var out := PackedVector2Array()
	for i in count:
		var best := center
		for attempt in 20:
			best = center + side * ((rng.randf() + rng.randf() - 1.0) * BAND_HALF_WIDTH) + u * ((rng.randf() - 0.5) * 2.0 * BAND_HALF_DEPTH)
			if _is_free(best, out):
				break
		out.append(best)
	return out


static func ring(origin: Vector2, count: int, seed_value: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := PackedVector2Array()
	for i in count:
		var a: float = float(i) / float(maxi(1, count)) * TAU + rng.randf() * 0.2
		out.append(origin + Vector2.from_angle(a) * rng.randf_range(RING_IN, RING_OUT) * Vector2(1.0, GROUND_Y))
	return out


static func _is_free(p: Vector2, taken: PackedVector2Array) -> bool:
	for q in taken:
		if p.distance_squared_to(q) < MIN_GAP * MIN_GAP:
			return false
	return true


static func steps_on(nail: Vector2, feet: Vector2, body_radius: float) -> bool:
	var dx: float = feet.x - nail.x
	var dy: float = (feet.y - nail.y) * 1.35
	var r: float = clampf(body_radius, 8.0, 30.0) + 4.0
	return dx * dx + dy * dy <= r * r


static func limp_pose(since_hit: float, walk: float, moving: float) -> Vector2:
	if since_hit < FLINCH_TIME:
		var k: float = sin(clampf(since_hit / FLINCH_TIME, 0.0, 1.0) * PI)
		return Vector2(FLINCH_LIFT * k, -FLINCH_TILT * k)
	var hop: float = maxf(0.0, sin(walk * TAU)) * moving
	return Vector2(LIMP_LIFT * hop, LIMP_TILT * hop)
