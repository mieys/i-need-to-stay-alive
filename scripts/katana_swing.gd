extends RefCounted


const MeleeChainMath := preload("res://scripts/melee_chain_math.gd")
const FRAMES: SpriteFrames = preload("res://assets/fx/katana/kesik_frames.tres")

const DRAW := 0.12
const STILL := 0.05
const CUT := 0.05
const SETTLE := 0.1
const FLICK := 0.06
const FLICK_HOLD := 0.1
const RETURN := 0.24

const REF_OWNER_SCALE := 0.5
const HALF_BLADE := 17.0
const PIVOT_BACK := 34.0
const HILT_RADIUS := 14.0
const TIP_RADIUS := 50.0
const BAKED_RADIUS := 70.0
const ARC_IN := 1.75
const ARC_OUT := 1.55
const COIL := 0.4
const COIL_PULL := 7.0
const OVERSHOOT := 0.12
const PASS_IN := 2.65
const PASS_OUT := 0.3
const PASS_FROM := 40.0
const PASS_TO := 26.0
const PASS_SIDE := 7.0
const PASS_TILT := 0.12
const FLICK_TURN := 1.15
const FX_Z := 5
const CHASE := 60.0
const WIDE_HALF := 93.0


static func contact_delay(speed: float) -> float:
	return (DRAW + STILL + CUT * 0.5) / maxf(0.01, speed)


static func busy_duration(speed: float) -> float:
	return (DRAW + STILL + CUT + SETTLE) / maxf(0.01, speed)


static func make_plan(dir: Vector2, target: Vector2, side: float, size: float, owner_scale: float, crit: bool) -> Dictionary:
	dir = Vector2.RIGHT if dir.is_zero_approx() else dir.normalized()
	var o: float = maxf(0.05, owner_scale / REF_OWNER_SCALE)
	return {"dir": dir, "mid": dir.angle(), "target": target, "side": 1.0 if side >= 0.0 else -1.0,
		"k": maxf(0.05, size) * o, "half": HALF_BLADE * o, "crit": crit}


static func pose(plan: Dictionary, u: float) -> Vector3:
	var k: float = plan["k"]
	var s: float = plan["side"]
	var mid: float = plan["mid"]
	var dir: Vector2 = plan["dir"]
	var target: Vector2 = plan["target"]
	if bool(plan["crit"]):
		var a: float = mid + s * lerpf(-PASS_IN, PASS_OUT, u)
		var bow: Vector2 = dir.orthogonal() * s * PASS_SIDE * (1.0 - 2.0 * u)
		var p: Vector2 = target + (dir * lerpf(-PASS_FROM, PASS_TO, u) + bow) * k
		return Vector3(p.x, p.y, a)
	var b: float = mid + s * lerpf(-ARC_IN, ARC_OUT, u)
	var h: Vector2 = target - dir * PIVOT_BACK * k + Vector2.from_angle(b) * HILT_RADIUS * k
	return Vector3(h.x, h.y, b)


static func coil_pose(plan: Dictionary, t: float) -> Vector3:
	var p: Vector3 = pose(plan, 0.0)
	var pull: Vector2 = -(plan["dir"] as Vector2) * COIL_PULL * float(plan["k"]) * (0.8 + 0.2 * t)
	return Vector3(p.x + pull.x, p.y + pull.y, p.z - float(plan["side"]) * COIL * (0.8 + 0.2 * t))


static func _put(icon: Node2D, p: Vector3, half: float, forward: float) -> void:
	icon.global_position = Vector2(p.x, p.y) + Vector2.from_angle(p.z) * half
	icon.global_rotation = p.z - forward


