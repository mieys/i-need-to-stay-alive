extends "res://scripts/assasin_knot.gd"


static var look: String = "A"


func _line(points: PackedVector2Array, col: Color, w: float) -> void:
	super._line(points, col, w if w < 2.5 else w - 2.0)


func _draw_all() -> void:
	super._draw_all()
	if _over.modulate.a < 0.9:
		_over.modulate = Color(0.6, 0.6, 0.6, 0.6)


func _draw_rope(live: PackedVector2Array) -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in live:
		pts.append(_art(p))
	var a: float = 1.0
	if not _fade.is_empty():
		a = 1.0 - floorf(float(_fade["t"]) / KnotMath.DISSOLVE_TIME * 4.0) * 0.25
	elif not _join.is_empty():
		var u: float = clampf(float(_join["t"]) / KnotMath.JOIN_TIME, 0.0, 1.0)
		var gap: Vector2 = (pts[0] - pts[pts.size() - 1]) * u * u * 0.5
		pts.append(pts[pts.size() - 1] + gap)
		pts.insert(0, pts[0] - gap)
	var hot := PackedVector2Array()
	if not _join.is_empty():
		hot = pts
	elif _hint >= 0:
		hot = pts.slice(_hint)
	match look:
		"A":
			super._line(pts, Color(C_BLACK, 0.55 * a), 3.0)
			super._line(pts, Color(C_CORE, a), 1.0)
			super._line(hot, Color(C_LIGHT, a), 1.0)
		"B":
			super._line(pts, Color(C_BLACK, 0.35 * a), 4.0)
			super._line(pts, Color(C_MID, a), 2.0)
			super._line(hot, Color(C_CORE, a), 2.0)
		"C":
			var quad := PackedVector2Array()
			quad.resize(4)
			var veil := Color(C_MID, 0.38 * a)
			for i in range(pts.size() - 1):
				quad[0] = pts[i]
				quad[1] = pts[i + 1]
				quad[2] = pts[i + 1] + Vector2(0.0, -7.0)
				quad[3] = pts[i] + Vector2(0.0, -7.0)
				RenderingServer.canvas_item_add_triangle_array(_ci, PackedInt32Array([0, 1, 2, 0, 2, 3]), quad, PackedColorArray([veil]))
			var top := PackedVector2Array()
			for p: Vector2 in pts:
				top.append(p + Vector2(0.0, -7.0))
			super._line(top, Color(C_CORE, 0.4 * a), 1.0)
			super._line(pts, Color(C_CORE, a), 1.0)
			super._line(hot, Color(C_LIGHT, a), 1.0)
