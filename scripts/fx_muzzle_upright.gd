extends "res://scripts/fx_animation.gd"


func _ready() -> void:
	super()
	call_deferred("_upright")


func _upright() -> void:
	if is_instance_valid(self) and cos(global_rotation) < 0.0:
		flip_v = true
