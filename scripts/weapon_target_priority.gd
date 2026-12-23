extends RefCounted


const BOSS_GROUP := &"boss"
const COPY_GROUP := &"mission_copies"


static func range_center(owner_pos: Vector2, icon_pos: Vector2) -> Vector2:
	return Vector2(icon_pos.x, owner_pos.y)


static func nearest_priority_target(tree: SceneTree, origin: Vector2, max_range: float, can_target: Callable = Callable()) -> Node2D:
	if tree == null:
		return null
	var best: Node2D = null
	var best_dist: float = INF
	for group_name: StringName in [BOSS_GROUP, COPY_GROUP]:
		for n: Node in tree.get_nodes_in_group(group_name):
			var e := n as Node2D
			if e == null or not is_instance_valid(e) or e.get("is_dead") == true or not e.is_in_group("enemies"):
				continue
			if e.is_in_group("pvp_targets") or e.is_in_group(&"forest_crates") or e.is_in_group(&"base_towers") or e.get("locked") == true:
				continue
			if can_target.is_valid() and not bool(can_target.call(e)):
				continue
			var d: float = origin.distance_to(e.global_position)
			if max_range > 0.0 and d > max_range:
				continue
			if d < best_dist:
				best_dist = d
				best = e
	return best
