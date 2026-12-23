extends Node2D

const K := 0.9
const ORCHID := Color("e06bd0")
const PINK := Color("ffc4f0")
const WHITE := Color("fffafc")
const GOLD := Color("ffe08a")
const BLUE := Color("6fc4ff")
const GREEN := Color("8fe86a")
const RED := Color("ff7a8a")
const SIL := "shader_type canvas_item;\nvarying vec4 v;\nvoid vertex(){v=COLOR;}\nvoid fragment(){float a=texture(TEXTURE,UV).a;if(a<0.5)discard;COLOR=v;}"

var parts: Array = []
var motes: Array = []
var orbs: Array = []
var orb_t := -1.0
var orb_pick := -1
var pick_t := 0.0
var edges: Array = []
var font: Font = load("res://assets/fonts/m5x7.ttf")
var mat := ShaderMaterial.new()


class Edge extends Node2D:
	var src: Node2D
	var col := Color.WHITE
	var born := 0.0
	var full := 0.0
	var life := 99.0
	var ring := true

	func _process(d: float) -> void:
		born += d
		if born > life or not is_instance_valid(src):
			queue_free()
			return
		queue_redraw()

	func _tex() -> Texture2D:
		if src is AnimatedSprite2D:
			return (src as AnimatedSprite2D).sprite_frames.get_frame_texture(src.animation, src.frame)
		return (src as Sprite2D).texture

	func _draw() -> void:
		var t: Texture2D = _tex()
		if t == null:
			return
		var flip: bool = src.get("flip_h")
		var sz: Vector2 = t.get_size()
		var o: Vector2 = src.get("offset") - (sz * 0.5 if src.get("centered") else Vector2.ZERO)
		if flip:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
		if ring:
			var pulse: float = 0.5 + 0.5 * sin(born * 6.0)
			var c: Color = col.lerp(Color("ffe2f8"), floorf(pulse * 3.0) / 3.0 * 0.7)
			c.a = clampf((life - born) / 0.4, 0.0, 1.0)
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_texture(t, o + d * maxf(1.0, 0.9 / maxf(0.01, absf(global_scale.y))), c)
		if full > 0.0 and born < full:
			draw_texture(t, o, Color(col.lerp(Color.WHITE, 0.5), 0.5 * (1.0 - born / full)))


func _ready() -> void:
	top_level = true
	z_index = 60
	process_priority = 900
	mat.shader = Shader.new()
	mat.shader.code = SIL


func edge(src: Node2D, col: Color, life: float, ring: bool, full: float) -> void:
	var e := Edge.new()
	e.src = src
	e.col = col
	e.life = life
	e.ring = ring
	e.full = full
	e.material = mat
	e.show_behind_parent = ring and full <= 0.0
	src.add_child(e)
	if ring:
		edges.append(e)


func puff(p: Vector2, v: Vector2, life: float, col: Color, size: int = 2, grav: float = 0.0, kind: String = "star") -> void:
	parts.append({"p": p, "v": v, "l": life, "a": 0.0, "c": col, "s": size, "g": grav, "k": kind})


func pop(p: Vector2, col: Color) -> void:
	puff(p, Vector2.ZERO, 0.2, col, 4)
	for i in 3:
		var a: float = TAU * (i + randf() * 0.5) / 3.0
		puff(p, Vector2.from_angle(a) * randf_range(30, 52), randf_range(0.22, 0.34), PINK if i % 2 else col, 2)


func send(from: Vector2, to: Node2D, delay: float, col: Color, done: Callable, lift: float = 34.0) -> void:
	motes.append({"f": from, "to": to, "t": -delay, "c": col, "d": done, "h": lift})


func wish_open(count: int = 3) -> void:
	orb_t = 0.0
	orb_pick = -1
	pick_t = 0.0
	orbs.resize(count)


func wish_pick(i: int) -> void:
	orb_pick = i


func orb_pos(i: int) -> Vector2:
	var host: Vector2 = get_parent().global_position
	var e: float = clampf(orb_t / 0.3, 0.0, 1.0)
	e = 1.0 - (1.0 - e) * (1.0 - e)
	var x: float = (i - 1) * 25.0 * e
	return host + Vector2(x, -20.0 - (34.0 + (7.0 if i == 1 else 0.0)) * e + sin(orb_t * 3.0 + i) * 1.2)


