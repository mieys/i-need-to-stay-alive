extends Node2D


const TEXEL := 0.903
const VP := 288
const FEET := 15.0
const T := 0.24
const C_BLACK := Color("0a0412")
const C_DARK := Color("220e38")
const C_MID := Color("44206c")
const C_CORE := Color("7644b2")
const C_LIGHT := Color("bc96f0")

const WING_OPEN: Array[Vector2] = [Vector2(9, 2), Vector2(15, 13), Vector2(9, 24), Vector2(-5, 35), Vector2(-4, 27), Vector2(-12, 28), Vector2(-9, 20), Vector2(-17, 19), Vector2(-11, 11), Vector2(-16, 4)]
const WING_FOLD: Array[Vector2] = [Vector2(10, 2), Vector2(9, 8), Vector2(-6, 12), Vector2(-34, 15), Vector2(-25, 11), Vector2(-31, 10), Vector2(-20, 8), Vector2(-26, 6), Vector2(-15, 5), Vector2(-17, 2)]

const GHOST_SHADER := "shader_type canvas_item;
uniform vec4 fill : source_color;
uniform vec4 rim : source_color;
uniform float a = 1.0;
void fragment() {
	vec2 s = TEXTURE_PIXEL_SIZE;
	float c = step(0.5, texture(TEXTURE, UV).a);
	float n = min(min(texture(TEXTURE, UV + vec2(s.x, 0.0)).a, texture(TEXTURE, UV - vec2(s.x, 0.0)).a), min(texture(TEXTURE, UV + vec2(0.0, s.y)).a, texture(TEXTURE, UV - vec2(0.0, s.y)).a));
	vec4 col = n < 0.5 ? rim : fill;
	COLOR = vec4(col.rgb, c * a);
}"

var kind := "B"
var player: Node2D
var from: Vector2
var to: Vector2
var t := 0.0
var _pen: Node2D
var _show: Sprite2D
var _vp: SubViewport
var _u: Vector2
var _n: Vector2
var _len := 0.0
var _o: Vector2
var _ghosts: Array = []
var _next := 0


func start() -> void:
	z_index = 0
	_u = (to - from).normalized()
	_n = Vector2(-_u.y, _u.x)
	_len = from.distance_to(to) / TEXEL
	_vp = SubViewport.new()
	_vp.size = Vector2i(VP, VP)
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_pen = Node2D.new()
	_vp.add_child(_pen)
	_pen.draw.connect(_paint)
	_show = Sprite2D.new()
	_show.texture = _vp.get_texture()
	_show.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_show.scale = Vector2.ONE * TEXEL
	add_child(_show)
	_show.global_position = (from + to) * 0.5
	_o = Vector2(VP, VP) * 0.5 - _u * _len * 0.5


func step(dt: float) -> void:
	t += dt
	if kind == "A":
		_step_ghosts()
	else:
		_pen.queue_redraw()
	if kind == "D":
		_sink()


func _head() -> float:
	return _len * clampf(t / T, 0.0, 1.0)


func _at(u: float, v: float) -> Vector2:
	return _o + _u * u + _n * v


func _disc(p: Vector2, r: float, c: Color) -> void:
	if r <= 0.35:
		return
	if r < 0.9:
		_pen.draw_rect(Rect2(p.floor(), Vector2.ONE), c)
	else:
		_pen.draw_circle(p.floor() + Vector2(0.5, 0.5), r, c)


func _paint() -> void:
	match kind:
		"B":
			_paint_tail()
		"C":
			_paint_hawk()
		"D":
			_paint_ink()


func _strand(tail: float, head: float, off: Callable, wide: Callable, c: Color, grow: float, f0: float = 0.0, f1: float = 1.0) -> void:
	var span: float = head - tail
	if span < 2.0:
		return
	var n: int = int(span * 1.5)
	for i in n + 1:
		var f: float = float(i) / float(n)
		if f < f0 or f > f1:
			continue
		var r: float = wide.call(f)
		if r <= 0.0:
			continue
		_disc(_at(tail + span * f, off.call(f, tail + span * f)), r + grow, c)


