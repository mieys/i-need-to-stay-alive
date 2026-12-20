extends "res://scripts/mission_target.gd"


const DifficultyScript := preload("res://scripts/difficulty.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")

const MISSION_ID := 900001
const MAX_HEALTH := 5000000.0
const BODY_RADIUS := 56.0
const GATE_UP := 32.0
const BAR_ABOVE_GATE := 150.0
const HIT_TINT := Color(1.0, 0.85, 0.6)
const DEATH_TINT := Color(1.0, 0.55, 0.3)


static func scaled_health(level: int) -> float:
	return MAX_HEALTH * DifficultyScript.hp_mult(level)


static func gate_point(castle: Rect2) -> Vector2:
	return Vector2(castle.get_center().x, castle.end.y - GATE_UP)


static func spawn_for_map(tree: SceneTree, host: bool) -> Node2D:
	var mp: GDScript = preload("res://scripts/map_profiles.gd")
	if not bool(mp.call("castle_mode")):
		return null
	var rect: Rect2 = mp.call("castle_rect")
	if rect.size == Vector2.ZERO or tree.current_scene == null:
		return null
	var core: Node2D = (load("res://scripts/castle_core.gd") as GDScript).new()
	core.name = "KaleCekirdegi"
	tree.current_scene.add_child(core)
	core.global_position = gate_point(rect)
	core.call("setup", MISSION_ID, 0, scaled_health(GameManager.difficulty), 0.0, host)
	return core


func _init() -> void:
	_body_radius = BODY_RADIUS
	block_radius = 0.0
	bar_offset = -BAR_ABOVE_GATE
	dmg_spawn_offset = Vector2(0, -60)


func _ready() -> void:
	super._ready()
	add_to_group("castle_core")


func take_host_role() -> void:
	_is_host_simulated = true


func _die() -> void:
	if is_dead:
		return
	var spawner: Node = get_tree().get_first_node_in_group("enemy_spawner")
	super._die()
	if _is_host_simulated and spawner != null and spawner.has_method("castle_destroyed"):
		spawner.call("castle_destroyed")


func _on_death_fx() -> void:
	var tree: SceneTree = get_tree()
	for i in range(5):
		var off := Vector2(randf_range(-110.0, 110.0), randf_range(-150.0, 10.0))
		spawn_burst(tree, global_position + off, DEATH_TINT, 2.2)
	CameraShakeScript.add(1.0)
