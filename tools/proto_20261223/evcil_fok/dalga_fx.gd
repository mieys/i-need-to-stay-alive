extends Node2D

const TEXEL := 0.8075
const VP := 360
const CELL := Vector2(42, 48)
const FOOT := 47.0
const REAR := 0.36
const SLAM := 0.44
const RUN := 0.95
const FALL := 0.5
const WATER := [Color8(18, 62, 112), Color8(28, 100, 158), Color8(46, 146, 196), Color8(98, 198, 222), Color8(172, 234, 236)]
const FOAM := [Color8(120, 178, 214), Color8(204, 236, 244), Color8(255, 255, 255)]

var kind := "A"
var from: Vector2
var to: Vector2
var t := 0.0
var on_hit: Callable
var foes: Array = []
var pet: Sprite2D
var _pen: Dictionary = {}
var _u: Vector2
var _n: Vector2
var _len := 0.0
var _o: Vector2
var _hits: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _tex: Texture2D


func start(host: Node) -> void:
	_rng.seed = 5
	_u = (to - from).normalized()
	_n = Vector2(-_u.y, _u.x)
	_len = from.distance_to(to) / TEXEL
	_o = Vector2(VP, VP) * 0.5 - _u * _len * 0.5
	var ground: GDScript = load("res://scripts/enemy_abilities.gd")
	for d: Array in [["wave", 0.94], ["wet", 0.52], ["top", 1.0]]:
		var vp := SubViewport.new()
		vp.size = Vector2i(VP, VP)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var pen := Node2D.new()
		vp.add_child(pen)
		_pen[d[0]] = pen
		var s := Sprite2D.new()
		s.texture = vp.get_texture()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * TEXEL
		s.modulate.a = d[1]
		host.add_child(s)
		s.global_position = (from + to) * 0.5
		if d[0] == "top":
			s.z_index = 3
		else:
			ground.call("place_on_ground", get_tree(), s)
		tree_exiting.connect(s.queue_free)
		pen.draw.connect(Callable(self, "_draw_" + d[0]))
	pet = Sprite2D.new()
	pet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pet.scale = Vector2.ONE * TEXEL
	pet.region_enabled = true
	host.add_child(pet)
	_tex = ImageTexture.create_from_image(Image.load_from_file("res://tools/proto_20261223/evcil_fok/fok_sheet.png"))
	pet.texture = _tex
	_place()


func step(dt: float) -> void:
	t += dt
	for e: Variant in foes:
		if is_instance_valid(e) and not _hits.has(e) and _touch(_local(e.global_position)):
			_hits[e] = [t, _local(e.global_position)]
			on_hit.call(e, _u)
	_place()
	for p: Node2D in _pen.values():
		p.queue_redraw()


func _local(p: Vector2) -> Vector2:
	return (p - (from + to) * 0.5) / TEXEL + Vector2(VP, VP) * 0.5


func _touch(p: Vector2) -> bool:
	var d: Vector2 = p - _o
	var s: float = d.dot(_u)
	var v: float = absf(d.dot(_n))
	return t > SLAM and t < SLAM + RUN and v < _half(_head()) + 3.0 and absf(s - _head()) < 13.0


func _place() -> void:
	var row: int = [2, 0, 1, 3][posmod(roundi(_u.angle() / (TAU / 4.0)), 4)]
	if absf(_u.x) > 0.5:
		row = 2 if _u.x > 0.0 else 1
	var col := 0
	var off := Vector2.ZERO
	var fwd: float = signf(_u.x) if row in [1, 2] else 0.0
	if t < 0.08:
		col = 5
	elif t < 0.14:
		col = 1
	elif t < 0.19:
		col = 3
	elif t < REAR:
		col = 4
		off = Vector2(-fwd, -1.0 if t > 0.24 else 0.0)
	elif t < SLAM:
		col = 1
		off = Vector2(fwd * 2.0, -3.0)
	elif t < SLAM + 0.24:
		col = 5
		off = Vector2(fwd * 3.0, 0.0)
	else:
		var k: float = t - SLAM - 0.24
		off = Vector2(fwd * maxf(0.0, 3.0 - k * 8.0), 0.0)
		col = [0, 1, 2, 1][int(k / 0.13) % 4] if k < 1.1 else 1
	pet.region_rect = Rect2(Vector2(col, row) * CELL, CELL)
	pet.offset = off.round() + Vector2(0, CELL.y * 0.5 - FOOT)
	pet.global_position = from


func _at(s: float) -> Vector2:
	return _o + _u * s


