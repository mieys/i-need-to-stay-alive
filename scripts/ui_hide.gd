extends Node


const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const GROUP_SCREEN := &"hideable_ui"
const GROUP_WORLD := &"hideable_ui_world"
const ACTION := "hide_ui"
const LAYER_SHOWN := 1
const LAYER_HIDDEN := 0
const PRUNE_AT := 48

static var hidden: bool = false

var _prior: Dictionary = {}


static func mark_layer(node: Node) -> void:
	if node != null and not node.is_in_group(GROUP_SCREEN):
		node.add_to_group(GROUP_SCREEN)


static func mark_world(item: CanvasItem) -> void:
	if item == null:
		return
	if not item.is_in_group(GROUP_WORLD):
		item.add_to_group(GROUP_WORLD)
	if hidden:
		item.visibility_layer = LAYER_HIDDEN


func _init() -> void:
	name = "UiHide"
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000


func _input(event: InputEvent) -> void:
	if not InputMap.has_action(ACTION) or not event.is_action_pressed(ACTION):
		return
	if MobileUIScript.enabled:
		return
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	if toggle():
		get_viewport().set_input_as_handled()


func toggle() -> bool:
	if get_tree().get_nodes_in_group(GROUP_SCREEN).is_empty():
		return false
	set_hidden(not hidden)
	return true


func set_hidden(value: bool) -> void:
	if value == hidden:
		return
	hidden = value
	if hidden:
		_enforce(get_tree().get_nodes_in_group(GROUP_SCREEN))
	else:
		_restore()
	get_tree().set_group(GROUP_WORLD, "visibility_layer", LAYER_HIDDEN if hidden else LAYER_SHOWN)


func _process(_delta: float) -> void:
	if not hidden:
		return
	var layers: Array[Node] = get_tree().get_nodes_in_group(GROUP_SCREEN)
	if layers.is_empty():
		hidden = false
		_prior.clear()
		get_tree().set_group(GROUP_WORLD, "visibility_layer", LAYER_SHOWN)
		return
	_enforce(layers)


func _enforce(layers: Array[Node]) -> void:
	for n: Node in layers:
		if bool(n.get("visible")):
			_prior[n] = true
			n.set("visible", false)
		elif not _prior.has(n):
			_prior[n] = false
	if _prior.size() > PRUNE_AT:
		for k: Variant in _prior.keys():
			if not is_instance_valid(k):
				_prior.erase(k)


func _restore() -> void:
	for k: Variant in _prior.keys():
		if is_instance_valid(k) and bool(_prior[k]):
			(k as Node).set("visible", true)
	_prior.clear()
