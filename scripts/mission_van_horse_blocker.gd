extends Node2D


var block_radius: float = 11.0


func _ready() -> void:
	add_to_group("move_blockers")


func block_center() -> Vector2:
	return global_position
