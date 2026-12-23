extends Node2D

const TEXEL := 0.8075
const VP := 336
const CELL := 24
const FOOT := 20.0
const HOP := 0.36
const SLIDE := 0.72
const SPIN := 0.44
const SHAKE := 0.5
const SMOKE := [Color8(74, 66, 172), Color8(82, 106, 214), Color8(92, 152, 236), Color8(140, 202, 247), Color8(212, 238, 253)]
const ICE := [Color8(70, 126, 186), Color8(118, 186, 226), Color8(160, 216, 240), Color8(232, 248, 255)]
const SNOW := [Color8(104, 142, 206), Color8(172, 206, 240), Color8(226, 242, 253), Color8(255, 255, 255)]
const AURORA := [[Color8(30, 110, 150), Color8(64, 206, 190), Color8(196, 255, 226)], [Color8(40, 78, 176), Color8(84, 154, 244), Color8(206, 234, 255)], [Color8(74, 48, 158), Color8(150, 112, 240), Color8(232, 214, 255)]]
const FLAKE := [
	["...#...", ".#.#.#.", "..###..", "#######", "..###..", ".#.#.#.", "...#..."],
	["..#..", "#.#.#", ".###.", "#.#.#", "..#.."],
	[".#.", "###", ".#."]]

var kind := "A"
var from: Vector2
var to: Vector2
var t := 0.0
var on_hit: Callable
var foes: Array = []
var pet: Sprite2D
var _pen: Dictionary = {}
var _view: Dictionary = {}
var _u: Vector2
var _n: Vector2
var _len := 0.0
var _o: Vector2
var _strands: Array = []
var _next := 5.0
var _side := 1.0
var _hits: Dictionary = {}
var _flakes: Array = []
var _rng := RandomNumberGenerator.new()
var _slide_tex: Texture2D
var _walk_tex: Texture2D


func start(host: Node) -> void:
	_rng.seed = 7
	_u = (to - from).normalized()
	_n = Vector2(-_u.y, _u.x)
	_len = from.distance_to(to) / TEXEL
	_o = Vector2(VP, VP) * 0.5 - _u * _len * 0.5
	var mid: Vector2 = (from + to) * 0.5
	for d: Array in [["ice", 0, 0.74], ["haze", 0, 0.3], ["smoke", 0, 0.82], ["top", 3, 1.0]]:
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
		s.z_index = d[1]
		s.modulate.a = d[2]
		host.add_child(s)
		s.global_position = mid
		_view[d[0]] = s
		tree_exiting.connect(s.queue_free)
		pen.draw.connect(Callable(self, "_draw_" + d[0]))
	for g: String in ["smoke", "haze", "ice"]:
		(load("res://scripts/enemy_abilities.gd") as GDScript).call("place_on_ground", get_tree(), _view[g])
	pet = Sprite2D.new()
	pet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pet.scale = Vector2.ONE * TEXEL
	pet.region_enabled = true
	host.add_child(pet)
	_slide_tex = ImageTexture.create_from_image(Image.load_from_file("res://tools/proto_20261223/evcil_penguen/kay_sheet.png"))
	_walk_tex = ImageTexture.create_from_image(Image.load_from_file("res://tools/proto_20261223/evcil_penguen/yuru_sheet.png"))
	_place()


func step(dt: float) -> void:
	t += dt
	var s: float = travelled(t)
	while kind == "A" and _next < s - 2.0:
		_emit(_next)
		_next += _rng.randf_range(6.0, 11.0)
	if t > HOP * 0.8 and t < HOP + SLIDE + 0.1:
		var head: Vector2 = world_at(s)
		for e: Node2D in foes:
			if is_instance_valid(e) and not _hits.has(e) and head.distance_to(e.global_position) < 20.0:
				_hits[e] = [t, (e.global_position - (from + to) * 0.5) / TEXEL + Vector2(VP, VP) * 0.5, _rng.randf() * TAU]
				on_hit.call(e)
	_place()
	for p: Node2D in _pen.values():
		p.queue_redraw()


func total() -> float:
	return HOP + SLIDE + SPIN + SHAKE


func travelled(at: float) -> float:
	var hop_part: float = 0.1
	if at <= HOP:
		return _len * hop_part * pow(clampf(at / HOP, 0.0, 1.0), 1.5)
	var k: float = clampf((at - HOP) / (SLIDE + 0.12), 0.0, 1.0)
	return _len * (hop_part + (1.0 - hop_part) * (1.0 - pow(1.0 - k, 1.9)))


