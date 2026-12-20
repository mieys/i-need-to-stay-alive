extends SceneTree

## Madde 1242 prototipi: Kor Küresi mühürleri (A/B/C) + Soğuran Hale ani kalkan çekme (A/B/C). Gizli masaüstünde
## aura_proto_run.ps1 ile koşar; her varyant için kare kare PNG (PROTO_DIR/<ad>/f_###.png).

const CELL := 0.903
const FEET := Vector2(0.0, 15.0)
const FPS := 15.0
var _dir: String = OS.get_environment("PROTO_DIR")

const C_DEEP := Color(0.62, 0.16, 0.06)
const C_BASE := Color(1.0, 0.42, 0.12)
const C_LIGHT := Color(1.0, 0.74, 0.32)
const C_HOT := Color(1.0, 0.96, 0.82)
const H_BASE := Color(0.55, 0.42, 1.0)
const H_LIGHT := Color(0.74, 0.88, 1.0)
const H_HOT := Color(1.0, 1.0, 1.0)

const ENEMIES := [Vector2(-58.0, -22.0), Vector2(52.0, -34.0), Vector2(64.0, 30.0), Vector2(-40.0, 44.0)]


static func h11(p: float) -> float:
	p = fposmod(p * 0.1031, 1.0)
	p *= p + 33.33
	p *= p + p
	return fposmod(p, 1.0)


static func vn(x: float) -> float:
	var i: float = floorf(x)
	var f: float = x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(h11(i + 71.0), h11(i + 72.0), f)


