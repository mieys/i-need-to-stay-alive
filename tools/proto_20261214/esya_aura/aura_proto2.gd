extends SceneTree

## Madde 1242 prototip v2: Kor Küresi "Rün Mührü" + Soğuran Hale "Şimşek Kanca". İki katman: NORM (dolu şekil + koyu kenar)
## ve ADD (yumuşak ışık). aura_proto_run.ps1 -Script aura_proto2.gd ile gizli masaüstünde koşar.

const CELL := 0.903
const FEET := Vector2(0.0, 11.0)
const FPS := 15.0
var _dir: String = OS.get_environment("PROTO_DIR")

const ENEMIES := [Vector2(-58.0, -22.0), Vector2(52.0, -34.0), Vector2(64.0, 30.0), Vector2(-40.0, 44.0)]
const BODY_UP := 12.0


class P:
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
	const F_OUT := Color(0.42, 0.08, 0.04)
	const F_DEEP := Color(0.78, 0.2, 0.06)
	const F_BASE := Color(0.98, 0.45, 0.1)
	const F_LIGHT := Color(1.0, 0.76, 0.3)
	const F_HOT := Color(1.0, 0.97, 0.8)
	const S_OUT := Color(0.2, 0.14, 0.42)
	const S_BASE := Color(0.46, 0.4, 0.95)
	const S_LIGHT := Color(0.66, 0.86, 1.0)
	const S_HOT := Color(1.0, 1.0, 1.0)
	const GLYPHS := [
		["010", "111", "010", "010"], ["101", "010", "101", "010"], ["110", "011", "110", "011"], ["111", "101", "001", "011"],
		["010", "101", "111", "101"], ["100", "111", "001", "111"], ["011", "100", "010", "110"], ["111", "010", "101", "010"],
	]

	var variant: String = ""
	var t: float = 0.0
	var additive: bool = false
	var nm: Dictionary = {}
	var ad: Dictionary = {}

	func pn(x: int, y: int, c: Color, a: float = 1.0) -> void:
		nm[Vector2i(x, y)] = Color(c.r, c.g, c.b, a)

	func pa(x: int, y: int, c: Color, a: float) -> void:
		if a <= 0.004:
			return
		var k := Vector2i(x, y)
		if ad.has(k):
			var o: Color = ad[k]
			ad[k] = Color(minf(1.0, o.r * o.a + c.r * a), minf(1.0, o.g * o.a + c.g * a), minf(1.0, o.b * o.a + c.b * a), 1.0)
		else:
			ad[k] = Color(c.r * a, c.g * a, c.b * a, 1.0)

	func _draw() -> void:
		nm.clear()
		ad.clear()
		if variant == "kor":
			_kor()
		elif variant.begins_with("sade"):
			_sade(variant == "sade_run")
		else:
			_hale()
		var src: Dictionary = ad if additive else nm
		for k in src:
			draw_rect(Rect2(Vector2(k), Vector2.ONE), src[k])

	func _q(x: float, y: float, rx: float, ry: float) -> float:
		return sqrt(pow(x / rx, 2.0) + pow(y / ry, 2.0))

	func _flame(bx: float, by: float, h: float, w: float, seed: float, front: bool) -> void:
		var top: int = int(h)
		for v in range(0, top + 1):
			var f: float = float(v) / maxf(h, 1.0)
			var hw: float = w * pow(sin(PI * clampf(0.12 + f * 0.88, 0.0, 1.0)), 0.8) * (1.0 - f * 0.55)
			var sway: float = sin(t * 7.0 + seed * 9.0 + v * 0.45) * f * 1.4
			var cx: float = bx + sway
			var y: int = int(by) - v
			var x0: int = int(floorf(cx - hw))
			var x1: int = int(ceilf(cx + hw))
			for x in range(x0, x1 + 1):
				var edge: bool = x == x0 or x == x1 or v == top
				var inner: float = 1.0 - absf(float(x) - cx) / maxf(hw + 0.5, 0.5)
				var heat: float = (1.0 - f) * 0.75 + inner * 0.45
				var c: Color = F_HOT if heat > 0.95 else (F_LIGHT if heat > 0.72 else (F_BASE if heat > 0.48 else F_DEEP))
				pn(x, y, F_OUT if edge and f > 0.25 else c)
				pa(x, y, F_BASE, 0.12)
		for gy in range(-2, top + 3):
			for gx in range(-int(w) - 3, int(w) + 4):
				var d: float = Vector2(gx / (w + 2.5), (gy - h * 0.35) / (h * 0.75 + 2.0)).length()
				if d < 1.0:
					pa(int(bx) + gx, int(by) - gy, F_LIGHT, 0.22 * (1.0 - d) * (1.0 - d))

	func _kor() -> void:
		var rx: float = 27.0
		var ry: float = 12.5
		var p: float = fposmod(t, 1.0)
		var flash: float = pow(clampf(1.0 - p / 0.45, 0.0, 1.0), 2.0)
		var grow: float = 1.0 + 0.06 * flash
		var r_o: float = rx * grow
		var ry_o: float = ry * grow
		for y in range(-int(ry_o) - 5, int(ry_o) + 6):
			for x in range(-int(r_o) - 6, int(r_o) + 7):
				var q: float = _q(x, y, r_o, ry_o)
				var dq: float = (q - 1.0) * r_o
				if q < 1.0:
					pa(x, y, F_BASE, (0.07 + 0.08 * flash) * (0.35 + 0.65 * q * q))
				if absf(dq) < 4.5:
					pa(x, y, F_LIGHT, (0.16 + 0.22 * flash) * pow(1.0 - absf(dq) / 4.5, 2.0))
				if dq >= 0.0 and dq < 1.0:
					pn(x, y, F_OUT)
				elif dq >= -1.0 and dq < 0.0:
					pn(x, y, F_LIGHT.lerp(F_HOT, flash))
				elif dq >= -2.0 and dq < -1.0:
					pn(x, y, F_BASE)
				var qi: float = _q(x, y, r_o * 0.62, ry_o * 0.62)
				var di: float = (qi - 1.0) * r_o * 0.62
				if di >= -0.5 and di < 0.5:
					pn(x, y, F_BASE.lerp(F_LIGHT, 0.4 + 0.6 * flash), 0.9)
					pa(x, y, F_LIGHT, 0.12 + 0.2 * flash)
				var qc: float = _q(x, y, 5.0, 2.4)
				if qc < 1.0:
					pa(x, y, F_HOT, (0.25 + 0.35 * flash) * (1.0 - qc))
		var n: int = 8
		var lit: int = int(floorf(t * 6.0)) % n
		for i in n:
			var a: float = float(i) / float(n) * TAU + t * 0.35
			var cx: float = cos(a) * r_o * 0.81
			var cy: float = sin(a) * ry_o * 0.81
			var g: Array = GLYPHS[i]
			var hot: float = 1.0 if i == lit else (0.5 if i == (lit + n - 1) % n else 0.0)
			hot = maxf(hot, flash)
			for gy in 4:
				for gx in 3:
					if str(g[gy])[gx] == "1":
						var x: int = int(roundf(cx)) - 1 + gx
						var y: int = int(roundf(cy)) - 2 + gy
						pn(x, y, F_LIGHT.lerp(F_HOT, hot))
						pa(x, y, F_LIGHT, 0.25 + 0.45 * hot)
		var flames: Array = [[-0.95, 0.0], [-0.55, 0.62], [0.0, 1.0], [0.55, 0.62], [0.95, 0.0], [-0.42, -0.62], [0.42, -0.62]]
		for i in flames.size():
			var fx: float = float(flames[i][0]) * r_o
			var fy: float = float(flames[i][1]) * ry_o
			var ph: float = fposmod(t * 0.7 + P.h11(float(i) * 4.1), 1.0)
			var env: float = sin(PI * ph)
			var h: float = (2.5 + 3.5 * P.vn(t * 3.0 + float(i) * 3.1)) * env + 2.0 * flash
			if h < 1.5:
				continue
			_flame(fx, fy, h * (0.8 if fy < 0.0 else 1.0), 1.0 + 0.4 * env, float(i), fy >= 0.0)
		for i in 12:
			var hx: float = P.h11(float(i) * 3.7 + 2.0)
			var a2: float = hx * TAU
			var life: float = fposmod(t * (0.55 + 0.35 * P.h11(float(i) + 4.0)) + P.h11(float(i) + 9.0), 1.0)
			var bx: float = cos(a2) * r_o * 0.95 + sin(t * 2.5 + float(i)) * 2.0 * life
			var by: float = sin(a2) * ry_o * 0.95 - life * 24.0
			var c: Color = F_HOT if life < 0.3 else (F_LIGHT if life < 0.65 else F_BASE)
			pn(int(bx), int(by), c, 1.0 - life * 0.6)
			pa(int(bx), int(by), F_LIGHT, 0.5 * (1.0 - life))

	func _sade(runes: bool) -> void:
		var rx: float = 19.0
		var ry: float = 8.5
		var p: float = fposmod(t, 1.0)
		var flash: float = pow(clampf(1.0 - p / 0.5, 0.0, 1.0), 2.0)
		var breathe: float = 0.5 + 0.5 * sin(t * 2.2)
		for y in range(-int(ry) - 5, int(ry) + 6):
			for x in range(-int(rx) - 6, int(rx) + 7):
				var q: float = _q(x, y, rx, ry)
				var dq: float = (q - 1.0) * rx
				if q < 1.0:
					pa(x, y, F_BASE, (0.05 + 0.04 * breathe + 0.06 * flash) * q * q)
				if absf(dq) < 4.0:
					pa(x, y, F_LIGHT, (0.1 + 0.05 * breathe + 0.16 * flash) * pow(1.0 - absf(dq) / 4.0, 2.0))
				if runes:
					var qi: float = _q(x, y, rx * 0.7, ry * 0.7)
					if absf((qi - 1.0) * rx * 0.7) < 0.5:
						var ang: float = atan2(y / ry, x / rx)
						if fposmod(ang / TAU * 12.0 + t * 0.15, 1.0) < 0.4:
							pn(x, y, F_BASE, 0.35 + 0.35 * flash)
		var rc: Color = F_BASE.lerp(F_LIGHT, 0.35 + 0.25 * breathe + 0.4 * flash)
		for k in 240:
			var a0: float = float(k) / 240.0 * TAU
			pn(int(roundf(cos(a0) * rx)), int(roundf(sin(a0) * ry)), rc, 0.75)
		for i in 6:
			var hx: float = P.h11(float(i) * 3.7 + 2.0)
			var a2: float = hx * TAU
			var life: float = fposmod(t * (0.45 + 0.25 * P.h11(float(i) + 4.0)) + P.h11(float(i) + 9.0), 1.0)
			var bx: float = cos(a2) * rx * 0.9 + sin(t * 2.0 + float(i)) * 1.5 * life
			var by: float = sin(a2) * ry * 0.9 - life * 16.0
			pn(int(bx), int(by), F_HOT if life < 0.35 else F_LIGHT, 0.9 * (1.0 - life))
			pa(int(bx), int(by), F_LIGHT, 0.35 * (1.0 - life))

	func _jag_points(a: Vector2, b: Vector2, seed: float, amp: float) -> Array:
		var pts: Array = [a, b]
		var lvl_amp: float = amp
		for lvl in 3:
			var out: Array = [pts[0]]
			for j in range(pts.size() - 1):
				var p0: Vector2 = pts[j]
				var p1: Vector2 = pts[j + 1]
				var m: Vector2 = (p0 + p1) * 0.5
				var nrm: Vector2 = (p1 - p0).orthogonal().normalized()
				m += nrm * (P.h11(seed + float(lvl * 17 + j) * 3.3) - 0.5) * 2.0 * lvl_amp
				out.append(m)
				out.append(p1)
			pts = out
			lvl_amp *= 0.5
		return pts

	func _bolt(pts: Array, fade: float, width: int) -> void:
		var n: int = pts.size()
		for j in range(n - 1):
			var p0: Vector2 = pts[j]
			var p1: Vector2 = pts[j + 1]
			var steps: int = int(maxf(absf(p1.x - p0.x), absf(p1.y - p0.y))) + 1
			for s in steps + 1:
				var q: Vector2 = p0.lerp(p1, float(s) / float(steps)).round()
				var along: float = (float(j) + float(s) / float(steps)) / float(n - 1)
				var taper: float = sin(PI * clampf(along, 0.0, 1.0))
				pn(int(q.x), int(q.y), S_HOT if taper > 0.25 else S_LIGHT, fade)
				if width > 1 and taper > 0.35:
					pn(int(q.x), int(q.y) + 1, S_BASE, fade * 0.9)
					pn(int(q.x), int(q.y) - 1, S_LIGHT, fade * 0.8)
				for gy in range(-3, 4):
					for gx in range(-3, 4):
						var d: float = Vector2(gx, gy).length() / 3.5
						if d < 1.0:
							pa(int(q.x) + gx, int(q.y) + gy, S_BASE, 0.07 * fade * (1.0 - d))

	func _bubble(c: Vector2, k: float, flash: float) -> void:
		if k <= 0.0:
			return
		var r: float = 11.0
		var ry: float = 12.5
		for y in range(-int(ry) - 1, int(ry) + 2):
			for x in range(-int(r) - 1, int(r) + 2):
				var q: float = _q(x, y, r, ry)
				if q > 1.0:
					continue
				var rim: bool = q > 0.86
				var a: float = (0.1 + 0.25 * pow(q, 4.0)) * k + 0.35 * flash
				pa(int(c.x) + x, int(c.y) + y, S_LIGHT if rim else S_BASE, a)
				if rim and (x + y) % 3 == 0 and y < 0:
					pa(int(c.x) + x, int(c.y) + y, S_HOT, 0.25 * k + 0.4 * flash)

	func _shards(c: Vector2, dst: Vector2, tc: float, seed: float) -> void:
		for s in 6:
			var hs: float = P.h11(seed * 7.0 + float(s))
			var t0: float = 0.04 + hs * 0.05
			var burst_end: float = t0 + 0.08
			if tc < t0:
				continue
			var ang: float = float(s) / 6.0 * TAU + hs
			var out: Vector2 = c + Vector2(cos(ang) * 11.0, sin(ang) * 12.0)
			var pos: Vector2
			var p: float = clampf((tc - burst_end) / 0.3, 0.0, 1.0)
			if tc < burst_end:
				pos = out + Vector2(cos(ang), sin(ang)) * 4.0 * ((tc - t0) / 0.08)
			else:
				var from: Vector2 = out + Vector2(cos(ang), sin(ang)) * 4.0
				var ctrl: Vector2 = from + Vector2(cos(ang), sin(ang)) * 10.0
				var e: float = p * p
				pos = from.lerp(ctrl, e).lerp(ctrl.lerp(dst, e), e)
			if p >= 1.0:
				continue
			var dir: Vector2 = (dst - pos).normalized()
			for tr in range(1, 6):
				var tp: Vector2 = (pos - dir * float(tr) * (1.0 + p * 2.0)).round()
				pa(int(tp.x), int(tp.y), S_LIGHT, 0.45 * (1.0 - float(tr) / 6.0))
			var shape: Array = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -2), Vector2i(0, 2)] if s % 2 == 0 else [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 0), Vector2i(0, -1)]
			for o2 in shape:
				for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q2: Vector2i = Vector2i(pos.round()) + o2 + dd
					if not shape.has(o2 + dd):
						pn(q2.x, q2.y, S_OUT, 0.85)
			for o in shape:
				var q: Vector2 = pos.round() + Vector2(o)
				pn(int(q.x), int(q.y), S_HOT if o == Vector2i(0, 0) else S_LIGHT)
				pa(int(q.x), int(q.y), S_LIGHT, 0.35)
			pa(int(pos.x), int(pos.y), S_LIGHT, 0.6)

	func _absorb(tc: float) -> void:
		var p: float = (tc - 0.28) / 0.5
		if p < 0.0 or p > 1.0:
			return
		var r: float = 20.0 * (1.0 - p) + 4.0
		var ry: float = r * 0.45
		for y in range(-int(ry) - 2, int(ry) + 3):
			for x in range(-int(r) - 2, int(r) + 3):
				var d: float = (_q(x, y, r, ry) - 1.0) * r
				if absf(d) < 0.7:
					pn(x, y, S_HOT if p < 0.5 else S_LIGHT, 1.0 - p)
				if absf(d) < 3.0:
					pa(x, y, S_LIGHT, 0.3 * (1.0 - p) * (1.0 - absf(d) / 3.0))
		var col_a: float = sin(PI * clampf(p * 1.6, 0.0, 1.0))
		for y in range(-30, 2):
			for x in range(-9, 10):
				var d2: float = Vector2(x / 9.0, (y + 13.0) / 16.0).length()
				if d2 < 1.0:
					pa(x, y, S_LIGHT, 0.3 * col_a * (1.0 - d2) * (1.0 - d2))
		for i in 5:
			var sp: float = clampf(p * 1.4 - float(i) * 0.08, 0.0, 1.0)
			if sp <= 0.0 or sp >= 1.0:
				continue
			var sx: int = int((P.h11(float(i) * 5.1) - 0.5) * 16.0)
			var sy: int = int(-6.0 - P.h11(float(i) * 2.3) * 20.0 - sp * 6.0)
			pn(sx, sy, S_HOT, 1.0 - sp)
			pn(sx + 1, sy, S_LIGHT, 0.8 * (1.0 - sp))
			pn(sx - 1, sy, S_LIGHT, 0.8 * (1.0 - sp))
			pn(sx, sy + 1, S_LIGHT, 0.8 * (1.0 - sp))
			pn(sx, sy - 1, S_LIGHT, 0.8 * (1.0 - sp))

	func _hale() -> void:
		var tc: float = fposmod(t, 1.6)
		var dst: Vector2 = Vector2(0.0, -14.0)
		for i in ENEMIES.size():
			var e: Vector2 = ((ENEMIES[i] as Vector2) - FEET) / CELL + Vector2(0, -BODY_UP / CELL)
			var flash: float = clampf(1.0 - tc / 0.08, 0.0, 1.0)
			var k: float = 1.0 if tc < 0.06 else 0.0
			if tc > 1.25:
				k = clampf((tc - 1.25) / 0.3, 0.0, 1.0) * 0.6
			_bubble(e, k, flash)
			if tc > 0.02 and tc < 0.3:
				var fade: float = 1.0 if tc < 0.14 else 1.0 - (tc - 0.14) / 0.16
				var seed: float = float(i) * 13.0 + floorf(tc * 30.0)
				_bolt(_jag_points(e, dst, seed, 7.0), fade, 2)
				if tc < 0.2:
					var mid: Vector2 = e.lerp(dst, 0.45)
					var br: Vector2 = mid + (dst - e).orthogonal().normalized() * 9.0 * (P.h11(seed + 2.0) - 0.5) * 2.0 + (dst - e).normalized() * 6.0
					_bolt(_jag_points(mid, br, seed + 5.0, 3.0), fade * 0.7, 1)
		_absorb(tc)


