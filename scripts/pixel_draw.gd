extends RefCounted


const TEXEL := 1.212
const ShadowsFlag := preload("res://scripts/shadows_flag.gd")


static func snap(v: Vector2) -> Vector2:
	return (v / TEXEL).round() * TEXEL


static func px(ci: CanvasItem, pos: Vector2, n: int, col: Color) -> void:
	var s: float = float(n) * TEXEL
	ci.draw_rect(Rect2(snap(pos) - Vector2(s, s) * 0.5, Vector2(s, s)), col)


static func rect(ci: CanvasItem, pos: Vector2, w: int, h: int, col: Color) -> void:
	var size := Vector2(float(w), float(h)) * TEXEL
	ci.draw_rect(Rect2(snap(pos) - size * 0.5, size), col)


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, n: int = 1) -> void:
	var step: float = TEXEL * float(maxi(n, 1))
	var steps: int = maxi(1, int(a.distance_to(b) / step))
	for i in range(steps + 1):
		px(ci, a.lerp(b, float(i) / float(steps)), n, col)


static func ring(ci: CanvasItem, center: Vector2, radius: float, col: Color, n: int = 1, dash_on: int = 0, dash_off: int = 0, phase: float = 0.0, from_angle: float = 0.0, sweep: float = TAU) -> void:
	var step: float = TEXEL * float(maxi(n, 1))
	var count: int = maxi(8, int(absf(sweep) * radius / step))
	var period: int = dash_on + dash_off
	for i in range(count):
		if period > 0 and (int(float(i) + phase) % period) >= dash_on:
			continue
		var a: float = from_angle + sweep * float(i) / float(count)
		px(ci, center + Vector2(cos(a), sin(a)) * radius, n, col)


static func disc(ci: CanvasItem, center: Vector2, radius: float, col: Color) -> void:
	var c: Vector2 = snap(center)
	var rt: int = int(radius / TEXEL)
	for iy in range(-rt, rt + 1):
		var hw: float = sqrt(maxf(0.0, float(rt * rt) - float(iy * iy)))
		if hw < 0.5:
			continue
		ci.draw_rect(Rect2(c.x - hw * TEXEL, c.y + float(iy) * TEXEL - TEXEL * 0.5, hw * 2.0 * TEXEL, TEXEL), col)


static func disc_dither(ci: CanvasItem, center: Vector2, radius: float, col: Color, _parity: int = 0, _cell: int = 1) -> void:
	disc(ci, center, radius, Color(col.r, col.g, col.b, col.a * 0.5))


static func art(ci: CanvasItem, center: Vector2, rows: Array, palette: Dictionary, scale: float = 1.0, flip_x: bool = false, flip_y: bool = false) -> void:
	var h: int = rows.size()
	if h == 0:
		return
	var w: int = str(rows[0]).length()
	var cell: float = TEXEL * scale
	var origin: Vector2 = snap(center) - Vector2(float(w), float(h)) * cell * 0.5
	for y in range(h):
		var row: String = str(rows[y])
		for x in range(w):
			var ch: String = row.substr(x, 1)
			if not palette.has(ch):
				continue
			var xx: int = (w - 1 - x) if flip_x else x
			var yy: int = (h - 1 - y) if flip_y else y
			ci.draw_rect(Rect2(origin + Vector2(float(xx), float(yy)) * cell, Vector2(cell, cell)), palette[ch])


const GROUND_SHADOW_TWO_TONE := false
const GROUND_SHADOW_CORE_W := 0.68
static func ground_shadow(ci: CanvasItem, center: Vector2, radius: Vector2, edge_color: Color = Color(0.0, 0.0, 0.0, 0.28), core_color: Color = Color(0.0, 0.0, 0.0, 0.2)) -> void:
	if not ShadowsFlag.entities:
		return
	if radius.x <= 0.0 or radius.y <= 0.0:
		return
	var flat := Color(edge_color.r, edge_color.g, edge_color.b,
			edge_color.a + (1.0 - edge_color.a) * core_color.a * GROUND_SHADOW_CORE_W)
	var rows: int = int(ceil(radius.y / TEXEL))
	for iy in range(-rows, rows + 1):
		var f: float = (float(iy) * TEXEL) / radius.y
		if absf(f) > 1.0:
			continue
		var hw: float = radius.x * sqrt(1.0 - f * f)
		var w: float = roundf(hw / TEXEL) * TEXEL
		if w <= 0.0:
			continue
		var y: float = center.y + float(iy) * TEXEL - TEXEL * 0.5
		if not GROUND_SHADOW_TWO_TONE:
			ci.draw_rect(Rect2(center.x - w, y, w * 2.0, TEXEL), flat)
			continue
		ci.draw_rect(Rect2(center.x - w, y, w * 2.0, TEXEL), edge_color)
		var wc: float = roundf(w * GROUND_SHADOW_CORE_W / TEXEL) * TEXEL
		if wc > 0.0:
			ci.draw_rect(Rect2(center.x - wc, y, wc * 2.0, TEXEL), core_color)


const _FIRE_STOPS: Array[Color] = [
	Color(1.0, 0.96, 0.7),
	Color(1.0, 0.78, 0.22),
	Color(1.0, 0.5, 0.1),
	Color(0.9, 0.2, 0.06),
	Color(0.45, 0.08, 0.06),
]


static func fire_color(t: float) -> Color:
	var f: float = clampf(t, 0.0, 1.0) * 4.0
	var i: int = mini(int(f), 3)
	return _FIRE_STOPS[i].lerp(_FIRE_STOPS[i + 1], f - float(i))


static func hash01(seed_value: int) -> float:
	var x: int = seed_value * 374761393 + 668265263
	x = (x ^ (x >> 13)) * 1274126177
	x = x ^ (x >> 16)
	return float(x & 0xFFFF) / 65535.0


static func spawn_burst(host: Node, world_pos: Vector2, palette: String = "fire", count: int = 18, speed: float = 160.0, life: float = 0.5) -> Node2D:
	if host == null or not is_instance_valid(host):
		return null
	var fx := Node2D.new()
	fx.set_script(load("res://scripts/fx_pixel_burst.gd"))
	fx.set("palette", palette)
	fx.set("count", count)
	fx.set("speed", speed)
	fx.set("life", life)
	host.add_child(fx)
	fx.global_position = world_pos
	return fx
