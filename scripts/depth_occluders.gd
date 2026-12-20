extends Node


const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const HideBrushVisualScript := preload("res://scripts/hide_brush_visual.gd")
const SHADER_PATH := "res://scenes/derinlik_on_katman.gdshader"
const TREE_SHADER_PATH := "res://scenes/sallanan ağaç.gdshader"
const TREE_PARENT := "Shader Eklenecek"
const TREE_PREFIX := "Ağaç"
const FRONT_ROOT_NAME := "DerinlikOnKatman"
const MAX_CHARACTERS := 8
const MAX_CREATURES := 32
const FRONT_Z := 3
const COARSE := 32.0
const FRONT_SLACK := 48.0
const CREATURE_UPDATE_FRAMES := 2
const CREATURE_VIEW_PAD := 120.0
const BODY_FALLBACK := Vector2(24.0, 44.0)
const NEAR_CELLS := 3
const BODY_MARGIN := 1.15
const FEET_OFFSET := 15.0 * EntityScale.BODY_REL
const BODY_HALF_WIDTH := 11.0 * EntityScale.BODY_REL
const BODY_HEIGHT := 34.0 * EntityScale.BODY_REL
const OPAQUE_ALPHA := 0.4
const CELL := 16.0

const BUILDING_GROUPS: Array = [
	["ev/Blacksmith", "ev/blacksmith kapı", "ev/Ev ayrıntı", "ev/Ev", "ev/ev kapı", "ev/Ev Çatı 1"],
]
const OBJECT_LAYERS: Array = [
	"Etkileşimler/Maden", "Etkileşimler/Maden 1", "Shader Eklenecek/Animasyonsuz çalılar", "Düşman Üssü/Düşman üssü", "Düşman Üssü/Özel maden",
	"Shader Eklenecek/Kayalar 1", "Shader Eklenecek/Kayalar 2", "Shader Eklenecek/Kayalar 3",
]

const CASTLE_LAYERS: Array = [
	"Kale/Kale duvar", "Kale/Kale duvar üst", "Kale/Kale sur", "Kale/Kale", "Kale/Kale kule", "Kale/Kale pencere",
	"Köprü/Köprü uç",
]

const BRIDGE_LAYERS: Array = ["Köprü/Köprü alt", "Köprü/Köprü üst"]
const BridgeDeckScript := preload("res://scripts/bridge_deck.gd")
const BRIDGE_ROOT_SLACK := 8.0
const DECK_PROBE := 3.0
const DECK_TOP_INSET := 12.0
const DECK_BOTTOM_INSET := 1.0
const MIN_DECK_AREA := 4.0 * CELL * CELL

const SMITHY_INTERIOR_LAYERS: Array = [
	"Boxes_grindstone_barrel_rack", "Forge_pillars_boxes", "Bellows_tannery_rack_table", "Tables_shields_w_weapon", "Örs",
]

var _front_root: Node2D = null
var _front_materials: Array[ShaderMaterial] = []
var _brush_materials: Array[ShaderMaterial] = []
var _last_brush_orter: Array[float] = []
var brush_visual: Node = null
var _bridge_materials: Array[ShaderMaterial] = []
var bridge_rects: Array[Rect2] = []
var bridge_ends_on_land: bool = false
var _deck: Dictionary = {}
var _last_bridge_chars: Array[Vector4] = []
var _tree_pairs: Array = []
var _image_cache: Dictionary = {}
var _rows_cache: Dictionary = {}
var _opaque_cache: Dictionary = {}
var _alpha_bytes: Dictionary = {}
var _alpha_ok := PackedByteArray()
var tile_bounds_cache: Dictionary = {}
var _last_chars: Array[Vector4] = []
var _last_front: Array[Vector4] = []
var _last_below := PackedFloat32Array()
var _main: Node = null
var _coarse: Dictionary = {}
var _near: Dictionary = {}
var _creatures_on: bool = false
var _creature_entries: Array[Vector4] = []
var _creature_frame: int = 0
var _cover_src: Dictionary = {}
var _cover: Dictionary = {}
var _cover_ready: bool = false
static var _body_cache: Dictionary = {}
var fronts: Array = []
var join_vertical_repeats: bool = false
var building_sorts: Array[Node2D] = []
const SORT_GROUP := "ysort_props"
const SORT_NODE_NAME := "BinaSirasi"
const FAINT_SEARCH := 4


func setup(harita: Node) -> void:
	if harita == null:
		return
	_begin(harita)
	_setup_trees(harita)
	for group: Array in BUILDING_GROUPS:
		_setup_building_group(harita, group)
	_setup_castle(harita, (load("res://scripts/map_profiles.gd") as GDScript).call("current").get("kale_tabanlari", []))
	for path: String in OBJECT_LAYERS:
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if layer != null and layer.tile_set != null and not layer.get_used_cells().is_empty():
			_setup_object_layer(layer)
	var brush_layer: TileMapLayer = HideBrushScript.find_layer(harita)
	if brush_layer != null and brush_layer.tile_set != null and not brush_layer.get_used_cells().is_empty():
		brush_visual = HideBrushVisualScript.install(self, brush_layer)
	_setup_bridges(harita)
	_main = harita.get_parent()
	_build_coarse()
	_creatures_on = not _coarse.is_empty()


func setup_interior(interior_root: Node, layer_names: Array, masked_tile_sets: Dictionary = {}, creatures: bool = false) -> void:
	if interior_root == null:
		return
	_begin(interior_root)
	for layer_name: String in layer_names:
		var layer := interior_root.get_node_or_null(layer_name) as TileMapLayer
		if layer != null and layer.tile_set != null and not layer.get_used_cells().is_empty():
			_setup_object_layer(layer)
			if not fronts.is_empty() and fronts[-1]["layer"] == layer:
				_split_material_tiles(fronts[-1])
	for layer_name: String in masked_tile_sets:
		var layer := interior_root.get_node_or_null(layer_name) as TileMapLayer
		if layer != null and layer.tile_set != null and not layer.get_used_cells().is_empty():
			_setup_object_layer(layer)
			if not fronts.is_empty() and fronts[-1]["layer"] == layer:
				(fronts[-1]["front"] as TileMapLayer).tile_set = masked_tile_sets[layer_name]
	if creatures:
		_main = interior_root.get_parent()
		_build_coarse()
		_creatures_on = not _coarse.is_empty()


