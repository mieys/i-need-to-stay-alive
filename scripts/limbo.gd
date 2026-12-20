extends RefCounted

const META_PEER := &"limbo_peer"
const META_PREV := &"limbo_prev_pm"
const META_ALLY_OWNER := &"ally_owner"
const PEER_FIELDS: Array[StringName] = [&"owner_peer", &"caster_peer"]
const OWNER_FIELDS: Array[StringName] = [&"caster", &"owner_player", &"owner_body", &"owner_node", &"summoner", &"_caster"]

static var peers: Dictionary = {}


static func local_peer() -> int:
	if NetworkManager.net_active((Engine.get_main_loop() as SceneTree).current_scene) and NetworkManager.multiplayer.has_multiplayer_peer():
		return NetworkManager.multiplayer.get_unique_id()
	return 1


static func is_peer(peer_id: int) -> bool:
	return peer_id != 0 and peers.has(peer_id)


static func any() -> bool:
	return not peers.is_empty()


static func peer_of_player(n: Object) -> int:
	if n == null or not is_instance_valid(n) or not (n is Node):
		return 0
	var node := n as Node
	if node.is_in_group("player"):
		return local_peer()
	if node.is_in_group("remote_players"):
		return int(node.get("peer_id"))
	return 0


static func owner_peer(node: Node) -> int:
	if node.has_meta(META_PEER):
		return int(node.get_meta(META_PEER))
	for f in PEER_FIELDS:
		var v: Variant = node.get(f)
		if v is int and int(v) > 0:
			return int(v)
	for f in OWNER_FIELDS:
		var o: Variant = node.get(f)
		if o is Object:
			var p: int = peer_of_player(o)
			if p != 0:
				return p
	return 0


static func own(node: Node, peer_id: int) -> void:
	if node == null or peer_id == 0:
		return
	node.set_meta(META_PEER, peer_id)
	if is_peer(peer_id) and node.is_inside_tree():
		freeze(node)


static func is_frozen(node: Object) -> bool:
	return node != null and is_instance_valid(node) and (node as Node).has_meta(META_PREV)


static func ally_sheltered(ally: Node) -> bool:
	if ally.has_meta(META_PREV):
		return true
	var holder: Variant = ally.get_meta(META_ALLY_OWNER) if ally.has_meta(META_ALLY_OWNER) else ally.get("owner_player")
	if typeof(holder) != TYPE_OBJECT or not is_instance_valid(holder):
		return false
	return holder.has_method("is_safe_zone_frozen") and bool(holder.call("is_safe_zone_frozen"))


static func freeze(node: Node) -> void:
	if node.has_meta(META_PREV):
		return
	node.set_meta(META_PREV, int(node.process_mode))
	node.process_mode = Node.PROCESS_MODE_DISABLED


static func thaw(node: Node) -> void:
	if not node.has_meta(META_PREV):
		return
	node.process_mode = int(node.get_meta(META_PREV)) as Node.ProcessMode
	node.remove_meta(META_PREV)


static func _skip(node: Node) -> bool:
	return node.is_in_group("player") or node.is_in_group("remote_players") or node.is_in_group("enemies")


static func sync_node(node: Node) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or _skip(node):
		return
	if is_peer(owner_peer(node)):
		freeze(node)
	else:
		thaw(node)


static func apply(tree: SceneTree, new_peers: Dictionary) -> void:
	peers = new_peers.duplicate()
	var root: Node = tree.current_scene if tree != null else null
	if root == null:
		return
	for c in root.get_children():
		sync_node(c)


static func on_child_added(node: Node) -> void:
	if peers.is_empty() or _skip(node):
		return
	(func() -> void:
		if is_instance_valid(node):
			sync_node(node)).call_deferred()


static func reset() -> void:
	peers.clear()
