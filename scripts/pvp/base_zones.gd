extends RefCounted


const RADIUS := 160.0
const MIN_RADIUS := 72.0
const CAMP_PAD := 16.0

static var radius: float = RADIUS

static var active: Array = []


static func radius_for_camp(camp_r: float) -> float:
	if camp_r <= 0.0:
		return RADIUS
	return clampf(camp_r + CAMP_PAD, MIN_RADIUS, RADIUS)


static func set_camp_radius(camp_r: float) -> void:
	radius = radius_for_camp(camp_r)


static func shelters(pos: Vector2) -> bool:
	for b: Dictionary in active:
		if pos.distance_squared_to(b["center"]) <= radius * radius:
			return true
	return false


static func near_any(pos: Vector2, extra: float) -> bool:
	var r: float = radius + extra
	for b: Dictionary in active:
		if pos.distance_squared_to(b["center"]) <= r * r:
			return true
	return false


static func center_of(team: int) -> Vector2:
	for b: Dictionary in active:
		if int(b["team"]) == team:
			return b["center"]
	return Vector2.INF


static func in_own_base(pos: Vector2, team: int) -> bool:
	var c: Vector2 = center_of(team)
	return c != Vector2.INF and pos.distance_squared_to(c) <= radius * radius