func _head_at(at: float) -> float:
	var k: float = clampf((at - SLAM) / (RUN + 0.15), 0.0, 1.0)
	return 10.0 + (_len - 10.0) * (1.0 - pow(1.0 - k, 1.7))


func _head() -> float:
	return _head_at(t)


func _time_of(s: float) -> float:
	var f: float = clampf((s - 10.0) / (_len - 10.0), 0.0, 1.0)
	return SLAM + (RUN + 0.15) * (1.0 - pow(1.0 - f, 1.0 / 1.7))


func _half(s: float) -> float:
	var f: float = clampf(s / _len, 0.0, 1.0)
	if kind == "B":
		return 11.0 + 17.0 * pow(f, 0.7)
	return 10.0 + 28.0 * pow(f, 0.65)


func _flat(p: Vector2) -> Vector2:
	return Vector2(p.x, p.y * lerpf(1.0, 0.82, absf(_u.x)))


func _lob(a: float, seed_v: float) -> float:
	return 0.5 + 0.28 * sin(a * 1.0 + seed_v) + 0.22 * sin(a * 2.3 + seed_v * 2.7)


func _disc(pen: Node2D, p: Vector2, r: float, c: Color) -> void:
	if r < 0.45:
		return
	if r < 0.95:
		pen.draw_rect(Rect2(p.floor(), Vector2.ONE), c)
	else:
		pen.draw_circle(p.floor() + Vector2(0.5, 0.5), r, c)


func _quad(pen: Node2D, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	pen.draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([col, col, col, col]), PackedVector2Array())


func _puff(pen: Node2D, rows: Array) -> void:
	for r: Array in rows:
		_disc(pen, r[0] + Vector2(0, 1.0), r[1] + 0.6, FOAM[0])
	for r: Array in rows:
		_disc(pen, r[0], r[1], FOAM[1])
	for r: Array in rows:
		_disc(pen, r[0] + Vector2(-0.12, -0.34) * r[1], r[1] * 0.66, FOAM[2])


func _draw_wet() -> void:
	if t < SLAM:
		return
	var pen: Node2D = _pen["wet"]
	var head: float = _head() - 6.0
	if kind == "C":
		head = maxf(_head_at(t) * 0.82, maxf(_head_at(t - 0.24) * 0.92, _head_at(t - 0.48))) - 6.0
	var rows: Array = []
	for j in range(4, int(head)):
		var age: float = t - _time_of(j)
		var w: float = _half(j) * (0.9 if kind == "A" else 1.0) * (0.93 + 0.07 * sin(j * 0.17) + 0.05 * sin(j * 0.41 + 1.0))
		w *= sqrt(clampf((j - 4) / 20.0, 0.0, 1.0)) * sqrt(1.0 - pow(1.0 - clampf((head - j) / 34.0, 0.0, 1.0), 2.0))
		w *= 1.0 - smoothstep(0.35, 1.15, age)
		if w > 0.6:
			rows.append([float(j), w])
	for q: Array in [[1.0, WATER[1], 1.0], [0.86, WATER[2], 0.0]]:
		for r: Array in rows:
			var c: Vector2 = _at(r[0]) + Vector2(0, q[2])
			var e: Vector2 = _flat(_n * r[1] * q[0])
			pen.draw_line(c - e, c + e, q[1], 2.0)
	for i in 5:
		var lane: float = [-0.62, 0.3, -0.18, 0.68, 0.02][i]
		var s0: float = [0.2, 0.34, 0.52, 0.6, 0.78][i] * _len
		for r: Array in rows:
			var f: float = (r[0] - s0 - (t - SLAM) * 26.0) / 34.0
			if f > 0.0 and f < 1.0:
				var p: Vector2 = _at(r[0]) + _flat(_n * r[1] * lane)
				_disc(pen, p, 1.5 * sin(PI * f) * minf(1.0, r[1] / 12.0), WATER[4])


func _profile(q: float, amp: float) -> Vector2:
	var x: float
	var h: float
	if q < 0.55:
		var f: float = q / 0.55
		x = lerpf(-24.0, 1.0, f)
		h = pow(f, 1.8) * (3.0 - 2.0 * f) * 0.5 + 0.5 * smoothstep(0.0, 1.0, f)
	elif q < 0.72:
		var f2: float = (q - 0.55) / 0.17
		x = lerpf(1.0, 10.0, sin(f2 * PI * 0.5))
		h = 1.0 - 0.34 * f2 * f2
	else:
		var f3: float = (q - 0.72) / 0.28
		x = 10.0 - 2.5 * sin(f3 * PI) + 6.0 * f3
		h = 0.66 * (1.0 - f3)
	return Vector2(x * (0.55 + 0.45 * amp), h * amp * 19.0)


