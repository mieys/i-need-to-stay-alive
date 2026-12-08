extends Sprite2D


const LIFETIME := 0.22
var _t: float = 0.0
var _base_alpha: float = 0.55


func setup(src: AnimatedSprite2D, tint: Color = Color(1.0, 0.92, 0.82, 0.55)) -> void:
	if src and src.sprite_frames and src.sprite_frames.has_animation(src.animation):
		texture = src.sprite_frames.get_frame_texture(src.animation, src.frame)
	if src:
		flip_h = src.flip_h
		centered = src.centered
		offset = src.offset
		scale = src.global_scale
	_base_alpha = tint.a
	modulate = tint


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFETIME:
		queue_free()
		return
	modulate.a = _base_alpha * (1.0 - _t / LIFETIME)
