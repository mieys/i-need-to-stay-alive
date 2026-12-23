extends RefCounted


const DepthScript := preload("res://scripts/depth_occluders.gd")
const MapFrameScript := preload("res://scripts/map_frame.gd")
const WallSlideScript := preload("res://scripts/wall_slide.gd")

const ENABLE_WATER := true
const ENABLE_HOUSES := true
const ENABLE_TREES := true
const ENABLE_MINES := true
const ENABLE_ENEMY_BASE := true
const ENABLE_PROPS := true

const FEET_SHIFT := 15.0
const MIN_PIXELS := 20
const TREE_BAND := 9.0
const HOUSE_BAND := 28.0
const MINE_BAND := 14.0
const BASE_BAND := 12.0

const WATER_LAYER := "Su/Su"
const WATER_DETAIL_LAYERS: Array = ["Su/Su ayrıntılar 2", "Su/Su ayrıntılar 3", "Su/Su ayrıntıları 4"]
const WATER_MIN_PIXELS := 100
const BRIDGE_LAYER := "Köprü/Köprü alt"
const HOUSE_WALL_LAYERS: Array = ["ev/Blacksmith", "ev/blacksmith kapı", "ev/Ev", "ev/ev kapı"]
const HOUSE_DOOR_LAYER := "ev/ev kapı"
const DOOR_FEET_REACH := 8.0
const DOOR_FRAME_W := 8.0
const DOOR_MIN_HALF_W := 10.0
const TREE_PARENT := "Shader Eklenecek"
const TREE_PREFIX := "Ağaç"
const MINE_LAYERS: Array = ["Etkileşimler/Maden", "Etkileşimler/Maden 1"]
const BASE_LAYERS: Array = ["Düşman Üssü/Düşman üssü", "Düşman Üssü/Özel maden"]
const PROP_LAYERS: Array = ["Shader Eklenecek/Animasyonsuz çalılar", "Orman parçaları/Orman parçaları 3", "Orman parçaları/Orman parçaları 4",
	"Orman parçaları/orman parçaları -1", "Shader Eklenecek/Kayalar 1", "Shader Eklenecek/Kayalar 2", "Shader Eklenecek/Kayalar 3"]
const SOLID_EVEN_IF_GREEN_TEXTURES: Array[String] = ["c_kaktus.png"]
const PROP_SKIP_TEXTURES: Array[String] = ["Ground_grass", "spots_lianas", "Flowers", "Yol par", "Water"]
const PROP_MIN_W := 18
const PROP_MIN_H := 14
const PROP_MIN_PIXELS := 220
const PROP_MIN_DENSITY := 0.35
const PROP_MAX_GREEN := 0.4
const PROP_SMALL_AREA := 700.0
const PROP_SMALL_MAX_SOFT := 0.15
const PROP_DEPTH_RATIO := 0.5
const PROP_DEPTH_MAX := 24.0
const PROP_FULL_MAX := 48.0
const PROP_MIN_BAND := 8.0

static var _cells: Dictionary = {}
static var _water_cells: Dictionary = {}
static var _player_only_cells: Dictionary = {}
const FOREST_PLAYER_ONLY_LAYER := "Orman parçaları/Sis ormanı"
static var _layer_id: int = 0
static var _inv: Transform2D = Transform2D.IDENTITY
static var _cell_px: float = 16.0
static var stats: Dictionary = {}
static var by_category: Dictionary = {}


static func reset() -> void:
	_cells = {}
	_water_cells = {}
	_player_only_cells = {}
	_layer_id = 0
	stats = {}
	by_category = {}


static func ensure(forest: TileMapLayer) -> Dictionary:
	if forest == null or not is_instance_valid(forest):
		return {}
	var id: int = forest.get_instance_id()
	if id != _layer_id:
		_build(forest)
	return _cells


static func cell_world_base(cell: Vector2i) -> Vector2:
	return _inv.affine_inverse() * ((Vector2(cell) + Vector2(0.5, 0.5)) * _cell_px) + Vector2(0.0, FEET_SHIFT)


static func is_blocked(forest: TileMapLayer, world_pos: Vector2) -> bool:
	if ensure(forest).is_empty():
		return false
	var local: Vector2 = _inv * world_pos
	var c := Vector2i(floori(local.x / _cell_px), floori(local.y / _cell_px))
	return _cells.has(c) or _water_cells.has(c) or _player_only_cells.has(c)


