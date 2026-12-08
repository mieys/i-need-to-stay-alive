extends RefCounted


const MAX_ROUTE_DISTANCE := 1600.0
const MAX_NEW_PATHS_PER_FRAME := 4
const WALL_ADJACENT_WEIGHT := 2.0
const SMOOTH_LOOKAHEAD := 16
const GOAL_SEARCH_RADIUS := 4
const GRID_MARGIN := 24

static var enabled: bool = true

const TerrainCollisionScript := preload("res://scripts/terrain_collision.gd")
const MapFrameScript := preload("res://scripts/map_frame.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")


static func set_enabled(value: bool) -> void:
	enabled = value

static var _astar: AStarGrid2D = null
static var _layer: TileMapLayer = null
static var _blocked: PackedByteArray = PackedByteArray()
static var _fog_blocked: PackedByteArray = PackedByteArray()
static var _origin: Vector2i = Vector2i.ZERO
static var _size: Vector2i = Vector2i.ZERO
static var _frame: int = -1
static var _paths_this_frame: int = 0


static func prepare() -> bool:
	return _ensure_grid()


static func reset() -> void:
	_astar = null
	_layer = null
	_blocked = PackedByteArray()
	_fog_blocked = PackedByteArray()
	TerrainCollisionScript.reset()
	_frame = -1
	_paths_this_frame = 0


static func can_request() -> bool:
	_roll_frame()
	return _paths_this_frame < MAX_NEW_PATHS_PER_FRAME


static func reset_budget() -> void:
	_paths_this_frame = 0


static func world_to_cell(world: Vector2) -> Vector2i:
	if not _ensure_grid():
		return Vector2i.MAX
	return _layer.local_to_map(_layer.to_local(world))


static func line_blocked(from: Vector2, to: Vector2) -> bool:
	if not _ensure_grid() or _astar == null:
		return false
	var a: Vector2 = _world_to_cell_f(from)
	var b: Vector2 = _world_to_cell_f(to)
	return _cells_line_blocked(a, b)


static func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not _ensure_grid() or _astar == null:
		return out
	_roll_frame()
	_paths_this_frame += 1
	var a: Vector2i = _layer.local_to_map(_layer.to_local(from))
	var b: Vector2i = _layer.local_to_map(_layer.to_local(to))
	if not _in_bounds(a) or not _in_bounds(b):
		return out
	if _is_solid(a):
		return out
	if _is_solid(b):
		b = _nearest_free_cell(b)
		if b == Vector2i.MAX:
			return out
	if a == b:
		return out
	var ids: Array[Vector2i] = _astar.get_id_path(a, b)
	if ids.size() < 2:
		return out
	return _smooth(ids)


static func cell_to_world(cell: Vector2i) -> Vector2:
	return _layer.to_global(_layer.map_to_local(cell))


static func _roll_frame() -> void:
	var f: int = Engine.get_physics_frames()
	if f != _frame:
		_frame = f
		_paths_this_frame = 0


static func _ensure_grid() -> bool:
	if not enabled:
		return false
	var layer: TileMapLayer = GameManager.get_forest_layer()
	if layer == null:
		return false
	if _layer == layer and _astar != null:
		return true
	if _layer == layer and _astar == null and _blocked.size() == 0 and _size != Vector2i.ZERO:
		return false
	_build(layer)
	return _astar != null


static func _build(layer: TileMapLayer) -> void:
	_layer = layer
	_astar = null
	_blocked = PackedByteArray()
	_fog_blocked = PackedByteArray()
	var forest_cells: Array[Vector2i] = []
	for fc: Vector2i in layer.get_used_cells():
		if MapFrameScript.in_path_grid(fc):
			forest_cells.append(fc)
	if forest_cells.is_empty():
		_size = Vector2i.ONE
		return
	var dungeon_walls: Array[Vector2i] = DungeonWorldScript.wall_cells()
	var map_mode: bool = DungeonWorldScript.map_mode()
	var used: Array[Vector2i] = _shift_cells(forest_cells) if map_mode else forest_cells.duplicate()
	used.append_array(_shift_cells(dungeon_walls))
	forest_cells.append_array(dungeon_walls)
	used.append_array(TerrainCollisionScript.ensure(layer).keys())
	used.append_array(_shift_cells(DungeonWorldScript.solid_cells()))
	var tree_cells: Array[Vector2i] = []
	for tree_layer: TileMapLayer in GameManager.get_vision_tree_layers():
		tree_cells.append_array(tree_layer.get_used_cells())
	var mn: Vector2i = used[0]
	var mx: Vector2i = used[0]
	for cell: Vector2i in used:
		mn = Vector2i(mini(mn.x, cell.x), mini(mn.y, cell.y))
		mx = Vector2i(maxi(mx.x, cell.x), maxi(mx.y, cell.y))
	for cell: Vector2i in tree_cells:
		mn = Vector2i(mini(mn.x, cell.x), mini(mn.y, cell.y))
		mx = Vector2i(maxi(mx.x, cell.x), maxi(mx.y, cell.y))
	var margin := Vector2i(GRID_MARGIN, GRID_MARGIN)
	_origin = mn - margin
	_size = (mx - mn) + Vector2i.ONE + margin * 2
	_blocked.resize(_size.x * _size.y)
	_fog_blocked.resize(_size.x * _size.y)
	var astar := AStarGrid2D.new()
	astar.region = Rect2i(_origin, _size)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for cell: Vector2i in forest_cells:
		_fog_blocked[(cell.y - _origin.y) * _size.x + (cell.x - _origin.x)] = 1
	for cell: Vector2i in tree_cells:
		_fog_blocked[(cell.y - _origin.y) * _size.x + (cell.x - _origin.x)] = 1
	for cell: Vector2i in used:
		astar.set_point_solid(cell, true)
		_blocked[(cell.y - _origin.y) * _size.x + (cell.x - _origin.x)] = 1
	var near := PackedByteArray()
	near.resize(_size.x * _size.y)
	for cell: Vector2i in used:
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var nx: int = cell.x + dx - _origin.x
				var ny: int = cell.y + dy - _origin.y
				if nx < 0 or ny < 0 or nx >= _size.x or ny >= _size.y:
					continue
				var idx: int = ny * _size.x + nx
				if near[idx] != 0 or _blocked[idx] != 0:
					continue
				near[idx] = 1
				astar.set_point_weight_scale(Vector2i(cell.x + dx, cell.y + dy), WALL_ADJACENT_WEIGHT)
	_astar = astar


