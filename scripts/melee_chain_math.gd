extends RefCounted


const FILL := 0.85
const GRACE := 0.15
const HOLD_MAX := 0.5
const SPEED_MAX := 3.0


static func anim_speed(busy_1x: float, wait: float) -> float:
	if busy_1x <= 0.0 or wait <= 0.0:
		return 1.0
	return clampf(busy_1x / (wait * FILL), 1.0, SPEED_MAX)


static func fit_speed(busy_fn: Callable, wait: float) -> float:
	var sp: float = anim_speed(float(busy_fn.call(1.0)), wait)
	for _i in range(2):
		var over: float = float(busy_fn.call(sp)) / maxf(0.001, wait * FILL)
		if over <= 1.0005 or sp >= SPEED_MAX:
			break
		sp = minf(sp * over, SPEED_MAX)
	return sp


static func hold_time(busy: float, wait: float) -> float:
	return clampf(wait - busy + GRACE, 0.0, HOLD_MAX)


const DRIFT_MAX := 0.4
const DRIFT_TAU := 0.4


static func drift_at(t: float) -> float:
	return DRIFT_MAX * (1.0 - exp(-maxf(0.0, t) / DRIFT_TAU))


static func append_hold(tw: Tween, icon: Node2D, hold: float) -> void:
	_append(tw, icon, hold, Vector2.ZERO, NAN, false)


static func append_drift_hold(tw: Tween, icon: Node2D, hold: float, rest_pos: Vector2, rest_rot: float) -> void:
	_append(tw, icon, hold, rest_pos, rest_rot, true)


static func _append(tw: Tween, icon: Node2D, hold: float, rest_pos: Vector2, rest_rot: float, drift: bool) -> void:
	if hold <= 0.0:
		return
	var pose: Array = []
	tw.tween_method(func(e: float) -> void:
		if not is_instance_valid(icon):
			return
		if pose.is_empty():
			pose.append(icon.transform)
		var p0: Transform2D = pose[0]
		if not drift:
			icon.transform = p0
			return
		var f: float = drift_at(e * hold)
		var turn: float = angle_difference(p0.get_rotation(), rest_rot) * f
		icon.transform = Transform2D(p0.x.rotated(turn), p0.y.rotated(turn), p0.origin.lerp(rest_pos, f)), 0.0, 1.0, hold)
