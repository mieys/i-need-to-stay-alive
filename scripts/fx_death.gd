extends AnimatedSprite2D


const VISIBLE_TIME := 1.0
const FADE_TIME := 0.25

var _t: float = 0.0


func _ready() -> void:
	animation_finished.connect(_on_animation_finished)
	position = Vector2.ZERO
	play("intro")


func _process(delta: float) -> void:
	_t += delta
	var fade_start: float = VISIBLE_TIME - FADE_TIME
	if _t >= fade_start:
		modulate.a = clampf(1.0 - (_t - fade_start) / FADE_TIME, 0.0, 1.0)
	if _t >= VISIBLE_TIME:
		visible = false
		stop()
		set_process(false)


func _on_animation_finished() -> void:
	if animation == "intro":
		play("loop")
