extends RefCounted


const COLD_LOSS_MULT := 2.5
const GAP_MIN := 150.0
const GAP_MAX := 240.0
const DUR_MIN := 60.0
const DUR_MAX := 90.0
const BADGE_FROM := 0.05
const ICON_PATH := "res://assets/ui/status/breeze.png"


static func targets(weather_targets: Vector3, is_storm: bool, blizzard_map: bool) -> Vector4:
	if blizzard_map and is_storm:
		return Vector4(1.0, 1.0, 0.0, 1.0)
	return Vector4(weather_targets.x, weather_targets.y, weather_targets.z, 0.0)


static func cold_loss_mult(k: float) -> float:
	return 1.0 + (COLD_LOSS_MULT - 1.0) * clampf(k, 0.0, 1.0)


static func roll_gap(roll: float) -> float:
	return lerpf(GAP_MIN, GAP_MAX, clampf(roll, 0.0, 1.0))


static func roll_duration(roll: float) -> float:
	return lerpf(DUR_MIN, DUR_MAX, clampf(roll, 0.0, 1.0))


static func status_entry(k: float) -> Dictionary:
	if k < BADGE_FROM:
		return {}
	return {"id": "kar_firtinasi", "kind": "blizzard", "icon_path": ICON_PATH, "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0}
