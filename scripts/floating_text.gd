extends Node2D

const VisionFogScript := preload("res://scripts/vision_fog.gd")
const PhysicsInterp := preload("res://scripts/physics_interp.gd")

@onready var label: Label = $Label
@onready var _outline_labels: Array[Label] = [$Outline1, $Outline3, $Outline4, $Outline6]
const OUTLINE_COLOR := Color(0, 0, 0, 1)
const OUTLINE_OFFSETS := [
	Vector2(0, -1),
	Vector2(-1, 0), Vector2(1, 0),
	Vector2(0, 1),
]

const RISE := 6.0
const LIFETIME := 0.9
const FADE_IN_DURATION := 0.08

var _fade_tw: Tween = null
var _rise_tw: Tween = null
var _rise_offset: float = 0.0

var follow_target: Node2D = null
var follow_offset: Vector2 = Vector2.ZERO

var _last_known_origin: Vector2 = Vector2.ZERO


func setup(text: String, color: Color, big: bool = false) -> void:
	var font_size: int = 24 if big else 16
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	for i in range(_outline_labels.size()):
		var ol: Label = _outline_labels[i]
		ol.text = text
		ol.add_theme_color_override("font_color", OUTLINE_COLOR)
		ol.add_theme_font_size_override("font_size", font_size)
		ol.position = label.position + OUTLINE_OFFSETS[i]
	modulate.a = 0.0
	_last_known_origin = global_position
	_start_rise()
	_start_fade_timer()


func _process(_delta: float) -> void:
	if follow_target and is_instance_valid(follow_target):
		_last_known_origin = PhysicsInterp.visual_position(follow_target) + follow_offset
		visible = VisionFogScript.fog_visibility_of(follow_target) >= VisionFogScript.SIDE_ELEMENT_MIN_VISIBILITY
	global_position = _last_known_origin - Vector2(0, _rise_offset)


func _start_rise() -> void:
	if _rise_tw and _rise_tw.is_valid():
		_rise_tw.kill()
	_rise_tw = create_tween()
	_rise_tw.tween_method(_set_rise_offset, _rise_offset, RISE, LIFETIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _set_rise_offset(value: float) -> void:
	_rise_offset = value


func _start_fade_timer() -> void:
	if _fade_tw and _fade_tw.is_valid():
		_fade_tw.kill()
	_fade_tw = create_tween()
	_fade_tw.tween_property(self, "modulate:a", 1.0, FADE_IN_DURATION)
	_fade_tw.tween_interval(LIFETIME * 0.4)
	_fade_tw.tween_property(self, "modulate:a", 0.0, LIFETIME * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_fade_tw.tween_callback(queue_free)


func update_text(text: String, color: Color) -> void:
	label.text = text
	label.add_theme_color_override("font_color", color)
	for ol: Label in _outline_labels:
		ol.text = text
	_start_fade_timer()
