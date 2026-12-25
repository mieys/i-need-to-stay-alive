extends Node2D


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const RADIUS := 45.0
const SPEED := 20.0
const DURATION := 0.8
const DEADZONE := 8.0

static var _frame: int = -1
static var _moved: Dictionary = {}

var _left: float = DURATION


static func start(tree: SceneTree, at: Vector2) -> void:
	if tree == null or tree.current_scene == null:
		return
	var node: Node2D = (load("res://scripts/rift_pull.gd") as GDScript).new()
	tree.current_scene.add_child(node)
	node.global_position = at


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var now: int = Engine.get_physics_frames()
	if now != _frame:
		_frame = now
		_moved.clear()
	var c: Vector2 = global_position
	for e in EnemyQueryScript.candidates(get_tree(), c, RADIUS + 1.0):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or e.get("is_boss") == true:
			continue
		if e.get("anchored") == true or e.is_in_group(&"base_towers") or _moved.has(e.get_instance_id()):
			continue
		var ep: Vector2 = (e as Node2D).global_position
		var d: float = ep.distance_to(c)
		if d > RADIUS or d <= DEADZONE:
			continue
		var np: Vector2 = ep + (c - ep) / d * minf(SPEED * delta, d - DEADZONE)
		if GameManager.is_position_blocked_by_walls(np):
			continue
		_moved[e.get_instance_id()] = true
		(e as Node2D).global_position = np