static func sync_cells(cells: Array) -> void:
	if _astar == null or _layer == null or not is_instance_valid(_layer):
		return
	var todo: Dictionary = {}
	for cell: Vector2i in cells:
		todo[cell] = true
		todo[cell + DungeonWorldScript.MOVE_SHIFT] = true
	var map_mode: bool = DungeonWorldScript.map_mode()
	for cell: Vector2i in todo:
		if not _in_bounds(cell):
			continue
		var below: Vector2i = cell - DungeonWorldScript.MOVE_SHIFT
		var solid: bool = TerrainCollisionScript._cells.has(cell) \
				or (_layer.get_cell_source_id(below) != -1 if map_mode else _layer.get_cell_source_id(cell) != -1) \
				or DungeonWorldScript.is_move_blocked_cell(below)
		_astar.set_point_solid(cell, solid)
		_blocked[(cell.y - _origin.y) * _size.x + (cell.x - _origin.x)] = 1 if solid else 0


static func _shift_cells(cells: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	out.resize(cells.size())
	for i in range(cells.size()):
		out[i] = cells[i] + DungeonWorldScript.MOVE_SHIFT
	return out


static func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= _origin.x and cell.y >= _origin.y \
			and cell.x < _origin.x + _size.x and cell.y < _origin.y + _size.y


static func _is_solid(cell: Vector2i) -> bool:
	if not _in_bounds(cell):
		return false
	return _blocked[(cell.y - _origin.y) * _size.x + (cell.x - _origin.x)] != 0


static func _world_to_cell_f(world: Vector2) -> Vector2:
	var local: Vector2 = _layer.to_local(world)
	var ts: Vector2 = Vector2(_layer.tile_set.tile_size)
	return Vector2(local.x / ts.x, local.y / ts.y)


static func _cells_line_blocked(a: Vector2, b: Vector2) -> bool:
	var d: Vector2 = b - a
	var cx: int = floori(a.x)
	var cy: int = floori(a.y)
	var ex: int = floori(b.x)
	var ey: int = floori(b.y)
	if cx == ex and cy == ey:
		return false
	var sx: int = 1 if d.x > 0.0 else -1
	var sy: int = 1 if d.y > 0.0 else -1
	var inv_x: float = 1.0 / maxf(absf(d.x), 0.000001)
	var inv_y: float = 1.0 / maxf(absf(d.y), 0.000001)
	var t_x: float = ((cx + 1 - a.x) if d.x > 0.0 else (a.x - cx)) * inv_x
	var t_y: float = ((cy + 1 - a.y) if d.y > 0.0 else (a.y - cy)) * inv_y
	var ox: int = _origin.x
	var oy: int = _origin.y
	var w: int = _size.x
	var h: int = _size.y
	var blocked: PackedByteArray = _blocked
	var max_steps: int = int(absf(d.x) + absf(d.y)) + 4
	for _i: int in range(max_steps):
		if t_x < t_y:
			cx += sx
			t_x += inv_x
		else:
			cy += sy
			t_y += inv_y
		if cx == ex and cy == ey:
			return false
		var lx: int = cx - ox
		var ly: int = cy - oy
		if lx >= 0 and ly >= 0 and lx < w and ly < h and blocked[ly * w + lx] != 0:
			return true
	return false


static func _nearest_free_cell(from_cell: Vector2i) -> Vector2i:
	for r: int in range(1, GOAL_SEARCH_RADIUS + 1):
		var best: Vector2i = Vector2i.MAX
		var best_d: int = 1 << 30
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := Vector2i(from_cell.x + dx, from_cell.y + dy)
				if not _in_bounds(c) or _is_solid(c):
					continue
				var dd: int = dx * dx + dy * dy
				if dd < best_d:
					best_d = dd
					best = c
		if best != Vector2i.MAX:
			return best
	return Vector2i.MAX


static func _smooth(ids: Array[Vector2i]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var i: int = 0
	var last: int = ids.size() - 1
	while i < last:
		var j: int = mini(i + SMOOTH_LOOKAHEAD, last)
		while j > i + 1:
			var pa := Vector2(ids[i]) + Vector2(0.5, 0.5)
			var pb := Vector2(ids[j]) + Vector2(0.5, 0.5)
			if not _cells_line_blocked(pa, pb):
				break
			j -= 1
		out.append(cell_to_world(ids[j]))
		i = j
	return out