func _split_material_tiles(f: Dictionary) -> void:
	var front: TileMapLayer = f["front"]
	var cells: Dictionary = {}
	for cell: Vector2i in front.get_used_cells():
		var td: TileData = front.get_cell_tile_data(cell)
		if td != null and td.material != null:
			cells[cell] = true
	if cells.is_empty():
		return
	var src_mat := front.material as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = _unshaded_variant(src_mat.shader)
	for u: Dictionary in src_mat.shader.get_shader_uniform_list():
		var v: Variant = src_mat.get_shader_parameter(u["name"])
		if v != null:
			mat.set_shader_parameter(u["name"], v)
	var ts: TileSet = front.tile_set.duplicate(true)
	for i in ts.get_source_count():
		var src := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
		if src == null:
			continue
		for t in src.get_tiles_count():
			var coords: Vector2i = src.get_tile_id(t)
			for k in src.get_alternative_tiles_count(coords):
				var td: TileData = src.get_tile_data(coords, src.get_alternative_tile_id(coords, k))
				if td != null:
					td.material = null
	var unlit: TileMapLayer = _make_front(f["layer"], mat)
	unlit.name = String(front.name) + " ışıksız"
	unlit.tile_set = ts
	for cell: Vector2i in unlit.get_used_cells():
		if not cells.has(cell):
			unlit.erase_cell(cell)
	for cell: Vector2i in cells:
		front.erase_cell(cell)
	_front_materials.append(mat)
	f["front_unlit"] = unlit


static var _unshaded_shaders: Dictionary = {}

static func _unshaded_variant(src: Shader) -> Shader:
	if _unshaded_shaders.has(src):
		return _unshaded_shaders[src]
	const HEAD := "shader_type canvas_item;"
	var sh: Shader = src
	if src.code.contains(HEAD) and not src.code.contains("render_mode"):
		sh = Shader.new()
		sh.code = src.code.replace(HEAD, HEAD + "\nrender_mode unshaded;")
	else:
		push_warning("depth_occluders: ışıksız ön kopya shader'ı türetilemedi, ışıklı kalır")
	_unshaded_shaders[src] = sh
	return sh


func _begin(root: Node) -> void:
	name = "DepthOccluders"
	add_to_group("depth_occluders")
	root.add_child(self)
	_front_root = Node2D.new()
	_front_root.name = FRONT_ROOT_NAME
	_front_root.z_index = FRONT_Z
	root.add_child(_front_root)


func _setup_trees(harita: Node) -> void:
	var parent: Node = harita.get_node_or_null(TREE_PARENT)
	if parent == null:
		return
	for child in parent.get_children():
		var layer := child as TileMapLayer
		if layer == null or layer.tile_set == null or not String(layer.name).begins_with(TREE_PREFIX):
			continue
		var src_mat := layer.material as ShaderMaterial
		if src_mat == null or src_mat.shader == null or src_mat.shader.resource_path != TREE_SHADER_PATH:
			continue
		var mat: ShaderMaterial = _copy_material(src_mat)
		mat.set_shader_parameter("on_katman", true)
		var front: TileMapLayer = _make_front(layer, mat)
		_tree_pairs.append([src_mat, mat])
		_front_materials.append(mat)
		fronts.append({"layer": layer, "front": front, "mode": "tree", "bases": object_bases(layer)})


func _setup_building_group(harita: Node, paths: Array) -> void:
	var layers: Array[TileMapLayer] = []
	for path: String in paths:
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if layer != null and layer.tile_set != null and not layer.get_used_cells().is_empty():
			layers.append(layer)
	if layers.is_empty():
		return
	var per_layer: Dictionary = building_bases(layers)
	for layer in layers:
		_add_object_front(layer, per_layer.get(layer, {}), "building")


func _setup_castle(harita: Node, table: Array) -> void:
	if table.is_empty():
		return
	for path: String in CASTLE_LAYERS:
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if layer != null and layer.tile_set != null and not layer.get_used_cells().is_empty():
			_add_object_front(layer, castle_bases(layer, table), "building")


func castle_bases(layer: TileMapLayer, table: Array) -> Dictionary:
	var out: Dictionary = {}
	var origin_y: float = _cell_origin(layer).y
	for cell: Vector2i in layer.get_used_cells():
		for entry: Array in table:
			if (entry[0] as Rect2i).has_point(cell):
				out[cell] = origin_y + float(entry[1])
				break
	return out


func sort_buildings_with_creatures(harita: Node) -> Array[Node2D]:
	var made: Array[Node2D] = []
	var main: Node = harita.get_parent() if harita != null else null
	if main == null:
		return made
	for group: Array in BUILDING_GROUPS:
		var layers: Array[TileMapLayer] = []
		for path: String in group:
			var layer := harita.get_node_or_null(path) as TileMapLayer
			if layer != null and layer.tile_set != null and layer.enabled and not layer.get_used_cells().is_empty():
				layers.append(layer)
		if layers.is_empty():
			continue
		var per_layer: Dictionary = _bases_with_faint_cells(layers, building_bases(layers))
		var bases: Dictionary = {}
		for layer in layers:
			var cb: Dictionary = per_layer.get(layer, {})
			for cell: Vector2i in cb:
				bases[float(cb[cell])] = true
		for base: float in bases:
			var node := Node2D.new()
			node.name = SORT_NODE_NAME
			main.add_child(node)
			node.global_position = Vector2(0.0, base)
			node.set_meta("_foot_visual", node)
			node.set_meta("_foot_local", 0.0)
			for layer in layers:
				var cb: Dictionary = per_layer.get(layer, {})
				var dup := layer.duplicate(0) as TileMapLayer
				for cell: Vector2i in dup.get_used_cells():
					if not cb.has(cell) or float(cb[cell]) != base:
						dup.erase_cell(cell)
				if dup.get_used_cells().is_empty():
					dup.free()
					continue
				dup.material = _effective_material(layer, harita)
				dup.use_parent_material = false
				node.add_child(dup)
				dup.global_transform = layer.global_transform
				dup.visible = layer.is_visible_in_tree()
				layer.visibility_changed.connect(func() -> void:
					if is_instance_valid(dup):
						dup.visible = layer.is_visible_in_tree())
			node.add_to_group(SORT_GROUP)
			made.append(node)
		for layer in layers:
			layer.enabled = false
	building_sorts.append_array(made)
	return made