static func is_blocked_for_creatures(forest: TileMapLayer, world_pos: Vector2) -> bool:
	if ensure(forest).is_empty() and _player_only_cells.is_empty():
		return false
	var c: Vector2i = cell_of(world_pos)
	return _cells.has(c) or _water_cells.has(c)


static func in_water(world_pos: Vector2) -> bool:
	if _water_cells.is_empty():
		return false
	var local: Vector2 = _inv * world_pos
	return _water_cells.has(Vector2i(floori(local.x / _cell_px), floori(local.y / _cell_px)))


static func cell_of(world_pos: Vector2) -> Vector2i:
	var local: Vector2 = _inv * world_pos
	return Vector2i(floori(local.x / _cell_px), floori(local.y / _cell_px))


static func cell_center(cell: Vector2i) -> Vector2:
	return _inv.affine_inverse() * ((Vector2(cell) + Vector2(0.5, 0.5)) * _cell_px)


static func is_cell_blocked(cell: Vector2i) -> bool:
	return _cells.has(cell) or _water_cells.has(cell) or _player_only_cells.has(cell)


static func is_cell_player_only(cell: Vector2i) -> bool:
	return _player_only_cells.has(cell)


static func is_cell_water(cell: Vector2i) -> bool:
	return _water_cells.has(cell)


static func _find_harita(forest: TileMapLayer) -> Node:
	var n: Node = forest.get_parent()
	for i in range(4):
		if n == null:
			return null
		if n.name == &"Harita" or (n.get_node_or_null("Su") != null and n.get_node_or_null("ev") != null):
			return n
		n = n.get_parent()
	return forest.get_parent().get_parent() if forest.get_parent() != null else null


static func _build(forest: TileMapLayer) -> void:
	_layer_id = forest.get_instance_id()
	_cells = {}
	_water_cells = {}
	_player_only_cells = {}
	stats = {}
	by_category = {}
	_inv = forest.global_transform.affine_inverse()
	_cell_px = float(forest.tile_set.tile_size.x) if forest.tile_set != null else 16.0
	var harita: Node = _find_harita(forest)
	if harita == null:
		return
	var helper: Node = DepthScript.new()
	var g0: Vector2 = helper.cell_origin(forest)
	if ENABLE_WATER and not MapFrameScript.MapProfilesScript.water_walkable():
		_add_water(helper, harita, g0)
	if ENABLE_HOUSES:
		var layers: Array[TileMapLayer] = []
		for path: String in HOUSE_WALL_LAYERS:
			var l := harita.get_node_or_null(path) as TileMapLayer
			if l != null and l.tile_set != null and not l.get_used_cells().is_empty():
				layers.append(l)
		if not layers.is_empty():
			var per_layer: Dictionary = helper.building_bases(layers)
			var counts: Dictionary = {}
			for l in layers:
				_add_band(helper, l, per_layer.get(l, {}), HOUSE_BAND, g0, counts)
			_commit("houses", counts)
			_carve_house_door(harita)
	if ENABLE_TREES:
		var counts_t: Dictionary = {}
		var parent: Node = harita.get_node_or_null(TREE_PARENT)
		if parent != null:
			for child in parent.get_children():
				var l := child as TileMapLayer
				if l != null and l.tile_set != null and String(l.name).begins_with(TREE_PREFIX):
					_add_band(helper, l, helper.object_bases(l), TREE_BAND, g0, counts_t)
		_commit("trees", counts_t)
	if ENABLE_MINES:
		_add_object_layers(helper, harita, MINE_LAYERS, MINE_BAND, g0, "mines")
	if ENABLE_ENEMY_BASE:
		_add_object_layers(helper, harita, BASE_LAYERS, BASE_BAND, g0, "enemy_base")
	if ENABLE_PROPS:
		var counts_p: Dictionary = {}
		var solid: int = 0
		for path: String in PROP_LAYERS:
			var l := harita.get_node_or_null(path) as TileMapLayer
			if l == null or l.tile_set == null:
				continue
			var depth_sorted: bool = DepthScript.OBJECT_LAYERS.has(path)
			for grp: Dictionary in object_groups(helper, l):
				if not is_solid_prop(grp):
					continue
				solid += 1
				var h: float = float(grp["h"])
				var band: float = clampf(h * PROP_DEPTH_RATIO, PROP_MIN_BAND, PROP_DEPTH_MAX) if depth_sorted else clampf(h, PROP_MIN_BAND, PROP_FULL_MAX)
				_add_band(helper, l, grp["bases"], band, g0, counts_p)
		_commit("props", counts_p)
		stats["props_objects"] = solid
	if MapFrameScript.MapProfilesScript.creatures_from_forest() or MapFrameScript.MapProfilesScript.creatures_from_base():
		_add_player_only_forest(helper, harita, g0)
	helper.free()


