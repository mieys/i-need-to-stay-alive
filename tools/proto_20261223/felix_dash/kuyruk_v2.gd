extends Node2D


const TEXEL := 0.903
const VP := 288
const T := 0.24
const C_BLACK := Color("0a0412")
const C_DARK := Color("220e38")
const C_MID := Color("44206c")
const C_CORE := Color("7644b2")
const C_LIGHT := Color("bc96f0")
const RX := 19.0
const RY := 8.0
const WRAP := 62.0

const STRANDS := [[-0.95, 0.00, 0.34, 0.27, 11.0], [-0.42, 0.06, 0.50, 0.30, 3.0], [0.08, 0.09, 0.62, 0.33, -5.0], [0.56, 0.03, 0.46, 0.28, 5.0], [1.0, 0.05, 0.32, 0.25, 13.0]]
const FEATHER: Array[Vector2] = [Vector2(8, 0), Vector2(3, 3), Vector2(-4, 2.4), Vector2(-9, 0), Vector2(-4, -1.6), Vector2(3, -2.4)]
const FEATHERS := [[0.14, -1.0, 0.4], [0.30, 1.0, -0.5], [0.46, -1.0, 0.7], [0.62, 1.0, -0.3], [0.80, -1.0, 0.5]]

var kind := "1"
var player: Node2D
var from: Vector2
var to: Vector2
var t := 0.0
var _pens: Array[Node2D] = []
var _u: Vector2
var _n: Vector2
var _len := 0.0
var _o: Vector2
var _half := 8.0


func start() -> void:
	_u = (to - from).normalized()
	_n = Vector2(-_u.y, _u.x)
	if _n.y < 0.0:
		_n = -_n
	_len = from.distance_to(to) / TEXEL
	_half = lerpf(6.5, 10.5, absf(_u.x))
	_o = Vector2(VP, VP) * 0.5 - _u * _len * 0.5
	for z in [0, 2]:
		var vp := SubViewport.new()
		vp.size = Vector2i(VP, VP)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var pen := Node2D.new()
		vp.add_child(pen)
		_pens.append(pen)
		var s := Sprite2D.new()
		s.texture = vp.get_texture()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * TEXEL
		s.z_index = z
		add_child(s)
		s.global_position = (from + to) * 0.5
	_pens[0].draw.connect(_paint.bind(0))
	_pens[1].draw.connect(_paint.bind(1))


func step(dt: float) -> void:
	t += dt
	for p in _pens:
		p.queue_redraw()


func finish() -> void:
	queue_free()


func _head() -> float:
	if t <= T or kind != "3":
		return maxf(0.0, _len * minf(1.0, t / T) - 4.0)
	var k: float = clampf((t - T) / 0.15, 0.0, 1.0)
	return _len - 4.0 + WRAP * (1.0 - (1.0 - k) * (1.0 - k))


func _tail(lag: float, dur: float) -> float:
	var k: float = clampf((t - 0.05 - lag) / dur, 0.0, 1.0)
	var e: float = k * k * (3.0 - 2.0 * k)
	if kind != "3":
		return _len * e
	var k2: float = clampf((t - 0.05 - lag) / (dur + 0.12), 0.0, 1.0)
	return (_len + WRAP) * k2 * k2 * (3.0 - 2.0 * k2)


func _spot(s: float, v: float) -> Array:
	var stop: float = _len - 4.0
	if kind != "3" or s <= stop:
		return [_o + _u * s + _n * v, 0]
	var a: float = (s - stop) / WRAP
	var turn: float = -1.0 if _u.x < 0.0 else 1.0
	var th: float = _u.angle() + turn * a * TAU * 0.62
	var grow: float = smoothstep(0.0, 0.22, a)
	var c: Vector2 = _o + _u * _len + Vector2(0, 3)
	var p: Vector2 = c + Vector2(cos(th) * (RX + v * 0.35), sin(th) * (RY + v * 0.3)) * grow + _n * v * (1.0 - grow)
	return [p, 1 if sin(th) > 0.05 and grow > 0.6 else 0]


