extends RefCounted


static func place(node: CanvasItem) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.z_index = 0
	node.z_as_relative = true
	move_after_map(node)


static func move_after_map(node: Node) -> void:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return
	var root: Node = node.get_tree().current_scene
	if root == null or node.get_parent() != root:
		return
	var map_node: Node = root.get_node_or_null("Harita")
	if map_node != null:
		root.move_child(node, map_node.get_index() + 1)


static func add_on_floor(node: CanvasItem, anchor: Node) -> void:
	var root: Node = anchor.get_tree().current_scene if anchor.is_inside_tree() else null
	var map_node: Node = root.get_node_or_null("Harita") if root != null else null
	var idx: int = floor_index(map_node) if map_node != null else -1
	if idx < 0:
		var parent: Node = anchor.get_parent()
		if parent == null:
			return
		parent.add_child(node)
		if parent == root:
			place(node)
		return
	map_node.add_child(node)
	map_node.move_child(node, idx)


static func floor_index(map_node: Node) -> int:
	if map_node == null:
		return -1
	var wall: Node = map_node.get_node_or_null("Duvar")
	if wall != null:
		return wall.get_index()
	var last: int = -1
	for layer_name: String in ["Yer", "Su"]:
		var c: Node = map_node.get_node_or_null(layer_name)
		if c != null:
			last = maxi(last, c.get_index())
	return last + 1 if last >= 0 else -1
