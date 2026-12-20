extends Node


const GROUP := &"gamepad_modal"
const FIRST_FOCUS_GROUP := &"gamepad_first_focus"
const ReadingUiWatcherScript := preload("res://scripts/reading_ui_watcher.gd")
const RING_COLOR := Color(1.0, 0.86, 0.35, 1.0)
const RING_PAD := 4.0
const SEARCH_INTERVAL := 0.1

signal input_mode_changed(joypad: bool)

var joypad_active: bool = false:
	set(v):
		if v == joypad_active:
			return
		joypad_active = v
		input_mode_changed.emit(v)
var _ring_layer: CanvasLayer = null
var _ring: Panel = null
var _search_cd: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ring_layer = CanvasLayer.new()
	_ring_layer.name = "GamepadFocusRing"
	_ring_layer.layer = 126
	add_child(_ring_layer)
	_ring = Panel.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_border_width_all(4)
	preload("res://scripts/thin_frames.gd").flat(sb)
	sb.border_color = RING_COLOR
	sb.set_corner_radius_all(6)
	_ring.add_theme_stylebox_override("panel", sb)
	_ring_layer.add_child(_ring)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if connected or not joypad_active:
		return
	if not Input.get_connected_joypads().is_empty():
		return
	joypad_active = false
	var scene: Node = get_tree().current_scene
	if scene == null or scene.name != "Main" or GameManager.is_game_over or get_tree().paused:
		return
	if GameManager.is_any_blocking_panel_open() or in_game_modal_open():
		return
	var existing: Variant = scene.get("pause_menu_instance")
	if existing != null and is_instance_valid(existing):
		return
	if scene.has_method("_toggle_pause"):
		scene.call("_toggle_pause")


func in_game_modal_open(ignore: Node = null) -> bool:
	var tree: SceneTree = get_tree()
	for n: Node in tree.get_nodes_in_group(GROUP) + tree.get_nodes_in_group(ReadingUiWatcherScript.GROUP):
		if n == ignore or not is_instance_valid(n) or not n.is_inside_tree() or n.is_queued_for_deletion():
			continue
		if ReadingUiWatcherScript._is_shown(n):
			return true
	return false


func _input(event: InputEvent) -> void:
	if (event is InputEventJoypadButton and event.pressed) \
			or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		joypad_active = true
	elif event is InputEventMouseButton or event is InputEventScreenTouch \
			or (event is InputEventKey and event.pressed) \
			or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0):
		joypad_active = false


func _process(delta: float) -> void:
	if not joypad_active:
		_ring.visible = false
		return
	var vp: Viewport = get_viewport()
	var owner: Control = vp.gui_get_focus_owner()
	var modal: Node = _top_modal()
	if modal == null:
		if owner and not (owner is LineEdit or owner is TextEdit):
			owner.release_focus()
		_ring.visible = false
		return
	if owner == null or not owner.is_visible_in_tree() or not (modal == owner or modal.is_ancestor_of(owner)):
		_search_cd -= delta
		if _search_cd <= 0.0:
			_search_cd = SEARCH_INTERVAL
			var target: Control = _first_focusable(modal)
			if target:
				target.grab_focus()
				owner = target
	_update_ring(owner if owner and owner.is_visible_in_tree() else null)


func _top_modal() -> Node:
	var tree: SceneTree = get_tree()
	var best: Node = null
	var best_layer: int = -1000000
	var candidates: Array = tree.get_nodes_in_group(GROUP) + tree.get_nodes_in_group(ReadingUiWatcherScript.GROUP)
	var scene: Node = tree.current_scene
	if scene and scene.name != "Main":
		candidates.push_front(scene)
	for n: Node in candidates:
		if not is_instance_valid(n) or not n.is_inside_tree() or n.is_queued_for_deletion():
			continue
		if not ReadingUiWatcherScript._is_shown(n):
			continue
		var l: int = _layer_of(n)
		if l >= best_layer:
			best_layer = l
			best = n
	return best


static func _layer_of(n: Node) -> int:
	var p: Node = n
	while p:
		if p is CanvasLayer:
			return (p as CanvasLayer).layer
		p = p.get_parent()
	return 0


static func _focusable(c: Control) -> bool:
	if c.focus_mode == Control.FOCUS_NONE or not c.is_visible_in_tree():
		return false
	if c is LineEdit or c is TextEdit:
		return false
	if c is BaseButton and (c as BaseButton).disabled:
		return false
	return c.size.x > 0.0 and c.size.y > 0.0


func _first_focusable(root: Node) -> Control:
	for n: Node in get_tree().get_nodes_in_group(FIRST_FOCUS_GROUP):
		var c := n as Control
		if c and (root == c or root.is_ancestor_of(c)) and _focusable(c):
			return c
	var fallback: Control = null
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_front()
		var c := n as Control
		if c and _focusable(c):
			if c is BaseButton:
				return c
			if fallback == null:
				fallback = c
		var kids: Array[Node] = n.get_children()
		for i in range(kids.size() - 1, -1, -1):
			stack.push_front(kids[i])
	return fallback


func _update_ring(owner: Control) -> void:
	if owner == null:
		_ring.visible = false
		return
	var xf: Transform2D = owner.get_global_transform_with_canvas()
	var sz: Vector2 = owner.size * xf.get_scale()
	_ring.position = xf.origin - Vector2(RING_PAD, RING_PAD)
	_ring.size = sz + Vector2(RING_PAD, RING_PAD) * 2.0
	_ring.visible = true
