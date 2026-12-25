extends "res://tools/proto_20261223/pixie/pixie_fx2.gd"

const PixieMath := preload("res://scripts/pixie_math.gd")
const LEAFR := [Color("74a62e"), Color("a1cf4c"), Color("dcf77e"), Color("fdffe6")]
const GOLDR := [Color("d98a24"), Color("ffc94a"), Color("ffe98f"), Color("fffdf0")]
const LOOK := {
	"a": {"grow": 1.15, "ramp": PINKR, "light": Color(1.0, 0.62, 0.92), "in": Color(1.0, 0.96, 1.0), "out": Color(0.96, 0.46, 0.88), "reach": 5.0, "power": 0.85, "wing": 0.18, "every": 0.20},
	"b": {"grow": 1.22, "ramp": LEAFR, "light": Color(0.74, 0.96, 0.40), "in": Color(1.0, 1.0, 0.86), "out": Color(0.70, 0.96, 0.28), "reach": 6.0, "power": 0.95, "wing": 0.55, "every": 0.14},
	"c": {"grow": 1.30, "ramp": GOLDR, "light": Color(1.0, 0.84, 0.46), "in": Color(1.0, 0.99, 0.90), "out": Color(1.0, 0.76, 0.28), "reach": 8.0, "power": 1.1, "wing": 0.40, "every": 0.10},
}
const EYE := Color(0.35, 0.80, 1.0)
const EYE_PX := [Color("3774a1"), Color("388fa2")]
const BODY := "shader_type canvas_item;\nuniform float white=0.0;\nuniform vec3 lit:source_color=vec3(1.0);\nuniform float sheen=0.0;\nuniform float wing=0.0;\nvarying vec2 v;\nvoid vertex(){v=VERTEX;}\nfloat is(vec3 a,vec3 b){return step(distance(a,b),0.012);}\nvoid fragment(){vec4 t=texture(TEXTURE,UV);if(t.a<0.05)discard;vec3 c=t.rgb;float s=fract(TIME*0.5)*2.6-0.8;vec2 q=floor(v)/64.0;float b=(1.0-smoothstep(0.02,0.08,abs(q.x*0.8+q.y*0.7-s+0.5)))*sheen;float w=max(is(c,vec3(0.6314,0.8118,0.2980)),is(c,vec3(0.4549,0.6510,0.1804)));float hi=is(c,vec3(0.6314,0.8118,0.2980));c=mix(c,vec3(0.93,1.0,0.66),w*wing*(0.55+0.45*hi)*(0.85+0.15*sin(TIME*4.0)));float e=max(is(t.rgb,vec3(0.2157,0.4549,0.6314)),is(t.rgb,vec3(0.2196,0.5608,0.6353)));c=mix(c,vec3(0.20,0.82,1.0),e*sheen);c=mix(c,vec3(1.0),b*0.22);c=mix(c,lit,white);COLOR=vec4(c,t.a);}"

var key := ""
var body: AnimatedSprite2D
var who: Node2D
var bar: Node
var body_mat: ShaderMaterial
var halo: Quad
var glow_lay: Lay
var eye_lay: Lay
var clock := -1.0
var on := false
var ending := -1.0
var glints: Array = []
var next_glint := 0.0
var tips: Array = [[], []]
var eye_trail: Array = [[], []]
var info := {}
var tip_at: Array = [Vector2.ZERO, Vector2.ZERO]
var tip_dir := ""
var steps: Array = []
var flow := 0.0
var base_pos := Vector2.ZERO


func build(player: Node2D, sprite: AnimatedSprite2D) -> void:
	who = player
	body = sprite
	bar = player.get_node("OverheadBar")
	base_pos = sprite.position
	hosts = [{"n": player, "i": 0}]
	setup()
	body_mat = ShaderMaterial.new()
	body_mat.shader = Shader.new()
	body_mat.shader.code = BODY
	halo = Quad.new()
	halo.src = body
	halo.pad = 10.0
	halo.show_behind_parent = true
	var hm := ShaderMaterial.new()
	hm.shader = Shader.new()
	hm.shader.code = HALO.replace("*0.92*power*b;", "*0.92*power*b*(1.0-smoothstep(0.50,0.60,h));").replace("a_at(TEXTURE,UV+d)", "a_at(TEXTURE,(floor(UV/TEXTURE_PIXEL_SIZE)+0.5)*TEXTURE_PIXEL_SIZE+d)")
	halo.material = hm
	halo.visible = false
	body.add_child(halo)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_lay = Lay.new()
	glow_lay.show_behind_parent = true
	glow_lay.scale = Vector2.ONE / player.global_scale
	glow_lay.material = add
	glow_lay.cb = _draw_glow
	player.add_child(glow_lay)
	player.move_child(glow_lay, 0)
	eye_lay = Lay.new()
	eye_lay.scale = Vector2.ONE / player.global_scale
	eye_lay.z_index = 4
	eye_lay.material = add
	eye_lay.cb = _draw_eyes
	player.add_child(eye_lay)