func _initialize() -> void:
	_run.call_deferred()


func _char(world: Node2D) -> void:
	var h := Node2D.new()
	h.scale = Vector2(0.5, 0.5)
	world.add_child(h)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = load("res://assets/characters/elara_frames.tres")
	spr.scale = Vector2(1.212, 1.212)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(spr)
	spr.play(spr.sprite_frames.get_animation_names()[0])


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


func _layer(world: Node2D, v: String, add: bool, z: int) -> Fx:
	var fx := Fx.new()
	fx.variant = v
	fx.additive = add
	fx.position = FEET
	fx.scale = Vector2(CELL, CELL)
	fx.z_index = z
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if add:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		fx.material = mat
	world.add_child(fx)
	return fx


func _run() -> void:
	for v in ["sade", "sade_run", "hale"]:
		var world := Node2D.new()
		root.add_child(world)
		var bg := ColorRect.new()
		bg.color = Color(0.38, 0.56, 0.3)
		bg.position = Vector2(-2000, -2000)
		bg.size = Vector2(4000, 4000)
		bg.z_index = -20
		world.add_child(bg)
		var cam := Camera2D.new()
		cam.zoom = Vector2(2, 2)
		world.add_child(cam)
		cam.make_current()
		if v == "hale":
			for e in ENEMIES:
				_enemy(world, e)
		var z: int = 5 if v == "hale" else -1
		var layers: Array = [_layer(world, v, false, z), _layer(world, v, true, z)]
		_char(world)
		DirAccess.make_dir_recursive_absolute(_dir.path_join(v + "2"))
		var frames: int = int(1.6 * FPS) if v == "hale" else int(2.0 * FPS)
		for i in frames:
			for l in layers:
				(l as Fx).t = float(i) / FPS
				(l as Fx).queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var sz: Vector2i = img.get_size()
			var k: float = float(sz.y) / 540.0
			var half: int = int(130.0 * k)
			var c: Vector2i = Vector2i(sz.x / 2, sz.y / 2 + int(10.0 * k))
			img = img.get_region(Rect2i(c - Vector2i(half, half), Vector2i(half * 2, half * 2)))
			img.save_png(_dir.path_join(v + "2").path_join("f_%03d.png" % i))
		print("SHOT ", v)
		world.queue_free()
		await process_frame
	quit()