class Fx extends Node2D:
	var variant: String = ""
	var t: float = 0.0
	var px: Dictionary = {}

	func put(x: int, y: int, c: Color, a: float) -> void:
		var k: Vector2i = Vector2i(x, y)
		if a <= 0.0:
			return
		if px.has(k) and (px[k] as Color).a >= a:
			return
		px[k] = Color(c.r, c.g, c.b, a)

	func _draw() -> void:
		px.clear()
		match variant:
			"kor_a":
				_kor_a()
			"kor_b":
				_kor_b()
			"kor_c":
				_kor_c()
			"hale_a":
				_hale_a()
			"hale_b":
				_hale_b()
			"hale_c":
				_hale_c()
		for k in px:
			draw_rect(Rect2(Vector2(k), Vector2.ONE), px[k])

	func _flames(rx: float, ry: float, scale_h: float, flash: float) -> void:
		for x in range(-int(rx), int(rx) + 1):
			var s: float = ry * sqrt(maxf(0.0, 1.0 - pow(float(x) / rx, 2.0)))
			var hgt: float = floorf((2.0 + 7.0 * Proto.vn(x * 0.35 - t * 1.8) * (0.45 + 0.55 * Proto.vn(x * 0.9 + t * 4.3))) * scale_h + 2.0 * flash + 0.5)
			for side in [-1.0, 1.0]:
				var base_y: float = roundf(s * side)
				for u in range(1, int(hgt) + 1):
					var f: float = float(u) / maxf(hgt, 1.0)
					var c: Color = C_HOT if f < 0.34 else (C_LIGHT if f < 0.67 else C_BASE)
					put(x, int(base_y) - u, c, (0.85 if f < 0.67 else 0.55) * (0.75 if side < 0.0 else 1.0))
			var hx: float = Proto.h11(x * 1.37 + 11.0)
			if hx > 0.88:
				var rise: float = fposmod(t * (0.35 + 0.3 * hx) + Proto.h11(x + 5.0), 1.0) * 18.0
				put(x, int(roundf(-s) - hgt - rise), C_HOT if rise < 7.0 else C_LIGHT, 0.9 * (1.0 - rise / 18.0))

	func _ellipse_ring(rx: float, ry: float, c: Color, a: float, thick: float = 0.6) -> void:
		for y in range(-int(ry) - 1, int(ry) + 2):
			for x in range(-int(rx) - 1, int(rx) + 2):
				var q: float = sqrt(pow(x / rx, 2.0) + pow(y / ry, 2.0))
				if absf(q - 1.0) * rx <= thick:
					put(x, y, c, a)

	func _kor_a() -> void:
		var rx: float = 40.0
		var ry: float = 20.0
		var p: float = fposmod(t, 1.0)
		var flash: float = clampf(1.0 - p / 0.3, 0.0, 1.0)
		for y in range(-int(ry) - 1, int(ry) + 2):
			for x in range(-int(rx) - 1, int(rx) + 2):
				var q: float = sqrt(pow(x / rx, 2.0) + pow(y / ry, 2.0))
				if q > 1.05:
					continue
				put(x, y, C_BASE, (0.1 + 0.1 * flash) * (1.0 - q * 0.6))
				var ang: float = atan2(y / ry, x / rx)
				if absf(q - 1.0) * rx <= 0.6:
					put(x, y, C_HOT.lerp(C_LIGHT, 1.0 - flash), 0.9)
				elif absf(q - 0.74) * rx <= 0.6:
					put(x, y, C_LIGHT, 0.7 + 0.2 * flash)
				elif q > 0.78 and q < 0.96:
					var seg: float = fposmod(ang / TAU * 10.0 + t * 0.25, 1.0)
					if seg < 0.12 or (seg > 0.44 and seg < 0.5 and q > 0.84 and q < 0.9):
						put(x, y, C_LIGHT, 0.75)
				elif q < 0.22:
					put(x, y, C_LIGHT, 0.35 + 0.3 * flash)
		_flames(rx, ry, 0.8, flash)

	func _kor_b() -> void:
		var rx: float = 40.0
		var ry: float = 20.0
		var p: float = fposmod(t, 1.0)
		var flash: float = clampf(1.0 - p / 0.3, 0.0, 1.0)
		_ellipse_ring(rx, ry, C_LIGHT.lerp(C_HOT, flash), 0.9)
		var pts: Array = []
		for i in 6:
			var a: float = t * 0.5 + float(i) / 6.0 * TAU
			pts.append(Vector2(cos(a) * rx * 0.92, sin(a) * ry * 0.92))
		for tri in [[0, 2, 4], [1, 3, 5]]:
			for j in 3:
				_line(pts[tri[j]], pts[tri[(j + 1) % 3]], C_BASE.lerp(C_HOT, flash * 0.7), 0.75)
		for y in range(-int(ry), int(ry) + 1):
			for x in range(-int(rx), int(rx) + 1):
				var q: float = sqrt(pow(x / rx, 2.0) + pow(y / ry, 2.0))
				if q < 1.0:
					put(x, y, C_BASE, (0.08 + 0.1 * flash) * (1.0 - q))
		for pt in pts:
			var b: Vector2 = (pt as Vector2).round()
			var hh: int = int(3.0 + 4.0 * Proto.vn(b.x * 0.7 + t * 5.0) + 3.0 * flash)
			for u in range(0, hh):
				var f: float = float(u) / float(hh)
				put(int(b.x), int(b.y) - u, C_HOT if f < 0.4 else C_LIGHT, 0.95 - 0.4 * f)
				if f < 0.5:
					put(int(b.x) - 1, int(b.y) - u, C_LIGHT, 0.6)
					put(int(b.x) + 1, int(b.y) - u, C_LIGHT, 0.6)

	func _kor_c() -> void:
		var rx: float = 36.0
		var ry: float = 18.0
		var p: float = fposmod(t, 1.0)
		var flash: float = clampf(1.0 - p / 0.35, 0.0, 1.0)
		for y in range(-int(ry) - 1, int(ry) + 2):
			for x in range(-int(rx) - 1, int(rx) + 2):
				var q: float = sqrt(pow(x / rx, 2.0) + pow(y / ry, 2.0))
				if q > 1.0:
					continue
				var hot: float = Proto.vn(x * 0.25 + t * 1.3) * Proto.vn(y * 0.5 - t * 0.9 + 17.0)
				var a: float = (0.5 - 0.42 * q) + 0.15 * flash
				var c: Color = C_BASE
				if hot > 0.55 and q < 0.85:
					c = C_LIGHT
				if hot > 0.75 and q < 0.6:
					c = C_HOT
				put(x, y, c, a * (0.6 + 0.4 * hot))
		for i in 14:
			var hx: float = Proto.h11(float(i) * 3.7 + 2.0)
			var px0: float = (hx - 0.5) * rx * 1.6
			var rise: float = fposmod(t * (0.5 + 0.4 * hx) + Proto.h11(float(i) + 9.0), 1.0) * 26.0
			var sway: float = sin(t * 3.0 + float(i)) * 1.5
			put(int(px0 + sway), int(-rise + Proto.h11(float(i) + 1.0) * ry * 0.6), C_HOT if rise < 9.0 else C_LIGHT, 0.95 * (1.0 - rise / 26.0))

	func _line(a: Vector2, b: Vector2, c: Color, al: float) -> void:
		var n: int = int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
		for i in range(n + 1):
			var p: Vector2 = a.lerp(b, float(i) / maxf(1.0, float(n))).round()
			put(int(p.x), int(p.y), c, al)

	func _enemy_cells() -> Array:
		var out: Array = []
		for e in ENEMIES:
			out.append(((e as Vector2) - FEET) / CELL)
		return out

	func _shield_bubble(c: Vector2, k: float, flash: float) -> void:
		if k <= 0.02:
			return
		var r: float = 10.0 * k + 2.0
		for y in range(-int(r) - 1, int(r) + 2):
			for x in range(-int(r) - 1, int(r) + 2):
				var d: float = Vector2(x, y * 1.15).length()
				if absf(d - r) <= 0.6:
					put(int(c.x) + x, int(c.y) - 12 + y, H_LIGHT.lerp(H_HOT, flash), 0.5 * k + 0.3 * flash)

	func _absorb_flash(p: float) -> void:
		if p < 0.0 or p > 1.0:
			return
		var r: float = 6.0 + 16.0 * p
		for y in range(-int(r) - 1, int(r) + 2):
			for x in range(-int(r * 2.0) - 1, int(r * 2.0) + 2):
				var q: float = Vector2(x / 2.0, y).length()
				if absf(q - r) <= 0.7:
					put(x, y, H_HOT if p < 0.4 else H_LIGHT, 0.85 * (1.0 - p))
		if p < 0.5:
			for y in range(-14, 2):
				for x in range(-5, 6):
					if absf(x) + absf(y + 6) * 0.4 < 5.0 * (1.0 - p * 2.0):
						put(x, y, H_LIGHT, 0.35 * (1.0 - p * 2.0))

	func _cycle() -> float:
		return fposmod(t, 1.6)

	func _hale_a() -> void:
		var tc: float = _cycle()
		for i in ENEMIES.size():
			var e: Vector2 = _enemy_cells()[i]
			var start: Vector2 = e + Vector2(0, -12)
			_shield_bubble(e, 1.0 - clampf(tc / 0.4, 0.0, 1.0), clampf(1.0 - tc / 0.15, 0.0, 1.0))
			for m in 9:
				var delay: float = float(m) * 0.035 + Proto.h11(float(i * 10 + m)) * 0.05
				var p: float = clampf((tc - delay) / 0.42, 0.0, 1.0)
				if p <= 0.0 or p >= 1.0:
					continue
				var pe: float = p * p
				var mid: Vector2 = start.lerp(Vector2(0, -8), 0.5) + Vector2(-(start.y), start.x).normalized() * 6.0 * (Proto.h11(float(i)) - 0.5) * 2.0
				var pos: Vector2 = start.lerp(mid, pe).lerp(mid.lerp(Vector2(0, -8), pe), pe)
				put(int(pos.x), int(pos.y), H_HOT, 0.95)
				var back: Vector2 = pos + (start - pos).normalized() * 1.0
				put(int(back.x), int(back.y), H_LIGHT, 0.7)
				var back2: Vector2 = pos + (start - pos).normalized() * 2.0
				put(int(back2.x), int(back2.y), H_BASE, 0.5)
		_absorb_flash((tc - 0.45) / 0.45)

	func _hale_b() -> void:
		var tc: float = _cycle()
		for i in ENEMIES.size():
			var e: Vector2 = _enemy_cells()[i]
			var start: Vector2 = e + Vector2(0, -12)
			_shield_bubble(e, 1.0 - clampf(tc / 0.2, 0.0, 1.0), clampf(1.0 - tc / 0.15, 0.0, 1.0))
			if tc < 0.28:
				var fade: float = 1.0 - tc / 0.28
				var n: int = 7
				var prev: Vector2 = start
				for k in range(1, n + 1):
					var f: float = float(k) / float(n)
					var pt: Vector2 = start.lerp(Vector2(0, -8), f)
					if k < n:
						pt += Vector2(Proto.h11(float(i * 31 + k) + floorf(tc * 30.0)) - 0.5, Proto.h11(float(i * 17 + k) + floorf(tc * 30.0)) - 0.5) * 6.0
					_line(prev, pt, H_HOT, 0.9 * fade)
					_line(prev + Vector2(0, 1), pt + Vector2(0, 1), H_BASE, 0.5 * fade)
					prev = pt
			for s in 3:
				var p: float = clampf((tc - 0.05 - float(s) * 0.05) / 0.35, 0.0, 1.0)
				if p <= 0.0 or p >= 1.0:
					continue
				var off: Vector2 = Vector2(Proto.h11(float(i * 7 + s)) - 0.5, Proto.h11(float(i * 13 + s)) - 0.5) * 10.0
				var pos: Vector2 = (start + off).lerp(Vector2(0, -8), p * p)
				for dx in 2:
					for dy in 2:
						put(int(pos.x) + dx, int(pos.y) + dy, H_LIGHT if dx + dy > 0 else H_HOT, 0.9)
		_absorb_flash((tc - 0.32) / 0.45)

	func _hale_c() -> void:
		var tc: float = _cycle()
		for i in ENEMIES.size():
			var e: Vector2 = _enemy_cells()[i]
			var start: Vector2 = e + Vector2(0, -12)
			var peel: float = clampf(tc / 0.12, 0.0, 1.0)
			_shield_bubble(e, 1.0 - peel, 0.0)
			var p: float = clampf((tc - 0.12) / 0.4, 0.0, 1.0)
			if tc < 0.12 or p >= 1.0:
				continue
			var pe: float = p * p * (3.0 - 2.0 * p)
			var pos: Vector2 = start.lerp(Vector2(0, -8), pe)
			var dir: Vector2 = (Vector2(0, -8) - start).normalized()
			var nrm: Vector2 = Vector2(-dir.y, dir.x)
			var size: float = 8.0 * (1.0 - p * 0.75)
			for k in range(-int(size), int(size) + 1):
				var f: float = float(k) / maxf(size, 1.0)
				var bow: float = (1.0 - f * f) * size * 0.45
				var q: Vector2 = pos + nrm * float(k) + dir * bow
				put(int(q.x), int(q.y), H_HOT, 0.95)
				var q2: Vector2 = q - dir
				put(int(q2.x), int(q2.y), H_LIGHT, 0.6)
			for tr in range(1, 8):
				var tp: Vector2 = pos - dir * float(tr) * 2.0 * (1.0 - p * 0.4)
				put(int(tp.x), int(tp.y), H_LIGHT if tr < 4 else H_BASE, 0.7 * (1.0 - float(tr) / 8.0))
		_absorb_flash((tc - 0.5) / 0.45)