func _process(delta: float) -> void:
	for p: Dictionary in parts:
		p.a += delta
		p.v.y += p.g * delta
		p.v *= 1.0 - 1.6 * delta
		p.p += p.v * delta
	parts = parts.filter(func(p: Dictionary) -> bool: return p.a < p.l)
	for m: Dictionary in motes:
		m.t += delta
		if m.t < 0.0 or not is_instance_valid(m.to):
			continue
		var q: float = clampf(m.t / 0.42, 0.0, 1.0)
		var e: float = q * q * (3.0 - 2.0 * q)
		m.p = m.f.lerp(m.to.global_position, e) - Vector2(0, sin(PI * q) * m.h)
		puff(m.p + Vector2(randf_range(-1, 1), randf_range(-1, 1)), Vector2(0, 8), 0.28, m.c, 2)
		if q >= 1.0:
			m.d.call()
			m.t = 99.0
	motes = motes.filter(func(m: Dictionary) -> bool: return m.t < 90.0)
	if orb_t >= 0.0:
		orb_t += delta
		if orb_pick >= 0:
			pick_t += delta
			if pick_t > 0.55:
				orb_t = -1.0
	queue_redraw()


func px(c: Vector2, x: int, y: int, w: int, h: int, col: Color) -> void:
	draw_rect(Rect2((c + Vector2(x, y) * K), Vector2(w, h) * K), col)


func star(c: Vector2, s: int, col: Color) -> void:
	c = (c / K).round() * K
	if s <= 1:
		px(c, 0, 0, 1, 1, col)
		return
	var r: int = s - 1
	px(c, -r, 0, r * 2 + 1, 1, col)
	px(c, 0, -r, 1, r * 2 + 1, col)
	if s >= 4:
		px(c, -1, -1, 3, 3, col)
	px(c, 0, 0, 1, 1, WHITE)


const GLYPH := [
	["......#", ".....##", "....##.", "#..##..", ".###...", "..##...", ".#..#.."],
	[".......", ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."],
	["...#...", "...#...", ".#####.", "..###..", ".#####.", ".##.##.", ".#...#."],
]
const DISC := ["....#####....", "..#########..", ".###########.", ".###########.", "#############", "#############", "#############", "#############", "#############", ".###########.", ".###########.", "..#########..", "....#####...."]


func orb(c: Vector2, i: int, alpha: float, grow: float, label: bool) -> void:
	var cols := [Color("d8455f"), Color("4fae4a"), Color("e0a83a")]
	var base: Color = cols[i]
	var k: float = K * grow
	c = (c / K).round() * K
	for y in 13:
		for x in 13:
			if DISC[y][x] != "#":
				continue
			var rim: bool = x == 0 or y == 0 or x == 12 or y == 12 or DISC[y][x - 1] != "#" or DISC[y][x + 1] != "#" or DISC[y - 1][x] != "#" or DISC[y + 1][x] != "#"
			var col: Color = base.darkened(0.45) if rim else (base.lightened(0.28) if x + y < 9 else base)
			draw_rect(Rect2(c + Vector2(x - 6.5, y - 6.5) * k, Vector2.ONE * k), Color(col, alpha))
	for y in 7:
		for x in 7:
			if GLYPH[i][y][x] == "#":
				draw_rect(Rect2(c + Vector2(x - 3.5, y - 3.5) * k, Vector2.ONE * k), Color(WHITE, alpha))
	if label:
		draw_set_transform(c + Vector2(-2.6, -8.0), 0.0, Vector2.ONE * 0.75)
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_string(font, d, ["Q", "E", "R"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.12, 0.06, 0.14, alpha))
		draw_string(font, Vector2.ZERO, ["Q", "E", "R"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	for p: Dictionary in parts:
		var q: float = p.a / p.l
		if p.k == "plus":
			var c: Vector2 = (p.p / K).round() * K
			var col: Color = Color(p.c, 1.0 if q < 0.7 else 0.55)
			px(c, -2, -1, 5, 2, col)
			px(c, -1, -2, 2, 5, col)
		else:
			var s: int = p.s if q < 0.45 else maxi(1, p.s - 1) if q < 0.75 else 1
			star(p.p, s, p.c)
	for m: Dictionary in motes:
		if m.t >= 0.0 and m.has("p"):
			star(m.p, 4, m.c)
	if orb_t >= 0.0:
		for i in orbs.size():
			var a: float = clampf(orb_t / 0.15, 0.0, 1.0)
			if orb_pick < 0:
				orb(orb_pos(i), i, a, 1.0, orb_t > 0.3)
			elif orb_pick == i:
				var q: float = clampf(pick_t / 0.45, 0.0, 1.0)
				var home: Vector2 = orb_pos(i).lerp(get_parent().global_position + Vector2(0, -66), q)
				orb(home, i, 1.0, 1.0 + (0.5 if q > 0.35 else 0.0) + (0.5 if q > 0.75 else 0.0), false)
			else:
				orb(orb_pos(i), i, clampf(1.0 - pick_t / 0.2, 0.0, 1.0), 1.0, false)
