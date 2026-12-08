extends Node2D


@export var fade_in: float = 0.2
@export var fade_out: float = 0.3
@export var safety_lifetime: float = 26.0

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
	if _stopping:
		_stop_t += delta
		modulate.a = clampf(1.0 - _stop_t / maxf(0.01, fade_out), 0.0, 1.0)
		if _stop_t >= fade_out:
			queue_free()
		return
	modulate.a = clampf(_t / maxf(0.01, fade_in), 0.0, 1.0)
	if _t >= safety_lifetime:
		_stopping = true
