extends AnimatedSprite2D


const GroundBlood := preload("res://scripts/ground_blood.gd")
const VARIANTS := ["blood1", "blood2", "blood3", "blood4"]
const SCATTER_RADIUS := 12.0
const EXIT_MIN := 6.0
const EXIT_MAX := 11.0

var hit_dir: Vector2 = Vector2.ZERO
var hit_power: float = 1.0
const SPRITE_SCALE_MIN := 0.45
const SPRITE_SCALE_MAX := 1.15


func _ready() -> void:
	animation_finished.connect(queue_free)
	var variant: String = VARIANTS[randi() % VARIANTS.size()]
	var p: float = clampf(hit_power, 0.0, 1.0)
	scale *= lerpf(SPRITE_SCALE_MIN, SPRITE_SCALE_MAX, p)
	if hit_dir.length_squared() > 0.0001:
		position = hit_dir.normalized() * randf_range(EXIT_MIN, EXIT_MAX) * lerpf(0.6, 1.0, p) + Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
	else:
		position = Vector2(randf_range(-SCATTER_RADIUS, SCATTER_RADIUS), randf_range(-SCATTER_RADIUS, SCATTER_RADIUS))
	play(variant)
	GroundBlood.spawn(get_parent() as Node2D, hit_dir, p)
