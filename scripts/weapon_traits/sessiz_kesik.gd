extends "res://scripts/enchant_behavior.gd"


const Slice := preload("res://scripts/katana_slice.gd")
const MAX_BURSTS := 6
const MAX_VICTIMS := 8

var bursts: int = 0
var _waiting: int = 0


func on_event(event: String, data: Dictionary) -> void:
	if event != "katana_kill" or f("cut_burst") <= 0.0 or _waiting >= MAX_BURSTS or not is_inside_tree():
		return
	_waiting += 1
	get_tree().create_timer(Slice.HOLD, false).timeout.connect(_burst.bind(Vector2(data.get("pos", Vector2.ZERO))))


func _burst(pos: Vector2) -> void:
	_waiting = maxi(0, _waiting - 1)
	if not is_instance_valid(weapon) or not is_inside_tree() or not can_act():
		return
	bursts += 1
	var radius: float = f("cut_burst_r", 60.0)
	fx("katana_cut", pos - Vector2(0.0, 10.0), {"radius": radius})
	var victims: Array = enemies_near(pos, radius)
	victims.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(pos) < b.global_position.distance_squared_to(pos))
	Enemy.cut_mute = true
	for e: Node in victims.slice(0, MAX_VICTIMS):
		hit(e, ap() * f("cut_burst"))
	Enemy.cut_mute = false
