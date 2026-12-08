extends Node


const GROUP := "reading_ui"

var _was_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var open: bool = _any_screen_open()
	if open == _was_open:
		return
	_was_open = open
	var player: Node = get_parent()
	if is_instance_valid(player) and player.has_method("set_reading_ui_active"):
		player.set_reading_ui_active(open)


func _any_screen_open() -> bool:
	for n in get_tree().get_nodes_in_group(GROUP):
		if is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion() and _is_shown(n):
			return true
	return false


static func _is_shown(n: Node) -> bool:
	if n is CanvasLayer:
		return (n as CanvasLayer).visible
	if n is CanvasItem:
		return (n as CanvasItem).is_visible_in_tree()
	return true