func _bases_with_faint_cells(layers: Array[TileMapLayer], per_layer: Dictionary) -> Dictionary:
	var world: Dictionary = {}
	var all_bases: Array[float] = []
	for layer in layers:
		var ofset: Vector2 = _cell_origin(layer)
		var cb: Dictionary = per_layer.get(layer, {})
		for cell: Vector2i in cb:
			world[Vector2i(roundi((ofset.x + float(cell.x) * CELL) / CELL), roundi((ofset.y + float(cell.y) * CELL) / CELL))] = float(cb[cell])
			all_bases.append(float(cb[cell]))
	if all_bases.is_empty():
		return per_layer
	var fallback: float = all_bases.max()
	var out: Dictionary = {}
	for layer in layers:
		var ofset: Vector2 = _cell_origin(layer)
		var cb: Dictionary = (per_layer.get(layer, {}) as Dictionary).duplicate()
		for cell: Vector2i in layer.get_used_cells():
			if cb.has(cell):
				continue
			var wk := Vector2i(roundi((ofset.x + float(cell.x) * CELL) / CELL), roundi((ofset.y + float(cell.y) * CELL) / CELL))
			var found: float = fallback
			var best: int = 1 << 30
			for r in range(1, FAINT_SEARCH + 1):
				for dx in range(-r, r + 1):
					for dy in range(-r, r + 1):
						var k: Vector2i = wk + Vector2i(dx, dy)
						var d: int = dx * dx + dy * dy
						if world.has(k) and d < best:
							best = d
							found = float(world[k])
				if best < (1 << 30):
					break
			cb[cell] = found
		out[layer] = cb
	return out


func _effective_material(layer: CanvasItem, stop: Node) -> Material:
	var n: Node = layer
	while n is CanvasItem:
		var ci := n as CanvasItem
		if ci.material != null or not ci.use_parent_material or n == stop:
			return ci.material
		n = n.get_parent()
	return null


func _setup_bridges(harita: Node) -> void:
	var layers: Array[TileMapLayer] = []
	for path: String in BRIDGE_LAYERS:
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if layer != null and layer.tile_set != null and not layer.get_used_cells().is_empty():
			layers.append(layer)
	if layers.is_empty():
		return
	var per_layer: Dictionary = building_bases(layers)
	for layer in layers:
		var cb: Dictionary = per_layer.get(layer, {})
		for k in cb.keys():
			cb[k] = float(cb[k]) + BRIDGE_ROOT_SLACK
	var world_cells: Dictionary = {}
	for layer in layers:
		_add_object_front(layer, per_layer.get(layer, {}), "bridge")
		var ofset: Vector2 = _cell_origin(layer)
		for cell in layer.get_used_cells():
			var px := Vector2(ofset.x + float(cell.x) * CELL, ofset.y + float(cell.y) * CELL)
			world_cells[Vector2i(roundi(px.x / CELL), roundi(px.y / CELL))] = px
	bridge_rects = BridgeDeckScript.component_rects(world_cells, CELL)
	bridge_ends_on_land = bool((load("res://scripts/map_profiles.gd") as GDScript).call("current").get("kopru_uclari_kara", false))


func building_bases(layers: Array) -> Dictionary:
	var bottoms: Dictionary = {}
	for layer in layers:
		var ofset: Vector2 = _cell_origin(layer)
		for cell in layer.get_used_cells():
			var rows: Vector2i = _tile_rows(layer, cell)
			if rows.y < 0:
				continue
			var key := Vector2i(roundi(ofset.x + float(cell.x) * CELL), roundi(ofset.y + float(cell.y) * CELL))
			var bottom: float = float(key.y) + float(rows.y) + 1.0
			bottoms[key] = maxf(float(bottoms.get(key, -1.0e9)), bottom)
	var comp_base: Dictionary = {}
	var step := Vector2i(int(CELL), int(CELL))
	for start: Vector2i in bottoms:
		if comp_base.has(start):
			continue
		var stack: Array[Vector2i] = [start]
		var members: Array[Vector2i] = []
		var seen: Dictionary = {start: true}
		var base: float = -1.0e9
		while not stack.is_empty():
			var k: Vector2i = stack.pop_back()
			members.append(k)
			base = maxf(base, float(bottoms[k]))
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					var nk: Vector2i = k + Vector2i(dx * step.x, dy * step.y)
					if (dx != 0 or dy != 0) and bottoms.has(nk) and not seen.has(nk):
						seen[nk] = true
						stack.append(nk)
		for m in members:
			comp_base[m] = base
	var result: Dictionary = {}
	for layer in layers:
		var cell_bases: Dictionary = {}
		var ofset: Vector2 = _cell_origin(layer)
		for cell in layer.get_used_cells():
			var key := Vector2i(roundi(ofset.x + float(cell.x) * CELL), roundi(ofset.y + float(cell.y) * CELL))
			if comp_base.has(key):
				cell_bases[cell] = comp_base[key]
		result[layer] = cell_bases
	return result


func _setup_object_layer(layer: TileMapLayer) -> void:
	_add_object_front(layer, object_bases(layer), "object")


func object_bases(layer: TileMapLayer) -> Dictionary:
	var cells: Array[Vector2i] = layer.get_used_cells()
	var info: Dictionary = {}
	for cell in cells:
		var sid: int = layer.get_cell_source_id(cell)
		var td: TileData = layer.get_cell_tile_data(cell)
		info[cell] = [sid, layer.get_cell_atlas_coords(cell), td != null and td.flip_h, td != null and td.flip_v, td != null and td.transpose]
	var parent: Dictionary = {}
	for cell in info:
		parent[cell] = cell
	for cell: Vector2i in info:
		var a: Array = info[cell]
		var right: Vector2i = cell + Vector2i(1, 0)
		if info.has(right):
			var b: Array = info[right]
			var want: Vector2i = a[1] + (Vector2i(-1, 0) if a[2] else Vector2i(1, 0))
			if b[0] == a[0] and b[2] == a[2] and b[1] == want:
				_union(parent, cell, right)
		var down: Vector2i = cell + Vector2i(0, 1)
		if info.has(down):
			var c: Array = info[down]
			if c[0] == a[0] and c[2] == a[2] and (c[1] == a[1] + Vector2i(0, 1) or (join_vertical_repeats and c[1] == a[1] and c[3] == a[3])):
				_union(parent, cell, down)
	var ofset: Vector2 = _cell_origin(layer)
	var group_base: Dictionary = {}
	var rows_of: Dictionary = {}
	for cell: Vector2i in info:
		var inf: Array = info[cell]
		var rows: Vector2i = _tile_rows_of(layer, inf[0], inf[1], inf[3], inf[4])
		rows_of[cell] = rows
		if rows.y < 0:
			continue
		var root: Vector2i = _find(parent, cell)
		var bottom: float = ofset.y + float(cell.y) * CELL + float(rows.y) + 1.0
		group_base[root] = maxf(float(group_base.get(root, -1.0e9)), bottom)
	var cell_bases: Dictionary = {}
	for cell: Vector2i in info:
		var root: Vector2i = _find(parent, cell)
		if group_base.has(root) and (rows_of[cell] as Vector2i).y >= 0:
			cell_bases[cell] = group_base[root]
	return cell_bases