static func door_threshold(layer: TileMapLayer, cells: Array) -> Dictionary:
	if layer == null or layer.tile_set == null or cells.is_empty():
		return {}
	var ts := Vector2(layer.tile_set.tile_size)
	var max_y: int = (cells[0] as Vector2i).y
	for c: Vector2i in cells:
		max_y = maxi(max_y, c.y)
	var min_x: int = 1 << 30
	var max_x: int = -(1 << 30)
	var bottom_px: int = -1
	var images: Dictionary = {}
	for c: Vector2i in cells:
		if c.y != max_y:
			continue
		min_x = mini(min_x, c.x)
		max_x = maxi(max_x, c.x)
		var src := layer.tile_set.get_source(layer.get_cell_source_id(c)) as TileSetAtlasSource
		if src == null or src.texture == null:
			continue
		var img: Image = images.get(src.texture)
		if img == null:
			img = src.texture.get_image()
			if img == null:
				continue
			if img.is_compressed():
				img.decompress()
			images[src.texture] = img
		var reg: Rect2i = src.get_tile_texture_region(layer.get_cell_atlas_coords(c))
		for y in range(reg.size.y - 1, bottom_px, -1):
			var hit: bool = false
			for x in range(reg.size.x):
				if img.get_pixel(reg.position.x + x, reg.position.y + y).a > 0.5:
					hit = true
					break
			if hit:
				bottom_px = y
				break
	if bottom_px < 0:
		bottom_px = int(ts.y) - 1
	var row_mid: Vector2 = layer.map_to_local(Vector2i(min_x, max_y))
	return {
		"x_min": layer.to_global(row_mid - Vector2(ts.x * 0.5, 0.0)).x,
		"x_max": layer.to_global(layer.map_to_local(Vector2i(max_x, max_y)) + Vector2(ts.x * 0.5, 0.0)).x,
		"bottom": layer.to_global(row_mid + Vector2(0.0, float(bottom_px + 1) - ts.y * 0.5)).y,
	}


static func door_half_width(x_min: float, x_max: float) -> float:
	return maxf(DOOR_MIN_HALF_W, (x_max - x_min) * 0.5 - DOOR_FRAME_W)


static func _carve_house_door(harita: Node) -> void:
	var layer := harita.get_node_or_null(HOUSE_DOOR_LAYER) as TileMapLayer
	if layer == null:
		return
	var t: Dictionary = door_threshold(layer, layer.get_used_cells())
	if t.is_empty():
		return
	var houses: Dictionary = {}
	for gc: Vector2i in by_category.get("houses", []):
		houses[gc] = true
	var bottom: float = float(t["bottom"])
	var probe_top: float = bottom + DOOR_FEET_REACH - DepthScript.FEET_OFFSET - WallSlideScript.PROBE
	var cx: float = (float(t["x_min"]) + float(t["x_max"])) * 0.5
	var hw: float = door_half_width(float(t["x_min"]), float(t["x_max"]))
	var cols: Dictionary = {}
	var x: float = cx - hw
	while x < cx + hw:
		cols[cell_of(Vector2(x, probe_top)).x] = true
		x += 4.0
	cols[cell_of(Vector2(cx + hw, probe_top)).x] = true
	var top_row: int = cell_of(Vector2(cx, probe_top)).y
	var bottom_row: int = cell_of(Vector2(cx, bottom + 40.0)).y
	for gx: int in cols:
		for gy in range(top_row, bottom_row + 1):
			var gc := Vector2i(gx, gy)
			if houses.has(gc):
				houses.erase(gc)
				_cells.erase(gc)
		var above := Vector2i(gx, top_row - 1)
		if not _water_cells.has(above):
			houses[above] = true
			_cells[above] = true
	by_category["houses"] = houses.keys()
	stats["houses"] = houses.size()


