extends Node

const K := 0.9
const PINKR := [Color("a637ae"), Color("ec6fd6"), Color("ffb8ee"), Color("fffafd")]
const BLUER := [Color("2f6fd0"), Color("4fb0ff"), Color("a8e2ff"), Color("f6fdff")]
const GREENR := [Color("2f8f4a"), Color("5fce5c"), Color("b8f294"), Color("f9ffec")]
const REDR := [Color("a02a78"), Color("f0508c"), Color("ff9fb4"), Color("fff0ee")]
const HALO := "shader_type canvas_item;\nuniform vec3 inner:source_color=vec3(1.0,0.93,0.99);\nuniform vec3 outer:source_color=vec3(0.93,0.40,0.86);\nuniform float reach=6.0;\nuniform float power=1.0;\nvarying vec4 v;\nvoid vertex(){v=COLOR;}\nfloat a_at(sampler2D t,vec2 u){return (u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)?0.0:step(0.5,textureLod(t,u,0.0).a);}\nvoid fragment(){float s=0.0;float w=0.0;for(int r=1;r<=4;r++){for(int k=0;k<14;k++){float an=float(k)*0.4488+float(r)*0.2;vec2 d=vec2(cos(an),sin(an))*float(r)/4.0*reach*TEXTURE_PIXEL_SIZE;float g=1.25-float(r)/4.0;s+=a_at(TEXTURE,UV+d)*g;w+=g;}}float h=s/w;float b=0.86+0.14*sin(TIME*5.0);float al=smoothstep(0.0,0.42,h)*0.92*power*b;COLOR=vec4(mix(outer,inner,smoothstep(0.16,0.55,h)),al)*vec4(1.0,1.0,1.0,v.a);}"
const SHEEN := "shader_type canvas_item;\nuniform float phase=0.0;\nuniform float base=0.16;\nvoid fragment(){vec4 t=texture(TEXTURE,UV);if(t.a<0.5)discard;vec2 q=floor(UV/TEXTURE_PIXEL_SIZE)*TEXTURE_PIXEL_SIZE;float s=fract(TIME*0.85+phase)*3.0-0.5;float b=1.0-smoothstep(0.10,0.24,abs(q.x+q.y-s));COLOR=vec4(mix(vec3(1.0,0.72,0.95),vec3(1.0),b),base+0.72*b);}"

var hosts: Array = []
var weapons: Array = []
var mode := ""
var t := 0.0
var born := 0.0
var comets: Array = []
var hits: Array = []
var tex := {}
var glow_tex: GradientTexture2D
var top: Node2D


class Lay extends Node2D:
	var cb: Callable
	func _draw() -> void:
		cb.call(self)


class Quad extends Node2D:
	var src: Node2D
	var pad := 0.0
	var cache := {}
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var tx: Texture2D = src.sprite_frames.get_frame_texture(src.animation, src.frame) if src is AnimatedSprite2D else src.texture
		if tx == null:
			return
		if not cache.has(tx):
			var im: Image = tx.get_image()
			if im.is_compressed():
				im.decompress()
			cache[tx] = ImageTexture.create_from_image(im)
		var sz: Vector2 = tx.get_size()
		var o: Vector2 = src.offset - (sz * 0.5 if src.centered else Vector2.ZERO)
		var p := Vector2.ONE * pad
		var a := -p / sz
		var b := (sz + p) / sz
		if src.flip_h:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
		draw_colored_polygon(PackedVector2Array([o - p, o + Vector2(sz.x + pad, -pad), o + sz + p, o + Vector2(-pad, sz.y + pad)]), Color.WHITE,
				PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), cache[tx])


func _init() -> void:
	process_priority = 1001


func setup() -> void:
	for n: String in ["kanat", "alev", "cicek", "vurus", "kilic", "peri", "topuk"]:
		tex[n] = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://tools/proto_20261223/pixie/sheets/%s.png" % n)))
	glow_tex = GradientTexture2D.new()
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)])
	glow_tex.gradient = g
	top = Lay.new()
	top.top_level = true
	top.z_index = 60
	top.cb = _draw_top
	hosts[0].n.add_child(top)
	for h: Dictionary in hosts:
		for b: bool in [true, false]:
			var l := Lay.new()
			l.show_behind_parent = b
			l.z_index = 0 if b else 3
			l.scale = Vector2.ONE / h.n.global_scale
			l.cb = _draw_host.bind(h, b)
			h.n.add_child(l)
			h["back" if b else "front"] = l
		h.trail = []
		h.sides = []
		h.sd = Vector2.ZERO
		h.t0 = -9.0


