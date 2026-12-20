extends Node2D


const EmberAura := preload("res://scripts/ember_aura.gd")
const LINGER := 0.35

@export var kind: String = "kor"
@export var hold: float = 1.0
@export var radius: float = 60.0

var _left: float = 0.0
var _dup: bool = false
var _ember: EmberAura = null


func _meta_key() -> String:
	return "_item_aura_" + kind


func _ready() -> void:
	var host: Node = get_parent()
	if host and host.has_meta(_meta_key()):
		var cur: Variant = host.get_meta(_meta_key())
		if is_instance_valid(cur) and cur != self and not (cur as Node).is_queued_for_deletion():
			cur.call("refresh", hold, radius)
			_dup = true
			set_process(false)
			queue_free()
			return
	if host:
		host.set_meta(_meta_key(), self)
	_left = hold + LINGER
	_ember = EmberAura.new()
	_ember.radius = radius
	_ember.on = true
	if host:
		host.add_child.call_deferred(_ember)


func refresh(new_hold: float, new_radius: float) -> void:
	_left = new_hold + LINGER
	if _ember != null and is_instance_valid(_ember):
		_ember.radius = new_radius


func get_ember() -> Node2D:
	return _ember


func _exit_tree() -> void:
	if _dup:
		return
	var host: Node = get_parent()
	if host and host.has_meta(_meta_key()) and host.get_meta(_meta_key()) == self:
		host.remove_meta(_meta_key())
	if _ember != null and is_instance_valid(_ember):
		_ember.queue_free()


func _process(delta: float) -> void:
	_left -= delta
	if _ember == null or not is_instance_valid(_ember):
		queue_free()
		return
	_ember.on = _left > 0.0
	if _ember.is_faded_out():
		queue_free()
