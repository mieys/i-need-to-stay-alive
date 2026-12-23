extends Node2D


@export var burst_delay: float = 0.0
@export var slide_from: float = 0.0
@export var slide_to: float = 0.0
@export var slide_time: float = 0.0
@export var slide_pow: float = 3.0
@export var slide_drift: float = 26.0

@onready var main_sprite: AnimatedSprite2D = $Sprite
@onready var burst: AnimatedSprite2D = get_node_or_null("Burst")

var _t: float = 0.0
var _burst_on: bool = false


func _ready() -> void:
	main_sprite.play("play")
	main_sprite.position.x = slide_from
	if burst != null:
		burst.visible = false


func _process(delta: float) -> void:
	_t += delta
	if slide_time > 0.0:
		var k: float = clampf(_t / slide_time, 0.0, 1.0)
		main_sprite.position.x = lerpf(slide_from, slide_to, 1.0 - pow(1.0 - k, slide_pow)) + maxf(0.0, _t - slide_time) * slide_drift
	if burst != null and not _burst_on and _t >= burst_delay:
		_burst_on = true
		burst.visible = true
		burst.global_rotation = 0.0
		burst.play("play")
	if not main_sprite.is_playing():
		main_sprite.visible = false
		if burst == null or (_burst_on and not burst.is_playing()):
			queue_free()
