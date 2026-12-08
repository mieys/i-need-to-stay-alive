extends RefCounted


const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")

const EDGE_INSET := 16.0
const NEAR_MAIN := 2
const DASH_STEP := 4.0

static var _built_for: int = 0
static var _forest: TileMapLayer = null
static var _rect := Rect2i()
static var _main: Dictionary = {}
static var _landings := PackedVector2Array()


static func reset() -> void:
	_built_for = 0
	_forest = null
	_main = {}
	_landings = PackedVector2Array()


static func ensure() -> bool:
	if not MapProfilesScript.creatures_from_outside():
		return false
	var forest: TileMapLayer = GameManager.get_forest_layer()
	if forest == null:
		return false
	TerrainCollisionScript.ensure(forest)
	if forest.get_instance_id() != _built_for:
		var world: Rect2 = GameManager.get_map_world_rect()
		if world.size == Vector2.ZERO:
			return false
		_build(forest, world)
	return not _main.is_empty()


static func can_land(world_pos: Vector2) -> bool:
	if not ensure():
		return true
	return _main.has(TerrainCollisionScript.cell_of(world_pos))


static func safe_dash_end(from: Vector2, to: Vector2) -> Vector2:
	if can_land(to):
		return to
	var steps: int = int(ceilf(from.distance_to(to) / DASH_STEP))
	for i in range(steps - 1, 0, -1):
		var p: Vector2 = from.lerp(to, float(i) / float(steps))
		if can_land(p):
			return p
	return from


static func is_stranded(world_pos: Vector2) -> bool:
	if not ensure():
		return false
	var cell: Vector2i = TerrainCollisionScript.cell_of(world_pos)
	if _main.has(cell):
		return false
	if not _rect.has_point(cell) or TerrainCollisionScript.is_cell_water(cell) or TerrainCollisionScript.is_cell_player_only(cell) or _is_open(cell):
		return true
	for dy in range(-NEAR_MAIN, NEAR_MAIN + 1):
		for dx in range(-NEAR_MAIN, NEAR_MAIN + 1):
			if _main.has(cell + Vector2i(dx, dy)):
				return false
	return true


static func is_drop_stranded(world_pos: Vector2) -> bool:
	return is_stranded(world_pos - Vector2(0.0, TerrainCollisionScript.FEET_SHIFT))


static func nearest_landing(world_pos: Vector2) -> Vector2:
	if not ensure():
		return Vector2.INF
	var best := Vector2.INF
	var best_d: float = INF
	for p: Vector2 in _landings:
		var d: float = world_pos.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best


static func land_points(clearance: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not ensure():
		return out
	for c: Vector2i in _main:
		var roomy: bool = true
		for dy in range(-clearance, clearance + 1):
			for dx in range(-clearance, clearance + 1):
				if not _main.has(c + Vector2i(dx, dy)):
					roomy = false
					break
			if not roomy:
				break
		if roomy:
			out.append(TerrainCollisionScript.cell_center(c))
	return out


static func _is_open(cell: Vector2i) -> bool:
	return _forest.get_cell_source_id(cell) == -1 and not TerrainCollisionScript.is_cell_blocked(cell)


static func _build(forest: TileMapLayer, world: Rect2) -> void:
	_built_for = forest.get_instance_id()
	_forest = forest
	_main = {}
	_landings = PackedVector2Array()
	var inner: Rect2 = world.grow(-EDGE_INSET)
	var first: Vector2i = TerrainCollisionScript.cell_of(inner.position)
	var last: Vector2i = TerrainCollisionScript.cell_of(inner.end - Vector2(0.01, 0.01))
	_rect = Rect2i(first, last - first + Vector2i.ONE)
	var seen: Dictionary = {}
	var sides: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in range(_rect.position.y, _rect.end.y):
		for x in range(_rect.position.x, _rect.end.x):
			var start := Vector2i(x, y)
			if seen.has(start) or not _is_open(start):
				continue
			seen[start] = true
			var part: Dictionary = {start: true}
			var stack: Array[Vector2i] = [start]
			while not stack.is_empty():
				var c: Vector2i = stack.pop_back()
				for d: Vector2i in sides:
					var n: Vector2i = c + d
					if not seen.has(n) and _rect.has_point(n) and _is_open(n):
						seen[n] = true
						part[n] = true
						stack.append(n)
			if part.size() > _main.size():
				_main = part
	var interior: Dictionary = {}
	for c: Vector2i in _main:
		var inside: bool = true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if not _main.has(c + Vector2i(dx, dy)):
					inside = false
		if inside:
			interior[c] = true
	for c: Vector2i in interior:
		for d: Vector2i in sides:
			if not interior.has(c + d):
				_landings.append(TerrainCollisionScript.cell_center(c))
				break