func _breaker(pen: Node2D, only_foot: bool, late: float = 0.0, reach: float = 1.0, tall: float = 1.0) -> void:
	var now: float = t - late
	if now < SLAM:
		return
	var s: float = _head_at(now) * reach
	var k: float = (now - SLAM) / RUN
	var amp: float = tall * smoothstep(0.0, 0.28, k) * (1.0 - 0.75 * smoothstep(0.82, 1.25, k))
	var die: float = clampf((now - SLAM - RUN * 0.86) / FALL, 0.0, 1.0)
	if die >= 0.66 or (only_foot and (amp < 0.4 * tall or _u.y < -0.3)):
		return
	var half: float = (_half(s) + 4.0 * minf(1.0, die * 2.0)) * (1.0 - 0.5 * die * die)
	var nv: int = int(half * 1.7)
	if _u.y > 0.9:
		_front(pen, only_foot, half, amp, die, s)
		return
	var nq := 30
	var down := false
	var bend: float = 6.0 if down else 15.0
	var pts: Array = []
	for i in nv + 1:
		var v: float = lerpf(-1.0, 1.0, float(i) / nv)
		var env: float = pow(maxf(0.0, 1.0 - v * v), 0.62)
		var ripple: float = 0.9 + (0.42 if down else 0.2) * _lob(v * 4.2 + t * 2.2, 0.6)
		var a: float = amp * env * ripple
		var base: Vector2 = _at(s - bend * v * v) + _flat(_n * v * half)
		var line := PackedVector2Array()
		for j in nq + 1:
			var pr: Vector2 = _profile(float(j) / nq, a)
			var spread: float = 0.08 + 0.92 * env
			if j < nq * 0.55:
				pr.x = 1.0 + (pr.x - 1.0) * (0.62 + 0.6 * _lob(v * 5.5 + t * 1.6, 2.0)) * (0.7 if kind == "C" else 1.0)
			pr.x = lerpf(pr.x, 9.0, die * (0.55 + 0.45 * die))
			line.append(base + _flat(_u * pr.x * spread) + Vector2(0, -pr.y))
		pts.append(line)
	var cells: Array = []
	for i in nv:
		var v2: float = lerpf(-1.0, 1.0, (i + 0.5) / nv)
		var env2: float = pow(maxf(0.0, 1.0 - v2 * v2), 0.62)
		var lob: float = _lob(v2 * 7.0 - t * 3.0, 1.9)
		for j in nq:
			var q: float = (j + 0.5) / nq
			var foam_from: float = 0.54 + 0.05 * absf(_u.y) - 0.1 * lob - 0.1 * (1.0 - env2) - 0.3 * die
			var c: Color
			if q > 0.95 - 0.04 * lob:
				c = FOAM[2]
			elif q > 0.92 - 0.04 * lob:
				c = FOAM[1]
			elif q > (0.76 if not down else 0.735 + 0.15 * pow(_lob(v2 * 8.0 - t * 2.0, 5.1), 1.5)):
				c = WATER[1] if q < 0.84 else WATER[2]
				if not down and _lob(v2 * 11.0, 0.4) > 0.72:
					c = WATER[3]
			elif q > (0.7 if not down else 0.69 + 0.13 * pow(_lob(v2 * 8.0 - t * 2.0, 5.1), 1.5)):
				c = FOAM[0]
			elif q > 0.655 - 0.05 * _lob(v2 * 13.0, 4.0):
				c = FOAM[1]
			elif q > foam_from + 0.04:
				c = FOAM[2]
			elif q > foam_from:
				c = FOAM[1]
			else:
				var up: float = q / foam_from
				c = WATER[1] if up < 0.3 else (WATER[2] if up < 0.72 else WATER[3])
				if up > 0.3 and _lob(v2 * 9.0 + 0.6 * sin(q * 6.0), 3.1) > 0.76:
					c = WATER[3] if up < 0.72 else WATER[4]
				if up < 0.1 + 0.12 * lob:
					c = WATER[0]
			if die > 0.0:
				if q < 0.5 * die or absf(v2) > 1.0 - 0.35 * die * die:
					continue
			if only_foot:
				if q < 0.86 or absf(v2) > 0.93:
					continue
			var gy: float = _flat(_n * v2 * half).y + _flat(_u * _profile(q, amp * env2).x).y - bend * v2 * v2 * _u.y
			cells.append([gy + _profile(q, 1.0).y * 0.02, i, j, c])
	cells.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for c: Array in cells:
		var l0: PackedVector2Array = pts[c[1]]
		var l1: PackedVector2Array = pts[c[1] + 1]
		_quad(pen, l0[c[2]], l1[c[2]], l1[c[2] + 1], l0[c[2] + 1], c[3])


