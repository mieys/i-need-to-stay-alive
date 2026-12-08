extends Node2D


const W := 22.0
const H := 4.0
const MAX_HP := 100.0
const FRAME := Color(0.11, 0.07, 0.08)
const BACK := Color(0.28, 0.16, 0.15)
const FILL := Color(0.84, 0.27, 0.22)
const FILL_HI := Color(0.97, 0.52, 0.42)

const UiHideScript := preload("res://scripts/ui_hide.gd")


func _ready() -> void:
	pass


func _draw() -> void:
	var k: float = 2.0
	var hp: float = clampf(float(get_meta("hp", MAX_HP)), 0.0, MAX_HP)
	var x0: float = -W * 0.5 * k
	draw_rect(Rect2(x0 - k, -k, (W + 2.0) * k, (H + 2.0) * k), FRAME)
	draw_rect(Rect2(x0, 0.0, W * k, H * k), BACK)
	var fw: float = round(W * hp / MAX_HP)
	if fw > 0.0:
		draw_rect(Rect2(x0, 0.0, fw * k, H * k), FILL)
		draw_rect(Rect2(x0, 0.0, fw * k, k), FILL_HI)
