extends Node2D
class_name FxPaladinBarrierLink


const BackFrames := preload("res://assets/fx/sovalye/guard_bubble_back_frames.tres")
const FrontFrames := preload("res://assets/fx/sovalye/guard_bubble_front_frames.tres")
const TEXEL := 1.806
const CENTER := Vector2(0.0, 0.0)
const FADE_STEPS := [[0.07, 1.7, 1.0], [0.14, 1.0, 0.8], [0.21, 1.0, 0.55], [0.28, 1.0, 0.3]]

var _back: AnimatedSprite2D = null
var _front: AnimatedSprite2D = null
var _fade_t: float = -1.0


func _ready() -> void:
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back = _make_layer(BackFrames)
	add_child(_back)
	_front = _make_layer(FrontFrames)
	var host: Node = get_parent()
	if host != null:
		host.add_child.call_deferred(_front)
	_back.animation_finished.connect(_on_back_finished)


func _exit_tree() -> void:
	if _front != null and is_instance_valid(_front):
		_front.queue_free()


func _make_layer(frames: SpriteFrames) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * TEXEL
	s.position = CENTER
	s.play("in")
	return s


func _on_back_finished() -> void:
	if _back.animation == &"in":
		_back.play("loop")


func dismiss() -> void:
	if _fade_t < 0.0:
		_fade_t = 0.0


func is_dismissing() -> bool:
	return _fade_t >= 0.0


func _set_mod(c: Color) -> void:
	_back.modulate = c
	if is_instance_valid(_front):
		_front.modulate = c


func _process(delta: float) -> void:
	if _fade_t >= 0.0:
		_fade_t += delta
		var done := true
		for st: Array in FADE_STEPS:
			if _fade_t < float(st[0]):
				var k: float = float(st[1])
				_set_mod(Color(k, k, k, float(st[2])))
				done = false
				break
		if done:
			queue_free()
			return
	if not is_instance_valid(_front) or not _front.is_inside_tree():
		return
	if _front.animation != _back.animation:
		_front.play(_back.animation)
	if _front.frame != _back.frame:
		_front.frame = _back.frame
