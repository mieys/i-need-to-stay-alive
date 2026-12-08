extends RefCounted


const SLOW := 0.20
const SLOW_STEP := 0.01
const BADGE_FROM := 0.05


static func move_mult(k: float) -> float:
	return 1.0 - snappedf(SLOW * clampf(k, 0.0, 1.0), SLOW_STEP)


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