func _paint_tail() -> void:
	var half: float = lerpf(6.0, 10.0, absf(_u.x))
	var rows: Array = [[-0.72, 0.00, 0.42], [0.74, 0.03, 0.46], [0.02, 0.07, 0.62]]
	var head: float = maxf(0.0, _head() - 5.0)
	var sets: Array = []
	for i in rows.size():
		var r: Array = rows[i]
		var k: float = clampf((t - 0.05 - r[1]) / 0.27, 0.0, 1.0)
		var tail: float = _len * k * k * (3.0 - 2.0 * k)
		var off := func(f: float, s: float) -> float:
			return r[0] * half * (0.62 + 0.38 * (1.0 - f)) + sin(s * 0.075 - t * 16.0 + float(i) * 2.1) * 2.6 * (1.0 - f)
		var full: float = clampf((head - tail) / 40.0, 0.0, 1.0)
		var wide := func(f: float) -> float:
			return half * r[2] * pow(f, 0.85) * full * (1.0 - 0.55 * smoothstep(0.86, 1.0, f))
		sets.append([tail, off, wide])
	for s: Array in sets:
		_strand(s[0], head, s[1], s[2], C_BLACK, 1.1)
	for s: Array in sets:
		_strand(s[0], head, s[1], s[2], C_DARK, 0.0)
	for s: Array in sets:
		var w: Callable = s[2]
		_strand(s[0], head, s[1], func(f: float) -> float: return w.call(f) * 0.58, C_MID, 0.0, 0.18)
	for s: Array in sets:
		var w2: Callable = s[2]
		_strand(s[0], head, s[1], func(f: float) -> float: return minf(1.2, w2.call(f) * 0.24), C_CORE, 0.0, 0.42)


func _poly(pts: PackedVector2Array, c: Color, outline: bool) -> void:
	if outline:
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_pen.draw_set_transform(d)
			_pen.draw_colored_polygon(pts, C_BLACK)
		_pen.draw_set_transform(Vector2.ZERO)
	else:
		_pen.draw_colored_polygon(pts, c)


func _wing(open: float, size: float, side: float, shrink: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var mid := Vector2.ZERO
	for i in WING_OPEN.size():
		mid += WING_FOLD[i].lerp(WING_OPEN[i], open)
	mid /= float(WING_OPEN.size())
	mid.x += 4.0
	for i in WING_OPEN.size():
		var p: Vector2 = mid + (WING_FOLD[i].lerp(WING_OPEN[i], open) - mid) * shrink
		out.append(_at(_head() + p.x * size, p.y * side * size))
	return out


func _paint_hawk() -> void:
	var open: float
	var size := 1.0
	if t < 0.05:
		open = lerpf(0.35, 1.0, t / 0.05)
		size = lerpf(0.6, 1.0, t / 0.05)
	elif t < 0.17:
		open = 1.0 - 0.72 * smoothstep(0.05, 0.12, t)
	elif t < T + 0.03:
		open = 0.28 + 0.72 * smoothstep(0.17, T + 0.02, t)
	else:
		open = 1.0
		size = 1.0 - smoothstep(T + 0.05, T + 0.16, t)
	var k: float = clampf((t - 0.05) / 0.32, 0.0, 1.0)
	var tail: float = _len * k * k * (3.0 - 2.0 * k)
	var tip: float = lerpf(15.0, 30.0, open) * size
	for side: float in [-1.0, 1.0]:
		var off := func(f: float, _s: float) -> float: return side * (tip * f * 0.5 + 8.0 + 3.0 * sin(f * PI))
		var wide := func(f: float) -> float: return 2.4 * sin(clampf(f, 0.0, 1.0) * PI * 0.55)
		_strand(tail, _head() - 14.0, off, wide, C_BLACK, 1.0)
		_strand(tail, _head() - 14.0, off, wide, C_MID, 0.0)
	if size <= 0.12:
		return
	var body := PackedVector2Array()
	for p: Vector2 in [Vector2(19, 0), Vector2(15, 4), Vector2(8, 5), Vector2(-14, 4), Vector2(-28, 8), Vector2(-25, 0), Vector2(-28, -8), Vector2(-14, -4), Vector2(8, -5), Vector2(15, -4)]:
		body.append(_at(_head() + p.x * size, p.y * size))
	for side: float in [-1.0, 1.0]:
		_poly(_wing(open, size, side, 1.0), C_BLACK, true)
	_poly(body, C_BLACK, true)
	for side: float in [-1.0, 1.0]:
		var w: PackedVector2Array = _wing(open, size, side, 1.0)
		_poly(w, C_DARK, false)
		_poly(_wing(open, size, side, 0.66), C_MID, false)
		_pen.draw_polyline(w.slice(0, 4), C_CORE, 2.0)
		_pen.draw_polyline(w.slice(1, 4), C_LIGHT, 1.0)
	_poly(body, C_DARK, false)
	_poly(PackedVector2Array([_at(_head() + 24.0 * size, 0.0), _at(_head() + 17.0 * size, 3.0 * size), _at(_head() + 17.0 * size, -3.0 * size)]), C_LIGHT, true)
	_poly(PackedVector2Array([_at(_head() + 24.0 * size, 0.0), _at(_head() + 17.0 * size, 3.0 * size), _at(_head() + 17.0 * size, -3.0 * size)]), C_LIGHT, false)


func _oval(p: Vector2, rx: float, c: Color) -> void:
	if rx < 3.0:
		return
	var pts := PackedVector2Array()
	for i in 28:
		pts.append(p + Vector2.from_angle(TAU * float(i) / 28.0) * Vector2(rx, maxf(1.0, rx * 0.42)))
	_pen.draw_colored_polygon(pts, c)


func _paint_ink() -> void:
	var down := Vector2(0, FEET / TEXEL - 1.0)
	_o += down
	var head: float = _head()
	var a: float = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.12, 0.34, t)) * 17.0
	var b: float = smoothstep(T - 0.05, T + 0.02, t) * (1.0 - smoothstep(T + 0.08, T + 0.24, t)) * 19.0
	var m: float = smoothstep(0.03, 0.07, t) * (1.0 - smoothstep(T, T + 0.05, t)) * 12.0
	var k: float = clampf((t - 0.08) / 0.27, 0.0, 1.0)
	var tail: float = _len * k * k * (3.0 - 2.0 * k)
	var off := func(f: float, s: float) -> float: return sin(s * 0.08 + 0.6) * 2.4 * sin(f * PI)
	var wide := func(f: float) -> float: return 4.6 * pow(f, 0.7)
	for l: Array in [[C_BLACK, 1.2, 1.0], [C_DARK, 0.0, 0.0], [C_MID, -2.0, -4.0], [C_CORE, -3.7, -8.5]]:
		_oval(_at(0, 0), a + l[2] if a > 0.5 else 0.0, l[0])
		_strand(tail, head, off, func(f: float) -> float: return maxf(0.0, wide.call(f) + l[1]), l[0], 0.0)
		_oval(_at(head, 0), m + l[2] if m > 0.5 else 0.0, l[0])
		_oval(_at(_len, 0), b + l[2] if b > 0.5 else 0.0, l[0])
	_o -= down


