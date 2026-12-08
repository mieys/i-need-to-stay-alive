extends RefCounted


var comfort_radius: float = 34.0
var start_radius: float = 60.0
var gain: float = 5.0
var min_speed: float = 36.0
var surge: float = 0.14
var active: bool = false
var _t: float = 0.0
var _phase: float = randf() * TAU
var _surge_freq: float = randf_range(1.3, 2.1)


func ground_velocity(pos: Vector2, owner_pos: Vector2, delta: float, max_speed: float) -> Vector2:
	_t += delta
	var to: Vector2 = owner_pos - pos
	var d: float = to.length()
	if active:
		if d <= comfort_radius:
			active = false
	elif d > start_radius:
		active = true
	if not active or d < 0.001:
		return Vector2.ZERO
	var spd: float = clampf((d - comfort_radius) * gain, min_speed, max_speed)
	spd *= 1.0 + surge * sin(_t * _surge_freq + _phase)
	return to / d * minf(spd, max_speed)


const SPRING_K := 40.0
const SPRING_C := 9.0
const DRIFT_X := 4.0
const DRIFT_Y := 3.0


func drift(t: float) -> Vector2:
	return Vector2(sin(t * 1.3 + _phase) * DRIFT_X, cos(t * 0.9 + _phase * 1.7) * DRIFT_Y)


static func spring_step(pos: Vector2, vel: Vector2, dest: Vector2, delta: float) -> Array:
	var remaining: float = minf(delta, 0.1)
	while remaining > 0.0:
		var dt: float = minf(remaining, 0.02)
		remaining -= dt
		vel += ((dest - pos) * SPRING_K - vel * SPRING_C) * dt
		pos += vel * dt
	return [pos, vel]
