extends Control


const SkullIcon := preload("res://scripts/skull_icon.gd")
const DifficultyScript := preload("res://scripts/difficulty.gd")

const SKULL_W := 22
const SKULL_H := 30
const SKULL_GAP := 5
const ROW_W := DifficultyScript.COUNT * SKULL_W + (DifficultyScript.COUNT - 1) * SKULL_GAP

var _level: int = DifficultyScript.DEFAULT
var _k: int = 1


static func row_size(px: int) -> Vector2:
	return Vector2(ROW_W, SKULL_H) * float(maxi(1, roundi(float(px) / 3.0)))


func set_level(level: int, px: int = 3) -> void:
	_level = DifficultyScript.clamp_id(level)
	_k = maxi(1, roundi(float(px) / 3.0))
	custom_minimum_size = row_size(px)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func get_level() -> int:
	return _level


func _draw() -> void:
	var lit: int = DifficultyScript.skulls(_level)
	var red: bool = DifficultyScript.is_hell(_level)
	var k: float = float(_k)
	for i in range(DifficultyScript.COUNT):
		SkullIcon.draw(self, Vector2(float(i * (SKULL_W + SKULL_GAP)) * k, 0.0), k, 2 if i < lit else 0, red, false,
				Color.WHITE, true)
