extends Node2D


var glow_radius: float = 58.0
var glow_color: Color = Color(1.0, 0.55, 0.85)
var glow_energy: float = 1.0
var seg_a: Vector2 = Vector2.ZERO
var seg_b: Vector2 = Vector2.ZERO


func get_night_glow_energy() -> float:
	return glow_energy


func get_glow_segment() -> Array:
	return [seg_a, seg_b]
