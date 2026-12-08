extends RefCounted


const BUBBLE_R := 11.0
const RANGED_KINDS := ["projectile", "bone", "fireball", "bossfire", "demonfire", "worm_acid"]


static func is_ranged_kind(kind: String) -> bool:
	return RANGED_KINDS.has(kind)


static func _bubble(n: Node) -> Node2D:
	return n.get_node_or_null("ShieldVisual/BubbleSprite") as Node2D


static func radius_of(n: Node) -> float:
	if n == null or not is_instance_valid(n) or not (n is Node2D):
		return 0.0
	if n.get("is_dead") == true or n.get("is_downed") == true or n.get("is_indoors") == true or n.get("in_limbo") == true:
		return 0.0
	var hp: Variant = n.get("item_shield_hp")
	if n.get("mana_shield_on") != true or hp == null or float(hp) <= 0.0:
		return 0.0
	var b := _bubble(n)
	if b == null:
		return 0.0
	return BUBBLE_R * absf(b.global_scale.x)


static func center_of(n: Node2D) -> Vector2:
	var b := _bubble(n)
	return b.global_position if b != null else n.global_position


static func touches(n: Node, pos: Vector2, proj_r: float) -> bool:
	var r := radius_of(n)
	if r <= 0.0:
		return false
	var reach := r + proj_r
	return pos.distance_squared_to(center_of(n as Node2D)) <= reach * reach


static func impact(n: Node, pos: Vector2) -> void:
	var fx: Variant = n.get("mana_fx")
	if fx is Node and is_instance_valid(fx) and (fx as Node).has_method("ranged_hit"):
		(fx as Node).call("ranged_hit", (pos - center_of(n as Node2D)).angle())
	var ob: Variant = n.get("overhead_bar")
	if ob is Node and is_instance_valid(ob) and (ob as Node).has_method("guard_hit"):
		(ob as Node).call("guard_hit")
