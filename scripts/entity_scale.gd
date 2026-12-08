class_name EntityScale
extends RefCounted


const LEGACY_SIZE := 0.95

const BODY_REL := 0.85

const BOSS_REL := 0.80
const BOSS_EXTRA := BOSS_REL / BODY_REL

const SIZE := LEGACY_SIZE * BODY_REL

const ATTACHED_SIZE := LEGACY_SIZE

const SPEED := 0.9


static func shrink(visual: Node2D, collision: CollisionShape2D = null) -> void:
	if visual:
		visual.scale *= SIZE
	shrink_collision(collision)


static func shrink_collision(collision: CollisionShape2D, mult: float = SIZE) -> void:
	if collision == null or not (collision.shape is CircleShape2D):
		return
	var shape: CircleShape2D = collision.shape.duplicate()
	shape.radius *= mult
	collision.shape = shape