func _add_object_front(layer: TileMapLayer, cell_bases: Dictionary, mode: String) -> void:
	var rect: Rect2i = layer.get_used_rect()
	if rect.size.x <= 0 or rect.size.y <= 0 or cell_bases.is_empty():
		return
	var data := Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in cell_bases:
		var p: Vector2i = cell - rect.position
		var y: int = clampi(roundi(float(cell_bases[cell])), 0, 65535)
		data.set_pixel(p.x, p.y, Color8(y & 255, y >> 8, 255, 255))
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER_PATH)
	mat.set_shader_parameter("veri", ImageTexture.create_from_image(data))
	mat.set_shader_parameter("veri_baslangic", Vector2(rect.position))
	mat.set_shader_parameter("veri_boyut", Vector2(rect.size))
	mat.set_shader_parameter("hucre_ofset", _cell_origin(layer))
	var front: TileMapLayer = _make_front(layer, mat)
	if mode == "bridge":
		_bridge_materials.append(mat)
	else:
		_front_materials.append(mat)
	fronts.append({"layer": layer, "front": front, "mode": mode, "bases": cell_bases})


func set_object_tiles(layer: TileMapLayer, tiles: Array, present: bool, saved_bases: Dictionary) -> void:
	var changed: bool = false
	for f: Dictionary in fronts:
		if f["layer"] != layer or not (f["mode"] == "object" or f["mode"] == "tree"):
			continue
		var front: TileMapLayer = f["front"]
		var bases: Dictionary = f["bases"]
		for t: Dictionary in tiles:
			var cell: Vector2i = t["cell"]
			if present:
				if is_instance_valid(front):
					front.set_cell(cell, int(t["sid"]), t["atlas"], int(t["alt"]))
				if saved_bases.has(cell):
					bases[cell] = saved_bases[cell]
			else:
				if is_instance_valid(front):
					front.erase_cell(cell)
				if bases.has(cell):
					saved_bases[cell] = bases[cell]
					bases.erase(cell)
		changed = true
	if changed:
		_build_coarse()


func add_brush_front(layer: TileMapLayer, cell_bases: Dictionary, ground_mat: ShaderMaterial) -> void:
	var rect: Rect2i = layer.get_used_rect()
	if rect.size.x <= 0 or rect.size.y <= 0 or cell_bases.is_empty():
		return
	var data := Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in cell_bases:
		var p: Vector2i = cell - rect.position
		var y: int = clampi(roundi(float(cell_bases[cell])), 0, 65535)
		data.set_pixel(p.x, p.y, Color8(y & 255, y >> 8, 255, 255))
	var mat: ShaderMaterial = _copy_material(ground_mat)
	mat.set_shader_parameter("on_katman", true)
	mat.set_shader_parameter("veri", ImageTexture.create_from_image(data))
	mat.set_shader_parameter("veri_baslangic", Vector2(rect.position))
	mat.set_shader_parameter("veri_boyut", Vector2(rect.size))
	mat.set_shader_parameter("hucre_ofset", _cell_origin(layer))
	var front: TileMapLayer = _make_front(layer, mat)
	_front_materials.append(mat)
	_brush_materials.append(mat)
	fronts.append({"layer": layer, "front": front, "mode": "brush", "bases": cell_bases})


func _make_front(layer: TileMapLayer, mat: ShaderMaterial) -> TileMapLayer:
	var front := layer.duplicate() as TileMapLayer
	front.name = String(layer.name) + " ön"
	front.use_parent_material = false
	front.material = mat
	_front_root.add_child(front)
	front.global_transform = layer.global_transform
	front.visible = layer.visible
	layer.visibility_changed.connect(func() -> void:
		if is_instance_valid(front):
			front.visible = layer.visible)
	return front


func _copy_material(src: ShaderMaterial) -> ShaderMaterial:
	var dst := ShaderMaterial.new()
	dst.shader = src.shader
	if src.shader:
		for u: Dictionary in src.shader.get_shader_uniform_list():
			var v: Variant = src.get_shader_parameter(u["name"])
			if v != null:
				dst.set_shader_parameter(u["name"], v)
	return dst


func _cell_origin(layer: TileMapLayer) -> Vector2:
	return layer.to_global(layer.map_to_local(Vector2i.ZERO)) - Vector2(layer.tile_set.tile_size) * 0.5


func cell_origin(layer: TileMapLayer) -> Vector2:
	return _cell_origin(layer)


