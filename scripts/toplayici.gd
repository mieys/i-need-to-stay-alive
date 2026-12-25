extends RefCounted


const ProjectileRange := preload("res://scripts/projectile_range.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")

const PULLED_META := &"toplayici_pulled"


static func _local_peer() -> int:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree and (loop as SceneTree).root.multiplayer.has_multiplayer_peer():
		return (loop as SceneTree).root.multiplayer.get_unique_id()
	return 1


static func pick(tree: SceneTree, center: Vector2) -> Array:
	var out: Array = []
	if tree == null:
		return out
	for orb: Node in tree.get_nodes_in_group("xp_orbs"):
		if not is_instance_valid(orb) or not (orb is Node2D) or orb.is_queued_for_deletion():
			continue
		if orb.get_meta("network_spawned", false) or orb.get_meta("claimed", false) or orb.get("is_magnetized") == true:
			continue
		out.append(orb)
	return out


static func any_visible(tree: SceneTree, _center: Vector2) -> bool:
	if tree == null:
		return false
	for orb: Node in tree.get_nodes_in_group("xp_orbs"):
		if is_instance_valid(orb) and orb is Node2D and orb.get("is_magnetized") != true and not orb.get_meta("claimed", false):
			return true
	return false


static func apply(orbs: Array, collector_peer: int) -> void:
	var n: int = 0
	var xp: float = 0.0
	for orb in orbs:
		if is_instance_valid(orb) and orb.has_method("attract_to_player"):
			(orb as Node).set_meta(PULLED_META, true)
			orb.call("attract_to_player", collector_peer)
			n += 1
			xp += float(orb.get("xp_value"))
	if n > 0 and (collector_peer < 0 or collector_peer == _local_peer()):
		BalanceLogScript.on_util("s:ruhani_toplayici", "orbs", n)
		BalanceLogScript.on_util("s:ruhani_toplayici", "xp_pulled", int(round(xp)))


static func ids_of(orbs: Array) -> PackedInt32Array:
	var ids := PackedInt32Array()
	for orb in orbs:
		if is_instance_valid(orb):
			var id: int = int((orb as Node).get_meta("drop_network_id", 0))
			if id > 0:
				ids.append(id)
	return ids
