extends RefCounted


const FxScene: PackedScene = preload("res://scenes/fx_dagger_stab.tscn")
const MeleeChainMath := preload("res://scripts/melee_chain_math.gd")

const STRIKE_BACK := 8.0
const REF_OWNER_SCALE := 0.5
const FX_WORLD_PX := 0.575

const STEPS := [
	[0.09, Vector2(-14.0, -3.0), "out"],
	[0.04, Vector2(-1.0, -2.5), "in"],
	[0.02, null, ""],
	[0.04, Vector2(-15.0, -0.5), "out"],
	[0.04, Vector2(-1.0, 2.5), "in"],
	[0.02, null, ""],
	[0.04, Vector2(-18.0, 0.0), "out"],
	[0.04, Vector2(2.0, 0.0), "in"],
	[0.10, null, ""],
]
const CONTACTS := [0.13, 0.23, 0.33]
const RETURN := 0.24
const PULSE := 0.18
const CRIT_PULSE := 0.32
const PULSE_IN := 0.04
const PULSE_OUT := 0.10


static func make_plan(dir: Vector2, target: Vector2, size: float, owner_scale: float) -> Dictionary:
	if dir.is_zero_approx():
		dir = Vector2.RIGHT
	dir = dir.normalized()
	var k: float = maxf(0.05, size) * owner_scale / REF_OWNER_SCALE
	return {"dir": dir, "target": target, "k": k, "origin": target - dir * STRIKE_BACK * k}


static func point(plan: Dictionary, p: Vector2) -> Vector2:
	return (plan["origin"] as Vector2) + p.rotated((plan["dir"] as Vector2).angle()) * float(plan["k"])


static func contact_delay(i: int, speed: float) -> float:
	return float(CONTACTS[clampi(i, 0, CONTACTS.size() - 1)]) / maxf(0.01, speed)


static func segment_gap(speed: float) -> float:
	return (float(CONTACTS[1]) - float(CONTACTS[0])) / maxf(0.01, speed)


static func busy_duration(speed: float) -> float:
	var s: float = 0.0
	for st: Array in STEPS:
		s += float(st[0])
	return s / maxf(0.01, speed)


static func play(host: Node, icon: Node2D, plan: Dictionary, forward: float, rest_pos: Vector2, rest_rot: float,
		base_scale: Vector2, speed: float, crit: bool, fx_parent: Node, hold: float = 0.0) -> Tween:
	var sp: float = maxf(0.01, speed)
	var target: Vector2 = plan["target"]
	spawn_fx(fx_parent, plan, sp)
	var tw: Tween = host.create_tween()
	var prev: Vector2 = icon.global_position
	var first := true
	var n: int = STEPS.size()
	for i in range(n):
		var st: Array = STEPS[i]
		var dur: float = float(st[0]) / sp
		if typeof(st[1]) == TYPE_NIL:
			if i == n - 1:
				tw.tween_property(icon, "scale", base_scale, PULSE_OUT / sp).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				if dur > PULSE_OUT / sp:
					tw.tween_interval(dur - PULSE_OUT / sp)
			else:
				tw.tween_interval(dur)
			continue
		var a: Vector2 = prev
		var b: Vector2 = point(plan, st[1])
		var from_rot: float = icon.global_rotation
		var lead_in: bool = first
		var step := func(t: float) -> void:
			if not is_instance_valid(icon):
				return
			var p: Vector2 = a.lerp(b, t)
			icon.global_position = p
			var aim: float = (target - p).angle() - forward
			icon.global_rotation = lerp_angle(from_rot, aim, t) if lead_in else aim
		if str(st[2]) == "in":
			tw.tween_method(step, 0.0, 1.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			tw.tween_method(step, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if i == n - 2:
			var amp: float = CRIT_PULSE if crit else PULSE
			tw.parallel().tween_property(icon, "scale", base_scale * (1.0 + amp), PULSE_IN / sp).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		prev = b
		first = false
	MeleeChainMath.append_drift_hold(tw, icon, hold, rest_pos, rest_rot)
	tw.tween_property(icon, "position", rest_pos, RETURN / sp).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(icon, "rotation", rest_rot, RETURN / sp).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(icon, "scale", base_scale, RETURN / sp)
	return tw


static func spawn_fx(parent: Node, plan: Dictionary, speed: float) -> AnimatedSprite2D:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var fx: AnimatedSprite2D = FxScene.instantiate() as AnimatedSprite2D
	parent.add_child(fx)
	fx.global_position = plan["origin"]
	fx.global_rotation = (plan["dir"] as Vector2).angle()
	fx.global_scale = Vector2.ONE * FX_WORLD_PX * float(plan["k"])
	fx.speed_scale = maxf(0.01, speed)
	return fx
