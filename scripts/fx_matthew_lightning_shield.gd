extends Node2D


const ML := preload("res://scripts/matthew_lightning.gd")

var popping: bool = false
var _sprite: AnimatedSprite2D = null


func _ready() -> void:
	position = ML.BODY_CENTER
	_sprite = ML.make_sprite("shield_loop")
	if _sprite == null:
		return
	add_child(_sprite)
	_sprite.play(&"fx")
	_sprite.frame = randi() % _sprite.sprite_frames.get_frame_count(&"fx")


func pop() -> void:
	if popping:
		return
	popping = true
	var pop_frames: SpriteFrames = ML.frames("shield_pop")
	if _sprite == null or pop_frames == null:
		queue_free()
		return
	_sprite.sprite_frames = pop_frames
	_sprite.animation_finished.connect(queue_free)
	_sprite.play(&"fx")
