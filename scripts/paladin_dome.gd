extends RefCounted


const X_MULT := 1.0
const Y_MULT := 0.5
const ANIM_PREFIX := "bariyer_"
const LIFT_ART_PX := 10.0
const LIFT_BOB_ART_PX := 3.0
const LIFT_BOB_SPEED := 3.0
const TREMBLE_HZ := 18.0
const TREMBLE := [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1),
	Vector2(-1, 0), Vector2(1, 0), Vector2(0, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, 0)]
const SHELL_Z := 20
const WEAPONS_ON_RIM := false
const BOSS_MELEE_MULT := 5.0


static func active_domes(tree: SceneTree) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if tree == null:
		return out
	for n in tree.get_nodes_in_group("player") + tree.get_nodes_in_group("remote_players"):
		if n is Node2D and is_instance_valid(n) and n.get("paladin_zone_active") == true and n.get("is_dead") != true:
			var p: Vector2 = (n as Node2D).global_position
			out.append(Vector3(p.x, p.y, float(n.get("paladin_zone_radius"))))
	return out


static func in_front_of_shell(center: Vector2, r: float, x: float, foot_y: float, half_w: float, height: float, margin: float = 0.0) -> bool:
	if foot_y <= center.y + margin:
		return false
	if contains(center, r, Vector2(x, foot_y), margin):
		return false
	if foot_y - height >= center.y + radii(r).y:
		return false
	return absf(x - center.x) <= r * X_MULT + half_w


static func radii(r: float) -> Vector2:
	return Vector2(r * X_MULT, r * Y_MULT)


static func radius_along(r: float, dir: Vector2) -> float:
	var l: float = dir.length()
	if l < 0.0001:
		return r
	var u: Vector2 = dir / l
	var d: float = u.x * u.x / (X_MULT * X_MULT) + u.y * u.y / (Y_MULT * Y_MULT)
	return r / sqrt(d) if d > 0.000001 else r


static func contains(center: Vector2, r: float, pos: Vector2, margin: float = 0.0) -> bool:
	var d: Vector2 = pos - center
	return d.length() <= radius_along(r, d) + margin


static func node_contains(node: Node, pos: Vector2, margin: float = 0.0) -> bool:
	if node == null or not is_instance_valid(node) or not (node is Node2D):
		return false
	if node.get("paladin_zone_active") != true:
		return false
	return contains((node as Node2D).global_position, float(node.get("paladin_zone_radius")), pos, margin)


static func absorb_ranged_hit(dome_owner: Node, amount: float, source) -> void:
	if dome_owner == null or not is_instance_valid(dome_owner) or amount <= 0.0:
		return
	if not dome_owner.has_method("take_paladin_barrier_damage"):
		return
	var src: Node2D = (source as Node2D) if is_instance_valid(source) else null
	dome_owner.call("take_paladin_barrier_damage", amount, src)


static func boss_melee_amount(amount: float, source) -> float:
	if is_instance_valid(source) and source.get("is_boss") == true:
		return amount * BOSS_MELEE_MULT
	return amount


static func owner_containing(tree: SceneTree, pos: Vector2) -> Node2D:
	if tree == null:
		return null
	for n in tree.get_nodes_in_group("player") + tree.get_nodes_in_group("remote_players"):
		if n.get("is_dead") != true and node_contains(n, pos):
			return n as Node2D
	return null


static func edge_offset(r: float, angle: float) -> Vector2:
	var dir: Vector2 = Vector2.from_angle(angle)
	return dir * radius_along(r, dir)


static func is_anim(anim_name: String) -> bool:
	return anim_name.begins_with(ANIM_PREFIX)


static func levitate_offset(t: float) -> Vector2:
	var lift: float = LIFT_ART_PX + roundf(sin(t * LIFT_BOB_SPEED) * LIFT_BOB_ART_PX)
	var tremble: Vector2 = TREMBLE[int(floor(t * TREMBLE_HZ)) % TREMBLE.size()]
	return Vector2(tremble.x, -lift + tremble.y)
