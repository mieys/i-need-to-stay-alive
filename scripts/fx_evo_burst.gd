extends "res://scripts/fx_animation.gd"


@export var base_radius: float = 0.0


func setup(radius: float, _color: Color = Color.WHITE) -> void:
	if base_radius > 0.0 and radius > 0.0:
		scale = scale * (radius / base_radius)
