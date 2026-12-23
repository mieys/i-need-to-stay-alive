extends RefCounted


const GROUP := &"ev_isisi"
const KINDS: Array[String] = ["somine", "soba", "kazan_ocak"]
const RADIUS := 800.0
const TICK := 1.0
const HEAL_PERCENT_PER_SEC := 0.03
const SHIELD_PERCENT_PER_SEC := 0.03


static func mark(node: Node2D, kind: String) -> void:
	if KINDS.has(kind):
		node.add_to_group(GROUP)


static func near_fire(tree: SceneTree, feet: Vector2) -> bool:
	for n: Node in tree.get_nodes_in_group(GROUP):
		var src := n as Node2D
		if src != null and feet.distance_to(src.global_position) <= RADIUS:
			return true
	return false