func world_at(s: float) -> Vector2:
	return from + _u * s * TEXEL


func _place() -> void:
	var p: Vector2 = world_at(travelled(t))
	var lift := 0.0
	var tex: Texture2D = _slide_tex
	var cell := Vector2i.ZERO
	var dir: int = posmod(roundi(_u.angle() / (TAU / 8.0)), 8)
	var x := 0.0
	if t < HOP:
		var k: float = t / HOP
		var air: float = clampf((k - 0.22) / 0.78, 0.0, 1.0)
		lift = 13.0 * 4.0 * air * (1.0 - air)
		if air < 0.35:
			tex = _walk_tex
			cell = Vector2i(1, [2, 2, 0, 1, 1, 1, 3, 2][dir])
			if k < 0.22:
				lift = -1.0
		elif air < 0.6:
			cell = Vector2i([7, 0, 2, 4, 5, 5, 6, 7][dir], 1)
		else:
			cell = Vector2i([1, 1, 2, 3, 3, 4, 6, 0][dir], 1)
	elif t < HOP + SLIDE:
		cell = Vector2i(dir, 1 if fmod(t - HOP, 0.36) < 0.12 else 0)
	elif t < HOP + SLIDE + SPIN:
		var k2: float = (t - HOP - SLIDE) / SPIN
		var turn: float = 1.0 - (1.0 - k2) * (1.0 - k2)
		cell = Vector2i(posmod(dir + int(round(turn * 8.0)), 8), 1)
	else:
		tex = _walk_tex
		cell = Vector2i(1, 0)
		var k3: float = (t - HOP - SLIDE - SPIN) / SHAKE
		if k3 < 0.2:
			lift = 5.0 * sin(PI * k3 / 0.2)
		elif k3 < 0.85:
			var q: int = int((k3 - 0.2) * SHAKE * 30.0)
			x = 1.0 if q % 2 == 0 else -1.0
			cell.x = [0, 2][q % 2]
	pet.texture = tex
	pet.region_rect = Rect2(Vector2(cell) * CELL, Vector2(CELL, CELL))
	pet.offset = Vector2(x, 12.0 - FOOT - roundf(lift))
	pet.global_position = p


func _at(s: float) -> Vector2:
	return _o + _u * s


func _emit(s: float) -> void:
	_side = -_side
	var speed: float = 1.0 - 0.45 * s / _len
	var pts := PackedVector2Array()
	var p := Vector2.ZERO
	var h0: float = (-_u).angle() - _side * _rng.randf_range(0.5, 0.72)
	var ln: float = (_rng.randf_range(36.0, 48.0) if _rng.randf() < 0.6 else _rng.randf_range(20.0, 28.0)) * (0.5 + 0.5 * speed)
	var cur: float = _rng.randf_range(4.4, 5.6)
	for j in 30:
		pts.append(p)
		var f: float = j / 29.0
		var h: float = h0 - _side * (cur * pow(f, 3.0))
		p += Vector2.from_angle(h) * Vector2(1.0, 0.8) * (ln / 24.0) * (1.0 - 0.5 * f * f)
	_strands.append([t, _at(s) + _n * _side * 2.0, pts, _rng.randf_range(1.9, 2.7) * (0.65 + 0.35 * speed), 1.05])
	if _strands.size() % 3 == 0:
		_flake(_at(s) + _n * _side * _rng.randf_range(5.0, 12.0))


func _flake(p: Vector2) -> void:
	_flakes.append([t, p, _rng.randf() * TAU, _rng.randf_range(0.7, 0.95)])


func _disc(pen: Node2D, p: Vector2, r: float, c: Color) -> void:
	if r < 0.45:
		return
	if r < 0.95:
		pen.draw_rect(Rect2(p.floor(), Vector2.ONE), c)
	else:
		pen.draw_circle(p.floor() + Vector2(0.5, 0.5), r, c)


func _strand_rows() -> Array:
	var rows: Array = []
	for s: Array in _strands:
		rows.append_array(_strand_row(s[0], s[1], s[2], s[3], s[4]))
	for h: Array in _hits.values():
		for i in 6:
			var pts := PackedVector2Array()
			var p := Vector2.ZERO
			var h0: float = h[2] + TAU * i / 6.0
			for j in 22:
				pts.append(p)
				p += Vector2.from_angle(h0 + 0.5 + 4.2 * pow(j / 21.0, 2.4)) * Vector2(1.0, 0.66) * 0.86
			rows.append_array(_strand_row(h[0], h[1] + Vector2(0, -3), pts, 2.2, 0.66))
	return rows