func start(k: String) -> void:
	key = k
	clock = 0.0
	on = true
	ending = -1.0
	flow = 0.0
	steps.clear()
	body_mat.set_shader_parameter("lit", LOOK[k].in)
	(halo.material as ShaderMaterial).set_shader_parameter("inner", LOOK[k].in)
	(halo.material as ShaderMaterial).set_shader_parameter("outer", LOOK[k].out)


func finish() -> void:
	ending = 0.0


func stop() -> void:
	on = false
	clock = -1.0
	glints.clear()
	tips = [[], []]
	eye_trail = [[], []]
	halo.visible = false
	body.material = null
	body.position = base_pos
	who.call("_set_pet_size_mult", 1.0)


func is_big() -> bool:
	return on and clock >= 0.55 and ending < 0.0


func strength() -> float:
	if not on:
		return 0.0
	var s: float = smoothstep(0.45, 0.9, clock)
	return s if ending < 0.0 else s * (1.0 - smoothstep(0.0, 0.4, ending))


func grown() -> float:
	if not on:
		return 0.0
	if ending >= 0.0:
		return 1.0 - smoothstep(0.05, 0.4, ending)
	var q: float = clampf((clock - 0.42) / 0.36, 0.0, 1.0)
	return 1.0 + 2.9 * pow(q - 1.0, 3.0) + 1.9 * pow(q - 1.0, 2.0) if q > 0.0 else 0.0


func facing() -> String:
	var nm: String = body.animation
	var d: String = nm.get_slice("_", nm.get_slice_count("_") - 1)
	return d if ["down", "left", "right", "up"].has(d) else "down"


func art(p: Vector2) -> Vector2:
	return body.global_position + (body.offset + p) * body.global_scale


func look_at_frame() -> Dictionary:
	var tx: Texture2D = body.sprite_frames.get_frame_texture(body.animation, body.frame)
	var id: String = "%s|%d" % [body.animation, body.frame]
	if info.has(id):
		return info[id]
	var im: Image = tx.get_image()
	if im.is_compressed():
		im.decompress()
	var half := Vector2(im.get_size()) * 0.5
	var cols := {}
	var wing: Array = []
	var side: String = facing()
	var ends: Array = [Vector2.ZERO, Vector2.ZERO]
	var top: Array = [-999.0, -999.0]
	for y in im.get_height():
		for x in im.get_width():
			var c: Color = im.get_pixel(x, y)
			if c.a < 0.9:
				continue
			for e: Color in EYE_PX:
				if c.is_equal_approx(e):
					cols[x] = (cols.get(x, []) as Array) + [y]
			if c.g <= c.r or c.g < c.b * 1.6:
				continue
			var p := Vector2(x + 0.5, y + 0.5) - half
			wing.append(p)
			var v: Array = [-p.x - p.y * 0.4, p.x - p.y * 0.4]
			if side == "left" or side == "right":
				var b: float = 1.0 if side == "left" else -1.0
				v = [p.x * b - p.y, p.x * b + p.y * 0.8]
			for i in 2:
				if v[i] > top[i]:
					top[i] = v[i]
					ends[i] = p * 0.94
	var eyes: Array = []
	for x: int in cols:
		var sum := 0.0
		for y: int in cols[x]:
			sum += y + 0.5
		eyes.append(Vector2(x + 0.5, sum / cols[x].size()) - half)
	info[id] = {"eyes": eyes, "ends": ends, "wing": wing}
	return info[id]


