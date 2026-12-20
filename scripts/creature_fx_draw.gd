extends RefCounted


const TEXEL := 1.212
const GROUND_Y := 0.62


static func head_offset(o: Node2D, fallback: float = -30.0) -> float:
	if o == null or not is_instance_valid(o):
		return fallback
	var spr: Variant = o.get("frame_sprite")
	if spr is Sprite2D:
		var art: GDScript = load("res://scripts/boss_bar_art.gd")
		var top: Variant = art.head_top_local(spr as Sprite2D)
		if top != null:
			return float(top) * o.global_scale.y
	return fallback


static func snap(p: Vector2) -> Vector2:
	return (p / TEXEL).round() * TEXEL


static func px(ci: CanvasItem, p: Vector2, col: Color, size: int = 1) -> void:
	if col.a <= 0.003:
		return
	var s: float = TEXEL * size
	var q: Vector2 = snap(p)
	ci.draw_rect(Rect2(q - Vector2(s, s) * 0.5, Vector2(s, s)), col)


static func disc(ci: CanvasItem, center: Vector2, r_px: float, col: Color, flat: float = 1.0) -> void:
	if col.a <= 0.003 or r_px < 0.0:
		return
	var c: Vector2 = snap(center)
	var rows: int = int(ceil(r_px * flat))
	for yy in range(-rows, rows + 1):
		var fy: float = float(yy) / maxf(flat, 0.01)
		var half: float = floor(sqrt(maxf(0.0, r_px * r_px - fy * fy)) + 0.35)
		if half <= 0.0 and yy != 0:
			continue
		ci.draw_rect(Rect2(c + Vector2(-half - 0.5, yy - 0.5) * TEXEL, Vector2(half * 2.0 + 1.0, 1.0) * TEXEL), col)


static func ground_disc(ci: CanvasItem, center: Vector2, r_world: float, col: Color) -> void:
	disc(ci, center, r_world / TEXEL, col, GROUND_Y)


static func ground_ring(ci: CanvasItem, center: Vector2, r_world: float, thick_px: float, col: Color, dashes: int = 0, dash_on: float = 0.5,
		phase: float = 0.0) -> void:
	if col.a <= 0.003 or r_world <= 0.0:
		return
	var r_out: float = r_world / TEXEL
	var r_in: float = maxf(r_out - thick_px, 0.0)
	var c: Vector2 = snap(center)
	var rows: int = int(ceil(r_out * GROUND_Y))
	for yy in range(-rows, rows + 1):
		var fy: float = float(yy) / GROUND_Y
		if absf(fy) > r_out:
			continue
		var ho: float = floor(sqrt(maxf(0.0, r_out * r_out - fy * fy)) + 0.35)
		var hi: float = floor(sqrt(maxf(0.0, r_in * r_in - fy * fy)) + 0.35) if absf(fy) < r_in else -1.0
		var segs: Array = [Vector2(-ho, ho)] if hi < 0.0 else [Vector2(-ho, -hi - 1.0), Vector2(hi + 1.0, ho)]
		for s: Vector2 in segs:
			if s.y < s.x:
				continue
			if dashes <= 0:
				ci.draw_rect(Rect2(c + Vector2(s.x - 0.5, yy - 0.5) * TEXEL, Vector2(s.y - s.x + 1.0, 1.0) * TEXEL), col)
				continue
			var x: float = s.x
			while x <= s.y:
				var x_end: float = minf(x + 1.0, s.y)
				var mid: float = (x + x_end) * 0.5
				if fposmod((atan2(fy, mid) + phase) / TAU * float(dashes), 1.0) < dash_on:
					ci.draw_rect(Rect2(c + Vector2(x - 0.5, yy - 0.5) * TEXEL, Vector2(x_end - x + 1.0, 1.0) * TEXEL), col)
				x = x_end + 1.0


static func puff(ci: CanvasItem, center: Vector2, r_px: float, light: Color, mid: Color, shadow: Color, alpha: float = 1.0) -> void:
	if r_px < 0.6 or alpha <= 0.01:
		return
	disc(ci, center + Vector2(0.0, 0.5) * TEXEL, r_px, Color(shadow, shadow.a * alpha))
	disc(ci, center - Vector2(0.0, maxf(r_px * 0.18, 0.5)) * TEXEL, r_px * 0.86, Color(mid, mid.a * alpha))
	if r_px >= 2.0:
		disc(ci, center - Vector2(r_px * 0.22, r_px * 0.42) * TEXEL, r_px * 0.46, Color(light, light.a * alpha))


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, size: int = 1) -> void:
	var d: Vector2 = b - a
	var n: int = maxi(int(ceil(d.length() / TEXEL)), 1)
	for i in range(n + 1):
		px(ci, a + d * (float(i) / float(n)), col, size)


static func tapered_line(ci: CanvasItem, a: Vector2, b: Vector2, col_head: Color, col_tail: Color, size: int = 1) -> void:
	var d: Vector2 = b - a
	var n: int = maxi(int(ceil(d.length() / TEXEL)), 1)
	for i in range(n + 1):
		var u: float = float(i) / float(n)
		var c: Color = col_head.lerp(col_tail, u)
		c.a *= 1.0 - u * 0.85
		px(ci, a + d * u, c, size if u < 0.45 else 1)


static func chunk(ci: CanvasItem, center: Vector2, r_px: float, rot: float, pal: Array, crystal: bool = false) -> void:
	if r_px < 0.6:
		return
	var pts: Array = []
	var n: int = 4 if crystal else 6
	for i in range(n):
		var a: float = rot + float(i) / float(n) * TAU
		var rr: float = r_px * ((1.0 if i % 2 == 0 else 0.42) if crystal else (0.8 + 0.2 * float((i * 7) % 3) / 2.0))
		pts.append(Vector2(cos(a), sin(a)) * rr)
	var rows: int = int(ceil(r_px)) + 1
	var c: Vector2 = snap(center)
	var fill: Array = []
	for yy in range(-rows, rows + 1):
		for xx in range(-rows, rows + 1):
			if _inside(Vector2(xx, yy), pts):
				fill.append(Vector2i(xx, yy))
	var lookup: Dictionary = {}
	for f: Vector2i in fill:
		lookup[f] = true
	for f: Vector2i in fill:
		var edge: bool = false
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not lookup.has(f + d):
				edge = true
				break
		var col: Color
		if edge:
			col = pal[0]
		elif f.y < -r_px * 0.25 and f.x < r_px * 0.2:
			col = pal[3] if (f.y < -r_px * 0.5 and f.x < 0) else pal[2]
		else:
			col = pal[1]
		ci.draw_rect(Rect2(c + Vector2(f.x - 0.5, f.y - 0.5) * TEXEL, Vector2.ONE * TEXEL), col)


static func _inside(p: Vector2, poly: Array) -> bool:
	var inside: bool = false
	var j: int = poly.size() - 1
	for i in range(poly.size()):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[j]
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			inside = not inside
		j = i
	return inside