func opaque_pixels(layer: TileMapLayer, cell: Vector2i, r0: int, r1: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var sid: int = layer.get_cell_source_id(cell)
	var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
	if src == null or src.texture == null:
		return out
	var coords: Vector2i = layer.get_cell_atlas_coords(cell)
	if not src.has_tile(coords):
		return out
	var td: TileData = layer.get_cell_tile_data(cell)
	var flip_h: bool = td != null and td.flip_h
	var flip_v: bool = td != null and td.flip_v
	var transpose: bool = td != null and td.transpose
	var last: int = int(CELL) - 1
	var ya: int = maxi(r0, 0)
	var yb: int = mini(r1, last)
	var ckey := Vector4i(sid, coords.x, coords.y, (1 if flip_h else 0) | (2 if flip_v else 0) | (4 if transpose else 0) | (clampi(ya, 0, 16) << 3) | ((clampi(yb, -1, 15) + 1) << 8))
	if _opaque_cache.has(ckey):
		return _opaque_cache[ckey]
	var img: Image = _image_of(src.texture)
	if img == null:
		return out
	var region: Rect2i = src.get_tile_texture_region(coords)
	var bytes: PackedByteArray = _bytes_of(img)
	if not bytes.is_empty():
		var ok: PackedByteArray = _alpha_ok_table()
		var w: int = img.get_width()
		for y in range(ya, yb + 1):
			for x in range(int(CELL)):
				if transpose:
					out.append(Vector2i(x, y))
					continue
				var ax: int = last - x if flip_h else x
				var ay: int = last - y if flip_v else y
				if ax < region.size.x and ay < region.size.y and ok[bytes[((region.position.y + ay) * w + region.position.x + ax) * 4 + 3]] != 0:
					out.append(Vector2i(x, y))
	else:
		for y in range(ya, yb + 1):
			for x in range(int(CELL)):
				if transpose:
					out.append(Vector2i(x, y))
					continue
				var ax: int = last - x if flip_h else x
				var ay: int = last - y if flip_v else y
				if ax < region.size.x and ay < region.size.y and img.get_pixel(region.position.x + ax, region.position.y + ay).a > OPAQUE_ALPHA:
					out.append(Vector2i(x, y))
	_opaque_cache[ckey] = out
	return out


func opaque_bounds(layer: TileMapLayer, cell: Vector2i) -> Array:
	var none: Array = [0, 99, 99, -1, -1]
	var sid: int = layer.get_cell_source_id(cell)
	var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
	if src == null or src.texture == null:
		return none
	var coords: Vector2i = layer.get_cell_atlas_coords(cell)
	if not src.has_tile(coords):
		return none
	var td: TileData = layer.get_cell_tile_data(cell)
	var flip_h: bool = td != null and td.flip_h
	var flip_v: bool = td != null and td.flip_v
	var transpose: bool = td != null and td.transpose
	var key := Vector4i(sid, coords.x, coords.y, (1 if flip_h else 0) | (2 if flip_v else 0) | (4 if transpose else 0))
	if tile_bounds_cache.has(key):
		return tile_bounds_cache[key]
	var img: Image = _image_of(src.texture)
	var res: Array = none
	if img != null:
		var bytes: PackedByteArray = _bytes_of(img)
		if transpose:
			res = [256, 0, 0, 15, 15]
		elif not bytes.is_empty():
			var ok: PackedByteArray = _alpha_ok_table()
			var w: int = img.get_width()
			var region: Rect2i = src.get_tile_texture_region(coords)
			var last: int = int(CELL) - 1
			var n: int = 0
			var x0: int = 99
			var y0: int = 99
			var x1: int = -1
			var y1: int = -1
			for y in range(int(CELL)):
				var ay: int = last - y if flip_v else y
				if ay >= region.size.y:
					continue
				var row: int = ((region.position.y + ay) * w + region.position.x) * 4 + 3
				for x in range(int(CELL)):
					var ax: int = last - x if flip_h else x
					if ax < region.size.x and ok[bytes[row + ax * 4]] != 0:
						n += 1
						x0 = mini(x0, x)
						y0 = mini(y0, y)
						x1 = maxi(x1, x)
						y1 = maxi(y1, y)
			res = [n, x0, y0, x1, y1]
		else:
			var bn: int = 0
			var bx0: int = 99
			var by0: int = 99
			var bx1: int = -1
			var by1: int = -1
			for p: Vector2i in opaque_pixels(layer, cell, 0, 15):
				bn += 1
				bx0 = mini(bx0, p.x)
				by0 = mini(by0, p.y)
				bx1 = maxi(bx1, p.x)
				by1 = maxi(by1, p.y)
			res = [bn, bx0, by0, bx1, by1]
	tile_bounds_cache[key] = res
	return res


func _bytes_of(img: Image) -> PackedByteArray:
	if not _alpha_bytes.has(img):
		_alpha_bytes[img] = img.get_data() if img.get_format() == Image.FORMAT_RGBA8 else PackedByteArray()
	return _alpha_bytes[img]


func _alpha_ok_table() -> PackedByteArray:
	if _alpha_ok.is_empty():
		var raw := PackedByteArray()
		raw.resize(256 * 4)
		for b in range(256):
			raw[b * 4 + 3] = b
		var probe: Image = Image.create_from_data(256, 1, false, Image.FORMAT_RGBA8, raw)
		_alpha_ok.resize(256)
		for b in range(256):
			_alpha_ok[b] = 1 if probe.get_pixel(b, 0).a > OPAQUE_ALPHA else 0
	return _alpha_ok

func _tile_rows(layer: TileMapLayer, cell: Vector2i) -> Vector2i:
	var coords: Vector2i = layer.get_cell_atlas_coords(cell)
	var td: TileData = layer.get_cell_tile_data(cell)
	return _tile_rows_of(layer, layer.get_cell_source_id(cell), coords, td != null and td.flip_v, td != null and td.transpose)


func _tile_rows_of(layer: TileMapLayer, sid: int, coords: Vector2i, flip_v: bool, transpose: bool) -> Vector2i:
	var key := Vector4i(sid, coords.x, coords.y, (1 if flip_v else 0) + (2 if transpose else 0))
	if _rows_cache.has(key):
		return _rows_cache[key]
	var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
	if src == null or src.texture == null:
		return Vector2i(-1, -1)
	if not src.has_tile(coords):
		return Vector2i(-1, -1)
	var rows := Vector2i(-1, -1)
	var img: Image = _image_of(src.texture)
	if img != null:
		rows = _opaque_rows(img, src.get_tile_texture_region(coords))
		if rows.y >= 0:
			if transpose:
				rows = Vector2i(0, int(CELL) - 1)
			elif flip_v:
				rows = Vector2i(int(CELL) - 1 - rows.y, int(CELL) - 1 - rows.x)
	_rows_cache[key] = rows
	return rows


func _image_of(tex: Texture2D) -> Image:
	if not _image_cache.has(tex):
		var img: Image = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_image_cache[tex] = img
	return _image_cache[tex]


func _opaque_rows(img: Image, r: Rect2i) -> Vector2i:
	var first: int = -1
	var last: int = -1
	var bytes: PackedByteArray = _bytes_of(img)
	if not bytes.is_empty():
		var ok: PackedByteArray = _alpha_ok_table()
		var w: int = img.get_width()
		for y in range(r.size.y):
			var row: int = ((r.position.y + y) * w + r.position.x) * 4 + 3
			for x in range(r.size.x):
				if ok[bytes[row + x * 4]] != 0:
					if first < 0:
						first = y
					last = y
					break
		return Vector2i(first, last)
	for y in range(r.size.y):
		for x in range(r.size.x):
			if img.get_pixel(r.position.x + x, r.position.y + y).a > OPAQUE_ALPHA:
				if first < 0:
					first = y
				last = y
				break
	return Vector2i(first, last)


func _find(parent: Dictionary, c: Vector2i) -> Vector2i:
	while parent[c] != c:
		parent[c] = parent[parent[c]]
		c = parent[c]
	return c


func _union(parent: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var ra: Vector2i = _find(parent, a)
	var rb: Vector2i = _find(parent, b)
	if ra != rb:
		parent[rb] = ra


## Karakterin GÖRÜNEN ayağına göre derinlik ayak payı. Sprite düğüm kökünden büyür (evcil boyut bonusu, Talon dev/form, Hadime R,
## Şaman golem, vampir yarasa...): büyüyünce ayak aşağı iner, sabit FEET_OFFSET ile karakter önünde durduğu çalının / nesnenin
## arkasına düşüyordu (çöl/bataklık Y-sırası hatası, 2026-12-10). Taban ölçek karakter yüklenirken BASE_SCALE_META'ya yazılır.
const BASE_SCALE_META := &"depth_base_anim_scale_y"


static func feet_offset(n: Node2D) -> float:
	if n == null or not n.has_meta(BASE_SCALE_META):
		return FEET_OFFSET
	var a := n.get_node_or_null("AnimatedSprite2D") as Node2D
	var base: float = float(n.get_meta(BASE_SCALE_META))
	if a == null or base <= 0.0:
		return FEET_OFFSET
	return FEET_OFFSET * clampf(absf(a.scale.y) / base, 0.5, 3.0)


static func feet_of(n: Node2D) -> Vector2:
	return n.global_position + Vector2(0.0, feet_offset(n))


static func collect_characters(tree: SceneTree) -> Array[Vector4]:
	var chars: Array[Vector4] = []
	for n: Node2D in character_nodes(tree):
		var feet: Vector2 = feet_of(n)
		var hb: Vector2 = character_extent(n)
		chars.append(Vector4(feet.x, feet.y, hb.x, hb.y))
	return chars


static func character_extent(n: Node2D) -> Vector2:
	var a: AnimatedSprite2D = n.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if a == null or a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation):
		return Vector2(BODY_HALF_WIDTH, BODY_HEIGHT)
	var key: String = "%d|%s" % [a.sprite_frames.get_instance_id(), String(a.animation)]
	var cache: Dictionary = n.get_meta("_depth_char_ext", {}) if n.has_meta("_depth_char_ext") else {}
	var rect_px: Variant = cache.get(key)
	if rect_px == null:
		rect_px = Rect2()
		var tex: Texture2D = a.sprite_frames.get_frame_texture(a.animation, 0)
		var img: Image = tex.get_image() if tex != null else null
		if img != null and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			var used: Rect2i = img.get_used_rect()
			rect_px = Rect2(Vector2(used.position) - Vector2(img.get_size()) * 0.5 if a.centered else Vector2(used.position), Vector2(used.size))
		cache[key] = rect_px
		n.set_meta("_depth_char_ext", cache)
	var r: Rect2 = rect_px
	if r.size == Vector2.ZERO:
		return Vector2(BODY_HALF_WIDTH, BODY_HEIGHT)
	var sc: Vector2 = a.global_scale.abs()
	var top_y: float = a.global_position.y + (a.offset.y + r.position.y) * sc.y
	var feet_y: float = n.global_position.y + feet_offset(n)
	var half_w: float = maxf(BODY_HALF_WIDTH, r.size.x * 0.5 * sc.x * 0.8)
	return Vector2(minf(half_w, BODY_HALF_WIDTH * 1.6), clampf(feet_y - top_y + 2.0, BODY_HEIGHT, BODY_HEIGHT * 2.2))


static func attachment_extent(n: Node2D) -> Vector3:
	var a: AnimatedSprite2D = n.get_node_or_null("ShieldVisual/BubbleSprite") as AnimatedSprite2D
	if a == null or not a.is_visible_in_tree() or a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation):
		return Vector3.ZERO
	var tex: Texture2D = a.sprite_frames.get_frame_texture(a.animation, a.frame)
	if tex == null:
		return Vector3.ZERO
	var sc: Vector2 = a.global_scale.abs()
	var half: Vector2 = tex.get_size() * 0.5 * sc
	var center: Vector2 = a.global_position + a.offset * sc + (Vector2.ZERO if a.centered else half)
	var feet_y: float = n.global_position.y + feet_offset(n)
	return Vector3(absf(center.x - n.global_position.x) + half.x, feet_y - (center.y - half.y), maxf(0.0, center.y + half.y - feet_y))


