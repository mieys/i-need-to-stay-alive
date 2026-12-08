extends RefCounted


const PROBE := 10.0
const MAX_SHIFT := 6.0
const STEP := 2.0
const SLIDE_RATIO := 0.8
const HEAD_ON := 0.5


static func resolve(pos: Vector2, vel: Vector2, blocked: Callable) -> Vector2:
	var out: Vector2 = vel
	var bx: bool = vel.x != 0.0 and blocked.call(pos + Vector2(signf(vel.x) * PROBE, 0.0))
	var by: bool = vel.y != 0.0 and blocked.call(pos + Vector2(0.0, signf(vel.y) * PROBE))
	if bx:
		out.x = 0.0
	if by:
		out.y = 0.0
	if bx and not by and absf(vel.y) < absf(vel.x) * HEAD_ON:
		var d: float = _slide_dir(pos, Vector2(signf(vel.x), 0.0), signf(vel.y), blocked)
		if d != 0.0:
			out.y = d * absf(vel.x) * SLIDE_RATIO
	elif by and not bx and absf(vel.x) < absf(vel.y) * HEAD_ON:
		var d2: float = _slide_dir(pos, Vector2(0.0, signf(vel.y)), signf(vel.x), blocked)
		if d2 != 0.0:
			out.x = d2 * absf(vel.y) * SLIDE_RATIO
	return out


static func _slide_dir(pos: Vector2, forward: Vector2, pref: float, blocked: Callable) -> float:
	var side := Vector2(forward.y, forward.x)
	side = Vector2(absf(side.x), absf(side.y))
	var s: float = STEP
	while s <= MAX_SHIFT:
		var free_pos: bool = not blocked.call(pos + side * s + forward * PROBE) and not blocked.call(pos + side * s)
		var free_neg: bool = not blocked.call(pos - side * s + forward * PROBE) and not blocked.call(pos - side * s)
		free_pos = free_pos and not blocked.call(pos + side * PROBE)
		free_neg = free_neg and not blocked.call(pos - side * PROBE)
		if free_pos and free_neg:
			return pref if pref != 0.0 else 1.0
		if free_pos:
			return 1.0
		if free_neg:
			return -1.0
		s += STEP
	return 0.0


const DETOUR_SEARCH := 80.0
const DETOUR_STEP := 4.0
const DETOUR_RATIO := 0.9
const STUCK_RATIO := 0.5
const KEEP_DOT := 0.95
const DETOUR_MAX_TRAVEL := 120.0


static func resolve_detour(pos: Vector2, vel: Vector2, blocked: Callable, state: Dictionary) -> Vector2:
	var out: Vector2 = resolve(pos, vel, blocked)
	var spd: float = vel.length()
	if spd < 0.1:
		state.clear()
		return out
	var want: Vector2 = vel / spd
	if not state.is_empty():
		var keep: bool = want.dot(state["want"]) >= KEEP_DOT and pos.distance_to(state["start"]) < DETOUR_MAX_TRAVEL
		if keep:
			var fwd: Vector2 = state["fwd"]
			if _opens(pos, fwd, blocked):
				state.clear()
				return out
			var side: Vector2 = state["side"]
			if not blocked.call(pos + side * PROBE):
				return side * spd * DETOUR_RATIO
		state.clear()
	if out.length() >= spd * STUCK_RATIO:
		return out
	var best_cost: float = INF
	var best_fwd := Vector2.ZERO
	var best_side := Vector2.ZERO
	for axis in [0, 1]:
		var comp: float = vel.x if axis == 0 else vel.y
		if absf(comp) < 0.01:
			continue
		var fwd2: Vector2 = Vector2(signf(comp), 0.0) if axis == 0 else Vector2(0.0, signf(comp))
		if not blocked.call(pos + fwd2 * PROBE):
			continue
		var side_axis: Vector2 = Vector2(0.0, 1.0) if axis == 0 else Vector2(1.0, 0.0)
		var side_comp: float = vel.y if axis == 0 else vel.x
		for sgn: float in [1.0, -1.0]:
			var side2: Vector2 = side_axis * sgn
			var s: float = _opening_distance(pos, fwd2, side2, blocked)
			if s < 0.0:
				continue
			var cost: float = s
			if side_comp * sgn < 0.0:
				cost += absf(side_comp) / spd * DETOUR_SEARCH
			if absf(comp) < spd * 0.5:
				cost += DETOUR_SEARCH * 0.25
			if cost < best_cost:
				best_cost = cost
				best_fwd = fwd2
				best_side = side2
	if best_side == Vector2.ZERO:
		return out
	state["want"] = want
	state["fwd"] = best_fwd
	state["side"] = best_side
	state["start"] = pos
	return best_side * spd * DETOUR_RATIO


static func _opens(q: Vector2, fwd: Vector2, blocked: Callable) -> bool:
	return not blocked.call(q + fwd * PROBE) and not blocked.call(q + fwd * (PROBE + DETOUR_STEP))


static func _opening_distance(pos: Vector2, fwd: Vector2, side: Vector2, blocked: Callable) -> float:
	var s: float = 0.0
	while s < DETOUR_SEARCH:
		if blocked.call(pos + side * (s + PROBE)):
			return -1.0
		s += DETOUR_STEP
		if _opens(pos + side * s, fwd, blocked):
			return s
	return -1.0