class Proto:
	static func h11(p: float) -> float:
		p = fposmod(p * 0.1031, 1.0)
		p *= p + 33.33
		p *= p + p
		return fposmod(p, 1.0)

	static func vn(x: float) -> float:
		var i: float = floorf(x)
		var f: float = x - i
		f = f * f * (3.0 - 2.0 * f)
		return lerpf(h11(i + 71.0), h11(i + 72.0), f)


func _initialize() -> void:
	_run.call_deferred()


func _char(world: Node2D, pos: Vector2) -> Node2D:
	var h := Node2D.new()
	h.scale = Vector2(0.5, 0.5)
	h.position = pos
	world.add_child(h)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = load("res://assets/characters/elara_frames.tres")
	spr.scale = Vector2(1.212, 1.212)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(spr)
	spr.play(spr.sprite_frames.get_animation_names()[0])
	return h


func _enemy(world: Node2D, pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://visuals/Yaratıklar/Tüm Yaratıklar/Ağaç Canavarı 1/PNG/Ent1/With_shadow/Ent1_Walk_with_shadow.png")
	s.hframes = 6
	s.vframes = 4
	s.scale = Vector2(0.67, 0.67)
	s.offset = Vector2(0, -13.8)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = pos
	s.flip_h = pos.x > 0.0
	world.add_child(s)


func _run() -> void:
	var variants: Array = ["kor_a", "kor_b", "kor_c", "hale_a", "hale_b", "hale_c"]
	for v in variants:
		var world := Node2D.new()
		root.add_child(world)
		var bg := ColorRect.new()
		bg.color = Color(0.38, 0.56, 0.3)
		bg.position = Vector2(-2000, -2000)
		bg.size = Vector2(4000, 4000)
		world.add_child(bg)
		var cam := Camera2D.new()
		cam.zoom = Vector2(2, 2)
		cam.position = Vector2(0, 0)
		world.add_child(cam)
		cam.make_current()
		var fx := Fx.new()
		fx.variant = v
		fx.position = FEET
		fx.scale = Vector2(CELL, CELL)
		fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		fx.material = mat
		if v.begins_with("hale"):
			for e in ENEMIES:
				_enemy(world, e)
		world.add_child(fx)
		_char(world, Vector2.ZERO)
		if v.begins_with("hale"):
			var top := Fx.new()
			top.variant = v
			top.position = FEET
			top.scale = Vector2(CELL, CELL)
			top.material = mat
			top.z_index = 5
			world.add_child(top)
			fx.visible = false
			fx = top
		DirAccess.make_dir_recursive_absolute(_dir.path_join(v))
		var frames: int = int(1.6 * FPS) if v.begins_with("hale") else int(2.0 * FPS)
		for i in frames:
			fx.t = float(i) / FPS
			fx.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var sz: Vector2i = img.get_size()
			var k: float = float(sz.y) / 540.0
			var half: int = int(130.0 * k)
			var c: Vector2i = Vector2i(sz.x / 2, sz.y / 2 + int(10.0 * k))
			img = img.get_region(Rect2i(c - Vector2i(half, half), Vector2i(half * 2, half * 2)))
			img.save_png(_dir.path_join(v).path_join("f_%03d.png" % i))
		print("SHOT ", v)
		world.queue_free()
		await process_frame
	quit()
