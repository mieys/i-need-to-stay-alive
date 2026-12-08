extends AnimatedSprite2D


const VARIANT_COUNT := 3
static var _last_variant: int = -1


func _ready() -> void:
	var v: int = randi() % VARIANT_COUNT
	if v == _last_variant:
		v = (v + 1 + randi() % (VARIANT_COUNT - 1)) % VARIANT_COUNT
	_last_variant = v
	animation_finished.connect(queue_free)
	play(StringName("v%d" % v))
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func align_to_swing(to_center_world: Vector2) -> void:
	var s: float = maxf(absf(global_scale.x), 0.0001)
	offset = to_center_world.rotated(-global_rotation) / s
