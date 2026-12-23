extends RefCounted

const AtmosphereMathScript := preload("res://scripts/atmosphere_math.gd")

const ROW_DOWN := 0
const ROW_RIGHT := 1
const ROW_LEFT := 2
const ROW_UP := 3
const DAY_DARK_MIN := 0.1
const DAY_DARK_SPAN := 0.25
const NIGHT_DARK_MIN := 0.25
const NIGHT_DARK_SPAN := 0.4


static func atmosphere(tree: SceneTree) -> Node:
	var scene: Node = tree.current_scene if tree != null else null
	return scene.get_node_or_null("Atmosphere") if scene != null else null


static func darkness(atmo: Node) -> float:
	return float(atmo.call("get_darkness")) if atmo != null and is_instance_valid(atmo) else 0.0


static func weather(atmo: Node) -> int:
	return int(atmo.get("weather")) if atmo != null and is_instance_valid(atmo) else AtmosphereMathScript.Weather.CLEAR


static func wet(atmo: Node) -> bool:
	var w: int = weather(atmo)
	return w == AtmosphereMathScript.Weather.RAINY or w == AtmosphereMathScript.Weather.STORM


static func day_alpha(atmo: Node) -> float:
	if wet(atmo):
		return 0.0
	return 1.0 - clampf((darkness(atmo) - DAY_DARK_MIN) / DAY_DARK_SPAN, 0.0, 1.0)


static func night_alpha(atmo: Node) -> float:
	if weather(atmo) == AtmosphereMathScript.Weather.STORM:
		return 0.0
	var k: float = clampf((darkness(atmo) - NIGHT_DARK_MIN) / NIGHT_DARK_SPAN, 0.0, 1.0)
	return k * (0.45 if wet(atmo) else 1.0)


static func view_rect(item: CanvasItem, grow: float) -> Rect2:
	var vp: Viewport = item.get_viewport() if item != null else null
	if vp == null:
		return Rect2()
	var inv: Transform2D = (vp.get_canvas_transform() * item.get_global_transform()).affine_inverse()
	var size: Vector2 = vp.get_visible_rect().size
	return Rect2(inv * Vector2.ZERO, Vector2.ZERO).expand(inv * size).grow(grow)


static func player_points(item: Node2D) -> PackedVector2Array:
	var out := PackedVector2Array()
	if item == null or not item.is_inside_tree():
		return out
	for p: Node in item.get_tree().get_nodes_in_group("player"):
		if p is Node2D and is_instance_valid(p):
			out.append(item.to_local((p as Node2D).global_position))
	return out


static func nearest_player(pts: PackedVector2Array, p: Vector2) -> float:
	var best: float = INF
	for q: Vector2 in pts:
		best = minf(best, p.distance_to(q))
	return best


static func layer(harita: Node, path: String) -> TileMapLayer:
	return harita.get_node_or_null(path) as TileMapLayer if harita != null else null


static func cell_pos(harita: Node2D, l: TileMapLayer, c: Vector2i) -> Vector2:
	return harita.to_local(l.to_global(l.map_to_local(c)))


static func cell_set(l: TileMapLayer) -> Dictionary:
	var out: Dictionary = {}
	if l != null:
		for c: Vector2i in l.get_used_cells():
			out[c] = true
	return out


static func spread(cells: Array, min_gap: float, max_n: int, seed_v: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var pool: Array = cells.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out: Array = []
	for c in pool:
		if out.size() >= max_n:
			break
		var ok := true
		for o in out:
			if Vector2(c).distance_to(Vector2(o)) < min_gap:
				ok = false
				break
		if ok:
			out.append(c)
	return out


static func dir_row(d: Vector2) -> int:
	if absf(d.x) >= absf(d.y):
		return ROW_RIGHT if d.x >= 0.0 else ROW_LEFT
	return ROW_DOWN if d.y >= 0.0 else ROW_UP


static func hash01(a: int, b: int) -> float:
	var h: int = (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h ^ (h >> 16), 100003)) / 100003.0