static func character_nodes(tree: SceneTree) -> Array[Node2D]:
	var nodes: Array[Node2D] = []
	for group_name in ["player", "remote_players", "npc_actors"]:
		for n in tree.get_nodes_in_group(group_name):
			if nodes.size() >= MAX_CHARACTERS:
				break
			if not (n is Node2D) or not is_instance_valid(n) or n.get("is_dead") == true or not (n as Node2D).is_visible_in_tree():
				continue
			nodes.append(n as Node2D)
	return nodes


func _update_bridges() -> void:
	var ground: Array[Vector4] = []
	var live: Dictionary = {}
	for n: Node2D in character_nodes(get_tree()):
		var id: int = n.get_instance_id()
		live[id] = true
		var feet: Vector2 = n.global_position + Vector2(0.0, FEET_OFFSET)
		var st: Dictionary = BridgeDeckScript.step_state(_deck.get(id, {}), feet, bridge_rects)
		if bridge_ends_on_land and not bool(st["deck"]) and _inside_deck(int(st["idx"]), feet):
			st["deck"] = true
		_deck[id] = st
		if not bool(st["deck"]) and _near_bridge(feet):
			var hb: Vector2 = character_extent(n)
			ground.append(Vector4(feet.x, feet.y, hb.x, hb.y))
	for id in _deck.keys():
		if not live.has(id):
			_deck.erase(id)
	if ground == _last_bridge_chars:
		return
	_last_bridge_chars = ground.duplicate()
	var count: int = ground.size()
	while ground.size() < MAX_CHARACTERS:
		ground.append(Vector4.ZERO)
	for m in _bridge_materials:
		m.set_shader_parameter("karakter_sayisi", count)
		m.set_shader_parameter("karakterler", ground)


func _inside_deck(idx: int, feet: Vector2) -> bool:
	if idx < 0 or idx >= bridge_rects.size():
		return false
	var r: Rect2 = bridge_rects[idx]
	if r.get_area() < MIN_DECK_AREA:
		return false
	return BridgeDeckScript.within_span(r, feet) and not deck_exit_blocked(r, feet)


func _near_bridge(feet: Vector2) -> bool:
	for r: Rect2 in bridge_rects:
		if r.grow(BODY_HEIGHT + 32.0).has_point(feet) and (not bridge_ends_on_land or BridgeDeckScript.within_span(r, feet)):
			return true
	return false


