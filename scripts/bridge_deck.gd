extends RefCounted


static func component_rects(cell_origin_px: Dictionary, cell_px: float = 16.0) -> Array[Rect2]:
	var seen: Dictionary = {}
	var out: Array[Rect2] = []
	for start: Vector2i in cell_origin_px:
		if seen.has(start):
			continue
		var stack: Array[Vector2i] = [start]
		seen[start] = true
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			var p: Vector2 = cell_origin_px[c]
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
			hi = Vector2(maxf(hi.x, p.x + cell_px), maxf(hi.y, p.y + cell_px))
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					var n := Vector2i(c.x + dx, c.y + dy)
					if (dx != 0 or dy != 0) and cell_origin_px.has(n) and not seen.has(n):
						seen[n] = true
						stack.append(n)
		out.append(Rect2(lo, hi - lo))
	return out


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
		deck = state.has("prev") and entered_from_end(state["prev"], rects[idx])
	return {"idx": idx, "deck": deck, "prev": feet}
