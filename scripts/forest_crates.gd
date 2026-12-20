extends Node


const CrateScript := preload("res://scripts/forest_crate.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const TargetScript := preload("res://scripts/mission_target.gd")
const GROUP := "forest_crates_mgr"
const RESPAWN := 180.0
const MIN_HP := 40.0
const HP_PER_CREATURE := 1.2

var spots: Array = []
var crates: Dictionary = {}
var _dead_at: Dictionary = {}
var _clock: float = 0.0


static func spawn_for_map(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null or tree.get_first_node_in_group(GROUP) != null:
		return null
	var list: Array = MapProfilesScript.current().get("orman_kutulari", [])
	if list.is_empty():
		return null
	var m: Node = (load("res://scripts/forest_crates.gd") as GDScript).new()
	m.name = "OrmanKutulari"
	m.set("spots", list.duplicate())
	tree.current_scene.add_child(m)
	return m


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	for i in spots.size():
		_make(i)


static func is_host_side() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


func crate_hp() -> float:
	return maxf(MIN_HP, TargetScript.calibrate_hp(get_tree()) * HP_PER_CREATURE)


func _make(i: int) -> void:
	var c: Node2D = CrateScript.new()
	c.set("big", i % 3 == 0)
	c.name = "OrmanKutusu_%d" % i
	get_tree().current_scene.add_child(c)
	c.global_position = spots[i]
	c.call("setup", CrateScript.MISSION_ID, i, crate_hp(), 0.0, is_host_side())
	c.connect("died", _on_died.bind(i))
	crates[i] = c


func _on_died(_target: Node, i: int) -> void:
	crates.erase(i)
	_dead_at[i] = _clock


func _process(delta: float) -> void:
	_clock += delta
	for i: int in _dead_at.keys():
		if _clock - float(_dead_at[i]) >= RESPAWN:
			_dead_at.erase(i)
			_make(i)
