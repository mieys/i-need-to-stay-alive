extends RefCounted
class_name DungeonWorld


const DungeonDataScript := preload("res://scripts/dungeon/dungeon_data.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

static var _registered: bool = false
static var _layer_id: int = 0
static var _origin_px: Vector2 = Vector2.ZERO
static var _cell_px: float = 16.0
static var _dungeons: Array[Dictionary] = []
static var _walls: Dictionary = {}
static var _solid: Dictionary = {}
static var _hide: Dictionary = {}
static var _gate_of_cell: Dictionary = {}
static var _gate_cells: Dictionary = {}
static var _gate_closed: Dictionary = {}
static var _map_entry: Dictionary = {}
static var test_origin_px: Variant = null
const FEET_SHIFT := 15.0 * EntityScale.BODY_REL
const MOVE_SHIFT := Vector2i(0, -1)
static var feet_rule_disabled: bool = false


static func reset() -> void:
	_registered = false
	_layer_id = 0
	_dungeons.clear()
	_walls.clear()
	_solid.clear()
	_hide.clear()
	_gate_of_cell.clear()
	_gate_cells.clear()
	_gate_closed.clear()
	_map_entry = {}


static func ensure() -> bool:
	var layer: TileMapLayer = GameManager.get_forest_layer()
	if layer == null:
		if test_origin_px == null:
			return false
		if not _registered:
			_register(test_origin_px, 16.0)
		return true
	if _registered and _layer_id == layer.get_instance_id():
		return true
	reset()
	_layer_id = layer.get_instance_id()
	var o: Vector2 = layer.to_global(Vector2.ZERO)
	var cw: float = layer.to_global(Vector2(float(layer.tile_set.tile_size.x) if layer.tile_set != null else 16.0, 0.0)).x - o.x
	_register(o, cw)
	return true


static func _register(origin_px: Vector2, cell_px: float) -> void:
	_registered = true
	_origin_px = origin_px
	_cell_px = cell_px
	var prof: Dictionary = MapProfilesScript.current()
	if str(prof.get("tur", "")) == MapProfilesScript.KIND_ZINDAN:
		var map_data: Resource = MapProfilesScript.data()
		if map_data != null:
			var map_id: String = MapProfilesScript.current_id()
			_add_cells(map_id, map_data, Vector2i.ZERO)
			var def: Dictionary = (prof.get("zindan_tanimi", {}) as Dictionary).duplicate()
			def["id"] = map_id
			def["title"] = str(prof.get("ad", map_id))
			_map_entry = {"id": map_id, "index": -1, "def": def, "data": map_data, "origin": Vector2i.ZERO,
					"rect": Rect2(_origin_px, Vector2(map_data.size) * _cell_px), "map": true}


static func _add_cells(id: String, data: Resource, org: Vector2i) -> void:
	var w: int = data.size.x
	var cells: PackedByteArray = data.cells
	var gate_n: int = 0
	var counters: Dictionary = {}
	for o: Dictionary in data.objects:
		var typ: String = str(o.get("type", ""))
		var field: String = {"kaynak": "node_key", "sandik": "chest_key", "tuzak": "trap_key", "sunak": "altar_key", "kol": "lever_key", "fici": "barrel_key"}.get(typ, "")
		if field != "":
			var n: int = int(counters.get(typ, 0))
			counters[typ] = n + 1
			o[field] = "%s:%s%d" % [id, "l" if typ == "kol" else typ.substr(0, 1), n]
		if typ != "kapi":
			continue
		var key: String = "%s:%d" % [id, gate_n]
		gate_n += 1
		var r: Rect2 = o["rect"]
		var list: Array[Vector2i] = []
		for yy in range(int(r.position.y / 16.0), int(r.end.y / 16.0)):
			for xx in range(int(r.position.x / 16.0), int(r.end.x / 16.0)):
				var gc := Vector2i(xx, yy) + org
				list.append(gc)
				_gate_of_cell[gc] = key
		_gate_cells[key] = list
		o["gate_key"] = key
	for idx in range(cells.size()):
		var code: int = cells[idx]
		if code == 0:
			continue
		var c := Vector2i(idx % w, idx / w) + org
		match code:
			DungeonDataScript.CELL_WALL:
				_walls[c] = true
			DungeonDataScript.CELL_SOLID, DungeonDataScript.CELL_WATER:
				_solid[c] = true
			DungeonDataScript.CELL_HIDE:
				_hide[c] = true


static func cell_of(world: Vector2) -> Vector2i:
	return Vector2i(floori((world.x - _origin_px.x) / _cell_px), floori((world.y - _origin_px.y) / _cell_px))


const EJDER_ROWS := 8


static func flame_rows(world_top_left: Vector2, min_rows: int, cols: int = 2) -> int:
	var c0: Vector2i = cell_of(world_top_left + Vector2(2.0, 2.0))
	var n: int = 0
	for j in range(EJDER_ROWS):
		var blocked: bool = false
		for i in range(cols):
			if is_move_blocked_cell(c0 + Vector2i(i, j)):
				blocked = true
				break
		if blocked:
			break
		n += 1
	return maxi(n, min_rows)


static func cell_center(c: Vector2i) -> Vector2:
	return _origin_px + (Vector2(c) + Vector2(0.5, 0.5)) * _cell_px


static func is_wall_world(world: Vector2) -> bool:
	if not ensure() or _walls.is_empty():
		return false
	return _walls.has(cell_of(world))


static func is_move_blocked_world(world: Vector2) -> bool:
	if not ensure() or _dungeons.is_empty():
		return false
	return is_move_blocked_cell(cell_of(world))


static func has_wall_cell(c: Vector2i) -> bool:
	if not _registered and not ensure():
		return false
	return _walls.has(c)


static func is_move_blocked_cell(c: Vector2i) -> bool:
	if not _registered and not ensure():
		return false
	if _walls.has(c) or _solid.has(c):
		return true
	var k: Variant = _gate_of_cell.get(c)
	return k != null and _gate_closed.has(k)


static func map_mode() -> bool:
	if not _registered and not ensure():
		return false
	return not _map_entry.is_empty()


static func feet_rule_at(_world: Vector2) -> bool:
	if feet_rule_disabled or (not _registered and not ensure()):
		return false
	return not _map_entry.is_empty()


static func has_hide_cells() -> bool:
	if not _registered and not ensure():
		return false
	return not _hide.is_empty()


static func is_hide_world(world: Vector2) -> bool:
	if not ensure() or _hide.is_empty():
		return false
	return _hide.has(cell_of(world))


static func wall_cells() -> Array[Vector2i]:
	ensure()
	var out: Array[Vector2i] = []
	out.assign(_walls.keys())
	return out


static func solid_cells() -> Array[Vector2i]:
	ensure()
	var out: Array[Vector2i] = []
	out.assign(_solid.keys())
	for k: String in _gate_closed.keys():
		out.append_array(_gate_cells.get(k, []))
	return out


static func dungeons() -> Array[Dictionary]:
	ensure()
	return _dungeons


static func entry(id: String) -> Dictionary:
	ensure()
	for d: Dictionary in _dungeons:
		if str(d["id"]) == id:
			return d
	if not _map_entry.is_empty() and str(_map_entry["id"]) == id:
		return _map_entry
	return {}


static func map_entry() -> Dictionary:
	ensure()
	return _map_entry


static func dungeon_at(world: Vector2) -> String:
	if not ensure():
		return ""
	for d: Dictionary in _dungeons:
		if (d["rect"] as Rect2).has_point(world):
			return str(d["id"])
	return ""


static func rect_of(id: String) -> Rect2:
	var e: Dictionary = entry(id)
	return e["rect"] if not e.is_empty() else Rect2()


static func local_to_world(id: String, local_px: Vector2) -> Vector2:
	var e: Dictionary = entry(id)
	if e.is_empty():
		return local_px
	return (e["rect"] as Rect2).position + local_px * (_cell_px / 16.0)


static func region_rects() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for d: Dictionary in dungeons():
		var r: Rect2 = d["rect"]
		out.append_array([r.position.x, r.position.y, r.size.x, r.size.y])
	return out


static func gate_cells(key: String) -> Array:
	return _gate_cells.get(key, [])


static func is_gate_closed(key: String) -> bool:
	return _gate_closed.has(key)


static func set_gate_closed(key: String, closed: bool) -> Array:
	if closed == _gate_closed.has(key):
		return []
	if closed:
		_gate_closed[key] = true
	else:
		_gate_closed.erase(key)
	return _gate_cells.get(key, [])
