extends Node2D


const CELL := 0.64
const N := 300
const OUT := Color("24150f")
const WD := Color("5b3721")
const WM := Color("8b5a34")
const WL := Color("b8834a")
const WH := Color("dcae6c")
const ID := Color("3b3e48")
const IM := Color("6d7482")
const IL := Color("b3bac4")
const BR := Color("e0a63c")
const LE := Color("6b4022")
const LH := Color("c08a4c")
const RO := Color("cbb27c")

const FIST := ["..oooooo.", ".ohhhhllo", "olimmmmdo", "omIooooo.", "omIo.....", "omIooooo.", "olimmmmdo", ".oddddddo", "..oooooo."]
const OPEN := ["......ooo", "...ooohlo", ".oohhlmoo", "olimooo..", "omIo.....", "olimooo..", ".ooddmmoo", "...ooodmo", "......ooo"]
const TRAY := ["oo.......oo", "oho.....olo", "olho...olmo", ".ommmmmmdo.", "..oiIIIio..", "...oiIio...", "....ooo...."]
const REACH := {0: 1.0, 1: 1.0, 2: 1.0}

var style := "a"
var player: Node2D = null
var img: Image = null
var tex: ImageTexture = null
var back: Sprite2D = null
var front: Sprite2D = null
var fimg: Image = null
var ftex: ImageTexture = null
var claws: Array = []
var org := Vector2.ZERO
var lag := {}
var bend := {}
var grow := {}
var tgt := img
var last_us := 0


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(tick)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(tick)


func _ready() -> void:
	img = Image.create(N, N, false, Image.FORMAT_RGBA8)
	tex = ImageTexture.create_from_image(img)
	fimg = Image.create(40, 60, false, Image.FORMAT_RGBA8)
	ftex = ImageTexture.create_from_image(fimg)
	back = _spr(tex)
	front = _spr(ftex)
	for a in [FIST, TRAY, OPEN]:
		claws.append(_ascii(a))