func deck_blocks(n: Node2D, to_feet: Vector2) -> bool:
	var st: Dictionary = _deck.get(n.get_instance_id(), {})
	if not bool(st.get("deck", false)):
		return false
	var idx: int = int(st.get("idx", -1))
	if idx < 0 or idx >= bridge_rects.size():
		return false
	var from_feet: Vector2 = n.global_position + Vector2(0.0, FEET_OFFSET)
	if not deck_exit_blocked(bridge_rects[idx], to_feet, from_feet):
		return false
	for i in range(bridge_rects.size()):
		if i == idx:
			continue
		var zone: Rect2 = BridgeDeckScript.joined_zone(bridge_rects[idx], bridge_rects[i])
		if zone.has_area() and (zone.has_point(to_feet) or bridge_rects[i].has_point(to_feet)):
			return false
	return true


static func deck_exit_blocked(rect: Rect2, to_feet: Vector2, from_feet: Vector2 = Vector2(INF, INF)) -> bool:
	var long_x: bool = rect.size.x >= rect.size.y
	var across: float = to_feet.y if long_x else to_feet.x
	var c0: float = rect.position.y if long_x else rect.position.x
	var c1: float = rect.end.y if long_x else rect.end.x
	if long_x:
		c0 = minf(c0 + DECK_TOP_INSET, c1 - 4.0)
		c1 -= DECK_BOTTOM_INSET
	if across >= c0 and across < c1:
		return false
	if from_feet.is_finite():
		var from_across: float = from_feet.y if long_x else from_feet.x
		var d_from: float = maxf(c0 - from_across, from_across - c1)
		var d_to: float = maxf(c0 - across, across - c1)
		if d_to < d_from:
			return false
	return true


func is_on_deck(n: Node2D) -> bool:
	return bool((_deck.get(n.get_instance_id(), {}) as Dictionary).get("deck", false))


func _process(_delta: float) -> void:
	if not _bridge_materials.is_empty():
		_update_bridges()
	if _front_materials.is_empty():
		return
	for pair: Array in _tree_pairs:
		var strength: Variant = (pair[0] as ShaderMaterial).get_shader_parameter("strength")
		if strength != null and strength != (pair[1] as ShaderMaterial).get_shader_parameter("strength"):
			(pair[1] as ShaderMaterial).set_shader_parameter("strength", strength)
	var chars: Array[Vector4] = []
	var front: Array[Vector4] = []
	var below := PackedFloat32Array()
	for n: Node2D in character_nodes(get_tree()):
		var feet: Vector2 = feet_of(n)
		var hb: Vector2 = character_extent(n)
		chars.append(Vector4(feet.x, feet.y, hb.x, hb.y))
		var ex: Vector3 = attachment_extent(n)
		front.append(Vector4(feet.x, feet.y, maxf(hb.x, ex.x), maxf(hb.y, ex.y)))
		below.append(maxf(1.0, ex.z))
	if chars != _last_chars:
		_last_chars = chars.duplicate()
	if front != _last_front or below != _last_below:
		_last_front = front.duplicate()
		_last_below = below.duplicate()
		var count: int = front.size()
		while front.size() < MAX_CHARACTERS:
			front.append(Vector4.ZERO)
			below.append(0.0)
		for m in _front_materials:
			m.set_shader_parameter("karakter_sayisi", count)
			m.set_shader_parameter("karakterler", front)
			m.set_shader_parameter("karakter_alt", below)
	if not _brush_materials.is_empty():
		_update_brush_alpha(_last_chars)
	if _creatures_on:
		_creature_frame += 1
		if _creature_frame % CREATURE_UPDATE_FRAMES == 1:
			update_creatures()


func _update_brush_alpha(chars: Array[Vector4]) -> void:
	var vals: Array[float] = []
	var tree: SceneTree = get_tree()
	for c: Vector4 in chars:
		vals.append(HideBrushVisualScript.INSIDE_FOLIAGE_ALPHA + 1.0 if HideBrushScript.contains(tree, Vector2(c.x, c.y)) else 2.0)
	if vals == _last_brush_orter:
		return
	_last_brush_orter = vals.duplicate()
	while vals.size() < MAX_CHARACTERS:
		vals.append(0.0)
	for m in _brush_materials:
		m.set_shader_parameter("karakter_orter", vals)


func _build_coarse() -> void:
	_cover_ready = true
	_cover_src.clear()
	_cover.clear()
	_coarse.clear()
	_near.clear()
	for fi in range(fronts.size()):
		var f: Dictionary = fronts[fi]
		if f["mode"] == "bridge":
			continue
		var cover: bool = f["mode"] != "brush"
		var layer: TileMapLayer = f["layer"]
		var ofset: Vector2 = _cell_origin(layer)
		var bases: Dictionary = f["bases"]
		for cell: Vector2i in bases:
			var x0: float = ofset.x + float(cell.x) * CELL
			var y0: float = ofset.y + float(cell.y) * CELL
			var base: float = float(bases[cell])
			for cx in range(floori(x0 / COARSE), floori((x0 + CELL - 1.0) / COARSE) + 1):
				for cy in range(floori(y0 / COARSE), floori((y0 + CELL - 1.0) / COARSE) + 1):
					var key := Vector2i(cx, cy)
					if base > float(_coarse.get(key, -1.0e9)):
						_coarse[key] = base
					if cover:
						if not _cover_src.has(key):
							_cover_src[key] = []
						(_cover_src[key] as Array).append(Vector3i(cell.x, cell.y, fi))
	for key: Vector2i in _coarse:
		for dx in range(-NEAR_CELLS, NEAR_CELLS + 1):
			for dy in range(-NEAR_CELLS, NEAR_CELLS + 1):
				_near[key + Vector2i(dx, dy)] = true


func max_base_in(x0: float, y0: float, x1: float, y1: float) -> float:
	var best: float = -1.0e9
	for cx in range(floori(x0 / COARSE), floori(x1 / COARSE) + 1):
		for cy in range(floori(y0 / COARSE), floori(y1 / COARSE) + 1):
			var v: float = float(_coarse.get(Vector2i(cx, cy), -1.0e9))
			if v > best:
				best = v
	return best


func front_cover_points(points: PackedVector2Array, rect: Rect2, feet_y: float, hit: PackedByteArray) -> PackedByteArray:
	if not _cover_ready:
		_build_coarse()
	if _cover_src.is_empty():
		return hit
	for cx in range(floori(rect.position.x / COARSE), floori(rect.end.x / COARSE) + 1):
		for cy in range(floori(rect.position.y / COARSE), floori(rect.end.y / COARSE) + 1):
			var key := Vector2i(cx, cy)
			if not _cover_src.has(key):
				continue
			if not _cover.has(key):
				_cover[key] = _cover_entries(key)
			for e: Array in _cover[key]:
				if float(e[0]) <= feet_y + 0.5 or not rect.intersects(e[1]):
					continue
				var tile: Rect2 = e[1]
				var mask: PackedByteArray = e[2]
				for i in range(points.size()):
					if hit[i] == 0 and tile.has_point(points[i]):
						var l: Vector2 = points[i] - tile.position
						hit[i] = mask[int(l.y) * int(CELL) + int(l.x)]
	return hit


