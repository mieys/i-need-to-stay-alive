extends Node


const NODE_NAME := "EnemyTime"
const ANIM_GROUP := &"enemy_time_anim"
const BASE_META := &"enemy_time_base"

static var scale: float = 1.0
static var _live: Node = null

var _left: float = 0.0
var _factor: float = 1.0
var _waits: Array = []


class Wait extends RefCounted:
	signal timeout
	var left: float = 0.0


static func dt(delta: float) -> float:
	return delta * scale


static func real(scaled_delta: float) -> float:
	return scaled_delta / scale


static func time_left() -> float:
	return _live._left if _live != null and is_instance_valid(_live) else 0.0


static func span(seconds: float) -> float:
	var slow: float = minf(seconds, time_left())
	return slow * scale + (seconds - slow)


static func begin(tree: SceneTree, seconds: float, factor: float) -> void:
	var n: Node = _node(tree)
	if n == null:
		return
	n._left = maxf(n._left, seconds)
	n._factor = clampf(factor, 0.01, 1.0)
	n._apply(n._factor)


static func stop() -> void:
	if _live != null and is_instance_valid(_live):
		_live._left = 0.0
		_live._apply(1.0)
	scale = 1.0


static func wait(tree: SceneTree, seconds: float) -> Wait:
	var w := Wait.new()
	w.left = seconds
	var n: Node = _node(tree)
	if n != null:
		n._waits.append(w)
	return w


static func slow_anim(sprite: AnimatedSprite2D) -> void:
	if sprite == null or sprite.is_in_group(ANIM_GROUP):
		return
	sprite.set_meta(BASE_META, sprite.speed_scale)
	sprite.add_to_group(ANIM_GROUP)
	sprite.speed_scale *= scale


static func _node(tree: SceneTree) -> Node:
	if tree == null:
		return null
	var parent: Node = tree.current_scene if tree.current_scene != null else tree.root
	if _live != null and is_instance_valid(_live) and not _live.is_queued_for_deletion() and _live.get_meta(&"home", null) == parent:
		return _live
	var n: Node = (load("res://scripts/enemy_time.gd") as GDScript).new()
	n.name = NODE_NAME
	n.set_meta(&"home", parent)
	if _live != null and is_instance_valid(_live):
		_live.queue_free()
	scale = 1.0
	_live = n
	parent.add_child.call_deferred(n)
	return n


func _apply(value: float) -> void:
	if is_equal_approx(scale, value):
		return
	scale = value
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	for s: Node in tree.get_nodes_in_group(ANIM_GROUP):
		(s as AnimatedSprite2D).speed_scale = float(s.get_meta(BASE_META, 1.0)) * value


func _exit_tree() -> void:
	if _live == self:
		_live = null
		_apply(1.0)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	var slowed: float = minf(delta, _left)
	var step: float = slowed * scale + (delta - slowed)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_left = 0.0
			_apply(1.0)
	if _waits.is_empty():
		return
	var due: Array = []
	for w: Wait in _waits:
		w.left -= step
		if w.left <= 0.0:
			due.append(w)
	if due.is_empty():
		return
	_waits = _waits.filter(func(w: Wait) -> bool: return w.left > 0.0)
	for w: Wait in due:
		w.timeout.emit()