func sheath(w: Node2D, power: float, i: int) -> void:
	for front: bool in [false, true]:
		var q := Quad.new()
		q.src = w
		q.show_behind_parent = not front
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = SHEEN if front else HALO
		if front:
			m.set_shader_parameter("phase", i * 0.37)
		else:
			var r: float = clampf(5.0 / maxf(0.05, absf(w.global_scale.y)), 4.0, 14.0)
			q.pad = r + 1.0
			m.set_shader_parameter("reach", r)
			m.set_shader_parameter("power", power)
		q.material = m
		w.add_child(q)
		q.add_to_group("px_q")


func clear() -> void:
	mode = ""
	for q: Node in get_tree().get_nodes_in_group("px_q"):
		q.queue_free()
	hits.clear()
	comets.clear()


func comet(from: Vector2, to: Node2D, delay: float, ramp: Array, done: Callable, w: float = 3.2, lift: float = 30.0) -> void:
	comets.append({"f": from, "to": to, "t": -delay, "r": ramp, "d": done, "w": w, "h": lift, "p": []})


func hit(p: Vector2) -> void:
	if hits.size() >= 5:
		return
	hits.append({"p": p, "t": 0.0})


func _process(d: float) -> void:
	t += d
	born += d
	for h: Dictionary in hosts:
		var p: Vector2 = h.n.global_position
		var mv: Vector2 = p - (h.trail[0] if h.trail.size() > 0 else p)
		if mv.length() > 0.3:
			h.sd = (h.sd as Vector2).lerp(mv.normalized().orthogonal(), 0.22)
		h.trail.push_front(p)
		h.sides.push_front(h.sd)
		if h.trail.size() > 26:
			h.trail.pop_back()
			h.sides.pop_back()
		h.back.queue_redraw()
		h.front.queue_redraw()
	for c: Dictionary in comets:
		c.t += d
		if c.t < 0.0:
			continue
		var q: float = clampf(c.t / 0.4, 0.0, 1.0)
		if q < 1.0 or c.p.is_empty():
			var e: float = q * q * (3.0 - 2.0 * q)
			c.p.push_front(c.f.lerp(c.to.global_position, e) - Vector2(0, sin(PI * q) * c.h))
		elif c.p.size() > 1:
			if c.has("d"):
				c.d.call()
				c.erase("d")
			c.p.pop_back()
			c.p.pop_back()
		if c.p.size() > 13:
			c.p.pop_back()
	comets = comets.filter(func(c: Dictionary) -> bool: return c.t < 0.4 or c.p.size() > 1)
	for x: Dictionary in hits:
		x.t += d
	hits = hits.filter(func(x: Dictionary) -> bool: return x.t < 0.25)
	top.queue_redraw()


func stamp(m: Dictionary, c: Vector2, r: float, k: float = 1.0) -> void:
	c /= K
	r /= K
	for y in range(floori(c.y - r), ceili(c.y + r) + 1):
		for x in range(floori(c.x - r), ceili(c.x + r) + 1):
			var v: float = 1.0 - Vector2(x + 0.5 - c.x, y + 0.5 - c.y).length() / maxf(r, 0.4)
			if v > 0.0:
				var key := Vector2i(x, y)
				var vv: float = maxf(0.01, v * k)
				if vv > float(m.get(key, 0.0)):
					m[key] = vv


func paint(ci: CanvasItem, m: Dictionary, ramp: Array, a: float = 1.0) -> void:
	for key: Vector2i in m:
		var v: float = m[key]
		var c: Color = ramp[3] if v > 0.62 else ramp[2] if v > 0.40 else ramp[1] if v > 0.16 else ramp[0]
		ci.draw_rect(Rect2(Vector2(key) * K, Vector2.ONE * K), Color(c, a * (0.92 if v > 0.16 else 0.75)))


