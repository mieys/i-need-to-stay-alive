class_name WeaponFollowMath
extends RefCounted


const VisionFogScript := preload("res://scripts/vision_fog.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

const SLOT_TOP_Y := -104.0
const SLOTS: Array[Vector2] = [
	Vector2(0.0, SLOT_TOP_Y), Vector2(60.0, -34.0), Vector2(-60.0, -34.0),
	Vector2(88.0, 12.0), Vector2(-88.0, 12.0),
]
const WEAPON_SHADOWS := false
const PUSH_TOP := 18.0
const PUSH_SIDE := 10.0
const LOW_TOP := 12.0
const SPRING_W := [13.0, 11.0, 11.0]
const SPRING_ZETA := 0.45
const FULL_SPEED := 60.0
const MOVING_SPEED := 25.0
const BOB_DAMP := 0.7
const BOB_AMPLITUDE := 3.5
const BOB_SPEED := 2.2
const TURN_RATE := 14.0
const AIM_MAX_TURN_DEG := 300.0
const AIM_SHOT_TOLERANCE_DEG := 6.0

static func slot_kind(slot_local: Vector2) -> int:
	if absf(slot_local.x) < 1.0:
		return 0
	return 1 if slot_local.x > 0.0 else 2


static func move_target(vel: Vector2) -> Vector2:
	var L: float = vel.length()
	if L < 1.0:
		return Vector2.ZERO
	return vel / L * clampf(L / FULL_SPEED, 0.0, 1.0)


static func spring_w(kind: int) -> float:
	return float(SPRING_W[clampi(kind, 0, SPRING_W.size() - 1)])


static func spring_step(x: Vector2, v: Vector2, target: Vector2, w: float, zeta: float, delta: float) -> Array:
	var steps: int = clampi(ceili(delta * 60.0), 1, 12)
	var h: float = delta / float(steps)
	for _i in steps:
		var a: Vector2 = (target - x) * (w * w) - v * (2.0 * zeta * w)
		v += a * h
		x += v * h
	return [x, v]


static func charge_offset(kind: int, w: Vector2) -> Vector2:
	if kind == 0:
		return w * PUSH_TOP + Vector2(0.0, LOW_TOP * minf(1.0, absf(w.x)))
	return w * PUSH_SIDE


static func bob_scale(w: Vector2) -> float:
	return 1.0 - minf(1.0, w.length()) * BOB_DAMP


static func snap_half(p: Vector2) -> Vector2:
	return (p * 2.0).round() * 0.5


static func face_rotation(dir: Vector2, forward_rad: float, mirror: bool) -> Array:
	if not mirror:
		return [dir.angle() - forward_rad, false]
	var flip: bool = dir.x < 0.0
	return [(dir.angle() - PI + forward_rad) if flip else (dir.angle() - forward_rad), flip]


static func turn_angle(from: float, to: float, t: float, max_step: float) -> float:
	var step: float = angle_difference(from, to) * t
	if max_step > 0.0:
		step = clampf(step, -max_step, max_step)
	return from + step


static func current_aim(rotation: float, flipped: bool, forward: float) -> float:
	return (rotation + PI - forward) if flipped else (rotation + forward)


static func shot_dir(facing: Vector2, to_target: Vector2, tol: float) -> Vector2:
	if facing.length_squared() < 0.0001 or to_target.length_squared() < 0.0001:
		return to_target.normalized()
	var diff: float = facing.angle_to(to_target)
	return facing.normalized().rotated(clampf(diff, -tol, tol))


static func idle_facing_dir(owner_vel: Vector2, focus_dir: Vector2) -> Vector2:
	if owner_vel.length() >= MOVING_SPEED:
		return owner_vel.normalized()
	if focus_dir.length() > 0.001:
		return focus_dir.normalized()
	return Vector2.ZERO


const SCAN_INTERVAL_MS := 100
const META_SCAN := &"wf_scan"
const MAX_RAY_TRIES := 6

static func scan(owner: Node2D) -> Dictionary:
	var now: int = Time.get_ticks_msec()
	var cached: Variant = owner.get_meta(META_SCAN) if owner.has_meta(META_SCAN) else null
	if cached is Dictionary and now - int(cached["t"]) < SCAN_INTERVAL_MS and int(cached["t"]) <= now:
		return cached
	var res: Dictionary = {"t": now, "seen": false, "focus": null}
	var tree: SceneTree = owner.get_tree() if owner.is_inside_tree() else null
	if tree != null:
		var src: Vector2 = owner.global_position
		var r: float = VisionFogScript.current_radius(tree)
		var ws: float = VisionFogScript.VISION_WIDTH_SCALE
		var cands: Array = []
		for e in EnemyQueryScript.candidates(tree, src, r * ws):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or e.has_meta("untargetable"):
				continue
			var n: float = VisionFogScript.normalized_distance((e as Node2D).global_position - src, r, ws)
			if n <= 1.0:
				cands.append([n, (e as Node2D).global_position])
		cands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for k in mini(cands.size(), MAX_RAY_TRIES):
			var p: Vector2 = cands[k][1]
			if VisionFogScript.own_vision_contains(tree, src, p):
				res["seen"] = true
				res["focus"] = p
				break
	owner.set_meta(META_SCAN, res)
	return res


enum { HIDDEN, REVEAL, SHOWN, RETRACT }
const REVEAL_T := 0.42
const REVEAL_STAGGER := 0.07
const RETRACT_T := 0.30
const RETRACT_STAGGER := 0.04
const HIDE_GRACE := 0.6
const CHEST := Vector2(0.0, -16.0)
const REVEAL_SPIN := TAU
const RETRACT_SPIN := 3.8397243543875
const GLINT_REVEAL_AT := 0.78


static func reveal_stagger(kind: int) -> float:
	return REVEAL_STAGGER * float(clampi(kind, 0, 2))


static func retract_stagger(kind: int) -> float:
	return RETRACT_STAGGER * float(2 - clampi(kind, 0, 2))


static func step_visibility(st: Dictionary, want: bool, force: bool, now: float, kind: int, instant: bool = false) -> void:
	if not st.has("s"):
		st["s"] = HIDDEN
		st["t"] = now
	if force:
		st["s"] = SHOWN
		st["seen_t"] = now
		return
	if want:
		st["seen_t"] = now
	var s: int = int(st.get("s", HIDDEN))
	var t0: float = float(st.get("t", now))
	match s:
		HIDDEN:
			if want:
				st["s"] = REVEAL
				st["t"] = now
		REVEAL:
			if instant and not want:
				st["s"] = RETRACT
				st["t"] = now
			elif now - t0 >= reveal_stagger(kind) + REVEAL_T:
				st["s"] = SHOWN
				st["t"] = now
		SHOWN:
			if not want and (instant or now - float(st.get("seen_t", now)) >= HIDE_GRACE):
				st["s"] = RETRACT
				st["t"] = now
		RETRACT:
			if want:
				st["s"] = REVEAL
				st["t"] = now
			elif now - t0 >= retract_stagger(kind) + RETRACT_T:
				st["s"] = HIDDEN
				st["t"] = now


static func _ease_out_back(x: float, s: float = 1.9) -> float:
	var y: float = x - 1.0
	return 1.0 + (s + 1.0) * y * y * y + s * y * y


static func pose(st: Dictionary, now: float, kind: int, home: Vector2, mount: Dictionary = {}) -> Dictionary:
	if not mount.is_empty():
		return _pose_mount(st, now, kind, home, mount)
	var p: Dictionary = _pose_chest(st, now, kind, home)
	p["blend"] = 0.0
	p["shadow"] = p["alpha"]
	p["dim"] = 0.0
	return p


static func _pose_mount(st: Dictionary, now: float, kind: int, home: Vector2, mount: Dictionary) -> Dictionary:
	var s: int = int(st.get("s", HIDDEN))
	var el: float = now - float(st.get("t", now))
	var sgn: float = -1.0 if kind == 2 else 1.0
	var mpos: Vector2 = mount["pos"] as Vector2
	var msc: float = float(mount["scale"])
	if s == REVEAL:
		var u: float = clampf((el - reveal_stagger(kind)) / REVEAL_T, 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - u, 3.0)
		var ctrl: Vector2 = mpos + Vector2((home.x - mpos.x) * 0.3, -28.0)
		var q: float = 1.0 - e
		var p: Vector2 = mpos * (q * q) + ctrl * (2.0 * q * e) + home * (e * e)
		var sc: float = msc + (1.0 - msc) * _ease_out_back(u) if u > 0.0 else msc
		return {"pos": p, "scale": sc, "spin": sgn * REVEAL_SPIN * pow(1.0 - u, 4.0), "alpha": 1.0 if u > 0.0 else 0.0, "u": u,
				"blend": 1.0 - smoothstep(0.0, 0.35, u), "shadow": u, "dim": 1.0 - smoothstep(0.0, 0.35, u)}
	if s == RETRACT:
		var u2: float = clampf((el - retract_stagger(kind)) / RETRACT_T, 0.0, 1.0)
		var e2: float = u2 * u2
		var ctrl2: Vector2 = mpos + Vector2((home.x - mpos.x) * 0.3, -28.0)
		var q2: float = 1.0 - e2
		var p2: Vector2 = home * (q2 * q2) + ctrl2 * (2.0 * q2 * e2) + mpos * (e2 * e2)
		return {"pos": p2, "scale": 1.0 + (msc - 1.0) * e2, "spin": 0.0, "alpha": 1.0, "u": u2,
				"blend": smoothstep(0.25, 0.9, u2), "shadow": 1.0 - u2, "dim": smoothstep(0.45, 1.0, u2)}
	if s == HIDDEN:
		return {"pos": home, "scale": 1.0, "spin": 0.0, "alpha": 0.0, "u": 0.0, "blend": 0.0, "shadow": 0.0, "dim": 1.0}
	return {"pos": home, "scale": 1.0, "spin": 0.0, "alpha": 1.0, "u": 1.0, "blend": 0.0, "shadow": 1.0, "dim": 0.0}


static func _pose_chest(st: Dictionary, now: float, kind: int, home: Vector2) -> Dictionary:
	var s: int = int(st.get("s", HIDDEN))
	var el: float = now - float(st.get("t", now))
	var sgn: float = -1.0 if kind == 2 else 1.0
	if s == REVEAL:
		var u: float = clampf((el - reveal_stagger(kind)) / REVEAL_T, 0.0, 1.0)
		if u <= 0.0:
			return {"pos": CHEST, "scale": 0.25, "spin": 0.0, "alpha": 0.0, "u": 0.0}
		var e: float = 1.0 - pow(1.0 - u, 3.0)
		var ctrl: Vector2 = CHEST + Vector2(home.x * 1.3, (home.y - CHEST.y) * 0.35 - 12.0)
		var q: float = 1.0 - e
		var p: Vector2 = CHEST * (q * q) + ctrl * (2.0 * q * e) + home * (e * e)
		return {"pos": p, "scale": 0.25 + 0.75 * _ease_out_back(u), "spin": sgn * REVEAL_SPIN * pow(1.0 - u, 4.0),
				"alpha": minf(1.0, u / 0.12), "u": u}
	if s == RETRACT:
		var u2: float = clampf((el - retract_stagger(kind)) / RETRACT_T, 0.0, 1.0)
		var e2: float = u2 * u2 * u2
		return {"pos": home.lerp(CHEST, e2), "scale": 1.0 - 0.8 * e2, "spin": -sgn * RETRACT_SPIN * e2,
				"alpha": 1.0 - clampf((u2 - 0.55) / 0.45, 0.0, 1.0), "u": u2}
	if s == HIDDEN:
		return {"pos": home, "scale": 1.0, "spin": 0.0, "alpha": 0.0, "u": 0.0}
	return {"pos": home, "scale": 1.0, "spin": 0.0, "alpha": 1.0, "u": 1.0}


static func is_shown(st: Dictionary) -> bool:
	return int(st.get("s", HIDDEN)) == SHOWN


const GLINT_TIER := 5
const GLINT_STOP_COOLDOWN := 1.2
const STOP_SPEED := 8.0


static func has_glint(tier: int) -> bool:
	return tier >= GLINT_TIER


static func just_stopped(prev_speed: float, speed: float) -> bool:
	return prev_speed >= MOVING_SPEED and speed < STOP_SPEED


const ASCEND_T := 0.6
const ASCEND_STAGGER := 0.15
const ASCEND_LIFT := 9.0
const ASCEND_GROW := 0.28
const ASCEND_GROW_FINAL := 0.45
const ASCEND_FLASH := 0.9
const ASCEND_FLASH_FINAL := 1.3
const ASCEND_GLINT_AT := 0.35
const ASCEND_GLINT2_AT := 0.7
const ASCEND_TINT := Color(1.0, 0.93, 0.74)


static func queue_ascend(st: Dictionary, tier: int) -> void:
	st["asc"] = maxi(1, tier)
	st.erase("asc_t")
	st["asc_g"] = 0


static func is_ascending(st: Dictionary) -> bool:
	return st.has("asc")


static func cancel_ascend(st: Dictionary) -> void:
	st.erase("asc")
	st.erase("asc_t")
	st.erase("asc_g")


static func ascend_curve(u: float) -> float:
	if u <= 0.0 or u >= 1.0:
		return 0.0
	if u < ASCEND_GLINT_AT:
		return sin(u / ASCEND_GLINT_AT * PI * 0.5)
	return 1.0 - smoothstep(ASCEND_GLINT_AT + 0.1, 1.0, u)


static func step_ascend(st: Dictionary, now: float, kind: int) -> Dictionary:
	var out: Dictionary = {"scale": 1.0, "lift": 0.0, "flash": 0.0, "glint": false}
	if not st.has("asc") or int(st.get("s", HIDDEN)) != SHOWN:
		return out
	if not st.has("asc_t"):
		st["asc_t"] = now + ASCEND_STAGGER * float(clampi(kind, 0, 2))
	var u: float = (now - float(st["asc_t"])) / ASCEND_T
	if u >= 1.0:
		cancel_ascend(st)
		return out
	var top: bool = int(st["asc"]) >= GLINT_TIER
	var k: float = ascend_curve(u)
	out["scale"] = 1.0 + (ASCEND_GROW_FINAL if top else ASCEND_GROW) * k
	out["lift"] = -ASCEND_LIFT * k
	out["flash"] = (ASCEND_FLASH_FINAL if top else ASCEND_FLASH) * k
	var g: int = int(st.get("asc_g", 0))
	if (g == 0 and u >= ASCEND_GLINT_AT) or (g == 1 and top and u >= ASCEND_GLINT2_AT):
		st["asc_g"] = g + 1
		out["glint"] = true
	return out


static func ascend_color(c: Color, flash: float) -> Color:
	if flash <= 0.0:
		return c
	return Color(c.r * (1.0 + flash * ASCEND_TINT.r), c.g * (1.0 + flash * ASCEND_TINT.g), c.b * (1.0 + flash * ASCEND_TINT.b), c.a)