func _spr(t: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = t
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(s)
	return s


func remove() -> void:
	back.queue_free()
	front.queue_free()
	queue_free()


func _ascii(rows: Array) -> ImageTexture:
	var pal := {"o": OUT, "d": WD, "m": WM, "l": WL, "h": WH, "i": ID, "I": IL}
	var im := Image.create(String(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in String(rows[y]).length():
			var c: String = String(rows[y])[x]
			if pal.has(c):
				im.set_pixel(x, y, pal[c])
	return ImageTexture.create_from_image(im)


func px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < tgt.get_width() and y < tgt.get_height():
		tgt.set_pixel(x, y, c)


func beam(a: Vector2, b: Vector2, hw: float, pal: Array, grain: bool = true, outline: bool = true) -> void:
	var d := b - a
	var L := maxf(d.length(), 0.01)
	d /= L
	var n := Vector2(-d.y, d.x)
	if n.y > 0.0 or (absf(n.y) < 0.05 and n.x > 0.0):
		n = -n
	var m := hw + 2.0
	var lo := a.min(b) - Vector2(m, m)
	var hi := a.max(b) + Vector2(m, m)
	for ps in ([0, 1] if outline else [1]):
		for y in range(maxi(0, int(lo.y)), mini(N, int(hi.y) + 1)):
			for x in range(maxi(0, int(lo.x)), mini(N, int(hi.x) + 1)):
				var p := Vector2(x + 0.5, y + 0.5) - a
				var u := p.dot(d)
				var v := p.dot(n)
				if ps == 0:
					if u >= -1.0 and u <= L + 1.0 and absf(v) <= hw + 1.0:
						px(x, y, OUT)
				elif u >= 0.0 and u <= L and absf(v) <= hw:
					var c: Color = pal[1]
					if v > hw - 1.05:
						c = pal[2]
					elif v < -hw + 1.05:
						c = pal[0]
					elif grain and int(u) % 9 in [3, 4, 5]:
						c = pal[0]
					px(x, y, c)


func disc(c: Vector2, r: float, pal: Array) -> void:
	for y in range(int(c.y - r - 2), int(c.y + r + 3)):
		for x in range(int(c.x - r - 2), int(c.x + r + 3)):
			var p := Vector2(x + 0.5, y + 0.5) - c
			var q := p.length()
			if q <= r:
				px(x, y, pal[2] if p.x + p.y < -r * 0.5 else (pal[0] if p.x + p.y > r * 0.7 else pal[1]))
			elif q <= r + 1.0:
				px(x, y, OUT)


func rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			px(x + i, y + j, c)


static func bez(a: Vector2, c: Vector2, b: Vector2, t: float) -> Vector2:
	return a.lerp(c, t).lerp(c.lerp(b, t), t)


func _pack(cx: int, top: int, face: String) -> void:
	var side: bool = face == "left" or face == "right"
	var w: int = 10 if side else (21 if face == "down" else 17)
	var h := 16
	var x0: int = cx - w / 2
	var round_c: int = 2 if style == "c" else 1
	rect(x0 + round_c, top, w - 2 * round_c, h, OUT)
	rect(x0, top + round_c, w, h - 2 * round_c, OUT)
	rect(x0 + 1, top + 1, w - 2, h - 2, WM)
	if style == "c":
		for j in range(1, h - 1):
			rect(x0 + 1, top + j, w - 2, 1, [WL, WM, WD][j % 3])
		for i in range(x0 + 4, x0 + w - 2, 4):
			rect(i, top + 1, 1, h - 2, WD)
		rect(x0, top + 3, w, 1, OUT)
		rect(x0 + 1, top + 1, w - 2, 2, LH)
		rect(x0 + 1, top + 2, w - 2, 1, LE)
		for q in [Vector2i(x0, top), Vector2i(x0 + w - 1, top), Vector2i(x0, top + h - 1), Vector2i(x0 + w - 1, top + h - 1)]:
			px(q.x, q.y, Color(0, 0, 0, 0))
	else:
		for i in range(x0 + 4, x0 + w - 2, 4):
			rect(i, top + 1, 1, h - 2, WD)
		rect(x0 + 1, top + 1, w - 2, 1, WH)
		rect(x0 + 1, top + 2, 1, h - 3, WL)
		rect(x0 + 1, top + h - 2, w - 2, 1, WD)
		for yy in [top + 4, top + h - 5]:
			rect(x0 + 1, yy, w - 2, 1, IM)
			rect(x0 + 1, yy + 1, w - 2, 1, ID)
			px(x0 + 2, yy, IL)
			px(x0 + w - 3, yy, IL)
	if face == "up":
		if style == "b":
			var c := Vector2(cx + 0.5, top + 8.5)
			disc(c, 3.2, [WD, BR, WH])
			for q in [Vector2i(-4, 0), Vector2i(4, 0), Vector2i(0, -4), Vector2i(0, 4)]:
				rect(cx + q.x, top + 8 + q.y, 1, 1, BR)
			px(cx, top + 8, OUT)
		else:
			rect(cx - 1, top + 6, 3, 4, OUT)
			rect(cx, top + 7, 1, 2, BR)


func _straps(face: String, lift: float) -> void:
	tgt = fimg
	fimg.fill(Color(0, 0, 0, 0))
	match face:
		"down":
			for x in [15, 23]:
				rect(x, 22, 2, 7, LE)
				rect(x, 22, 1, 7, LH)
		"left", "right":
			var s: int = 1 if face == "right" else -1
			for k in 9:
				var x: int = 20 + s * (-3 + int(k * 0.5) if k < 6 else 0)
				rect(x, 23 + k, 2, 1, LE)
	ftex.update(fimg)
	tgt = img


func tick() -> void:
	if back == null or not is_instance_valid(player):
		return
	var t0 := Time.get_ticks_usec()
	var dt := clampf(get_process_delta_time(), 0.001, 0.1)
	var bm: GDScript = load("res://scripts/weapon_back_mount.gd")
	var face: String = bm.call("face_of", player)
	var anim: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
	var moving: bool = String(anim.animation).begins_with("run") or String(anim.animation).begins_with("walk")
	var bob: float = -absf(sin(PI * Time.get_ticks_msec() / 1000.0 * 8.0 / 3.0)) * 0.8 if moving else 0.0
	var pg := player.global_position
	org = pg - Vector2(N, N) * CELL * 0.5 + Vector2(0, -16)
	org = pg + ((org - pg) / CELL).round() * CELL
	tgt = img
	img.fill(Color(0, 0, 0, 0))
	var bx := 0.0
	if face == "left":
		bx = 6.6
	elif face == "right":
		bx = -6.6
	var py := -7.5 + bob
	var pc := ((pg + Vector2(bx, py) - org) / CELL).floor()
	var side: bool = bx != 0.0
	var hands := {}
	for sh: Node in player.find_children("SpiritHand", "Node2D", true, false):
		var k: int = int(sh.get("kind"))
		if not hands.has(k):
			hands[k] = sh
	var order: Array = [0, 1, 2] if face != "left" else [0, 2, 1]
	for k: int in order:
		var off: float = [0.0, 1.0, -1.0][k] * (1.5 if side else 3.4)
		var s := pg + Vector2(bx + off, py + 0.6)
		var rest := s + Vector2([0.0, 3.0, -3.0][k] * (0.5 if side else 1.0), [-1.0, 3.0, 3.0][k])
		var w := rest
		var g := 0.0
		if hands.has(k):
			var sh: Node2D = hands[k]
			var hand: Sprite2D = sh.get("hand")
			sh.set("_tex", claws)
			for nm in ["trail", "spin"]:
				if sh.get(nm) != null:
					(sh.get(nm) as Sprite2D).self_modulate.a = 0.0
			if sh.visible:
				var st: int = int((sh.get("vis") as Dictionary).get("s", 0))
				g = 1.0 if st in [1, 2] else float(sh.modulate.a)
				if hand.texture == sh.get("_tex")[0] or true:
					hand.self_modulate.a = 1.0
					var hx := hand.global_transform
					w = hx.origin + (hx.x * -2.6 if hand.texture != claws[1] else hx.y * 2.2)
					if hand.texture != claws[1]:
						w += Vector2.ZERO
				if st == 1:
					sh.modulate.a = 1.0
		grow[k] = move_toward(float(grow.get(k, 0.0)), 1.0 if g > 0.5 else 0.0, dt * 6.0)
		var e: float = smoothstep(0.0, 1.0, grow[k])
		w = rest.lerp(w, e)
		var out: float = [(-1.0 if face == "right" else 1.0), 1.0, -1.0][k]
		bend[k] = lerpf(float(bend.get(k, out)), out, 1.0 - exp(-dt * 8.0))
		if not lag.has(k) or (lag[k] as Vector2).distance_to(w) > 120.0:
			lag[k] = w
		lag[k] = (lag[k] as Vector2).lerp(w, 1.0 - exp(-dt * 10.0))
		var drag: Vector2 = ((lag[k] as Vector2) - w).limit_length(9.0)
		var dist := s.distance_to(w)
		var perp := (w - s).normalized().orthogonal()
		var bow: Vector2
		if k == 0:
			bow = Vector2(float(bend[k]) * clampf(dist * 0.30, 3.0, 12.0), 0.0)
		else:
			bow = perp * signf(-perp.y if absf(perp.y) > 0.05 else 1.0) * clampf(dist * 0.28, 2.0, 9.0)
		match style:
			"a":
				_arm_a((s - org) / CELL, (s.lerp(w, 0.48) + bow + drag * 0.6 - org) / CELL, (w - org) / CELL)
			"b":
				_arm_b((s - org) / CELL, (s.lerp(w, 0.5) + bow * 0.7 + drag - org) / CELL, (w - org) / CELL)
			"c":
				_arm_c((s - org) / CELL, (s.lerp(w, 0.5) + bow * 1.7 + drag * 1.4 - org) / CELL, (w - org) / CELL)
		if e < 0.4:
			disc((w - org) / CELL, 2.0, [ID, IM, IL])
	_pack(int(pc.x), int(pc.y), face)
	tex.update(img)
	_straps(face, bob)
	var inv := player.global_transform.affine_inverse()
	back.transform = inv * Transform2D(Vector2(CELL, 0), Vector2(0, CELL), org)
	front.transform = inv * Transform2D(Vector2(CELL, 0), Vector2(0, CELL), pg + Vector2(-20.5, -30) * CELL + Vector2(0, (5.0 if face == "down" else -2.0) + bob * 0.5))
	front.visible = face != "up"
	var ai := anim.get_index()
	var bi := back.get_index()
	if face == "up" and bi < ai:
		player.move_child(back, ai)
	elif face != "up" and bi > ai:
		player.move_child(back, ai)
	if front.get_index() < anim.get_index():
		player.move_child(front, anim.get_index())
	last_us = Time.get_ticks_usec() - t0


func _arm_a(s: Vector2, e: Vector2, w: Vector2) -> void:
	var u := (e - s).normalized()
	var v := (w - e).normalized()
	var wood := [WD, WM, WH]
	beam(s, e, 1.9, wood)
	beam(e, w, 1.0, [WM, WL, WH], false)
	var sleeve := minf(e.distance_to(w) * 0.62, 17.0)
	beam(e, e + v * sleeve, 1.9, wood)
	beam(e + v * (sleeve - 1.5), e + v * sleeve, 1.9, [ID, IM, IL], false, false)
	beam(s + u * 2.0, s + u * 3.5, 1.9, [ID, IM, IL], false, false)
	disc(e, 2.6, [ID, IM, IL])
	px(int(e.x), int(e.y), BR)
	disc(w, 1.5, [ID, IM, IL])


func _arm_b(s: Vector2, c: Vector2, w: Vector2) -> void:
	var n := 4
	var rl := 20.0
	var pts: Array = []
	var nor: Array = []
	for i in n + 1:
		var t := float(i) / n
		pts.append(bez(s, c, w, t))
		nor.append(((c - s) * (1.0 - t) + (w - c) * t).normalized().orthogonal())
	var hs: Array = []
	for i in n + 1:
		var st: float = (pts[i] as Vector2).distance_to(pts[mini(i + 1, n)] if i < n else pts[n - 1])
		hs.append(clampf(sqrt(maxf(rl * rl - st * st, 0.0)) * 0.5, 2.2, 5.4) * (0.55 if i == 0 or i == n else 1.0))
	for ps in 2:
		for i in n:
			var sg: float = 1.0 if (i + ps) % 2 == 0 else -1.0
			beam(pts[i] + nor[i] * float(hs[i]) * sg, pts[i + 1] - nor[i + 1] * float(hs[i + 1]) * sg, 1.0, [WD, WD, WM] if ps == 0 else [WM, WL, WH], false)
	for i in n:
		var m: Vector2 = (pts[i] + pts[i + 1]) * 0.5
		rect(int(m.x), int(m.y), 2, 2, IL)
	disc(w, 1.5, [ID, IM, IL])


func _arm_c(s: Vector2, c: Vector2, w: Vector2) -> void:
	var cnt := 9
	var arc := PackedVector2Array()
	for i in 41:
		arc.append(bez(s, c, w, i / 40.0))
	for i in 40:
		beam(arc[i], arc[i + 1], 0.6, [WD, RO, RO], false)
	for i in cnt:
		var t := (i + 0.5) / cnt
		var p := bez(s, c, w, t)
		var d := ((c - s) * (1.0 - t) + (w - c) * t).normalized()
		var L := clampf(s.distance_to(w) / cnt * 0.34, 0.9, 2.2)
		beam(p - d * L, p + d * L, lerpf(2.9, 1.7, t), [WD, WM, WH] if i % 2 == 0 else [WD, WL, WH], false)
	disc(w, 1.4, [ID, IM, IL])
