extends RefCounted


const LAYER_NAME := "Saklanma Çalılığı"
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
const FEET_OFFSET := 15.0 * EntityScale.BODY_REL

const STATE_NONE := 0
const STATE_HIDDEN := 1
const STATE_SPOTTED := 2

static var _layer: TileMapLayer = null


static func find_layer(harita: Node) -> TileMapLayer:
	if harita == null:
		return null
	var stack: Array[Node] = [harita]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is TileMapLayer and String(n.name) == LAYER_NAME:
			return n as TileMapLayer
		for c: Node in n.get_children():
			stack.append(c)
	return null


static func layer(tree: SceneTree) -> TileMapLayer:
	if _layer != null and is_instance_valid(_layer) and _layer.is_inside_tree():
		return _layer
	_layer = null
	if tree == null or tree.current_scene == null:
		return null
	_layer = find_layer(tree.current_scene.get_node_or_null("Harita"))
	return _layer


static func set_layer_override(l: TileMapLayer) -> void:
	_layer = l


static func reset() -> void:
	_layer = null


static func contains(tree: SceneTree, feet_world: Vector2) -> bool:
	if DungeonWorldScript.is_hide_world(feet_world):
		return true
	var l: TileMapLayer = layer(tree)
	if l == null:
		return false
	return l.get_cell_source_id(l.local_to_map(l.to_local(feet_world))) != -1


static func active(tree: SceneTree) -> bool:
	return layer(tree) != null or DungeonWorldScript.has_hide_cells()


const RING_RADIUS := 36.0

const DamageStatsScript := preload("res://scripts/damage_stats.gd")
static var _reveal_sent_ms: int = -100000


static func is_hidden(n: Object) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	var v: Variant = n.get("brush_state")
	return v != null and int(v) == STATE_HIDDEN


static func note_skill_hit(tree: SceneTree, src: String) -> void:
	if tree == null or not src.begins_with("s:"):
		return
	if not (DamageStatsScript.slot_of(src) in ["q", "e", "r", "f"]):
		return
	if not is_hidden(tree.get_first_node_in_group("player")):
		return
	var now: int = Time.get_ticks_msec()
	if now - _reveal_sent_ms < 300:
		return
	_reveal_sent_ms = now
	if NetworkManager.is_multiplayer_active and not NetworkManager.is_host:
		NetworkManager.request_brush_reveal.rpc_id(1)
		return
	var m: Node = tree.get_first_node_in_group("hide_brush_manager")
	if m != null and m.has_method("request_reveal_local"):
		m.request_reveal_local()


static func alpha_for(state: int) -> float:
	match state:
		STATE_HIDDEN:
			return 0.7
		STATE_SPOTTED:
			return 0.9
	return 1.0
