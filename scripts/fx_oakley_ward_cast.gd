extends Node2D


const FRAMES := preload("res://assets/fx/oakley/ward_cast_frames.tres")
const TEXEL := 1.212
const CENTER := Vector2(0.0, 33.0 - 36.0 * TEXEL)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s := AnimatedSprite2D.new()
	s.sprite_frames = FRAMES
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * TEXEL
	s.position = CENTER
	add_child(s)
	s.animation_finished.connect(queue_free)
	s.play(&"cast")