static func play(host: Node, icon: Node2D, plan: Dictionary, forward: float, rest_pos: Vector2, rest_rot: float,
		speed: float, fx_parent: Node, hold: float = 0.0, mark: bool = false, aim: Callable = Callable()) -> Tween:
	var sp: float = maxf(0.01, speed)
	var half: float = plan["half"]
	var side: float = plan["side"]
	var from_rot: float = icon.global_rotation + forward
	var from_hilt: Vector2 = icon.global_position - Vector2.from_angle(from_rot) * half
	var ready_pose: Vector3 = coil_pose(plan, 0.0)
	var draw_step := func(t: float) -> void:
		if is_instance_valid(icon):
			var h: Vector2 = from_hilt.lerp(Vector2(ready_pose.x, ready_pose.y), t)
			_put(icon, Vector3(h.x, h.y, lerp_angle(from_rot, ready_pose.z, t)), half, forward)
	var still_step := func(t: float) -> void:
		if is_instance_valid(icon):
			_put(icon, coil_pose(plan, t), half, forward)
	var cut_step := func(u: float) -> void:
		if is_instance_valid(icon):
			_put(icon, pose(plan, u), half, forward)
	var settle_step := func(t: float) -> void:
		if is_instance_valid(icon):
			var end_pose: Vector3 = pose(plan, 1.0)
			_put(icon, Vector3(end_pose.x, end_pose.y, end_pose.z + side * OVERSHOOT * sin(t * PI) * (1.0 - t * 0.5)), half, forward)
	var flick_step := func(t: float) -> void:
		if is_instance_valid(icon):
			var end_pose: Vector3 = pose(plan, 1.0)
			_put(icon, Vector3(end_pose.x, end_pose.y, end_pose.z + side * FLICK_TURN * t), half, forward)
	var fx_start := func() -> void:
		if aim.is_valid():
			var now_at: Vector2 = aim.call(plan["target"])
			plan["target"] = (plan["target"] as Vector2) + (now_at - (plan["target"] as Vector2)).limit_length(CHASE)
		spawn_cut(fx_parent, plan, sp)
		if mark and not bool(plan["crit"]):
			spawn_mark(fx_parent, plan["target"], plan)
	var tw: Tween = host.create_tween()
	tw.tween_method(draw_step, 0.0, 1.0, DRAW / sp).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(still_step, 0.0, 1.0, STILL / sp)
	tw.tween_callback(fx_start)
	tw.tween_method(cut_step, 0.0, 1.0, CUT / sp).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(settle_step, 0.0, 1.0, SETTLE / sp)
	MeleeChainMath.append_hold(tw, icon, hold)
	tw.tween_method(flick_step, 0.0, 1.0, FLICK).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_interval(FLICK_HOLD)
	tw.tween_property(icon, "position", rest_pos, RETURN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(icon, "rotation", rest_rot, RETURN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


static func _spawn(parent: Node, anim: StringName, pos: Vector2, rot: float, flip: bool, size: float, speed: float) -> AnimatedSprite2D:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	var fx := AnimatedSprite2D.new()
	fx.name = "KatanaCut"
	fx.sprite_frames = FRAMES
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.z_index = FX_Z
	fx.flip_v = flip
	fx.speed_scale = speed
	parent.add_child(fx)
	fx.global_position = pos
	fx.global_rotation = rot
	fx.global_scale = Vector2.ONE * size
	fx.animation_finished.connect(fx.queue_free)
	fx.play(anim)
	return fx


static func spawn_cut(parent: Node, plan: Dictionary, speed: float) -> AnimatedSprite2D:
	var size: float = TIP_RADIUS / BAKED_RADIUS * float(plan["k"])
	var side: float = plan["side"]
	var mid: float = plan["mid"]
	if bool(plan["crit"]):
		return _spawn(parent, &"itto", plan["target"], mid + side * PASS_TILT, side < 0.0, size, 1.0)
	return _spawn(parent, &"savurus", (plan["target"] as Vector2) - (plan["dir"] as Vector2) * PIVOT_BACK * float(plan["k"]),
		mid, side < 0.0, size, clampf(speed, 1.0, 1.6))


static func spawn_mark(parent: Node, pos: Vector2, plan: Dictionary) -> AnimatedSprite2D:
	var side: float = plan["side"]
	return _spawn(parent, &"yara", pos, float(plan["mid"]) + side * (PI * 0.5 - 0.3), side < 0.0,
		TIP_RADIUS / BAKED_RADIUS * float(plan["k"]), 1.0)


static func spawn_wide(root: Node, pos: Vector2, data: Dictionary) -> AnimatedSprite2D:
	var size: float = clampf(float(data.get("radius", 60.0)), 6.0, 160.0) / WIDE_HALF
	return _spawn(root, &"itto", pos, float(data.get("angle", 0.0)), false, size, 1.0)
