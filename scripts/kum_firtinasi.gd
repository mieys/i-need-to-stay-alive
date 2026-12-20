extends RefCounted


const SLOW := 0.20
const BOOST := 0.15
const SLOW_STEP := 0.01
const BADGE_FROM := 0.05
const VISION_FROM := 0.02
const VISION_MULT := 0.75
const VISION_FAR_MULT := 4.0
const WIND_FX_MULT := 0.35
const FOG_TINT := Color(0.22, 0.15, 0.07, 1.0)


static func wind_dot(move: Vector2, wind_dir: Vector2) -> float:
	if move.length_squared() < 1.0:
		return 0.0
	return clampf(move.normalized().dot(wind_dir.normalized()), -1.0, 1.0)


static func move_mult(k: float, dot: float) -> float:
	var kk: float = clampf(k, 0.0, 1.0)
	if dot < 0.0:
		return 1.0 - snappedf(SLOW * kk * -dot, SLOW_STEP)
	return 1.0 + snappedf(BOOST * kk * dot, SLOW_STEP)


static func vision_radius_mult(k: float) -> float:
	var kk: float = clampf(k, 0.0, 1.0)
	return lerpf(VISION_FAR_MULT, VISION_MULT, kk * kk * (3.0 - 2.0 * kk))


static func fog_on(k: float) -> bool:
	return k >= VISION_FROM


static func status_entry(k: float) -> Dictionary:
	if k < BADGE_FROM:
		return {}
	return {"id": "kum_firtinasi", "kind": "sandstorm", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0}


static func targets(weather_targets: Vector3, is_storm: bool, sandstorm_map: bool) -> Vector4:
	if sandstorm_map and is_storm:
		return Vector4(0.0, 1.0, 0.0, 1.0)
	return Vector4(weather_targets.x, weather_targets.y, weather_targets.z, 0.0)


static func wind_slope(angle: float) -> float:
	return clampf(tan(angle), -0.4, 0.4)


static func wind_sign(angle: float) -> float:
	return 1.0 if cos(angle) >= 0.0 else -1.0
