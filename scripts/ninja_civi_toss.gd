extends RefCounted


const META := &"civi_toss"
const PULL := 0.11
const RELEASE := 0.16
const FOLLOW := 0.21
const HOLD := 0.29
const TOTAL := 0.52
const REFILL := 0.12
const BACK := 14.0
const REACH := 30.0
const LIFT := 9.0
const CHAR_SCALE := 0.5
const STALE_MSEC := 250


static func side_up(dir: Vector2) -> Vector2:
	var n := Vector2(-dir.y, dir.x)
	return -n if n.y > 0.0 or (n.y == 0.0 and n.x < 0.0) else n


static func offset(t: float, dir: Vector2, power: float = 1.0) -> Vector2:
	var up: Vector2 = side_up(dir)
	var cocked: Vector2 = (-dir * BACK + up * LIFT * 0.5) * power
	var front: Vector2 = dir * REACH * power
	if t < PULL:
		return cocked * sin(clampf(t / PULL, 0.0, 1.0) * PI * 0.5)
	if t < RELEASE:
		var k: float = (t - PULL) / (RELEASE - PULL)
		return cocked.lerp(front, k * k) + up * sin(k * PI) * LIFT * power
	var far: Vector2 = front + (dir * 4.0 - up * 3.0) * power
	if t < FOLLOW:
		return front.lerp(far, (t - RELEASE) / (FOLLOW - RELEASE))
	if t < HOLD:
		return far
	return far * (1.0 - smoothstep(0.0, 1.0, (t - HOLD) / (TOTAL - HOLD)))


static func fingers(t: float, dir: Vector2) -> Vector2:
	var cocked: Vector2 = (side_up(dir) - dir * 0.8).normalized()
	if t < PULL:
		return Vector2.UP.slerp(cocked, clampf(t / PULL, 0.0, 1.0)) if Vector2.UP.dot(cocked) > -0.99 else cocked
	if t < RELEASE:
		return cocked.slerp(dir, (t - PULL) / (RELEASE - PULL))
	return dir


static func release_point(weapon_pos: Vector2, dir: Vector2) -> Vector2:
	return weapon_pos + dir * REACH * CHAR_SCALE


static func age(icon: Node) -> float:
	if not icon.has_meta(META):
		return -1.0
	var m: Array = icon.get_meta(META)
	return float(m[0]) if Time.get_ticks_msec() - int(m[2]) < STALE_MSEC else TOTAL


static func play(host: Node, icon: Node2D, dir: Vector2, base_pos: Vector2, base_scale: Vector2, power: float = 1.0) -> Tween:
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	icon.set_meta(META, [0.0, d, Time.get_ticks_msec()])
	icon.scale = base_scale
	var tw: Tween = host.create_tween().bind_node(icon)
	tw.tween_method(func(t: float) -> void:
		icon.position = base_pos + offset(t, d, power)
		icon.set_meta(META, [t, d, Time.get_ticks_msec()]), 0.0, TOTAL, TOTAL)
	tw.tween_property(icon, "scale", base_scale, REFILL).from(base_scale * 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw
