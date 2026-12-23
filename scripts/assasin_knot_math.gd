extends RefCounted


const SKILL_ID := 16
const DURATION := 6.0
const COOLDOWN := 18.0
const MOVE_MULT := 1.3
const DODGE := 0.3

const MANUAL_RATIO := 15.0
const AUTO_RATIO := 10.0
const MANUAL_HP := 0.2
const AUTO_HP := 0.12
const MANUAL_HP_BOSS := 0.025
const AUTO_HP_BOSS := 0.015
const CHAIN_BONUS := 0.25
const TICK_SHARE := 0.4

const ROPE_TOUCH_RATIO := 0.8
const ROPE_TOUCH_INTERVAL := 0.5
const ROPE_CELL := 12.0

const STEP := 4.0
const NEAR := 12.0
const HINT := 44.0
const MIN_PATH := 90.0
const MIN_AREA_NEAR := 1600.0
const MIN_AREA := 500.0
const MIN_JOIN_PATH := 60.0
const LOOP_POINTS := 72
const SMOOTH_PASSES := 6
const NET_ROPE_POINTS := 48

const FILL_TIME := 0.16
const PRESS_TIME := 1.6
const TRAP_TIME := 1.8
const SNAP_TIME := 0.1
const SLASH_TIME := 0.36
const LOOP_TIME := TRAP_TIME + SNAP_TIME + SLASH_TIME
const JOIN_TIME := 0.2
const DISSOLVE_TIME := 0.45
const TICKS := 4
const PACK_BASE := 9.0
const PACK_PER := 2.6
const PACK_MAX_SHARE := 0.42
const PACK_MAX := 34.0
const PACK_FILL := 0.8


static func press(t: float) -> float:
	var k: float = clampf((t - FILL_TIME) / (PRESS_TIME - FILL_TIME), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k) * 0.5 + k * 0.5


static func pack_radius(loop_radius: float, count: int) -> float:
	return minf(PACK_BASE + PACK_PER * sqrt(float(maxi(0, count))), minf(PACK_MAX, loop_radius * PACK_MAX_SHARE))


static func pack_offset(offset: Vector2, reach: float, radius: float) -> Vector2:
	return offset * (radius * PACK_FILL / maxf(reach, radius * PACK_FILL))


static func noose(p: PackedVector2Array, radius: float) -> PackedVector2Array:
	var n: int = p.size()
	var walk := PackedFloat32Array()
	walk.resize(n)
	var total: float = 0.0
	var turn: float = 0.0
	for i in n:
		walk[i] = total
		var q: Vector2 = p[(i + 1) % n]
		total += p[i].distance_to(q)
		turn += p[i].cross(q)
	var dir: float = TAU / maxf(total, 0.001) * (1.0 if turn >= 0.0 else -1.0)
	var sum := Vector2.ZERO
	for i in n:
		sum += p[i].rotated(-walk[i] * dir)
	var from: float = sum.angle()
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		out[i] = Vector2.from_angle(from + walk[i] * dir) * radius
	return out


static func long_axis(p: PackedVector2Array) -> float:
	var xx: float = 0.0
	var yy: float = 0.0
	var xy: float = 0.0
	for q: Vector2 in p:
		xx += q.x * q.x
		yy += q.y * q.y
		xy += q.x * q.y
	if Vector2(xx - yy, 2.0 * xy).length() < 0.12 * (xx + yy):
		return -0.42
	var a: float = 0.5 * atan2(2.0 * xy, xx - yy)
	return clampf(a, -0.75, 0.75) if absf(a) > 0.2 else (-0.2 if a <= 0.0 else 0.2)


static func tick_time(i: int) -> float:
	return FILL_TIME + (TRAP_TIME - FILL_TIME) * float(i + 1) / float(TICKS + 1)


static func hit_share(final_hit: bool) -> float:
	return 1.0 - TICK_SHARE if final_hit else TICK_SHARE / float(TICKS)


static func chain_mult(previous_manual: int) -> float:
	return 1.0 + CHAIN_BONUS * float(maxi(0, previous_manual))


static func power_ratio(auto: bool) -> float:
	return AUTO_RATIO if auto else MANUAL_RATIO


static func hp_ratio(auto: bool, tough: bool) -> float:
	if tough:
		return AUTO_HP_BOSS if auto else MANUAL_HP_BOSS
	return AUTO_HP if auto else MANUAL_HP


static func area(p: PackedVector2Array) -> float:
	var a: float = 0.0
	var j: int = p.size() - 1
	for i in p.size():
		a += p[j].cross(p[i])
		j = i
	return absf(a * 0.5)


static func center(p: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for q: Vector2 in p:
		c += q
	return c / float(maxi(1, p.size()))


static func resample(p: PackedVector2Array, limit: int, closed: bool) -> PackedVector2Array:
	if p.size() <= limit:
		return p.duplicate()
	var pts: PackedVector2Array = p.duplicate()
	if closed:
		pts.append(p[0])
	var total: float = 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	var parts: int = limit if closed else limit - 1
	var gap: float = total / float(parts)
	var out := PackedVector2Array([pts[0]])
	if gap <= 0.0:
		return out
	var walked: float = 0.0
	for i in range(1, pts.size()):
		var seg: float = pts[i - 1].distance_to(pts[i])
		while out.size() < parts and seg > 0.0 and walked + seg >= gap * float(out.size()):
			out.append(pts[i - 1].lerp(pts[i], (gap * float(out.size()) - walked) / seg))
		walked += seg
	if not closed:
		out.append(pts[pts.size() - 1])
	return out


static func smooth_closed(p: PackedVector2Array) -> PackedVector2Array:
	var n: int = p.size()
	if n < 8:
		return p.duplicate()
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		out[i] = (p[i] * 3.0 + (p[(i + 1) % n] + p[(i + n - 1) % n]) * 2.0 + p[(i + 2) % n] + p[(i + n - 2) % n]) / 9.0
	return out


static func smooth_open_at(p: PackedVector2Array, i: int) -> Vector2:
	var r: int = mini(4, mini(i, p.size() - 1 - i))
	var sum := Vector2.ZERO
	var w: float = 0.0
	for j in range(-r, r + 1):
		var k: float = float(r + 1 - absi(j))
		sum += p[i + j] * k
		w += k
	return sum / w


static func simple_loops(p: PackedVector2Array) -> Array[PackedVector2Array]:
	var done: Array[PackedVector2Array] = []
	var queue: Array[PackedVector2Array] = [p]
	var guard: int = 0
	while not queue.is_empty():
		var poly: PackedVector2Array = queue.pop_back()
		guard += 1
		if poly.size() < 3:
			continue
		var cut: Array = [] if guard > 24 else _first_cross(poly)
		if cut.is_empty():
			if area(poly) >= MIN_AREA:
				done.append(poly)
			continue
		var i: int = cut[0]
		var j: int = cut[1]
		var x: Vector2 = cut[2]
		var a := PackedVector2Array([x])
		a.append_array(poly.slice(i + 1, j + 1))
		var b := PackedVector2Array([x])
		b.append_array(poly.slice(j + 1))
		b.append_array(poly.slice(0, i + 1))
		queue.append(a)
		queue.append(b)
	return done


static func _first_cross(p: PackedVector2Array) -> Array:
	var n: int = p.size()
	for i in range(n - 2):
		var a: Vector2 = p[i]
		var b: Vector2 = p[i + 1]
		for j in range(i + 2, n):
			if i == 0 and j == n - 1:
				continue
			var hit: Variant = Geometry2D.segment_intersects_segment(a, b, p[j], p[(j + 1) % n])
			if hit != null:
				return [i, j, hit]
	return []


static func join_polygon(rope: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = rope.duplicate()
	if out.size() < 2:
		return out
	var a: Vector2 = out[out.size() - 1]
	var b: Vector2 = out[0]
	var n: int = floori(a.distance_to(b) / STEP)
	for i in range(1, n):
		out.append(a.lerp(b, float(i) / float(n)))
	return out