func band(ci: CanvasItem, pts: Array, w: float, ramp: Array, a: float = 1.0) -> void:
	var m := {}
	var n: int = pts.size()
	for i in n:
		var q: float = i / maxf(1.0, n - 1.0)
		var r: float = maxf(0.55, w * pow(1.0 - q, 0.75) * (0.75 if i == 0 else 1.0))
		var steps: int = 1
		if i < n - 1:
			steps = maxi(1, ceili(pts[i].distance_to(pts[i + 1]) / 1.1))
		for s in steps:
			stamp(m, pts[i].lerp(pts[mini(i + 1, n - 1)], s / float(steps)), r, 1.0 - 0.55 * q)
	paint(ci, m, ramp, a)


func cel(ci: CanvasItem, n: String, fw: int, fh: int, f: int, row: int, at: Vector2, a: float = 1.0, k: float = K, flip: bool = false) -> void:
	var r := Rect2(at, Vector2(fw * (-1 if flip else 1), fh) * k)
	ci.draw_texture_rect_region(tex[n], r, Rect2(f * fw, row * fh, fw, fh), Color(1, 1, 1, a))


func glow(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	ci.draw_texture_rect(glow_tex, Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, c)


func orbit_band(ci: CanvasItem, c: Vector2, rx: float, ry: float, head: float, arc: float, w: float, ramp: Array, back: bool, tilt: float = 0.0, a: float = 1.0) -> void:
	var m := {}
	var n: int = maxi(12, int(arc * rx / 0.7))
	for i in n:
		var q: float = i / float(n - 1)
		var th: float = head - arc * q
		if (sin(th) < 0.0) != back:
			continue
		var p := Vector2(cos(th) * rx, sin(th) * ry)
		stamp(m, c + p.rotated(tilt), maxf(0.8, w * pow(1.0 - q, 0.7)), 1.0 - 0.5 * q)
	paint(ci, m, ramp, a)


func _draw_host(ci: Node2D, h: Dictionary, back: bool) -> void:
	var fade: float = clampf(born / 0.25, 0.0, 1.0)
	var at: Vector2 = h.n.global_position
	if mode == "q_kurdele" or mode == "q_peri":
		var i := 0
		for w: Dictionary in weapons:
			i += 1
			if w.h != h.n or not w.on or not is_instance_valid(w.n):
				continue
			var c: Vector2 = w.n.global_position - at
			if mode == "q_kurdele":
				orbit_band(ci, c, 13.0, 5.0, t * 8.5 + i * 1.7, 4.4, 2.6, PINKR, back, 0.45 * sin(t * 1.3 + i))
			else:
				var th: float = t * 4.0 + i * 1.9
				if (sin(th) < 0.0) != back:
					continue
				var pts: Array = []
				for j in 12:
					var u: float = th - j * 0.13
					pts.append(c + Vector2(cos(u) * 14.0, sin(u) * 6.0 - 3.0 + 2.5 * sin(u * 2.0)))
				band(ci, pts, 1.7, PINKR, 0.7)
				glow(ci, pts[0], 10.0, Color(1.0, 0.72, 0.95, 0.4))
				cel(ci, "peri", 13, 10, int(t * 24.0 + i) % 4, 0, (pts[0] - Vector2(5.9, 5.0)).snapped(Vector2.ONE * K))
	if mode.begins_with("e_"):
		var ally: bool = h.i == 1
		var mv: Vector2 = h.trail[0] - h.trail[mini(6, h.trail.size() - 1)]
		if back and mv.length() > 2.0:
			for s: float in [-1.0, 1.0]:
				var pts: Array = []
				for j in h.trail.size():
					var q: float = j / float(h.trail.size())
					var y: float = (8.0 if ally else -3.0)
					var spread: float = (4.5 if ally else 9.0) * (1.0 + 0.25 * sin(q * 7.0 - t * 9.0))
					pts.append(h.trail[j] - at + Vector2(0, y) + h.sides[j] * s * spread * Vector2(1.0, 0.7))
				band(ci, pts, 2.7, PINKR, 0.85)
		if ally:
			var dir: String = h.dir
			var row: int = ["down", "left", "right", "up"].find(dir)
			if mode == "e_kanat" and back == (dir != "up"):
				if back:
					glow(ci, Vector2(0, -2), 26.0, Color(1.0, 0.70, 0.95, 0.38 * fade))
				var g: float = 0.4 + 0.6 * fade
				cel(ci, "kanat", 48, 48, int(t * 24.0) % 8, row, Vector2(-24.0, -25.0) * K * g + Vector2(0, -3), 0.95 * fade, K * g)
			if mode == "e_topuk" and not back:
				var f: int = [0, 1, 2, 1][int(t * 20.0) % 4]
				if dir == "left" or dir == "right":
					cel(ci, "topuk", 9, 7, f, 0, Vector2(2.0 if dir == "left" else -10.0, 5.0), fade, K, dir == "right")
				else:
					cel(ci, "topuk", 9, 7, f, 0, Vector2(4.5, 5.0), fade)
					cel(ci, "topuk", 9, 7, f, 0, Vector2(-12.6, 5.0), fade, K, true)
	if mode.begins_with("e_"):
		for k in 2:
			var q: float = (born - k * 0.16) / 0.6
			if q > 0.0 and q < 1.0:
				var e: float = 1.0 - (1.0 - q) * (1.0 - q)
				orbit_band(ci, Vector2(0, 13.0 - 30.0 * e), 15.0, 5.0, t * 6.0, TAU * 0.98, 2.8 * (1.0 - 0.5 * q), BLUER, back, 0.0, 1.0 - q * q * q)
	if mode == "rq_alev" and back:
		glow(ci, Vector2(0, 0), 30.0, Color(1.0, 0.45, 0.68, 0.35 * fade))
		cel(ci, "alev", 44, 60, int(t * 18.0 + h.i * 7) % 20, 0, Vector2(-22 * K, 15.0 - 57 * K), 0.92 * fade)
	if mode == "rq_kilic":
		for k in 3:
			var th: float = t * 4.2 + TAU * k / 3.0
			orbit_band(ci, Vector2(0, -1), 19.0, 7.0, th, 1.5, 2.6, REDR, back, 0.0, fade)
			if (sin(th) < 0.0) == back:
				var p := Vector2(cos(th) * 19.0, sin(th) * 7.0 - 5.0)
				glow(ci, p, 11.0, Color(1.0, 0.55, 0.75, 0.5 * fade))
				cel(ci, "kilic", 7, 17, 0, 0, (p - Vector2(3.1, 7.6)).snapped(Vector2.ONE * K), fade)
	if mode == "re_cicek" and back:
		var g: float = 1.0 - pow(1.0 - fade, 3.0)
		glow(ci, Vector2(0, 10), 34.0, Color(0.75, 1.0, 0.6, 0.35 * g))
		cel(ci, "cicek", 72, 40, int(fmod(born, 1.0) * 20.0) % 20, 0, Vector2(-36, -20) * K * g + Vector2(0, 12), 0.95, K * g)
	if mode == "re_cicek":
		var q: float = fmod(born, 1.0)
		if q < 0.8:
			var e: float = q / 0.8
			orbit_band(ci, Vector2(0, 11.0 - 27.0 * e), 13.0, 4.5, t * 5.0, 3.6, 2.6 * (1.0 - 0.4 * e), BLUER, back, 0.0, 1.0 - e * e * e)
	if mode == "re_sarmal":
		if back:
			glow(ci, Vector2(0, -2), 27.0, Color(0.72, 1.0, 0.7, 0.42 * fade))
		for k in 2:
			var ramp: Array = GREENR if k == 0 else BLUER
			for r in 2:
				var life: float = fmod(born * 0.9 + r * 0.5, 1.0)
				var m := {}
				for j in 80:
					var q: float = life * 1.35 - j * 0.0049
					if q < 0.0 or q > 1.0:
						continue
					var th: float = q * 9.5 + PI * k + r * 1.1
					if (sin(th) < 0.0) != back:
						continue
					var env: float = minf(1.0, minf(q * 6.0, (1.0 - q) * 5.0))
					stamp(m, Vector2(cos(th) * (15.0 - 4.0 * q), 13.0 - 34.0 * q + sin(th) * 4.5), maxf(0.8, 2.7 * env * (1.0 - j / 84.0)), 1.0 - j / 140.0)
				paint(ci, m, ramp, fade)


func _draw_top(ci: Node2D) -> void:
	for c: Dictionary in comets:
		if c.p.size() > 0:
			glow(ci, c.p[0], 9.0, Color(c.r[2], 0.6))
			band(ci, c.p, c.w, c.r)
	for x: Dictionary in hits:
		cel(ci, "vurus", 25, 25, mini(5, int(x.t * 24.0)), 0, x.p - Vector2.ONE * 12.5 * 0.606, 1.0, 0.606)
