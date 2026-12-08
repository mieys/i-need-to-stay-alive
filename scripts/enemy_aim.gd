extends RefCounted


const CHEST_FRACTION := 0.55
const MAX_LIFT := 110.0


static func lift(n: Variant) -> float:
	if not is_instance_valid(n) or not (n as Object).has_method("get_aim_lift"):
		return 0.0
	return float((n as Object).call("get_aim_lift"))


static func point(n: Node2D) -> Vector2:
	return n.global_position - Vector2(0.0, lift(n))


static func lift_of_bounds(b: Rect2) -> float:
	return clampf(b.size.y * CHEST_FRACTION - b.end.y, 0.0, MAX_LIFT)


static func segment_distance(n: Node2D, a: Vector2, b: Vector2) -> float:
	var feet: Vector2 = n.global_position
	var up: float = lift(n)
	if up <= 0.5:
		return feet.distance_to(Geometry2D.get_closest_point_to_segment(feet, a, b))
	var c: PackedVector2Array = Geometry2D.get_closest_points_between_segments(feet, feet - Vector2(0.0, up), a, b)
	return c[0].distance_to(c[1])


static func lifted_plan(plan: Dictionary, up: float) -> Dictionary:
	if up <= 0.0:
		return plan
	var out: Dictionary = plan.duplicate()
	out["origin"] = (plan["origin"] as Vector2) - Vector2(0.0, up)
	return out
