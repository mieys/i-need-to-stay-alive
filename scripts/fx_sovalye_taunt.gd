extends Node2D


const CastBack := preload("res://assets/fx/sovalye/q_cast_back_frames.tres")
const CastFront := preload("res://assets/fx/sovalye/q_cast_front_frames.tres")
const LoopBack := preload("res://assets/fx/sovalye/q_loop_back_frames.tres")
const LoopFront := preload("res://assets/fx/sovalye/q_loop_front_frames.tres")
const TauntBack := preload("res://assets/fx/sovalye/q_taunt_back_frames.tres")
const TEXEL := 1.806
const GROUND_Y := 27.5
const CAST_ORIGIN := Vector2(46, 19)
const LOOP_ORIGIN := Vector2(14, 33)
const TAUNT_ORIGIN := Vector2(67, 29)
const FADE_STEPS := [[0.4, 0.8], [0.27, 0.55], [0.14, 0.3]]

var duration: float = 6.0
var taunt: bool = false

var _back: AnimatedSprite2D = null
var _front: AnimatedSprite2D = null
var _taunt: AnimatedSprite2D = null
var _t: float = 0.0


func _ready() -> void:
	z_index = 0
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back = _make_layer(CastBack, CAST_ORIGIN)
	add_child(_back)
	_front = _make_layer(CastFront, CAST_ORIGIN)
	var host: Node = get_parent()
	if host != null:
		host.add_child.call_deferred(_front)
	if taunt:
		_taunt = _make_layer(TauntBack, TAUNT_ORIGIN)
		add_child(_taunt)
		_taunt.animation_finished.connect(_taunt.queue_free)
	_back.animation_finished.connect(_on_cast_finished)


func _exit_tree() -> void:
	if _front != null and is_instance_valid(_front):
		_front.queue_free()


func _make_layer(frames: SpriteFrames, origin: Vector2) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * TEXEL
	s.centered = false
	_set_clip(s, frames, origin)
	return s


func _set_clip(s: AnimatedSprite2D, frames: SpriteFrames, origin: Vector2) -> void:
	s.sprite_frames = frames
	s.offset = -origin
	s.position = Vector2(0.0, GROUND_Y)
	s.play(&"play")


func _on_cast_finished() -> void:
	if _back.sprite_frames == CastBack:
		_set_clip(_back, LoopBack, LOOP_ORIGIN)


func _process(delta: float) -> void:
	_t += delta
	var left: float = duration - _t
	if left <= 0.0:
		queue_free()
		return
	var a: float = 1.0
	for st: Array in FADE_STEPS:
		if left < float(st[0]):
			a = float(st[1])
	modulate.a = a
	if not is_instance_valid(_front) or not _front.is_inside_tree():
		return
	if _front.sprite_frames == CastFront and _back.sprite_frames == LoopBack:
		_set_clip(_front, LoopFront, LOOP_ORIGIN)
	if _front.frame != _back.frame:
		_front.frame = _back.frame
	_front.modulate.a = a