func _strand_row(born: float, at: Vector2, pts: PackedVector2Array, w: float, life: float) -> Array:
	var a: float = (t - born) / life
	if a <= 0.0 or a >= 1.0:
		return []
	var hd: float = 1.0 - pow(1.0 - clampf(a / 0.4, 0.0, 1.0), 2.4)
	var tl: float = pow(clampf((a - 0.28) / 0.72, 0.0, 1.0), 1.3)
	var out: Array = []
	var n: int = pts.size()
	var up := Vector2(0, -5.0 * a * a)
	for j in range(0, n * 2 - 1):
		var f: float = j / float(n * 2 - 2)
		if f > hd:
			break
		var env: float = (1.0 - tl) * (1.0 - 0.45 * tl * (1.0 - f))
		env *= 1.0 - 0.6 * smoothstep(hd - 0.3, hd + 0.01, f)
		var r: float = w * (0.5 + 0.75 * sin(PI * clampf(f * 0.75 + 0.05, 0.0, 1.0))) * env * (1.0 + 0.3 * a)
		if r < 0.45:
			continue
		var q: Vector2 = pts[j / 2]
		if j % 2 == 1:
			q = (q + pts[j / 2 + 1]) * 0.5
		out.append([at + q * (0.7 + 0.3 * hd) + up * f, r, a])
	return out


func _draw_haze() -> void:
	if kind != "A" and _hits.is_empty():
		return
	for r: Array in _strand_rows():
		_disc(_pen["haze"], r[0] + Vector2(0, 1), r[1] + 1.6, SMOKE[1])


func _draw_smoke() -> void:
	var pen: Node2D = _pen["smoke"]
	var rows: Array = _strand_rows()
	for r: Array in rows:
		_disc(pen, r[0] + Vector2(0, 0.7), r[1] + 0.9, SMOKE[0])
	for r: Array in rows:
		_disc(pen, r[0], r[1], SMOKE[1])
	for r: Array in rows:
		_disc(pen, r[0] + Vector2(-0.12, -0.3) * r[1], r[1] * 0.7, SMOKE[2])
	for r: Array in rows:
		if r[2] < 0.75:
			_disc(pen, r[0] + Vector2(-0.18, -0.44) * r[1], r[1] * 0.42, SMOKE[3])
	for r: Array in rows:
		if r[2] < 0.42 and r[1] > 2.2:
			_disc(pen, r[0] + Vector2(-0.2, -0.55) * r[1], r[1] * 0.2, SMOKE[4])
	if kind == "C":
		_ribbons(pen, false)


func _draw_ice() -> void:
	var pen: Node2D = _pen["ice"]
	var head: float = travelled(t)
	if t < HOP * 0.9:
		return
	var half: float = {"A": 4.6, "B": 9.0, "C": 4.0}[kind]
	var flat: float = lerpf(1.0, 0.72, absf(_u.x))
	var s0: float = _len * 0.09
	var melt_all: float = clampf((t - HOP - SLIDE - 0.25) / 0.75, 0.0, 1.0)
	var rows: Array = []
	var n: int = int(head - s0)
	for j in n:
		var s: float = s0 + j
		var born: float = _time_of(s)
		var age: float = t - born
		var w: float = half * (1.0 - pow(1.0 - clampf(age / 0.16, 0.0, 1.0), 2.0))
		w *= sqrt(clampf(j / 16.0, 0.0, 1.0)) * (0.5 + 0.5 * sqrt(clampf((head - s) / 12.0, 0.0, 1.0)))
		if kind == "B":
			w *= 0.9 + 0.1 * sin(s * 0.21) + 0.08 * sin(s * 0.47 + 1.1)
		w *= 1.0 - smoothstep(0.0, 1.0, clampf(melt_all * 1.7 - 0.7 * s / _len, 0.0, 1.0))
		if w > 0.4:
			rows.append([_at(s) + Vector2(0, 1), w, s])
	for r: Array in rows:
		_cross(pen, r[0] + Vector2(0, 1), r[1] + 1.0, flat, ICE[0])
	for r: Array in rows:
		_cross(pen, r[0], r[1], flat, ICE[1])
	for r: Array in rows:
		_cross(pen, r[0] - Vector2(0, 0.6), r[1] * 0.68, flat, ICE[2])
	for r: Array in rows:
		var glint: float = fposmod(r[2] - t * 150.0, 58.0)
		if glint < 20.0 and r[1] > half * 0.55:
			var o: float = (0.36 if kind == "B" else 0.2) * r[1]
			_disc(pen, r[0] - _n * o * flat, 1.2 * sin(PI * glint / 20.0), ICE[3])
		if kind == "B":
			var g2: float = fposmod(r[2] - t * 150.0 - 14.0, 58.0)
			if g2 < 11.0 and r[1] > half * 0.6:
				_disc(pen, r[0] + _n * 0.3 * r[1] * flat, 0.95 * sin(PI * g2 / 11.0), ICE[3])


