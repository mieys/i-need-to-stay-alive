extends RefCounted

const Z := 0


static func apply(node: CanvasItem) -> void:
	if node != null and is_instance_valid(node):
		node.z_index = Z
		node.z_as_relative = true
