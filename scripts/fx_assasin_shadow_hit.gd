extends Node2D
class_name AssasinShadowHitFx


const TEXEL := 1.212
const FRAMES := preload("res://assets/fx/assasin/shadow_hit_frames.tres")
const SAFETY_LIFETIME := 1.0

var _anim: AnimatedSprite2D = null


func _ready() -> void:
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.sprite_frames = FRAMES
	_anim.scale = Vector2.ONE * TEXEL
	add_child(_anim)
	_anim.play(&"hit")
	_anim.animation_finished.connect(queue_free)
	get_tree().create_timer(SAFETY_LIFETIME, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())
