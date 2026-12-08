extends Node2D

const ShadowsFlag := preload("res://scripts/shadows_flag.gd")


func _draw() -> void:
	if not ShadowsFlag.entities:
		return
	draw_circle(Vector2.ZERO, 1.0, Color(0, 0, 0, 0.32))
