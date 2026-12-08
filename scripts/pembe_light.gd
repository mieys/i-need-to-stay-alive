extends Node2D


var glow_radius: float = 40.0
var glow_color: Color = Color(1.0, 0.6, 0.86)
var glow_energy: float = 1.0


func get_night_glow_energy() -> float:
	return glow_energy