func _process(d: float) -> void:
	super(d)
	glow_lay.queue_redraw()
	eye_lay.queue_redraw()
	if not on:
		return
	clock += d
	if ending >= 0.0:
		ending += d
		if ending > 0.6:
			stop()
			return
	var m: float = 1.0 + (float(LOOK[key].grow) - 1.0) * grown()
	who.call("_set_pet_size_mult", m)
	var unit: float = absf(body.scale.y) / m
	body.position = base_pos + Vector2(0, -17.0 * (m - 1.0) * unit)
	bar.call("set_offset", -68.0 - (m - 1.0) * 36.0 * unit - (5.0 * unit * m if is_big() else 0.0))
	for c: Node in who.get_children():
		if c is Sprite2D and String(c.name).begins_with("WeaponOnBack"):
			var b: Sprite2D = c
			if not b.has_meta("fx_set") or not b.position.is_equal_approx(b.get_meta("fx_set")):
				b.set_meta("fx_base", b.position)
			b.position = (b.get_meta("fx_base") as Vector2) - Vector2(0, 20.0 * (m - 1.0) * unit + (6.0 if facing() != "up" else 0.0))
			b.set_meta("fx_set", b.position)
	body.material = body_mat
	var white: float = 0.8 * smoothstep(0.2, 0.45, clock) * (1.0 - smoothstep(0.6, 0.95, clock))
	if ending >= 0.0:
		white = 0.7 * sin(PI * clampf(ending / 0.5, 0.0, 1.0))
	body_mat.set_shader_parameter("white", white)
	body_mat.set_shader_parameter("sheen", strength())
	body_mat.set_shader_parameter("wing", LOOK[key].wing * strength())
	halo.visible = strength() > 0.0
	(halo.material as ShaderMaterial).set_shader_parameter("reach", LOOK[key].reach)
	(halo.material as ShaderMaterial).set_shader_parameter("power", LOOK[key].power * strength())
	if is_big():
		_sparkle(d)
		_trails()
	for g: Dictionary in glints:
		g.t += d
	glints = glints.filter(func(g: Dictionary) -> bool: return g.t < 0.55)


func _sparkle(d: float) -> void:
	next_glint -= d
	if next_glint > 0.0:
		return
	next_glint = LOOK[key].every
	var w: Array = look_at_frame().wing
	if w.size() > 0:
		glints.append({"o": w[randi() % w.size()], "t": 0.0, "r": randi_range(2, 4)})


func _trails() -> void:
	var f: Dictionary = look_at_frame()
	for i in 2:
		tip_at[i] = f.ends[i] if tip_dir != facing() else (tip_at[i] as Vector2).lerp(f.ends[i], 0.06)
		tips[i].push_front(art(tip_at[i]))
		if tips[i].size() > 18:
			tips[i].pop_back()
		if i < f.eyes.size():
			eye_trail[i].push_front(art(f.eyes[i]))
			if eye_trail[i].size() > 9:
				eye_trail[i].pop_back()
		else:
			eye_trail[i].clear()
	tip_dir = facing()
	steps.push_front(who.global_position)
	if steps.size() > 14:
		steps.pop_back()


func _draw_glow(ci: Node2D) -> void:
	if not on:
		return
	var l: Color = LOOK[key].light
	var s: float = strength()
	var br: float = 0.92 + 0.08 * sin(t * 3.2)
	var up: float = clampf(clock / 0.5, 0.0, 1.0) * (1.0 - s) if ending < 0.0 else 0.0
	glow(ci, Vector2(0, -8), 26.0 + 22.0 * up, Color(l, 0.55 * up))
	glow(ci, Vector2(0, -12), 56.0 * br, Color(l, 0.32 * s))
	ci.draw_set_transform(Vector2(0, 15), 0.0, Vector2(1.0, 0.42))
	glow(ci, Vector2.ZERO, 38.0 * br, Color(l, 0.42 * s))
	var q: float = (clock - 0.45) / 0.55
	if q > 0.0 and q < 1.0 and ending < 0.0:
		glow(ci, Vector2.ZERO, 24.0 + 60.0 * (1.0 - pow(1.0 - q, 3.0)), Color(l, 0.95 * (1.0 - q)))
	ci.draw_set_transform(Vector2.ZERO)
	if q > 0.0 and q < 1.0 and ending < 0.0:
		glow(ci, Vector2(0, -10), 34.0 + 30.0 * q, Color(LOOK[key].in, 0.8 * (1.0 - q) * (1.0 - q)))


