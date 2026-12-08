extends Node


const EnemyPathingScript := preload("res://scripts/enemy_pathing.gd")
const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const IslandSafetyScript := preload("res://scripts/island_safety.gd")
const FOREST_PATH := "Orman parçaları/Orman parçaları"
const FENCE_PATH := "Çit/Çit"

var kapi: TileMapLayer = null
var acik: bool = false


static func create(harita: Node, profile: Dictionary) -> Node:
	var path: String = str(profile.get("zafer_kapisi", ""))
	if path == "" or harita == null:
		return null
	var layer := harita.get_node_or_null(path) as TileMapLayer
	if layer == null:
		return null
	var n: Node = load("res://scripts/zafer_kapisi.gd").new()
	n.name = "ZaferKapisi"
	n.set("kapi", layer)
	return n


func _ready() -> void:
	NetworkManager.victory_reached.connect(_on_victory_reached)
	if GameManager.victory_reached:
		open()


func _on_victory_reached(_elapsed: float) -> void:
	open()


func gate_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if kapi == null or not is_instance_valid(kapi):
		return out
	var fence := get_parent().get_node_or_null(FENCE_PATH) as TileMapLayer if get_parent() != null else null
	for c: Vector2i in kapi.get_used_cells():
		if fence == null or fence.get_cell_source_id(c) == -1:
			out.append(c)
	return out


func locked_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var forest := get_parent().get_node_or_null(FOREST_PATH) as TileMapLayer if get_parent() != null else null
	var gate: Array[Vector2i] = gate_cells()
	if forest == null or gate.is_empty() or forest.get_cell_source_id(gate[0]) == -1:
		return out
	var sid: int = forest.get_cell_source_id(gate[0])
	var atlas: Vector2i = forest.get_cell_atlas_coords(gate[0])
	for c: Vector2i in kapi.get_used_cells():
		if not gate.has(c) and forest.get_cell_source_id(c) == sid and forest.get_cell_atlas_coords(c) == atlas:
			push_error("zafer_kapisi: kilit karosu sınır duvarıyla aynı, kapı açılmadı")
			return out
	out = forest.get_used_cells_by_id(sid, atlas)
	return out


func open() -> void:
	if acik or kapi == null or not is_instance_valid(kapi):
		return
	acik = true
	var cells: Array[Vector2i] = locked_cells()
	var forest := get_parent().get_node_or_null(FOREST_PATH) as TileMapLayer if get_parent() != null else null
	if forest != null:
		for c: Vector2i in cells:
			forest.erase_cell(c)
	kapi.visible = false
	EnemyPathingScript.sync_cells(cells)
	var bridge: Object = EnemyWorldBridgeScript._instance
	if bridge != null and is_instance_valid(bridge) and bridge.has_method("reload_grid"):
		bridge.call("reload_grid")
	IslandSafetyScript.reset()