static func _add_player_only_forest(helper: Node, harita: Node, g0: Vector2) -> void:
	var sis := harita.get_node_or_null(FOREST_PLAYER_ONLY_LAYER) as TileMapLayer
	if sis == null:
		return
	var sofs: Vector2 = helper.cell_origin(sis)
	var shift := Vector2i(roundi((sofs.x - g0.x) / 16.0), roundi((sofs.y - g0.y) / 16.0))
	for cell: Vector2i in sis.get_used_cells():
		_player_only_cells[cell + shift] = true
	stats["player_only"] = _player_only_cells.size()


static func object_groups(helper: Node, layer: TileMapLayer, with_colors: bool = true) -> Array:
	var bases: Dictionary = helper.object_bases(layer)
	var by_base: Dictionary = {}
	var parent: Dictionary = {}
	for c: Vector2i in bases:
		parent[c] = c
	for c: Vector2i in bases:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			var n: Vector2i = c + d
			if bases.has(n) and is_equal_approx(float(bases[n]), float(bases[c])):
				helper._union(parent, c, n)
	for c: Vector2i in bases:
		var r: Vector2i = helper._find(parent, c)
		if not by_base.has(r):
			by_base[r] = []
		(by_base[r] as Array).append(c)
	var ofs: Vector2 = helper.cell_origin(layer)
	var color_cache: Dictionary = {}
	var skip_by_sid: Dictionary = {}
	var force_by_sid: Dictionary = {}
	var out: Array = []
	for r: Vector2i in by_base:
		var cells: Array = by_base[r]
		var sub: Dictionary = {}
		var x0: float = 1.0e9
		var y0: float = 1.0e9
		var x1: float = -1.0e9
		var y1: float = -1.0e9
		var px: int = 0
		var skip: bool = false
		var force: bool = false
		for c: Vector2i in cells:
			sub[c] = bases[c]
			var sid: int = layer.get_cell_source_id(c)
			var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
			if src == null or src.texture == null:
				continue
			if not skip_by_sid.has(sid):
				var tex_path: String = src.texture.resource_path
				var sk: bool = false
				for k: String in PROP_SKIP_TEXTURES:
					if tex_path.contains(k):
						sk = true
				skip_by_sid[sid] = sk
				force_by_sid[sid] = SOLID_EVEN_IF_GREEN_TEXTURES.has(tex_path.get_file())
			if skip_by_sid[sid]:
				skip = true
			if force_by_sid[sid]:
				force = true
			var tb: Array = helper.opaque_bounds(layer, c)
			if int(tb[0]) > 0:
				var cx0: float = ofs.x + float(c.x) * 16.0
				var cy0: float = ofs.y + float(c.y) * 16.0
				x0 = minf(x0, cx0 + float(tb[1]))
				y0 = minf(y0, cy0 + float(tb[2]))
				x1 = maxf(x1, cx0 + float(tb[3]))
				y1 = maxf(y1, cy0 + float(tb[4]))
				px += int(tb[0])
		var w: float = x1 - x0 + 1.0 if px > 0 else 0.0
		var h: float = y1 - y0 + 1.0 if px > 0 else 0.0
		var grp := {"bases": sub, "w": w, "h": h, "px": px, "green": 0.0, "red": 0.0, "skip": skip, "force_solid": force}
		if with_colors and _passes_size(grp):
			var green: int = 0
			var red: int = 0
			for c: Vector2i in cells:
				var sid: int = layer.get_cell_source_id(c)
				var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
				if src == null or src.texture == null:
					continue
				var region: Rect2i = src.get_tile_texture_region(layer.get_cell_atlas_coords(c))
				var key := Vector3i(sid, region.position.x, region.position.y)
				if not color_cache.has(key):
					color_cache[key] = _tile_colors(helper._image_of(src.texture), region)
				green += (color_cache[key] as Vector2i).x
				red += (color_cache[key] as Vector2i).y
			grp["green"] = float(green) / maxf(float(px), 1.0)
			grp["red"] = float(red) / maxf(float(px), 1.0)
		out.append(grp)
	return out


