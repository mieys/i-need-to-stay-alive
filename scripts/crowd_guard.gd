extends RefCounted


const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const TAKEN: Array[float] = [0.8, 0.7, 0.62, 0.55]

static var next_hit: bool = false


static func taken_at(tier: int) -> float:
	return TAKEN[clampi(tier, 1, TAKEN.size()) - 1]


static func taken(e: Node) -> float:
	if not MapProfilesScript.castle_mode() or not MapProfilesScript.single_road():
		return 1.0
	if e.get("is_boss") == true or e.get("is_elite") == true:
		return 1.0
	var tier: Variant = e.get("_current_tier")
	return taken_at(int(tier)) if tier != null else 1.0


static func strike(e: Node, crowd: bool, amount: float, is_crit: bool, shield_pen: float = 0.0) -> void:
	next_hit = crowd
	e.call("take_damage", amount, is_crit, shield_pen)
	next_hit = false
