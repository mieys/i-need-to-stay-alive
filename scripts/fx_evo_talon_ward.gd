extends Node2D


const SPIN_SPEED := 0.9
const FADE_IN := 0.2
const FADE_OUT := 0.25
const SAFETY_LIFETIME := 7.0

var _t: float = 0.0
var _stopping: bool = false
var _stop_t: float = 0.0


func _ready() -> void:
	modulate.a = 0.0
	var spr: AnimatedSprite2D = get_node_or_null("Sprite") as AnimatedSprite2D
	if spr != null:
		spr.play(&"loop")


func stop() -> void:
	_stopping = true


func _process(delta: float) -> void:
	_t += delta
	rotation += SPIN_SPEED * delta
	if _stopping:
		_stop_t += delta
		modulate.a = clampf(1.0 - _stop_t / FADE_OUT, 0.0, 1.0)
		if _stop_t >= FADE_OUT:
			queue_free()
		return
	modulate.a = clampf(_t / FADE_IN, 0.0, 1.0)
	if _t >= SAFETY_LIFETIME:
		_stopping = true
