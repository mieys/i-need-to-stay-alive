extends AnimatedSprite2D


const TOTAL_DURATION := 3.0

const FADE_TIME := 0.4


func _ready() -> void:
	play("appear")
	var tw: Tween = create_tween()
	tw.tween_interval(TOTAL_DURATION - FADE_TIME)
	tw.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	tw.tween_callback(queue_free)
