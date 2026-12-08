extends RefCounted


const GAP := 16.0
const MAX_RESERVED_FRACTION := 0.4
const PartyPanelScript: GDScript = preload("res://scripts/party_panel.gd")


static func reserved_right(tree: SceneTree, view: Vector2) -> float:
	if tree == null:
		return 0.0
	var pp: Node = tree.get_first_node_in_group(&"party_panel")
	if pp == null or not (pp is CanvasItem) or not (pp as CanvasItem).is_visible_in_tree():
		return 0.0
	var left: float = view.x - PartyPanelScript.RIGHT_MARGIN - PartyPanelScript.ROW_WIDTH
	var bg: Control = pp.get_node_or_null("Background") as Control
	if bg != null and bg.is_visible_in_tree() and bg.size.x > 1.0:
		left = bg.get_global_rect().position.x
	return clampf(view.x - left + GAP, 0.0, view.x * MAX_RESERVED_FRACTION)


static func rect(tree: SceneTree, view: Vector2) -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(view.x - reserved_right(tree, view), view.y))