func _paint(layer: int) -> void:
	var head: float = _head()
	var loose: float = maxf(0.0, t - T)
	var rows: Array = []
	for i in STRANDS.size():
		var r: Array = STRANDS[i]
		var tail: float = minf(_len + WRAP, _tail(r[1], r[3]) + float(r[4]) * (1.0 - smoothstep(0.1, 0.3, t)))
		var span: float = head - tail
		if span < 2.0:
			continue
		var full: float = clampf(span / 34.0, 0.0, 1.0)
		var pts := PackedVector2Array()
		var rad := PackedFloat32Array()
		var lay := PackedByteArray()
		var n: int = int(span * 1.5) + 1
		for j in n + 1:
			var f: float = float(j) / float(n)
			var s: float = tail + span * f
			var back: float = 1.0 - f
			var v: float = r[0] * _half * (0.5 + 0.55 * back)
			v += sin(s * 0.082 + t * 19.0 + float(i) * 0.7) * 4.6 * pow(back, 0.8) * full
			var q: Array = _spot(s, v)
			var p: Vector2 = q[0]
			if kind != "3":
				p.y += minf(loose * 95.0, 13.0) * pow(back, 1.4)
			pts.append(p)
			var w: float = _half * r[2] * pow(f, 0.8) * full * (1.0 - 0.5 * smoothstep(0.86, 1.0, f))
			if kind == "3" and s > _len:
				w = minf(w, 2.7 * sin(PI * clampf(f, 0.0, 1.0)))
			rad.append(w)
			lay.append(q[1])
		rows.append([pts, rad, lay, i])
	for pass_i in 5:
		for r: Array in rows:
			var n2: int = (r[0] as PackedVector2Array).size()
			for j in n2:
				if r[2][j] != layer:
					continue
				var f: float = float(j) / float(n2)
				var w: float = r[1][j]
				var p: Vector2 = r[0][j]
				match pass_i:
					0: _disc(layer, p, w + 1.1, C_BLACK)
					1: _disc(layer, p, w, C_DARK)
					2: if f > 0.14: _disc(layer, p + Vector2(0, -w * 0.18), w * 0.6, C_MID)
					3: if f > 0.32: _disc(layer, p + Vector2(0, -w * 0.34), minf(1.6, w * 0.32), C_CORE)
					4: if f > 0.55 and r[3] in [0, 2] and (kind != "3" or t < T + 0.03): _disc(layer, p + Vector2(0, -w * 0.5), 0.6 if w > 2.0 else 0.0, C_LIGHT)
	if kind == "2" and layer == 0:
		_feathers()


func _disc(layer: int, p: Vector2, r: float, c: Color) -> void:
	if r <= 0.35:
		return
	if r < 0.9:
		_pens[layer].draw_rect(Rect2(p.floor(), Vector2.ONE), c)
	else:
		_pens[layer].draw_circle(p.floor() + Vector2(0.5, 0.5), r, c)


func _feathers() -> void:
	for i in FEATHERS.size():
		var d: Array = FEATHERS[i]
		var age: float = t - T * d[0] - 0.05
		if age <= 0.0:
			continue
		var k: float = age / 0.36
		if k >= 1.0:
			continue
		var out: float = 1.0 - (1.0 - k) * (1.0 - k)
		var p: Vector2 = _o + _u * (_len * d[0] + 16.0 * out) + _n * d[1] * (_half * 0.7 + 9.0 * out) + Vector2(0, 7.0 * k * k)
		var ang: float = _u.angle() + d[2] * (0.5 + 1.6 * k)
		var size: float = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.55, 1.0, k))
		if size < 0.25:
			continue
		var big := PackedVector2Array()
		var small := PackedVector2Array()
		for q in FEATHER:
			big.append(p + (q * Vector2(size, maxf(size, 0.6))).rotated(ang))
			small.append(p + (q * Vector2(size, maxf(size, 0.6)) * 0.55).rotated(ang))
		for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_pens[0].draw_set_transform(o)
			_pens[0].draw_colored_polygon(big, C_BLACK)
		_pens[0].draw_set_transform(Vector2.ZERO)
		_pens[0].draw_colored_polygon(big, C_DARK)
		_pens[0].draw_colored_polygon(small, C_MID)
		_pens[0].draw_line(p + Vector2(-6.0 * size, 0).rotated(ang), p + Vector2(6.0 * size, 0).rotated(ang), C_CORE, 1.0)