static func _tile_colors(img: Image, region: Rect2i) -> Vector2i:
	var g := Vector2i.ZERO
	if img == null:
		return g
	for yy in range(region.size.y):
		for xx in range(region.size.x):
			var col: Color = img.get_pixel(region.position.x + xx, region.position.y + yy)
			if col.a <= 0.5:
				continue
			if col.g > col.r + 0.05 and col.g > col.b + 0.05:
				g.x += 1
			elif col.r > 0.55 and col.r > col.g + 0.3 and col.r > col.b + 0.3:
				g.y += 1
	return g


static func _passes_size(grp: Dictionary) -> bool:
	if bool(grp["skip"]):
		return false
	var w: float = float(grp["w"])
	var h: float = float(grp["h"])
	if w < PROP_MIN_W or h < PROP_MIN_H or int(grp["px"]) < PROP_MIN_PIXELS:
		return false
	return float(grp["px"]) / maxf(w * h, 1.0) >= PROP_MIN_DENSITY


static func is_solid_prop(grp: Dictionary) -> bool:
	if not _passes_size(grp):
		return false
	if bool(grp.get("force_solid", false)):
		return true
	var w: float = float(grp["w"])
	var h: float = float(grp["h"])
	if w * h <= PROP_SMALL_AREA and float(grp["green"]) + float(grp.get("red", 0.0)) >= PROP_SMALL_MAX_SOFT:
		return false
	return float(grp["green"]) < PROP_MAX_GREEN


static func _add_object_layers(helper: Node, harita: Node, paths: Array, band: float, g0: Vector2, category: String, extra: Array = []) -> void:
	var counts: Dictionary = {}
	var groups: Array = [[paths, band]] + extra
	for grp: Array in groups:
		for path: String in grp[0]:
			var l := harita.get_node_or_null(path) as TileMapLayer
			if l != null and l.tile_set != null and not l.get_used_cells().is_empty():
				_add_band(helper, l, helper.object_bases(l), float(grp[1]), g0, counts)
	_commit(category, counts)


static func _add_water(helper: Node, harita: Node, g0: Vector2) -> void:
	var water := harita.get_node_or_null(WATER_LAYER) as TileMapLayer
	if water == null or water.tile_set == null:
		return
	var wofs: Vector2 = helper.cell_origin(water)
	var shift := Vector2i(roundi((wofs.x - g0.x) / 16.0), roundi((wofs.y - g0.y) / 16.0) - 1)
	var found: Dictionary = {}
	var details: Array = []
	for path: String in WATER_DETAIL_LAYERS:
		var dl := harita.get_node_or_null(path) as TileMapLayer
		if dl != null and dl.tile_set != null and not dl.get_used_cells().is_empty():
			var dofs: Vector2 = helper.cell_origin(dl)
			details.append({"layer": dl, "shift": Vector2i(roundi((dofs.x - wofs.x) / 16.0), roundi((dofs.y - wofs.y) / 16.0))})
	var mask_cache: Dictionary = {}
	var play: Rect2i = MapFrameScript.play_cells_of(harita)
	for cell in water.get_used_cells():
		if not play.has_point(cell):
			continue
		if _visible_water_pixels(helper, water, cell, details, mask_cache) >= WATER_MIN_PIXELS:
			found[cell + shift] = true
	var bridge := harita.get_node_or_null(BRIDGE_LAYER) as TileMapLayer
	if bridge != null and bridge.tile_set != null:
		var bofs: Vector2 = helper.cell_origin(bridge)
		var bshift := Vector2i(roundi((bofs.x - g0.x) / 16.0), roundi((bofs.y - g0.y) / 16.0) - 1)
		for cell in bridge.get_used_cells():
			found.erase(cell + bshift)
	var target: Dictionary = _water_cells if MapFrameScript.MapProfilesScript.creatures_from_sea() else _cells
	var also_water: bool = MapFrameScript.MapProfilesScript.creatures_from_base()
	for c: Vector2i in found:
		target[c] = true
		if also_water:
			_water_cells[c] = true
	stats["water"] = found.size()
	by_category["water"] = found.keys()