func _flood(pen: Node2D) -> void:
	if t < SLAM:
		return
	var head: float = _head()
	var k: float = (t - SLAM) / RUN
	var tail: float = 6.0 + (_len + 16.0) * smoothstep(0.62, 1.42, k)
	if tail > head:
		return
	var rows: Array = []
	for j in range(int(tail), int(head) + 13):
		var tip: float = clampf((head + 13.0 - j) / 26.0, 0.0, 1.0)
		var back: float = clampf((j - tail) / 34.0, 0.0, 1.0)
		var w: float = _half(j) * pow(tip, 0.5) * pow(back, 0.6)
		var l: float = w * (0.9 + 0.2 * _lob(j * 0.16 - t * 7.0, 0.3))
		var r: float = w * (0.9 + 0.2 * _lob(j * 0.14 - t * 7.0, 2.4))
		rows.append([float(j), l, r, tip, back])
	for layer: Array in [[1.0, WATER[0], 3.0], [1.0, FOAM[1], 0.0], [0.9, FOAM[2], -1.0], [0.74, WATER[2], -1.0], [0.6, WATER[1], 0.0], [0.5, WATER[2], 1.0]]:
		for r: Array in rows:
			var foam: float = 1.0
			if layer[0] < 0.8:
				foam = smoothstep(0.32, 0.62 + 0.2 * _lob(r[0] * 0.21 - t * 7.0, 1.0), r[3])
				if foam <= 0.05:
					continue
			var c: Vector2 = _at(r[0]) + Vector2(0, layer[2])
			pen.draw_line(c - _flat(_n * r[1] * layer[0] * foam), c + _flat(_n * r[2] * layer[0] * foam), layer[1], 2.0)
	for i in 9:
		var lane: float = [-0.5, 0.1, 0.46, -0.24, 0.32, -0.42, -0.04, 0.5, 0.2][i]
		var speed: float = 150.0 + 24.0 * (i % 3)
		var s0: float = fposmod(i * 47.0 + (t - SLAM) * speed, _len + 40.0) - 20.0
		var ln: float = 24.0 + 9.0 * (i % 3)
		for r: Array in rows:
			var f: float = (r[0] - s0) / ln
			if f > 0.0 and f < 1.0 and r[3] > 0.6 and r[4] > 0.4:
				var side: float = r[2] if lane > 0.0 else r[1]
				var p: Vector2 = _at(r[0]) + _flat(_n * (side * lane + 1.6 * sin(r[0] * 0.09 + i)))
				_disc(pen, p, 1.9 * pow(sin(PI * f), 0.7), WATER[3] if i % 3 else WATER[4])
	var puff: Array = []
	for i in 7:
		var a: float = (i - 3) / 3.0
		var bob: float = 0.75 + 0.25 * sin(t * 13.0 + i * 1.9)
		var fade: float = 1.0 - smoothstep(0.95, 1.4, k)
		puff.append([_at(head + 6.0 - 11.0 * a * a) + _flat(_n * a * _half(head) * 0.78 * clampf((head + 4.0 - tail) / 60.0, 0.0, 1.0)) + Vector2(0, -3.0 * bob * fade), 5.4 * bob * (1.0 - 0.35 * absf(a)) * fade * minf(1.0, k * 6.0)])
	_puff(pen, puff)


func _draw_wave() -> void:
	var pen: Node2D = _pen["wave"]
	match kind:
		"A":
			_breaker(pen, false)
		"B":
			_flood(pen)
		"C":
			var order: Array = [2, 1, 0] if _u.y >= 0.0 else [0, 1, 2]
			for i: int in order:
				_breaker(pen, false, i * 0.24, [0.82, 0.92, 1.0][i], 0.72)


func _draw_top() -> void:
	var pen: Node2D = _pen["top"]
	if kind == "A":
		_breaker(pen, true)
	elif kind == "C":
		for i in 3:
			_breaker(pen, true, i * 0.24, [0.82, 0.92, 1.0][i], 0.72)
	if t > SLAM and t < SLAM + 0.34:
		var k: float = (t - SLAM) / 0.34
		_crown(pen, _o + _u * 9.0, 12.0, k, 1.0)


