extends StyleBox

const TILE: Texture2D = preload("res://assets/ui/panel_doku/ahsap_damar_paket_3x.png")
const PX := 3.0
const MIN_SIDE := 36.0

static var enabled := true

var inner: StyleBox
var inset: Array = [0.0, 0.0, 0.0, 0.0]
var strength := 1.0


func setup(sb: StyleBox, l: float, t: float, r: float, b: float, a: float = 1.0) -> StyleBox:
	inner = sb
	inset = [l, t, r, b]
	strength = a
	content_margin_left = sb.get_margin(SIDE_LEFT)
	content_margin_top = sb.get_margin(SIDE_TOP)
	content_margin_right = sb.get_margin(SIDE_RIGHT)
	content_margin_bottom = sb.get_margin(SIDE_BOTTOM)
	return self


func _expand(rect: Rect2) -> Rect2:
	if inner is StyleBoxTexture or inner is StyleBoxFlat:
		return rect.grow_individual(float(inner.get("expand_margin_left")), float(inner.get("expand_margin_top")),
			float(inner.get("expand_margin_right")), float(inner.get("expand_margin_bottom")))
	return rect


func _get_draw_rect(rect: Rect2) -> Rect2:
	return _expand(rect)


func _draw(ci: RID, rect: Rect2) -> void:
	if inner == null:
		return
	inner.draw(ci, rect)
	if not enabled or strength <= 0.0:
		return
	var box: Rect2 = _expand(rect)
	if minf(box.size.x, box.size.y) < MIN_SIDE:
		return
	var r := Rect2(box.position + Vector2(inset[0], inset[1]), box.size - Vector2(inset[0] + inset[2], inset[1] + inset[3]))
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var mod := Color(1, 1, 1, strength)
	if inner is StyleBoxTexture:
		mod.a *= (inner as StyleBoxTexture).modulate_color.a
	var ts: Vector2 = TILE.get_size()
	var h: int = absi(hash(Vector2i(int(box.size.x), int(box.size.y))))
	var off := Vector2(float((h % int(ts.x / PX)) * PX), float(((h / 7) % int(ts.y / PX)) * PX))
	var rid: RID = TILE.get_rid()
	var y: float = -off.y
	while y < r.size.y:
		var x: float = -off.x
		while x < r.size.x:
			var tr := Rect2(r.position + Vector2(x, y), ts)
			var cl: Rect2 = tr.intersection(r)
			if cl.size.x > 0.0 and cl.size.y > 0.0:
				RenderingServer.canvas_item_add_texture_rect_region(ci, cl, rid, Rect2(cl.position - tr.position, cl.size), mod)
			x += ts.x
		y += ts.y
