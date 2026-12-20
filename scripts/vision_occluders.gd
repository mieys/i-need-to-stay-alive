extends RefCounted


const TREES_BLOCK_VISION := false
## Kullanıcı kararı (2026-12-16, madde 1291): görüş (gündüz, gece, kum fırtınası) duvar / orman /
## engel tarafından KESİLMEZ, yalnız elips. true = eski duvar gölgesi (sis maskesi + CPU ışını + C++ fog ızgarası).
const WALLS_BLOCK_VISION := false

const MAX_RAY_STEPS := 96

const MIN_WALL_CROSSING := 0.75

static var _raybox_on: bool = OS.get_environment("VF_RAYBOX") != "0"


static func set_raybox(on: bool) -> void:
	_raybox_on = on

const MACRO_SHIFT := 2
var _macro_w: int = 0
var _macro_sat: PackedInt32Array = PackedInt32Array()

var _cells: PackedByteArray = PackedByteArray()
var _grid_origin: Vector2i = Vector2i.ZERO
var _grid_size: Vector2i = Vector2i.ONE
var _world_origin: Vector2 = Vector2.ZERO
var _cell_size: float = 16.0
var _texture: ImageTexture = null


func build(layer: TileMapLayer, extra_layers: Array = [], extra_cells: Array = []) -> void:
	_cells = PackedByteArray()
	_macro_w = 0
	_macro_sat = PackedInt32Array()
	_texture = null
	if layer == null or layer.tile_set == null:
		return
	var used: Array[Vector2i] = layer.get_used_cells()
	for extra: Variant in extra_layers:
		if extra is TileMapLayer and is_instance_valid(extra):
			used.append_array((extra as TileMapLayer).get_used_cells())
	used.append_array(extra_cells)
	if used.is_empty():
		return
	var rect := Rect2i(used[0], Vector2i.ONE)
	for cell: Vector2i in used:
		rect = rect.expand(cell)
	_grid_origin = rect.position - Vector2i.ONE
	_grid_size = rect.size + Vector2i(2, 2)
	_world_origin = layer.to_global(Vector2.ZERO)
	_cell_size = layer.to_global(Vector2(layer.tile_set.tile_size.x, 0.0)).x - _world_origin.x
	_cells.resize(_grid_size.x * _grid_size.y)
	var mw: int = (_grid_size.x >> MACRO_SHIFT) + 1
	var mh: int = (_grid_size.y >> MACRO_SHIFT) + 1
	var counts := PackedInt32Array()
	counts.resize(mw * mh)
	for cell: Vector2i in used:
		var rel: Vector2i = cell - _grid_origin
		_cells[rel.y * _grid_size.x + rel.x] = 255
		counts[(rel.y >> MACRO_SHIFT) * mw + (rel.x >> MACRO_SHIFT)] += 1
	var sw: int = mw + 1
	_macro_sat.resize(sw * (mh + 1))
	for my: int in range(mh):
		var row: int = 0
		for mx: int in range(mw):
			row += counts[my * mw + mx]
			_macro_sat[(my + 1) * sw + (mx + 1)] = _macro_sat[my * sw + (mx + 1)] + row
	_macro_w = mw


func is_empty() -> bool:
	return _cells.is_empty()


func get_grid_origin() -> Vector2i:
	return _grid_origin


func get_grid_size() -> Vector2i:
	return _grid_size


func get_world_origin() -> Vector2:
	return _world_origin


func get_cell_size() -> float:
	return _cell_size


func world_to_cell_f(world_pos: Vector2) -> Vector2:
	return (world_pos - _world_origin) / _cell_size


func blocks_cell(cell: Vector2i) -> bool:
	var rel: Vector2i = cell - _grid_origin
	if rel.x < 0 or rel.y < 0 or rel.x >= _grid_size.x or rel.y >= _grid_size.y:
		return false
	return _cells[rel.y * _grid_size.x + rel.x] != 0


func blocks_world_pos(world_pos: Vector2) -> bool:
	return blocks_cell(Vector2i(world_to_cell_f(world_pos).floor()))


func make_texture() -> ImageTexture:
	if _cells.is_empty():
		return null
	if _texture == null:
		_texture = ImageTexture.create_from_image(Image.create_from_data(_grid_size.x, _grid_size.y, false, Image.FORMAT_R8, _cells))
	return _texture


func _box_is_clear(a: Vector2, b: Vector2) -> bool:
	var x0: int = int(floorf(minf(a.x, b.x))) - 1 - _grid_origin.x
	var x1: int = int(floorf(maxf(a.x, b.x))) + 1 - _grid_origin.x
	var y0: int = int(floorf(minf(a.y, b.y))) - 1 - _grid_origin.y
	var y1: int = int(floorf(maxf(a.y, b.y))) + 1 - _grid_origin.y
	if x1 < 0 or y1 < 0 or x0 >= _grid_size.x or y0 >= _grid_size.y:
		return true
	x0 = maxi(x0, 0)
	y0 = maxi(y0, 0)
	x1 = mini(x1, _grid_size.x - 1)
	y1 = mini(y1, _grid_size.y - 1)
	var mx0: int = x0 >> MACRO_SHIFT
	var my0: int = y0 >> MACRO_SHIFT
	var mx1: int = x1 >> MACRO_SHIFT
	var my1: int = y1 >> MACRO_SHIFT
	var sw: int = _macro_w + 1
	return _macro_sat[(my1 + 1) * sw + (mx1 + 1)] - _macro_sat[my0 * sw + (mx1 + 1)] - _macro_sat[(my1 + 1) * sw + mx0] + _macro_sat[my0 * sw + mx0] == 0


func is_ray_blocked(from_world: Vector2, to_world: Vector2) -> bool:
	if _cells.is_empty():
		return false
	var a: Vector2 = world_to_cell_f(from_world)
	var b: Vector2 = world_to_cell_f(to_world)
	if _raybox_on and _macro_w > 0 and _box_is_clear(a, b):
		return false
	var d: Vector2 = b - a
	var cell := Vector2i(a.floor())
	var end_cell := Vector2i(b.floor())
	var step := Vector2i(1 if d.x > 0.0 else -1, 1 if d.y > 0.0 else -1)
	var inv := Vector2(1.0 / maxf(absf(d.x), 0.000001), 1.0 / maxf(absf(d.y), 0.000001))
	var to_edge := Vector2(
		(cell.x + 1 - a.x) if d.x > 0.0 else (a.x - cell.x),
		(cell.y + 1 - a.y) if d.y > 0.0 else (a.y - cell.y))
	var t_max: Vector2 = to_edge * inv
	var ray_length: float = d.length()
	var ignore_exit: bool = blocks_cell(cell)
	var entered: bool = ignore_exit
	var t_enter: float = 0.0
	for _i: int in range(MAX_RAY_STEPS):
		if cell == end_cell or minf(t_max.x, t_max.y) > 1.0:
			break
		var t_cross: float = minf(t_max.x, t_max.y)
		if t_max.x < t_max.y:
			cell.x += step.x
			t_max.x += inv.x
		else:
			cell.y += step.y
			t_max.y += inv.y
		if blocks_cell(cell):
			if not entered:
				entered = true
				t_enter = t_cross
		elif entered:
			if ignore_exit:
				ignore_exit = false
				entered = false
				continue
			if (t_cross - t_enter) * ray_length >= MIN_WALL_CROSSING:
				return true
			entered = false
	return false
