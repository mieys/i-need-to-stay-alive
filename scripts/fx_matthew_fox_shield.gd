extends Node2D
class_name MatthewFoxShieldFx


const LoopFrames := preload("res://assets/fx/matthew_fox_shield/loop_frames.tres")
const PopFrames := preload("res://assets/fx/matthew_fox_shield/pop_frames.tres")
const TEXEL := 1.212
const LOOP_OFFSET := Vector2(0.0, -6.0)
const POP_OFFSET := Vector2(0.0, -4.0)

var _sprite: AnimatedSprite2D = null
var popping: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.sprite_frames = LoopFrames
	_sprite.centered = true
	_sprite.scale = Vector2.ONE * TEXEL
	_sprite.offset = LOOP_OFFSET
	add_child(_sprite)
	_sprite.play("loop")
	_sprite.frame = randi() % LoopFrames.get_frame_count("loop")


func pop() -> void:
	if popping:
		return
	popping = true
	_sprite.sprite_frames = PopFrames
	_sprite.offset = POP_OFFSET
	_sprite.animation_finished.connect(queue_free)
	_sprite.play("pop")