static func _add_band(helper: Node, layer: TileMapLayer, bases: Dictionary, band: float, g0: Vector2, counts: Dictionary) -> void:
	var ofs: Vector2 = helper.cell_origin(layer)
	var xtab: Dictionary = {}
	var ytab: Dictionary = {}
	for cell: Vector2i in bases:
		var base: float = float(bases[cell])
		var top: float = ofs.y + float(cell.y) * 16.0
		var left: float = ofs.x + float(cell.x) * 16.0
		var r0: int = maxi(0, ceili(base - band - top))
		var r1: int = mini(15, ceili(base - top) - 1)
		if r1 < r0:
			continue
		if not xtab.has(left):
			var xt := PackedInt32Array()
			for i in range(16):
				var wx: float = left + float(i) + 0.5
				xt.append(floori((wx - g0.x) / 16.0))
			xtab[left] = xt
		if not ytab.has(top):
			var yt := PackedInt32Array()
			for i in range(16):
				var wy: float = top + float(i) + 0.5 - FEET_SHIFT
				yt.append(floori((wy - g0.y) / 16.0))
			ytab[top] = yt
		var gxs: PackedInt32Array = xtab[left]
		var gys: PackedInt32Array = ytab[top]
		for px: Vector2i in helper.opaque_pixels(layer, cell, r0, r1):
			var gc := Vector2i(gxs[px.x], gys[px.y])
			counts[gc] = int(counts.get(gc, 0)) + 1


static func _commit(category: String, counts: Dictionary) -> void:
	var list: Array = []
	for gc: Vector2i in counts:
		if int(counts[gc]) >= MIN_PIXELS:
			_cells[gc] = true
			list.append(gc)
	stats[category] = list.size()
	by_category[category] = list


static func set_category_cells_blocked(category: String, cells: Array, blocked: bool) -> void:
	var others: Dictionary = {}
	for key: String in by_category:
		if key != category:
			for gc: Vector2i in by_category[key]:
				others[gc] = true
	for gc: Vector2i in cells:
		if blocked:
			_cells[gc] = true
		elif not others.has(gc):
			_cells.erase(gc)


static func _visible_water_pixels(helper: Node, water: TileMapLayer, cell: Vector2i, details: Array, cache: Dictionary) -> int:
	var base: PackedByteArray = _class_mask(helper, water, cell, cache)
	if base.is_empty():
		return 0
	var visible: PackedByteArray = base.duplicate()
	for d: Dictionary in details:
		var dl: TileMapLayer = d["layer"]
		var dc: Vector2i = cell - (d["shift"] as Vector2i)
		if dl.get_cell_source_id(dc) == -1:
			continue
		var over: PackedByteArray = _class_mask(helper, dl, dc, cache)
		for i in range(over.size()):
			if over[i] == 2:
				visible[i] = 0
	var n := 0
	for i in range(visible.size()):
		if visible[i] == 1:
			n += 1
	return n


static func _class_mask(helper: Node, layer: TileMapLayer, cell: Vector2i, cache: Dictionary) -> PackedByteArray:
	var sid: int = layer.get_cell_source_id(cell)
	var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
	if src == null or src.texture == null:
		return PackedByteArray()
	var coords: Vector2i = layer.get_cell_atlas_coords(cell)
	if not src.has_tile(coords):
		return PackedByteArray()
	var td: TileData = layer.get_cell_tile_data(cell)
	var fh: bool = td != null and td.flip_h
	var fv: bool = td != null and td.flip_v
	var tr: bool = td != null and td.transpose
	var key := Vector4i(src.texture.get_instance_id() & 0x7fffffff, coords.x * 4096 + coords.y, int(fh) + 2 * int(fv) + 4 * int(tr), 0)
	if cache.has(key):
		return cache[key]
	var out := PackedByteArray()
	out.resize(256)
	var img: Image = helper._image_of(src.texture)
	if img == null:
		return PackedByteArray()
	var region: Rect2i = src.get_tile_texture_region(coords)
	for y in range(16):
		for x in range(16):
			var sx: int = 15 - x if fh else x
			var sy: int = 15 - y if fv else y
			if tr:
				var t: int = sx
				sx = sy
				sy = t
			var c: Color = img.get_pixel(region.position.x + clampi(sx, 0, region.size.x - 1), region.position.y + clampi(sy, 0, region.size.y - 1))
			var cls := 0
			if c.a > 0.5:
				cls = 1 if (c.b > c.g + 0.03 and c.b > c.r + 0.1) else 2
			out[y * 16 + x] = cls
	cache[key] = out
	return out