func _cross(pen: Node2D, p: Vector2, w: float, flat: float, c: Color) -> void:
	pen.draw_set_transform(p.floor() + Vector2(0.5, 0.5), 0.0, Vector2(1.0, flat if absf(_u.x) > 0.4 else 1.0))
	pen.draw_circle(Vector2.ZERO, w, c)
	pen.draw_set_transform(Vector2.ZERO)


func _time_of(s: float) -> float:
	var f: float = clampf((s / _len - 0.1) / 0.9, 0.0, 1.0)
	return HOP + (SLIDE + 0.12) * (1.0 - pow(1.0 - f, 1.0 / 1.9))


func _spray(pen: Node2D) -> void:
	var head: float = travelled(t)
	for side: float in [-1.0, 1.0]:
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		for j in range(int(_len * 0.1), int(head) + 1):
			var a: float = (t - _time_of(j)) / 0.36
			if a < 0.0 or a >= 1.0:
				continue
			var speed: float = pow(maxf(0.0, 1.0 - 0.93 * j / _len), 0.4)
			var lob: float = 0.62 + 0.38 * absf(sin(j * 0.19 + side * 0.8)) + 0.12 * sin(j * 0.071)
			var grow: float = sin(PI * pow(a, 0.62)) * smoothstep(_len * 0.1 - 1.0, _len * 0.1 + 26.0, float(j))
			var reach: float = 11.5 * grow * speed * lob
			var up: float = (4.5 if side * _n.y < 0.0 else 2.0) * grow * speed * lob
			inner.append(_at(j) + _n * side * 2.0)
			outer.append(_n * side * reach + Vector2(0, -up))
		_bank(pen, inner, outer, Vector2(0, 1.6), 1.08, SNOW[0])
		_bank(pen, inner, outer, Vector2.ZERO, 1.0, SNOW[1])
		_bank(pen, inner, outer, Vector2(0, -0.6), 0.74, SNOW[2])
		_bank(pen, inner, outer, Vector2(0, -1.0), 0.42, SNOW[3])
	var rows: Array = []
	_powder(pen, rows)
	if t > HOP + SLIDE - 0.04:
		var k: float = (t - HOP - SLIDE + 0.04) / 0.5
		if k < 1.0:
			var arc: Array = []
			var c: Vector2 = _at(travelled(t))
			var turn: float = _u.angle() + TAU * (1.0 - pow(1.0 - minf(1.0, k * 1.2), 2.0))
			for i in 60:
				var f: float = i / 59.0
				var th: float = turn - f * 2.9
				for q in 3:
					var rad: float = 7.0 + (3.0 + 4.0 * k) * q
					arc.append([c + Vector2(cos(th) * rad, sin(th) * rad * 0.62 - 1.6 * q * (1.0 - f)), (3.8 - 0.7 * q) * pow(1.0 - f, 0.8) * (1.0 - smoothstep(0.45, 1.0, k)), k])
			_powder(pen, arc)


func _bank(pen: Node2D, inner: PackedVector2Array, outer: PackedVector2Array, off: Vector2, k: float, c: Color) -> void:
	for j in range(1, inner.size()):
		var a: Vector2 = inner[j - 1] + off
		var b: Vector2 = inner[j] + off
		var q := PackedVector2Array([a, b, b + outer[j] * k, a + outer[j - 1] * k])
		pen.draw_primitive(q, PackedColorArray([c, c, c, c]), PackedVector2Array())


func _powder(pen: Node2D, rows: Array) -> void:
	for r: Array in rows:
		_disc(pen, r[0] + Vector2(0, 1.0), r[1] + 0.5, SNOW[0])
	for r: Array in rows:
		_disc(pen, r[0], r[1], SNOW[1])
	for r: Array in rows:
		_disc(pen, r[0] + Vector2(-0.15, -0.32) * r[1], r[1] * 0.68, SNOW[2])
	for r: Array in rows:
		if r[2] < 0.6:
			_disc(pen, r[0] + Vector2(-0.2, -0.5) * r[1], r[1] * 0.3, SNOW[3])


