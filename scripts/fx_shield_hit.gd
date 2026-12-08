extends Node2D


const HIT_FRAMES := preload("res://assets/fx/shield_hit/hit_frames.tres")
const VARIANT_COUNT := 3

const REFERENCE_RADIUS := 40.0

var _sprite: AnimatedSprite2D = null


func _ready() -> void:
	z_index = 60


func setup(angle: float, radius: float = REFERENCE_RADIUS, _unused_light: bool = false, crack_scale: float = -1.0) -> void:
	if _sprite and is_instance_valid(_sprite):
		_sprite.queue_free()
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = HIT_FRAMES
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_sprite.rotation = angle
	if crack_scale > 0.0:
		_sprite.scale = Vector2.ONE * crack_scale
		_sprite.position = Vector2(cos(angle), sin(angle)) * (radius - REFERENCE_RADIUS * crack_scale)
	else:
		_sprite.scale = Vector2.ONE * (radius / REFERENCE_RADIUS)
	_sprite.animation_finished.connect(queue_free)
	_sprite.play("hit_%d" % randi_range(0, VARIANT_COUNT - 1))
