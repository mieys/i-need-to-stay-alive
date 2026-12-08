extends Node2D


const Frames := preload("res://assets/fx/sovalye/guard_absorb_frames.tres")
const TEXEL := 1.212
const POSITION := Vector2(0.0, 2.4)
const FADE_IN := 0.25

var _sprite: AnimatedSprite2D = null
var _t: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Frames
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * TEXEL
	_sprite.position = POSITION
	add_child(_sprite)
	_sprite.play("loop")
	modulate.a = 0.0


func _process(delta: float) -> void:
	if _t < FADE_IN:
		_t += delta
		modulate.a = clampf(_t / FADE_IN, 0.0, 1.0)
