extends RefCounted

const ACCEL_TIME := 0.6
const FRICTION_TIME := 1.3
const MIN_SPEED := 40.0


static func step(vel: Vector2, target: Vector2, delta: float, speed: float) -> Vector2:
	var ref: float = maxf(speed, MIN_SPEED)
	var rate: float = ref / ACCEL_TIME if target.length_squared() > 1.0 else ref / FRICTION_TIME
	return vel.move_toward(target, rate * delta)
