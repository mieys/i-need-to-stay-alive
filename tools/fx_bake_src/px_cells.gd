extends RefCounted

const TEXEL := 1.212


static func dot(cells: Dictionary, pos: Vector2, n: int, col: Color) -> void:
	var g: Vector2 = pos / TEXEL
	var ox: int = floori(g.x) if n % 2 == 1 else roundi(g.x)
	var oy: int = floori(g.y) if n % 2 == 1 else roundi(g.y)
	for y in n:
		for x in n:
			cells[Vector2i(ox + x - n / 2, oy + y - n / 2)] = col


static func line(cells: Dictionary, a: Vector2, b: Vector2, col: Color, n: int = 1) -> void:
	var d: Vector2 = (b - a) / TEXEL
	var steps: int = maxi(1, ceili(maxf(absf(d.x), absf(d.y))))
	for i in steps + 1:
		dot(cells, a.lerp(b, float(i) / float(steps)), n, col)


static func plus(cells: Dictionary, pos: Vector2, col: Color) -> void:
	for o: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		dot(cells, pos + o * TEXEL, 1, col)


static func flush(ci: CanvasItem, cells: Dictionary, alpha: float = 1.0) -> void:
	for c: Vector2i in cells:
		var col: Color = cells[c]
		col.a *= alpha
		ci.draw_rect(Rect2(Vector2(c) * TEXEL, Vector2(TEXEL, TEXEL)), col)


static func glow(ci: CanvasItem, center: Vector2, radius: float, col: Color) -> void:
	if radius < TEXEL:
		return
	var r: int = ceili(radius / TEXEL)
	var c := Vector2i((center / TEXEL).round())
	for y in range(-r, r):
		for x in range(-r, r):
			var q: float = Vector2(x + 0.5, y + 0.5).length() * TEXEL / radius
			if q >= 1.0:
				continue
			var k: float = 1.0 - q * q
			ci.draw_rect(Rect2(Vector2(c + Vector2i(x, y)) * TEXEL, Vector2(TEXEL, TEXEL)), Color(col.r, col.g, col.b, col.a * k * sqrt(k)))
