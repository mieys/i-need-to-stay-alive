extends RefCounted

const SPLIT_FILL := 0.75
const SPAN_INSET := 4.0


static func component_rects(cell_origin_px: Dictionary, cell_px: float = 16.0) -> Array[Rect2]:
	var seen: Dictionary = {}
	var out: Array[Rect2] = []
	for start: Vector2i in cell_origin_px:
		if seen.has(start):
			continue
		var stack: Array[Vector2i] = [start]
		var comp: Dictionary = {}
		seen[start] = true
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var klo := Vector2i(1 << 30, 1 << 30)
		var khi := Vector2i(-(1 << 30), -(1 << 30))
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			comp[c] = true
			klo = Vector2i(mini(klo.x, c.x), mini(klo.y, c.y))
			khi = Vector2i(maxi(khi.x, c.x), maxi(khi.y, c.y))
			var p: Vector2 = cell_origin_px[c]
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
			hi = Vector2(maxf(hi.x, p.x + cell_px), maxf(hi.y, p.y + cell_px))
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					var n := Vector2i(c.x + dx, c.y + dy)
					if (dx != 0 or dy != 0) and cell_origin_px.has(n) and not seen.has(n):
						seen[n] = true
						stack.append(n)
		var box: int = (khi.x - klo.x + 1) * (khi.y - klo.y + 1)
		if float(comp.size()) >= SPLIT_FILL * float(box):
			out.append(Rect2(lo, hi - lo))
		else:
			out.append_array(_split_rects(comp, cell_origin_px, cell_px))
	return out


static func _split_rects(comp: Dictionary, cell_origin_px: Dictionary, cell_px: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var left: Dictionary = comp.duplicate()
	while not left.is_empty():
		var best_area: int = 0
		var best := Rect2i()
		for c: Vector2i in left:
			var w: int = 0
			while left.has(Vector2i(c.x + w, c.y)):
				w += 1
			var h: int = 0
			while w > 0:
				var row_w: int = 0
				while row_w < w and left.has(Vector2i(c.x + row_w, c.y + h)):
					row_w += 1
				if row_w == 0:
					break
				w = row_w
				h += 1
				if w * h > best_area:
					best_area = w * h
					best = Rect2i(c, Vector2i(w, h))
		for x in range(best.position.x, best.end.x):
			for y in range(best.position.y, best.end.y):
				left.erase(Vector2i(x, y))
		var p: Vector2 = cell_origin_px[best.position]
		out.append(Rect2(p, Vector2(best.size) * cell_px))
	return out


static func joined_zone(a: Rect2, b: Rect2) -> Rect2:
	if not a.grow(1.0).intersects(b):
		return Rect2()
	var ox: float = minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
	var oy: float = minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
	if ox >= oy:
		var y0: float = minf(a.position.y, b.position.y)
		return Rect2(maxf(a.position.x, b.position.x), y0, ox, maxf(a.end.y, b.end.y) - y0)
	var x0: float = minf(a.position.x, b.position.x)
	return Rect2(x0, maxf(a.position.y, b.position.y), maxf(a.end.x, b.end.x) - x0, oy)


static func within_span(rect: Rect2, feet: Vector2) -> bool:
	if rect.size.x >= rect.size.y:
		return feet.x > rect.position.x + SPAN_INSET and feet.x < rect.end.x - SPAN_INSET
	return feet.y > rect.position.y + SPAN_INSET and feet.y < rect.end.y - SPAN_INSET


static func entered_from_end(prev: Vector2, rect: Rect2) -> bool:
	var end_over: float
	var side_over: float
	if rect.size.x >= rect.size.y:
		end_over = maxf(rect.position.x - prev.x, prev.x - rect.end.x)
		side_over = maxf(rect.position.y - prev.y, prev.y - rect.end.y)
	else:
		end_over = maxf(rect.position.y - prev.y, prev.y - rect.end.y)
		side_over = maxf(rect.position.x - prev.x, prev.x - rect.end.x)
	return end_over > 0.0 and end_over >= side_over


static func step_state(state: Dictionary, feet: Vector2, rects: Array) -> Dictionary:
	var idx: int = -1
	for i in range(rects.size()):
		if (rects[i] as Rect2).has_point(feet):
			idx = i
			break
	var deck: bool = bool(state.get("deck", false))
	var was: int = int(state.get("idx", -1))
	if idx < 0:
		deck = false
	elif idx != was:
		if deck and was >= 0 and was < rects.size() and joined_zone(rects[was], rects[idx]).has_area():
			deck = true
		else:
			deck = state.has("prev") and entered_from_end(state["prev"], rects[idx])
	return {"idx": idx, "deck": deck, "prev": feet}