func _ribbons(pen: Node2D, _front: bool) -> void:
	var end: float = _len
	var wrap: float = 78.0
	var head: float = travelled(t)
	if t > HOP + SLIDE:
		var k: float = clampf((t - HOP - SLIDE) / 0.34, 0.0, 1.0)
		head = maxf(head, end) + wrap * (1.0 - (1.0 - k) * (1.0 - k))
	var c: Vector2 = _at(end) + Vector2(0, -2)
	var turn: float = -1.0 if _u.x < 0.0 else 1.0
	for i in 3:
		var tk: float = clampf((t - HOP - 0.32 - i * 0.05) / (SLIDE + 0.42 + i * 0.03), 0.0, 1.0)
		var tail: float = _len * 0.09 + (end + wrap - _len * 0.09) * tk * tk * (3.0 - 2.0 * tk)
		var span: float = head - tail
		if span < 2.0 or t < HOP * 0.9:
			continue
		var full: float = clampf(span / 50.0, 0.0, 1.0)
		var rows: Array = []
		var n: int = int(span * 1.4) + 1
		for j in n + 1:
			var f: float = float(j) / n
			var s: float = tail + span * f
			var back: float = 1.0 - f
			var v: float = (i - 1) * (3.0 + 6.5 * minf(1.0, back * 2.2)) + sin(s * 0.066 + t * 9.0 + i * 1.5) * 5.0 * pow(back, 0.6) * full
			var p: Vector2
			if s <= end:
				p = _at(s) + _n * v + Vector2(0, -4.0 - 5.0 * back)
			else:
				var a: float = (s - end) / wrap
				var grow: float = smoothstep(0.0, 0.5, a)
				var th: float = _u.angle() + turn * a * TAU * 0.95
				p = (c + _u * 0.0 + Vector2(cos(th) * (15.0 + v * 0.35), sin(th) * (8.0 + v * 0.25))) * grow + (_at(end) + _n * v + Vector2(0, -4.0)) * (1.0 - grow)
			rows.append([p, 3.3 * sin(PI * clampf(0.06 + 0.88 * f, 0.0, 1.0)) * (0.45 + 0.55 * full)])
		for r: Array in rows:
			_disc(pen, r[0] + Vector2(0, 0.8), r[1] + 0.7, AURORA[i][0])
		for r: Array in rows:
			_disc(pen, r[0], r[1], AURORA[i][1])
		for r: Array in rows:
			_disc(pen, r[0] + Vector2(0, -0.45 * r[1]), r[1] * 0.34, AURORA[i][2])


func _draw_top() -> void:
	var pen: Node2D = _pen["top"]
	if kind == "B":
		_spray(pen)
	for f: Array in _flakes:
		_draw_flake(pen, f)
	if t > HOP * 0.86 and t < HOP + 0.24:
		var k: float = (t - HOP * 0.86) / 0.29
		var rows: Array = []
		var c: Vector2 = _at(travelled(HOP))
		var e: float = 1.0 - (1.0 - k) * (1.0 - k)
		for i in 9:
			var th: float = TAU * (i + 0.3 * sin(i * 2.4)) / 9.0
			var big: float = 0.7 + 0.3 * sin(i * 1.9)
			for q in 4:
				var rad: float = (3.0 + 11.0 * e * big) * (0.55 + 0.15 * q)
				rows.append([c + Vector2(cos(th) * rad, sin(th) * rad * 0.55 - 3.0 * sin(PI * k) * big), (3.6 - 0.4 * q) * big * pow(1.0 - k, 0.8), k])
		_powder(pen, rows)


func _draw_flake(pen: Node2D, f: Array) -> void:
	var a: float = (t - f[0]) / f[3]
	if a <= 0.0 or a >= 1.0:
		return
	var g: Array = FLAKE[2 if a < 0.12 or a > 0.82 else (1 if a < 0.25 or a > 0.6 else 0)]
	var p: Vector2 = (f[1] + Vector2(sin(a * 5.0 + f[2]) * 3.0, -4.0 - 15.0 * a)).floor()
	var h: int = g.size() / 2
	for y in g.size():
		for x in g.size():
			if g[y][x] == "#":
				pen.draw_rect(Rect2(p + Vector2(x - h, y - h), Vector2.ONE), Color.WHITE if absi(x - h) + absi(y - h) <= 1 else SMOKE[4])