func _cover_entries(key: Vector2i) -> Array:
	var out: Array = []
	for v: Vector3i in _cover_src[key]:
		var f: Dictionary = fronts[v.z]
		var layer: TileMapLayer = f["layer"]
		var cell := Vector2i(v.x, v.y)
		var base: Variant = (f["bases"] as Dictionary).get(cell)
		if base == null or not is_instance_valid(layer) or layer.tile_set == null:
			continue
		var px: Array[Vector2i] = opaque_pixels(layer, cell, 0, int(CELL) - 1)
		if px.is_empty():
			continue
		var mask := PackedByteArray()
		mask.resize(int(CELL) * int(CELL))
		for q: Vector2i in px:
			mask[q.y * int(CELL) + q.x] = 1
		out.append([float(base), Rect2(_cell_origin(layer) + Vector2(cell) * CELL, Vector2(CELL, CELL)), mask])
	return out


func _view_circle() -> Vector3:
	var cam: Camera2D = get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam != null:
		var size: Vector2 = get_viewport().get_visible_rect().size / cam.zoom
		var c: Vector2 = cam.get_screen_center_position()
		return Vector3(c.x, c.y, size.length() * 0.5 + CREATURE_VIEW_PAD)
	if not _last_chars.is_empty():
		return Vector3(_last_chars[0].x, _last_chars[0].y, 900.0)
	return Vector3(0.0, 0.0, -1.0)


func _foot_y(n: Node2D) -> float:
	if _main != null and is_instance_valid(_main) and _main.has_method("_creature_foot_y"):
		return float(_main.call("_creature_foot_y", n))
	return n.global_position.y


func update_creatures() -> void:
	var entries: Array[Vector4] = []
	var view: Vector3 = _view_circle()
	if view.z > 0.0:
		var center := Vector2(view.x, view.y)
		var found: Array = []
		var seen: Dictionary = {}
		var cand: Array = EnemyQueryScript.candidates(get_tree(), center, view.z)
		for group_name in ["player_ally", "pvp_rivals", "player_allies", "ysort_pets", "depth_props"]:
			cand = cand + get_tree().get_nodes_in_group(group_name)
		var half: Vector2 = Vector2(view.z, view.z)
		var cam: Camera2D = get_viewport().get_camera_2d()
		if cam != null:
			half = get_viewport().get_visible_rect().size / cam.zoom * 0.5 + Vector2(CREATURE_VIEW_PAD, CREATURE_VIEW_PAD)
		for n in cand:
			var n2 := n as Node2D
			if n2 == null or not is_instance_valid(n2) or not n2.visible:
				continue
			var pos: Vector2 = n2.global_position
			var d: Vector2 = pos - center
			if absf(d.x) > half.x or absf(d.y) > half.y:
				continue
			if not _near.has(Vector2i(floori(pos.x / COARSE), floori(pos.y / COARSE))):
				continue
			if seen.has(n2) or n2.get("is_dead") == true:
				continue
			seen[n2] = true
			var body: Vector2 = creature_body(n2)
			var foot: float = _foot_y(n2)
			if max_base_in(pos.x - body.x, foot - body.y, pos.x + body.x, foot) > foot - FRONT_SLACK:
				found.append([d.length_squared(), Vector4(pos.x, foot, body.x, body.y)])
		if found.size() > MAX_CREATURES:
			found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			found.resize(MAX_CREATURES)
		for item: Array in found:
			entries.append(item[1])
	if entries == _creature_entries:
		return
	_creature_entries = entries.duplicate()
	var count: int = entries.size()
	while entries.size() < MAX_CREATURES:
		entries.append(Vector4.ZERO)
	for m in _front_materials:
		m.set_shader_parameter("yaratik_sayisi", count)
		m.set_shader_parameter("yaratiklar", entries)


func creature_body(n: Node2D) -> Vector2:
	if n.has_meta("_depth_body"):
		return n.get_meta("_depth_body")
	var vis: Node2D = null
	for child_name in ["Sprite2D", "AnimatedSprite2D"]:
		var c: Node = n.get_node_or_null(child_name)
		if c is Sprite2D or c is AnimatedSprite2D:
			vis = c as Node2D
			break
	var body: Vector2 = BODY_FALLBACK
	if vis != null:
		var used: Vector2 = _used_size(vis)
		if used.x > 0.0 and used.y > 0.0:
			var sc: Vector2 = vis.global_scale.abs()
			body = Vector2(maxf(used.x * 0.5 * sc.x * BODY_MARGIN, 10.0), maxf(used.y * sc.y * BODY_MARGIN, 16.0))
	n.set_meta("_depth_body", body)
	return body


func _used_size(vis: Node2D) -> Vector2:
	var tex: Texture2D = null
	var frame_size := Vector2.ZERO
	var key := ""
	if vis is Sprite2D:
		var s := vis as Sprite2D
		tex = s.texture
		if tex != null:
			frame_size = tex.get_size() / Vector2(maxi(s.hframes, 1), maxi(s.vframes, 1))
			key = "%d|%d|%d" % [tex.get_rid().get_id(), s.hframes, s.vframes]
	elif vis is AnimatedSprite2D:
		var a := vis as AnimatedSprite2D
		if a.sprite_frames != null and a.sprite_frames.has_animation(a.animation) and a.sprite_frames.get_frame_count(a.animation) > 0:
			tex = a.sprite_frames.get_frame_texture(a.animation, 0)
			if tex != null:
				frame_size = tex.get_size()
				key = "%d|a|%s" % [tex.get_rid().get_id(), str((tex as AtlasTexture).region) if tex is AtlasTexture else ""]
	if tex == null or frame_size.x <= 0.0 or frame_size.y <= 0.0:
		return Vector2.ZERO
	if _body_cache.has(key):
		return _body_cache[key]
	var size := Vector2.ZERO
	var img: Image = _image_of(tex)
	if img != null:
		var fr := Rect2i(Vector2i.ZERO, Vector2i(frame_size)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var used: Rect2i = img.get_region(fr).get_used_rect()
		size = Vector2(used.size)
	_body_cache[key] = size
	return size
