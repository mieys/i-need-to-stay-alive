extends Node2D
class_name MatthewExplosionFx


const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")
const TEXEL := 1.212
const FRAMES := preload("res://assets/fx/matthew_fox_shield/explosion_frames.tres")
const SAFETY_LIFETIME := 4.0

var _anim: AnimatedSprite2D = null


func _ready() -> void:
	CameraShakeScript.mark_fx_origin(self)
	z_index = 12
	call_deferred("_shake")
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.sprite_frames = FRAMES
	_anim.scale = Vector2.ONE * TEXEL
	add_child(_anim)
	_anim.play(&"play")
	_anim.animation_finished.connect(_on_anim_finished)
	var s: AudioStreamPlayer2D = get_node_or_null("Sound")
	if s:
		s.pitch_scale = randf_range(0.85, 1.0)
		s.play()
	get_tree().create_timer(SAFETY_LIFETIME, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _shake() -> void:
	CameraShakeScript.add_at_fx(self, global_position, 0.55, 1100.0)


func _on_anim_finished() -> void:
	_anim.visible = false
	var s: AudioStreamPlayer2D = get_node_or_null("Sound")
	if s and s.playing:
		s.finished.connect(queue_free)
	else:
		queue_free()
