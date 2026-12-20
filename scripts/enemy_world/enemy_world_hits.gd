extends RefCounted


var _inside: Dictionary = {}
var _last: Vector2 = Vector2.ZERO
var _has_last: bool = false


const BridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")


static func world(tree: SceneTree) -> Object:
	var b: Node = BridgeScript._instance
	if b == null or not is_instance_valid(b) or not b.is_inside_tree() or b.get_tree() != tree:
		return null
	return b.world


func poll(w: Object, pos: Vector2, radius: float, accept: Callable = Callable()) -> Array:
	var from: Vector2 = _last if _has_last else pos
	var hits: Array = w.call("query_segment", from, pos, radius)
	var now: Dictionary = {}
	var entered: Array = []
	for e in hits:
		if accept.is_valid() and not bool(accept.call(e, from, pos)):
			continue
		var id: int = (e as Object).get_instance_id()
		now[id] = true
		if not _inside.has(id):
			entered.append(e)
	_inside = now
	_last = pos
	_has_last = true
	return entered


func mark(pos: Vector2) -> void:
	_last = pos
	_has_last = true


static func shape_radius(owner: Node2D) -> float:
	var cs: CollisionShape2D = owner.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null or not (cs.shape is CircleShape2D):
		return 6.0
	return (cs.shape as CircleShape2D).radius * absf(cs.global_scale.x)