func _draw_eyes(ci: Node2D) -> void:
	if not is_big():
		return
	var a: float = (0.88 + 0.12 * sin(t * 7.0)) * strength()
	var c: Color = EYE
	var es: Array = look_at_frame().eyes
	for i in es.size():
		var p: Vector2 = art(es[i]) - who.global_position
		var o: float = 0.0 if es.size() < 2 else (-1.0 if i == 0 else 1.0)
		if es.size() < 2:
			o = -1.0 if facing() == "left" else 1.0
		glow(ci, p + Vector2(o * 0.8, 0), 3.4, Color(c, 0.30 * a))
		ci.draw_set_transform(p + Vector2(o * 5.2, 0), 0.0, Vector2(1.0, 0.20))
		glow(ci, Vector2.ZERO, 5.6, Color(c, 0.85 * a))
		ci.draw_set_transform(Vector2.ZERO)
		var tr: Array = eye_trail[i]
		if tr.size() > 4 and tr[0].distance_to(tr[-1]) > 7.0:
			var pts: Array = []
			for v: Vector2 in tr:
				pts.append(v - who.global_position)
			for j in pts.size() - 1:
				ci.draw_line(pts[j], pts[j + 1], Color(c, 0.7 * a * (1.0 - j / float(pts.size()))), 1.8 * (1.0 - j / float(pts.size())))


func _px(ci: CanvasItem, p: Vector2, x: int, y: int, c: Color) -> void:
	ci.draw_rect(Rect2((p / K).floor() * K + Vector2(x, y) * K, Vector2.ONE * K), c)


func _glint(ci: CanvasItem, p: Vector2, r: int, c: Color, a: float = 1.0) -> void:
	for i in range(-r, r + 1):
		var e: float = absf(i) / float(r + 1)
		var col: Color = Color.WHITE.lerp(c, e)
		col.a = a
		_px(ci, p, i, 0, col)
		_px(ci, p, 0, i, col)
	if r > 2:
		for s: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			_px(ci, p, s.x, s.y, Color(c, a))


func _draw_host(ci: Node2D, _h: Dictionary, back: bool) -> void:
	if not on:
		return
	var ramp: Array = LOOK[key].ramp
	var s: float = strength()
	var at: Vector2 = who.global_position
	if clock < 0.9 and ending < 0.0:
		var g: float = clampf(clock / 0.12, 0.0, 1.0) * (1.0 - smoothstep(0.62, 0.9, clock))
		var rise: float = clampf(clock / 0.7, 0.0, 1.0)
		var rx: float = 21.0 - 5.0 * rise
		for k in 2:
			orbit_band(ci, Vector2(0, 13.0 - (12.0 * k + 8.0) * rise), rx, rx * 0.34, clock * 11.0 + PI * k, 2.8, 2.6, ramp, back, 0.0, g)
	if s <= 0.0:
		return
	if back:
		var far: float = (steps[0] as Vector2).distance_to(steps[-1]) if steps.size() > 1 else 0.0
		flow = move_toward(flow, 1.0 if far > 10.0 and is_big() else 0.0, 0.07)
		if flow > 0.0 and key != "a":
			for i in 2:
				var pts: Array = []
				for j in tips[i].size():
					pts.append(tips[i][j] - at + Vector2(0, sin(j * 0.5 - t * 9.0 + i * 2.0) * 1.6 * j / 18.0))
				band(ci, pts, 2.2, ramp, 0.8 * s * flow)
	if key == "c":
		orbit_band(ci, Vector2(0, 6), 21.0, 6.5, t * 3.0, 2.4, 2.2, ramp, back, 0.08, 0.9 * s)
		orbit_band(ci, Vector2(0, 6), 21.0, 6.5, t * 3.0 + PI, 2.4, 2.2, ramp, back, 0.08, 0.9 * s)
	if back:
		return
	for g: Dictionary in glints:
		var w: float = sin(PI * g.t / 0.55)
		var p: Vector2 = art(g.o) - at
		glow(ci, p, 8.0 * w, Color(LOOK[key].in, 0.5 * w))
		_glint(ci, p, maxi(1, int(round(g.r * w))), ramp[2], minf(1.0, w * 1.6))


func _draw_top(_ci: Node2D) -> void:
	pass
