extends Control


const KeyIcon := preload("res://scripts/key_icon.gd")

var key_id: String = ""
var dim: bool = false


func _init(px: float = 32.0, id: String = "", dimmed: bool = false) -> void:
	var side: float = KeyIcon.side_for(px)
	custom_minimum_size = Vector2(side, side)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	key_id = id
	dim = dimmed
	KeyIcon.texture(id)


func _draw() -> void:
	var h: float = minf(size.x, size.y)
	KeyIcon.paint(self, ((size - Vector2(h, h)) * 0.5).floor(), h, key_id, dim)
