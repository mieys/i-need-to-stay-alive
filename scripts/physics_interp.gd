extends RefCounted


static func setup_root(tree: SceneTree) -> void:
	tree.root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


static func opt_in(node: Node, keep_on: Callable = Callable()) -> void:
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	for c: Node in node.get_children():
		_apply_child(c, keep_on)
	node.child_entered_tree.connect(func(c: Node) -> void: _apply_child(c, keep_on))
	node.reset_physics_interpolation.call_deferred()


static func visual_position(n: Node2D) -> Vector2:
	var cur: Vector2 = n.global_position
	if not n.is_physics_interpolated_and_enabled() or not ("_interp_prev_pos" in n):
		return cur
	if int(n.get("_interp_prev_frame")) != Engine.get_physics_frames():
		return cur
	var prev: Vector2 = n.get("_interp_prev_pos")
	if prev.distance_squared_to(cur) > 64.0 * 64.0:
		return cur
	return prev.lerp(cur, Engine.get_physics_interpolation_fraction())


static func _apply_child(c: Node, keep_on: Callable) -> void:
	if keep_on.is_valid() and bool(keep_on.call(c)):
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	else:
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
