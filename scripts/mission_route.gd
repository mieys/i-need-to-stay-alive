extends RefCounted


static func point_on_path(path: PackedVector2Array, dist: float) -> Vector2:
	if path.is_empty():
		return Vector2.ZERO
	var left: float = maxf(0.0, dist)
	for i in range(path.size() - 1):
		var seg: float = path[i].distance_to(path[i + 1])
		if left <= seg:
			return path[i].lerp(path[i + 1], left / maxf(seg, 0.001))
		left -= seg
	return path[path.size() - 1]


static func path_length(path: PackedVector2Array) -> float:
	var total: float = 0.0
	for i in range(path.size() - 1):
		total += path[i].distance_to(path[i + 1])
	return total
