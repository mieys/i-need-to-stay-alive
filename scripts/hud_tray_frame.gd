extends RefCounted


const HudTheme := preload("res://scripts/hud_theme.gd")

const TL: Array[String] = ["..oooo", ".oHHHH", "oHAAAA", "oHAooo", "oHAo..", "oHAo.."]
const TR: Array[String] = ["oooo..", "HHHHo.", "AAAAHo", "oooLAo", "..oLAo", "..oLAo"]
const BL: Array[String] = ["oHAo..", "oHAo..", "oHAooo", "oALLLL", ".oAAAA", "..oooo"]
const BR: Array[String] = ["..oLAo", "..oLAo", "oooLAo", "LLLLAo", "AAAAo.", "oooo.."]
const EDGE_TL := "oHAo"
const EDGE_BR := "oALo"


static func _col(ch: String, accent: Color, pal: Array = []) -> Color:
	if pal.size() == 3:
		match ch:
			"H": return pal[0]
			"A": return pal[1]
			"L": return pal[2]
	match ch:
		"o": return HudTheme.OUTLINE
		"H": return HudTheme.RIM_HI
		"L": return HudTheme.RIM_LO
		"A": return accent if accent.a > 0.0 else HudTheme.RIM
	return Color(0, 0, 0, 0)


static func draw(ci: CanvasItem, r: Rect2, layer_px: float, accent: Color = Color(0, 0, 0, 0), pal: Array = []) -> void:
	var box: Rect2 = px_rect(ci, r, layer_px)
	if box.size == Vector2.ZERO:
		return
	var t: float = maxf(1.0, layer_px)
	ci.draw_set_transform_matrix(ci.get_global_transform().affine_inverse())
	_draw_px(ci, box.position, int(box.size.x / t), int(box.size.y / t), t, accent, pal)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func px_rect(ci: CanvasItem, r: Rect2, layer_px: float) -> Rect2:
	var xf: Transform2D = ci.get_global_transform()
	var a: Vector2 = (xf * r.position).round()
	var b: Vector2 = (xf * r.end).round()
	var t: float = maxf(1.0, layer_px)
	var aw: int = int(floorf((b.x - a.x) / t))
	var ah: int = int(floorf((b.y - a.y) / t))
	if aw < 12 or ah < 12:
		return Rect2()
	var o := Vector2(a.x + floorf(((b.x - a.x) - aw * t) * 0.5), a.y + floorf(((b.y - a.y) - ah * t) * 0.5))
	return Rect2(o, Vector2(aw, ah) * t)


static func draw_local(ci: CanvasItem, r: Rect2, t: float, accent: Color = Color(0, 0, 0, 0), pal: Array = []) -> void:
	t = maxf(1.0, t)
	var aw: int = int(floorf(r.size.x / t))
	var ah: int = int(floorf(r.size.y / t))
	if aw < 12 or ah < 12:
		return
	var o := r.position + ((r.size - Vector2(aw, ah) * t) * 0.5).floor()
	_draw_px(ci, o, aw, ah, t, accent, pal)


static func _draw_thin(ci: CanvasItem, o: Vector2, w: float, h: float, accent: Color, pal: Array) -> void:
	var c: Color = _col("A", accent, pal)
	var k: float = float(HudTheme.THIN_FRAME_W)
	ci.draw_rect(Rect2(o.x + k, o.y, w - 2.0 * k, k), c)
	ci.draw_rect(Rect2(o.x + k, o.y + h - k, w - 2.0 * k, k), c)
	ci.draw_rect(Rect2(o.x, o.y + k, k, h - 2.0 * k), c)
	ci.draw_rect(Rect2(o.x + w - k, o.y + k, k, h - 2.0 * k), c)


static func _draw_px(ci: CanvasItem, o: Vector2, aw: int, ah: int, t: float, accent: Color, pal: Array = []) -> void:
	if HudTheme.THIN_FRAMES:
		_draw_thin(ci, o, aw * t, ah * t, accent, pal)
		return
	_tile(ci, TL, o, t, accent, pal)
	_tile(ci, TR, o + Vector2((aw - 6) * t, 0.0), t, accent, pal)
	_tile(ci, BL, o + Vector2(0.0, (ah - 6) * t), t, accent, pal)
	_tile(ci, BR, o + Vector2((aw - 6) * t, (ah - 6) * t), t, accent, pal)
	var run_w: float = (aw - 12) * t
	var run_h: float = (ah - 12) * t
	for k in 4:
		var c_tl: Color = _col(EDGE_TL[k], accent, pal)
		var c_br: Color = _col(EDGE_BR[k], accent, pal)
		if run_w > 0.0:
			ci.draw_rect(Rect2(o.x + 6.0 * t, o.y + k * t, run_w, t), c_tl)
			ci.draw_rect(Rect2(o.x + 6.0 * t, o.y + (ah - 1 - k) * t, run_w, t), c_br)
		if run_h > 0.0:
			ci.draw_rect(Rect2(o.x + k * t, o.y + 6.0 * t, t, run_h), c_tl)
			ci.draw_rect(Rect2(o.x + (aw - 1 - k) * t, o.y + 6.0 * t, t, run_h), c_br)


static func _tile(ci: CanvasItem, rows: Array[String], p: Vector2, t: float, accent: Color, pal: Array = []) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch: String = row[x]
			if ch == ".":
				continue
			ci.draw_rect(Rect2(p.x + x * t, p.y + y * t, t, t), _col(ch, accent, pal))