func _sink() -> void:
	var s: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	if not s.has_meta("fd_s"):
		s.set_meta("fd_s", s.scale)
		s.set_meta("fd_p", s.position)
	var k: float = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(T - 0.02, T + 0.08, t))
	var base: Vector2 = s.get_meta("fd_s")
	s.scale = base * Vector2(1.0 + 0.15 * k, 1.0 - k)
	s.position = (s.get_meta("fd_p") as Vector2) + Vector2(0, FEET * 2.0 * k)
	s.visible = k < 0.93
	s.self_modulate = Color.WHITE.lerp(C_MID, minf(1.0, k * 2.0))


func _step_ghosts() -> void:
	var at: Array = [0.0, 0.24, 0.48, 0.72]
	var rims: Array = [C_MID, C_CORE, C_CORE, C_LIGHT]
	while _next < 4 and t / T >= at[_next]:
		var ps: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
		var g := Sprite2D.new()
		g.texture = ps.sprite_frames.get_frame_texture(ps.animation, ps.frame)
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = GHOST_SHADER
		m.set_shader_parameter("fill", C_DARK)
		m.set_shader_parameter("rim", rims[_next])
		g.material = m
		add_child(g)
		g.global_scale = ps.global_scale
		g.offset = ps.offset
		g.global_position = ps.global_position - player.global_position + from.lerp(to, at[_next])
		_ghosts.append([g, 0.16 + 0.06 * float(_next)])
		_next += 1
	for e: Array in _ghosts:
		var left: float = clampf(1.0 - (t - float(e[1])) / 0.16, 0.0, 1.0)
		(e[0].material as ShaderMaterial).set_shader_parameter("a", ceilf(left * 4.0) / 4.0 * 0.85)


func finish() -> void:
	if kind == "D":
		var s: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
		s.scale = s.get_meta("fd_s")
		s.position = s.get_meta("fd_p")
		s.visible = true
		s.self_modulate = Color.WHITE
	queue_free()
