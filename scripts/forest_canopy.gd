extends Node


const CadiMathScript := preload("res://scripts/cadi_math.gd")

const CANOPY_LAYERS: Array = ["Orman parçaları/Orman parçaları 2"]
const CANOPY_Z := 2
const FLYER_Z := 4
const META_BASE_Z := "_canopy_base_z"

var layers: Array[TileMapLayer] = []


func setup(harita: Node) -> void:
	if harita == null:
		return
	name = "ForestCanopy"
	for path: String in CANOPY_LAYERS:
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if layer != null:
			layer.z_index = CANOPY_Z
			layers.append(layer)
	harita.add_child(self)


func _process(_delta: float) -> void:
	if layers.is_empty():
		return
	apply(get_tree())


static func apply(tree: SceneTree) -> void:
	for group_name: String in ["player", "remote_players"]:
		for n: Node in tree.get_nodes_in_group(group_name):
			if n is Node2D and is_instance_valid(n):
				_set_flying(n as Node2D, flies_over_walls(tree, n))


static func flies_over_walls(tree: SceneTree, n: Node) -> bool:
	if n.has_method("passes_walls") and bool(n.call("passes_walls")):
		return true
	var host_peer: int = int(n.get("cadi_ride_host_peer")) if n.get("cadi_ride_host_peer") != null else 0
	if host_peer != 0:
		var host: Node = CadiMathScript.player_node(tree, host_peer)
		return host != null and host != n and host.has_method("passes_walls") and bool(host.call("passes_walls"))
	return false


static func _set_flying(n: Node2D, flying: bool) -> void:
	if flying:
		if not n.has_meta(META_BASE_Z):
			n.set_meta(META_BASE_Z, n.z_index)
		n.z_index = FLYER_Z
	elif n.has_meta(META_BASE_Z):
		n.z_index = int(n.get_meta(META_BASE_Z))
		n.remove_meta(META_BASE_Z)