func _crown(pen: Node2D, c: Vector2, big: float, k: float, thick: float) -> void:
	if k <= 0.0 or k >= 1.0:
		return
	var tip: float = 1.0 - pow(1.0 - clampf(k / 0.45, 0.0, 1.0), 2.2)
	var sink: float = 1.0 - smoothstep(0.4, 1.0, k)
	var rows: Array = []
	for g: Array in ([[-1.0, 0.8], [1.0, 0.72], [-0.36, 1.12], [0.42, 1.24]] if thick >= 1.0 else [[-0.8, 1.15], [0.86, 0.95]]):
		for j in 20:
			var f: float = j / 19.0
			if f > tip:
				continue
			var x: float = g[0] * big * (0.3 + 0.95 * f + 0.25 * f * f)
			var y: float = -big * g[1] * sink * (1.75 * f - (0.95 + 0.7 * k) * f * f)
			var rad: float = big * (0.27 if thick >= 1.0 else 0.33) * (1.0 - 0.62 * f / maxf(0.05, tip)) * (0.35 + 0.65 * sink)
			if rad > 1.2:
				rows.append([c + Vector2(x, y), rad])
	var pool: float = big * 0.85 * tip * (1.0 - smoothstep(0.45, 1.0, k))
	for q: Array in [[1.0, WATER[2]], [0.72, WATER[4]]]:
		if pool > 2.0:
			pen.draw_set_transform(c.floor() + Vector2(0.5, 1.5), 0.0, Vector2(1.0, 0.42))
			pen.draw_circle(Vector2.ZERO, pool * q[0], q[1])
			pen.draw_set_transform(Vector2.ZERO)
	for r: Array in rows:
		_disc(pen, r[0] + Vector2(0, 0.5), r[1] + 0.9, WATER[1])
	for r: Array in rows:
		_disc(pen, r[0], r[1], WATER[3])
	for r: Array in rows:
		if r[1] > 1.3:
			_disc(pen, r[0] + Vector2(-0.15, -0.3) * r[1], r[1] * 0.6, FOAM[2])


func _front(pen: Node2D, only_foot: bool, half: float, amp: float, die: float, s: float) -> void:
	var o: Vector2 = _at(s)
	var n: int = int(half)
	for x in range(-n, n + 1):
		var v: float = float(x) / (half + 0.5)
		var env: float = pow(maxf(0.0, 1.0 - v * v), 0.5)
		var lay: float = o.y + 9.0 - 9.0 * v * v
		var foot: float = roundf(lay)
		var px: float = floorf(o.x) + x
		var w: float = x * 0.23
		var bump: float = 0.5 + 0.3 * sin(w * 1.0 + t * 3.1) + 0.2 * sin(w * 2.1 - t * 4.3 + 1.3)
		var foam: float = roundf((1.6 + 2.4 * bump) * minf(1.0, env * 1.6) * (1.0 - 0.35 * die))
		if only_foot:
			if env > 0.35 and die < 0.5:
				pen.draw_rect(Rect2(px, foot - foam, 1, foam), FOAM[2])
			continue
		var ridge: float = 0.92 + 0.08 * sin(w * 0.55 + t * 2.0 + 0.8)
		var h: float = foot - roundf(lay - (30.0 * amp * ridge * (1.0 - die) + 5.0) * env)
		if h < 2.0:
			continue
		var top: float = foot - h
		var cap: float = roundf(clampf(h * (0.2 + 0.05 * sin(w * 1.3 + t * 2.0 + 0.4) + 0.04 * sin(w * 2.9 - t * 2.0)), 2.0, h))
		var lite: float = roundf(h * (0.17 + 0.05 * sin(w * 1.9 + 2.4)))
		var face0: float = top + cap + lite
		pen.draw_rect(Rect2(px, top, 1, h), WATER[1])
		var mid: float = roundf(h * (0.68 + 0.07 * sin(w * 1.5 + 2.0)))
		pen.draw_rect(Rect2(px, face0, 1, maxf(0.0, mid - cap - lite)), WATER[2])
		pen.draw_rect(Rect2(px, top + cap, 1, lite), WATER[3])
		var sl: float = sin(v * 13.0 + 0.7) + 0.5 * sin(v * 23.0 + 2.0)
		if sl > 0.8 and h > 12.0:
			pen.draw_rect(Rect2(px, face0, 1, roundf(h * 0.4)), WATER[3] if v < 0.3 else WATER[4])
		pen.draw_rect(Rect2(px, top, 1, cap), FOAM[2])
		pen.draw_rect(Rect2(px, top + cap - 1.0, 1, 1), FOAM[1])
		pen.draw_rect(Rect2(px, foot - foam - 1.0, 1, 1), FOAM[1])
		pen.draw_rect(Rect2(px, foot - foam, 1, foam), FOAM[2])
