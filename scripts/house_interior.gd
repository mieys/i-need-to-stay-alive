extends Node2D
class_name HouseInterior
const Loc := preload("res://scripts/localization.gd")


const EV_YERLESIMI := "c"
const EV_YERLESIMI_B := EV_YERLESIMI == "b"
const EV_YERLESIMI_C := EV_YERLESIMI == "c"
const InteriorScene: PackedScene = preload("res://scenes/ev_ici_baked_c.tscn") if EV_YERLESIMI_C else (preload("res://scenes/ev_ici_baked_b.tscn") if EV_YERLESIMI_B else preload("res://scenes/ev_ici_baked.tscn"))
const LAYOUT_D := {
	"scene": "res://scenes/ev_ici_baked_d.tscn",
	"room_max": Vector2(528.0, 288.0),
	"spawn": Vector2(392.0, 244.0),
	"exit": Vector2(392.0, 280.0),
}
const LAYOUT_E := {
	"scene": "res://scenes/ev_ici_baked_e.tscn",
	"room_max": Vector2(352.0, 304.0),
	"spawn": Vector2(224.0, 260.0),
	"exit": Vector2(224.0, 296.0),
}
const LAYOUT_F := {
	"scene": "res://scenes/ev_ici_baked_f.tscn",
	"room_max": Vector2(400.0, 320.0),
	"spawn": Vector2(272.0, 276.0),
	"exit": Vector2(272.0, 312.0),
}
const LAYOUTS := {"d": LAYOUT_D, "e": LAYOUT_E, "f": LAYOUT_F}
const INTRO_SPOTS_F: Array = [
	["seat", 0], [Vector2(168.0, 240.0), "up"], ["seat", 1], [Vector2(232.0, 232.0), "up"],
	[Vector2(88.0, 152.0), "up"], [Vector2(296.0, 152.0), "left"], [Vector2(72.0, 232.0), "up"], [Vector2(312.0, 248.0), "left"],
]
const INTRO_SPOTS_E: Array = [
	["seat", 0], [Vector2(240.0, 200.0), "up"], ["seat", 1], [Vector2(296.0, 136.0), "up"],
	[Vector2(120.0, 136.0), "left"], [Vector2(40.0, 152.0), "right"], [Vector2(104.0, 248.0), "left"], [Vector2(312.0, 184.0), "up"],
]
const INTRO_SPOTS_D: Array = [
	["seat", 0], [Vector2(392.0, 216.0), "up"], ["seat", 1], [Vector2(360.0, 248.0), "left"],
	["seat", 2], [Vector2(140.0, 150.0), "left"], [Vector2(200.0, 150.0), "left"], [Vector2(232.0, 250.0), "left"],
]
var layout_id: String = EV_YERLESIMI
var _lay_room_max: Vector2 = Vector2(560.0, 288.0) if EV_YERLESIMI_C else Vector2(624.0, 336.0)
var _lay_spawn: Vector2 = Vector2(360.0, 244.0) if EV_YERLESIMI_C else Vector2(408.0, 292.0)
var _lay_exit: Vector2 = Vector2(360.0, 280.0) if EV_YERLESIMI_C else Vector2(408.0, 328.0)


static func layout_for_current_map() -> String:
	var lay: String = str(preload("res://scripts/map_profiles.gd").current().get("ev_ici", EV_YERLESIMI))
	return lay if LAYOUTS.has(lay) else EV_YERLESIMI


func _apply_layout() -> void:
	layout_id = layout_for_current_map()
	if LAYOUTS.has(layout_id):
		_lay_room_max = LAYOUTS[layout_id]["room_max"]
		_lay_spawn = LAYOUTS[layout_id]["spawn"]
		_lay_exit = LAYOUTS[layout_id]["exit"]


func interior_spawn_pos() -> Vector2:
	return _lay_spawn

const INTERIOR_OFFSET := Vector2(20000.0, 0.0)

const ROOM_MIN := Vector2(16.0, 48.0)
const ROOM_MAX := Vector2(560.0, 288.0) if EV_YERLESIMI_C else Vector2(624.0, 336.0)
const WALL_THICKNESS := 16.0

const VIGNETTE_MIN := Vector2(0.0, 32.0)
const VIGNETTE_MAX := Vector2(576.0, 288.0) if EV_YERLESIMI_C else Vector2(640.0, 336.0)
const VIGNETTE_SIZE := 3000.0

const INTERIOR_SPAWN_POS := Vector2(360.0, 244.0) if EV_YERLESIMI_C else Vector2(408.0, 292.0)
const INTERIOR_DOOR_LAYER := "Kapı"
const FALLBACK_INTERIOR_EXIT_POS := Vector2(360.0, 280.0) if EV_YERLESIMI_C else Vector2(408.0, 328.0)
const FALLBACK_INTERIOR_EXIT_RADIUS := 50.0

const INTERIOR_NO_COLLISION_LAYERS: Array[String] = ["Kapı", "Eşya alt", "zemin", "İç oda giriş", "Oda kapıları"]
const COLLISION_MIN_COVER := 0.2
const ROOM_DOOR_LAYER := "Oda kapıları"
const ROOM_DOOR_OPEN_RADIUS := 30.0
const ROOM_DOOR_FRAME_TIME := 0.07
const ROOM_DOOR_FRAMES := 4
const WINDOW_TEX_NAME := "Pencere.png"
const WINDOW_DAY_BELOW := 0.5
const BabaanneNpcScript := preload("res://scripts/babaanne_npc.gd")
const BacaDumaniScript := preload("res://scripts/baca_dumani.gd")
const CozyEvLightScript := preload("res://scripts/cozy_ev_light.gd")
const AtmosphereMath := preload("res://scripts/atmosphere_math.gd")
const INTERIOR_COLLISION_LAYER := 8

const FALLBACK_EXTERIOR_ENTRANCE_POS := Vector2(1942.0, 1357.0)
const EXTERIOR_ENTRANCE_RADIUS := 55.0

const FALLBACK_EXTERIOR_SAFE_RETURN_POS := Vector2(1926.0, 1389.0)

const HOUSE_LAYER_PATH := "../Harita/ev/Ev"
const HOUSE_DOOR_LAYER_PATH := "../Harita/ev/ev kapı"
const BLOCKING_LAYER_PATHS: Array[String] = [
	"../Harita/ev/Ev",
	"../Harita/Su/Su",
	"../Harita/Orman parçaları/Orman parçaları",
]

var _exterior_entrance_pos: Vector2 = FALLBACK_EXTERIOR_ENTRANCE_POS
var _exterior_safe_return_pos: Vector2 = FALLBACK_EXTERIOR_SAFE_RETURN_POS
var _door_x_min: float = FALLBACK_EXTERIOR_ENTRANCE_POS.x - 8.0
var _door_x_max: float = FALLBACK_EXTERIOR_ENTRANCE_POS.x + 8.0
var exterior_house_rect: Rect2 = Rect2()

var _player: CharacterBody2D = null
var _interior_instance: Node2D = null
var _entrance_area: Area2D = null
var _exit_area: Area2D = null
var _prompt_label: Label = null
var _prompt_layer: CanvasLayer = null

var _near_entrance: bool = false

var _wind_layer: CanvasLayer = null
var _ambient_player: AudioStreamPlayer = null


func _find_outdoor_atmosphere() -> void:
	if not is_inside_tree():
		return
	var root: Node = get_tree().current_scene
	if root == null:
		return
	if _wind_layer == null or not is_instance_valid(_wind_layer):
		var map_node: Node = root.get_node_or_null("Harita")
		if map_node:
			_wind_layer = map_node.get_node_or_null("CanvasLayer") as CanvasLayer
	if _ambient_player == null or not is_instance_valid(_ambient_player):
		_ambient_player = root.get_node_or_null("WindBreezeAmbient") as AudioStreamPlayer


func _set_outdoor_atmosphere_enabled(enabled: bool) -> void:
	_find_outdoor_atmosphere()
	if _wind_layer and is_instance_valid(_wind_layer):
		_wind_layer.visible = enabled
	if _ambient_player and is_instance_valid(_ambient_player):
		if enabled:
			_ambient_player.stream_paused = false
			if not _ambient_player.playing:
				_ambient_player.play()
		else:
			_ambient_player.stream_paused = true

var _exterior_return_pos: Vector2 = Vector2.ZERO

const FADE_DURATION := 0.22
var _fade_layer: CanvasLayer = null
var _fade_overlay: ColorRect = null
var _transitioning: bool = false


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	_apply_layout()
	_locate_exterior_house()
	BacaDumaniScript.attach_to_map(get_node_or_null("../Harita"))
	_spawn_interior()
	_setup_room_doors()
	_setup_windows()
	_setup_lighting()
	_spawn_babaanne()
	_setup_depth()
	_setup_siege()
	_create_entrance_trigger()
	_create_exit_trigger()
	_create_prompt_ui()

	if is_instance_valid(_player):
		_do_enter_house()
		_exterior_return_pos = _exterior_safe_return_pos
		if _intro_wanted():
			_intro.begin()
			place_player_for_intro()


func _locate_exterior_house() -> void:
	_exterior_entrance_pos = FALLBACK_EXTERIOR_ENTRANCE_POS
	_exterior_safe_return_pos = FALLBACK_EXTERIOR_SAFE_RETURN_POS
	_door_x_min = FALLBACK_EXTERIOR_ENTRANCE_POS.x - 8.0
	_door_x_max = FALLBACK_EXTERIOR_ENTRANCE_POS.x + 8.0
	var house_layer: TileMapLayer = get_node_or_null(HOUSE_LAYER_PATH) as TileMapLayer
	if house_layer == null:
		return
	var rect: Rect2i = _largest_cluster_rect(house_layer)
	if rect.size == Vector2i.ZERO:
		return
	var door_cell := Vector2i(rect.position.x + rect.size.x / 2, rect.end.y - 1)
	var door_layer: TileMapLayer = get_node_or_null(HOUSE_DOOR_LAYER_PATH) as TileMapLayer
	var door_cols: Array = [door_cell.x]
	if door_layer != null:
		var cols: Dictionary = {}
		for c: Vector2i in door_layer.get_used_cells():
			if rect.has_point(c):
				cols[c.x] = true
		if not cols.is_empty() and not cols.has(door_cell.x):
			var xs: Array = cols.keys()
			xs.sort()
			door_cell.x = int(xs[(xs.size() - 1) / 2])
		if not cols.is_empty():
			door_cols = cols.keys()
			door_cols.sort()
	_exterior_entrance_pos = house_layer.to_global(house_layer.map_to_local(door_cell))
	var tile_half_x: float = float(house_layer.tile_set.tile_size.x) * 0.5
	_door_x_min = house_layer.to_global(house_layer.map_to_local(Vector2i(int(door_cols[0]), door_cell.y)) - Vector2(tile_half_x, 0.0)).x
	_door_x_max = house_layer.to_global(house_layer.map_to_local(Vector2i(int(door_cols[-1]), door_cell.y)) + Vector2(tile_half_x, 0.0)).x
	var half: Vector2 = Vector2(house_layer.tile_set.tile_size) * 0.5
	var tl: Vector2 = house_layer.to_global(house_layer.map_to_local(rect.position) - half)
	var br: Vector2 = house_layer.to_global(house_layer.map_to_local(rect.end - Vector2i.ONE) + half)
	exterior_house_rect = Rect2(tl, br - tl)
	_exterior_safe_return_pos = _exterior_entrance_pos + Vector2(-16.0, 32.0)
	var blockers: Array[TileMapLayer] = []
	for path: String in BLOCKING_LAYER_PATHS:
		var layer: TileMapLayer = get_node_or_null(path) as TileMapLayer
		if layer != null:
			blockers.append(layer)
	for dy: int in range(2, 7):
		for dx: int in [-1, 0, 1, -2, 2]:
			var world: Vector2 = house_layer.to_global(house_layer.map_to_local(door_cell + Vector2i(dx, dy)))
			if _cell_is_free(blockers, world):
				_exterior_safe_return_pos = world
				return


func _cell_is_free(layers: Array[TileMapLayer], world: Vector2) -> bool:
	for layer: TileMapLayer in layers:
		if layer.get_cell_source_id(layer.local_to_map(layer.to_local(world))) != -1:
			return false
	return true


static func _largest_cluster_rect(layer: TileMapLayer) -> Rect2i:
	var remaining: Dictionary = {}
	var used: Array[Vector2i] = layer.get_used_cells()
	for cell: Vector2i in used:
		remaining[cell] = true
	var best_size: int = 0
	var best_rect := Rect2i()
	for start: Vector2i in used:
		if not remaining.has(start):
			continue
		remaining.erase(start)
		var stack: Array[Vector2i] = [start]
		var count: int = 0
		var min_cell: Vector2i = start
		var max_cell: Vector2i = start
		while not stack.is_empty():
			var cell: Vector2i = stack.pop_back()
			count += 1
			min_cell = Vector2i(mini(min_cell.x, cell.x), mini(min_cell.y, cell.y))
			max_cell = Vector2i(maxi(max_cell.x, cell.x), maxi(max_cell.y, cell.y))
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var neighbor := Vector2i(cell.x + dx, cell.y + dy)
					if remaining.has(neighbor):
						remaining.erase(neighbor)
						stack.append(neighbor)
		if count > best_size:
			best_size = count
			best_rect = Rect2i(min_cell, max_cell - min_cell + Vector2i.ONE)
	return best_rect


func _spawn_interior() -> void:
	_interior_instance = ((load(LAYOUTS[layout_id]["scene"]) as PackedScene) if LAYOUTS.has(layout_id) else InteriorScene).instantiate()
	_interior_instance.position = INTERIOR_OFFSET
	_interior_instance.visible = false
	add_child(_interior_instance)

	var walls := StaticBody2D.new()
	walls.name = "InteriorBounds"
	walls.collision_layer = INTERIOR_COLLISION_LAYER
	walls.collision_mask = 0
	walls.position = INTERIOR_OFFSET
	add_child(walls)
	var size: Vector2 = _lay_room_max - ROOM_MIN
	var center: Vector2 = (ROOM_MIN + _lay_room_max) * 0.5
	_add_wall_segment(walls, Vector2(center.x, ROOM_MIN.y - WALL_THICKNESS * 0.5), Vector2(size.x + WALL_THICKNESS * 2.0, WALL_THICKNESS))
	_add_wall_segment(walls, Vector2(center.x, _lay_room_max.y + WALL_THICKNESS * 0.5), Vector2(size.x + WALL_THICKNESS * 2.0, WALL_THICKNESS))
	_add_wall_segment(walls, Vector2(ROOM_MIN.x - WALL_THICKNESS * 0.5, center.y), Vector2(WALL_THICKNESS, size.y + WALL_THICKNESS * 2.0))
	_add_wall_segment(walls, Vector2(_lay_room_max.x + WALL_THICKNESS * 0.5, center.y), Vector2(WALL_THICKNESS, size.y + WALL_THICKNESS * 2.0))

	_add_interior_collisions()
	_add_black_backdrop()


func _add_black_backdrop() -> void:
	var rect := ColorRect.new()
	rect.name = "IndoorBackdrop"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.0, 0.0, 0.0, 1.0)
	rect.position = Vector2(-VIGNETTE_SIZE, -VIGNETTE_SIZE)
	rect.size = Vector2(VIGNETTE_SIZE * 2.0, VIGNETTE_SIZE * 2.0)

	_interior_instance.add_child(rect)
	_interior_instance.move_child(rect, 0)


func _add_wall_segment(parent: StaticBody2D, center: Vector2, size: Vector2) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = center
	parent.add_child(shape)


func _create_entrance_trigger() -> void:
	_entrance_area = Area2D.new()
	_entrance_area.name = "HouseEntranceTrigger"
	_entrance_area.collision_layer = 0
	_entrance_area.collision_mask = 2
	_entrance_area.position = _exterior_entrance_pos
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = EXTERIOR_ENTRANCE_RADIUS
	shape.shape = circle
	_entrance_area.add_child(shape)
	add_child(_entrance_area)
	_entrance_area.body_entered.connect(_on_entrance_body_entered)
	_entrance_area.body_exited.connect(_on_entrance_body_exited)


func _add_interior_collisions() -> void:
	var rects: Array[Rect2] = collision_rects()
	if rects.is_empty():
		return
	var body := StaticBody2D.new()
	body.name = "InteriorCollision"
	body.collision_layer = INTERIOR_COLLISION_LAYER
	body.collision_mask = 0
	body.position = INTERIOR_OFFSET
	add_child(body)
	for r: Rect2 in rects:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = r.size
		shape.shape = box
		shape.position = r.position + r.size * 0.5
		body.add_child(shape)


const FOOT_LAYERS: Array[String] = ["Duvarlar", "ekstra", "ekstra 2"]
const FULL_LAYERS: Array[String] = ["Duvar yüzü"]
const DEPTH_LAYERS: Array = ["Duvarlar", "Duvar süsü", "ekstra", "ekstra 2", "Eşya üst", "Eşya üst 2"]
const FOOT_DEPTH_MIN := 8.0
const FOOT_DEPTH_MAX := 40.0
const FOOT_DEPTH_RATIO := 0.6
const FOOT_LIFT := 4.0
const TALL_WALL := 72.0
const INDOOR_FOOT_RADIUS := 4.0
const OPAQUE_A := 0.5
const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")

var _cover_cache: Dictionary = {}
var _source_images: Dictionary = {}
var _collision_rects_cache: Array[Rect2] = []
var _collision_rects_built: bool = false


func collision_rects() -> Array[Rect2]:
	if _collision_rects_built:
		return _collision_rects_cache
	_collision_rects_built = true
	var out: Array[Rect2] = []
	for layer_name: String in FULL_LAYERS:
		var layer := _interior_instance.get_node_or_null(layer_name) as TileMapLayer
		if layer == null or layer.tile_set == null:
			continue
		for cell: Vector2i in layer.get_used_cells():
			var sid: int = layer.get_cell_source_id(cell)
			var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
			if src == null or _tile_cover(src, sid, layer.get_cell_atlas_coords(cell)) >= COLLISION_MIN_COVER:
				out.append(Rect2(layer.position + Vector2(cell) * 16.0, Vector2(16.0, 16.0)))
	for layer_name: String in FOOT_LAYERS:
		var layer := _interior_instance.get_node_or_null(layer_name) as TileMapLayer
		if layer == null or layer.tile_set == null:
			continue
		for group: Array in _object_groups(layer, layer_name == "Duvarlar"):
			for r: Rect2 in _footprints(layer, group, layer_name == "Duvarlar"):
				if r.size.x > 0.0 and r.size.y > 0.0:
					out.append(r)
	_collision_rects_cache = out
	return out


func _object_groups(layer: TileMapLayer, wall: bool = false) -> Array:
	var info: Dictionary = {}
	for cell: Vector2i in layer.get_used_cells():
		var td: TileData = layer.get_cell_tile_data(cell)
		info[cell] = [layer.get_cell_source_id(cell), layer.get_cell_atlas_coords(cell), td != null and td.flip_h]
	var parent: Dictionary = {}
	for cell in info:
		parent[cell] = cell
	for cell: Vector2i in info:
		var a: Array = info[cell]
		var right: Vector2i = cell + Vector2i(1, 0)
		if info.has(right):
			var b: Array = info[right]
			if b[0] == a[0] and b[2] == a[2] and b[1] == a[1] + (Vector2i(-1, 0) if a[2] else Vector2i(1, 0)):
				_uf_union(parent, cell, right)
		var down: Vector2i = cell + Vector2i(0, 1)
		if info.has(down):
			var c: Array = info[down]
			if wall or (c[0] == a[0] and c[2] == a[2] and c[1] == a[1] + Vector2i(0, 1)):
				_uf_union(parent, cell, down)
	var groups: Dictionary = {}
	for cell: Vector2i in info:
		var root: Vector2i = _uf_find(parent, cell)
		if not groups.has(root):
			groups[root] = []
		groups[root].append(cell)
	return groups.values()


static func _uf_find(parent: Dictionary, c: Vector2i) -> Vector2i:
	while parent[c] != c:
		parent[c] = parent[parent[c]]
		c = parent[c]
	return c


static func _uf_union(parent: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var ra: Vector2i = _uf_find(parent, a)
	var rb: Vector2i = _uf_find(parent, b)
	if ra != rb:
		parent[rb] = ra


func _footprints(layer: TileMapLayer, group: Array, wall: bool) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var rows: Dictionary = {}
	for cell: Vector2i in group:
		_scan_cell(layer, cell, rows)
	if rows.is_empty():
		return out
	var ys: Array = rows.keys()
	ys.sort()
	var top: float = float(ys[0])
	var base: float = float(ys[ys.size() - 1]) + 1.0
	var h: float = base - top
	if wall and h > TALL_WALL:
		var cells: Array = group.duplicate()
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		for cell: Vector2i in cells:
			var one: Dictionary = {}
			_scan_cell(layer, cell, one)
			if one.is_empty():
				continue
			var x0: float = INF
			var x1: float = -INF
			var y0: float = INF
			var y1: float = -INF
			for y in one:
				var sp: Vector2 = one[y]
				x0 = minf(x0, sp.x)
				x1 = maxf(x1, sp.y)
				y0 = minf(y0, float(y))
				y1 = maxf(y1, float(y) + 1.0)
			var r := Rect2(x0, y0, x1 - x0, y1 - y0)
			if not out.is_empty() and is_equal_approx(out[-1].position.x, r.position.x) and is_equal_approx(out[-1].end.x, r.end.x) 					and absf(out[-1].end.y - r.position.y) <= 1.0:
				out[-1] = out[-1].merge(r)
			else:
				out.append(r)
		if not out.is_empty():
			var last: Rect2 = out[-1]
			last.size.y = maxf(3.0, last.size.y - FOOT_LIFT)
			out[-1] = last
		return out
	out.append(_band_rect(rows, ys, base, h))
	return out


func _band_rect(rows: Dictionary, ys: Array, base: float, h: float) -> Rect2:
	var band_top: float = base - clampf((h - 16.0) * FOOT_DEPTH_RATIO, FOOT_DEPTH_MIN, FOOT_DEPTH_MAX)
	var band_bottom: float = base - FOOT_LIFT
	if band_bottom - band_top < 3.0:
		band_top = band_bottom - 3.0
	var x0: float = INF
	var x1: float = -INF
	for y in ys:
		if float(y) >= band_top and float(y) < base:
			var span: Vector2 = rows[y]
			x0 = minf(x0, span.x)
			x1 = maxf(x1, span.y)
	if not is_finite(x0):
		return Rect2()
	return Rect2(x0, band_top, x1 - x0, band_bottom - band_top)


func _scan_cell(layer: TileMapLayer, cell: Vector2i, rows: Dictionary) -> void:
	var sid: int = layer.get_cell_source_id(cell)
	var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
	if src == null or src.texture == null:
		return
	var atlas: Vector2i = layer.get_cell_atlas_coords(cell)
	if not src.has_tile(atlas):
		return
	if not _source_images.has(sid):
		var im: Image = src.texture.get_image()
		if im != null and im.is_compressed():
			im.decompress()
		_source_images[sid] = im
	var img: Image = _source_images[sid]
	if img == null:
		return
	var td: TileData = layer.get_cell_tile_data(cell)
	var flip_h: bool = td != null and td.flip_h
	var region: Rect2i = src.get_tile_texture_region(atlas)
	var ox: float = layer.position.x + float(cell.x) * 16.0
	var oy: float = layer.position.y + float(cell.y + 1) * 16.0 - float(region.size.y)
	for y in region.size.y:
		var lo: int = -1
		var hi: int = -1
		for x in region.size.x:
			var ax: int = region.size.x - 1 - x if flip_h else x
			if img.get_pixel(region.position.x + ax, region.position.y + y).a > OPAQUE_A:
				if lo < 0:
					lo = x
				hi = x
		if lo < 0:
			continue
		var wy: int = int(oy) + y
		var span := Vector2(ox + lo, ox + hi + 1)
		if rows.has(wy):
			var old: Vector2 = rows[wy]
			span = Vector2(minf(old.x, span.x), maxf(old.y, span.y))
		rows[wy] = span


func _collision_cells() -> Dictionary:
	var cells: Dictionary = {}
	for r: Rect2 in collision_rects():
		for cy in range(floori(r.position.y / 16.0), floori((r.end.y - 0.001) / 16.0) + 1):
			for cx in range(floori(r.position.x / 16.0), floori((r.end.x - 0.001) / 16.0) + 1):
				var cell_rect := Rect2(Vector2(cx, cy) * 16.0, Vector2(16.0, 16.0))
				var inter: Rect2 = cell_rect.intersection(r)
				if inter.get_area() >= 64.0 or r.has_point(cell_rect.get_center()):
					cells[Vector2i(cx, cy)] = true
	return cells


var _saved_shape: Shape2D = null
var _saved_shape_pos: Vector2 = Vector2.ZERO


func _set_indoor_collider(on: bool) -> void:
	if not is_instance_valid(_player):
		return
	var cs := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null:
		return
	if on:
		if _saved_shape == null:
			_saved_shape = cs.shape
			_saved_shape_pos = cs.position
		var sy: float = absf(_player.global_scale.y) if absf(_player.global_scale.y) > 0.001 else 1.0
		var c := CircleShape2D.new()
		c.radius = INDOOR_FOOT_RADIUS / sy
		cs.shape = c
		cs.position = Vector2(0.0, (PLAYER_FEET_OFFSET - INDOOR_FOOT_RADIUS) / sy)
	elif _saved_shape != null:
		cs.shape = _saved_shape
		cs.position = _saved_shape_pos
		_saved_shape = null


func _setup_depth() -> void:
	DepthOccludersScript.new().setup_interior(_interior_instance, DEPTH_LAYERS, _door_frame_tile_sets())


func _door_frame_tile_sets() -> Dictionary:
	var out: Dictionary = {}
	var layer := _interior_instance.get_node_or_null(ROOM_DOOR_LAYER) as TileMapLayer
	if layer == null or layer.tile_set == null or _room_doors.is_empty():
		return out
	var ts: TileSet = layer.tile_set.duplicate(true)
	var done: Dictionary = {}
	for d: Dictionary in _room_doors:
		var sid: int = int(d["sid"])
		if done.has(sid):
			continue
		done[sid] = true
		var src := ts.get_source(sid) as TileSetAtlasSource
		if src == null or src.texture == null:
			continue
		var img: Image = src.texture.get_image()
		if img == null:
			continue
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		src.texture = ImageTexture.create_from_image(door_frame_image(img, ROOM_DOOR_FRAMES))
	if not done.is_empty():
		out[ROOM_DOOR_LAYER] = ts
	return out


static func door_frame_image(img: Image, frames: int) -> Image:
	var fw: int = 32
	var n: int = mini(frames, img.get_width() / fw)
	var out := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	if n <= 0:
		return out
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			var base: int = x % fw
			var same: bool = true
			for k in n:
				if img.get_pixel(k * fw + base, y) != c:
					same = false
					break
			if same:
				out.set_pixel(x, y, c)
	return out


func _tile_cover(src: TileSetAtlasSource, sid: int, atlas: Vector2i) -> float:
	var key := Vector3i(sid, atlas.x, atlas.y)
	if _cover_cache.has(key):
		return _cover_cache[key]
	var cover: float = 1.0
	if src.texture != null:
		if not _source_images.has(sid):
			var img: Image = src.texture.get_image()
			if img != null and img.is_compressed():
				img.decompress()
			_source_images[sid] = img
		var img2: Image = _source_images[sid]
		if img2 != null:
			var r: Rect2i = src.get_tile_texture_region(atlas)
			var opaque: int = 0
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if img2.get_pixel(x, y).a > 0.5:
						opaque += 1
			cover = float(opaque) / float(maxi(1, r.size.x * r.size.y))
	_cover_cache[key] = cover
	return cover


func walkable_cells() -> Dictionary:
	var floor_layer: TileMapLayer = _interior_instance.get_node_or_null("zemin") as TileMapLayer
	var out: Dictionary = {}
	if floor_layer == null:
		return out
	var blocked: Dictionary = _collision_cells()
	var exit_layer: TileMapLayer = _interior_instance.get_node_or_null(INTERIOR_DOOR_LAYER) as TileMapLayer
	if exit_layer != null:
		for c: Vector2i in exit_layer.get_used_cells():
			blocked[c] = true
	for c: Vector2i in floor_layer.get_used_cells():
		if not blocked.has(c):
			out[c] = true
	return out


static func _merge_cells_into_rects(cells: Dictionary) -> Array[Rect2i]:
	var rows: Dictionary = {}
	for cell: Vector2i in cells:
		if not rows.has(cell.y):
			rows[cell.y] = []
		rows[cell.y].append(cell.x)
	var ys: Array = rows.keys()
	ys.sort()
	var result: Array[Rect2i] = []
	var open_runs: Dictionary = {}
	var prev_y: int = 0
	for y: int in ys:
		var xs: Array = rows[y]
		xs.sort()
		var runs: Array[Vector2i] = []
		var start: int = xs[0]
		var last: int = xs[0]
		for i: int in range(1, xs.size()):
			if xs[i] == last + 1:
				last = xs[i]
			else:
				runs.append(Vector2i(start, last))
				start = xs[i]
				last = xs[i]
		runs.append(Vector2i(start, last))
		if not open_runs.is_empty() and y != prev_y + 1:
			for key: Vector2i in open_runs:
				var y0: int = open_runs[key]
				result.append(Rect2i(key.x, y0, key.y - key.x + 1, prev_y - y0 + 1))
			open_runs.clear()
		var next_open: Dictionary = {}
		for run: Vector2i in runs:
			if open_runs.has(run):
				next_open[run] = open_runs[run]
				open_runs.erase(run)
			else:
				next_open[run] = y
		for key: Vector2i in open_runs:
			var y0: int = open_runs[key]
			result.append(Rect2i(key.x, y0, key.y - key.x + 1, prev_y - y0 + 1))
		open_runs = next_open
		prev_y = y
	for key: Vector2i in open_runs:
		var y0: int = open_runs[key]
		result.append(Rect2i(key.x, y0, key.y - key.x + 1, prev_y - y0 + 1))
	return result


func _create_exit_trigger() -> void:
	_exit_area = Area2D.new()
	_exit_area.name = "HouseExitTrigger"
	_exit_area.collision_layer = 0
	_exit_area.collision_mask = 2
	_exit_area.position = INTERIOR_OFFSET
	var door_layer: TileMapLayer = _interior_instance.get_node_or_null(INTERIOR_DOOR_LAYER) as TileMapLayer
	var door_cells: Array[Vector2i] = []
	if door_layer != null:
		door_cells = door_layer.get_used_cells()
	if door_cells.is_empty():
		push_warning("HouseInterior: iç sahnede '%s' katmanı yok/boş - yedek çıkış alanı kullanılıyor" % INTERIOR_DOOR_LAYER)
		var fallback := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = FALLBACK_INTERIOR_EXIT_RADIUS
		fallback.shape = circle
		fallback.position = _lay_exit
		_exit_area.add_child(fallback)
	else:
		var tile_size := Vector2(door_layer.tile_set.tile_size) if door_layer.tile_set != null else Vector2(16.0, 16.0)
		for cell: Vector2i in door_cells:
			var shape := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = tile_size
			shape.shape = box
			shape.position = door_layer.position + door_layer.map_to_local(cell)
			_exit_area.add_child(shape)
	add_child(_exit_area)
	_exit_area.body_entered.connect(_on_exit_body_entered)


const UiHideScript := preload("res://scripts/ui_hide.gd")


func _create_prompt_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HouseInteriorPromptLayer"
	layer.layer = 50
	UiHideScript.mark_layer(layer)
	add_child(layer)
	_prompt_layer = layer
	get_tree().process_frame.connect(_sync_prompt_cover)
	_prompt_label = Label.new()
	_prompt_label.name = "InteractPrompt"
	_prompt_label.add_theme_font_size_override("font_size", 24)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_left = -180.0
	_prompt_label.offset_right = 180.0
	_prompt_label.offset_top = -262.0
	_prompt_label.offset_bottom = -222.0
	_prompt_label.visible = false
	layer.add_child(_prompt_label)


func _sync_prompt_cover() -> void:
	if not is_instance_valid(_prompt_layer) or not is_inside_tree():
		return
	_prompt_layer.visible = not (get_tree().paused or GameManager.is_any_blocking_panel_open())


func _on_entrance_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_near_entrance = true


func _on_entrance_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_near_entrance = false


func _on_exit_body_entered(body: Node) -> void:
	if not body.is_in_group("player") or _transitioning:
		return
	if not bool(body.get("is_indoors")):
		return
	_exit_house()


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if not is_instance_valid(_player):
			return
	if _transitioning:
		return
	_sync_spectate_view()

	var indoors: bool = bool(_player.get("is_indoors"))
	if indoors and (_wind_layer == null or _ambient_player == null):
		_set_outdoor_atmosphere_enabled(false)
	var f_just_pressed: bool = Input.is_action_just_pressed("interact") and not bool(_player.get("is_chat_typing"))

	_process_room_doors(_delta)
	_process_windows(_delta)
	_process_seat_release()
	if not indoors and _near_entrance and _player.get("is_dead") != true and _siege != null and _siege.collapsed:
		_prompt_label.text = Loc.t("Ev yıkıldı - onarılıyor %%%d (savaştıkça)") % int(round(_siege.ratio() / HouseSiege.REOPEN_RATIO * 100.0))
		_prompt_label.remove_from_group(&"interact_prompt")
		_prompt_label.visible = true
	elif not indoors and _near_entrance and _player.get("is_dead") != true:
		_prompt_label.visible = false
		_prompt_label.remove_from_group(&"interact_prompt")
		var walking_in: bool = not bool(_player.get("is_chat_typing")) and Time.get_ticks_msec() >= _auto_enter_block_until_msec \
			and _walking_into_door(_player.global_position + Vector2(0.0, PLAYER_FEET_OFFSET), Input.get_vector("move_left", "move_right", "move_up", "move_down"))
		if walking_in:
			_enter_house()
	elif indoors and _player.get("is_dead") != true and is_instance_valid(_babaanne) and _babaanne.can_talk(_player):
		_prompt_label.text = Loc.t("Babaanneyle konuşmak için %s") % GameManager.get_action_hint_label("interact")
		_prompt_label.add_to_group(&"interact_prompt")
		_prompt_label.visible = true
		if f_just_pressed:
			_babaanne.talk(_player)
	else:
		_prompt_label.visible = false


const VIEW_RADIUS := 3000.0
var _spectate_view: bool = false
var _spectate_view_in: bool = false


static func in_interior(world: Vector2) -> bool:
	return world.distance_to(INTERIOR_OFFSET + (ROOM_MIN + ROOM_MAX) * 0.5) < VIEW_RADIUS


func _sync_spectate_view() -> void:
	if _interior_instance == null:
		return
	var spectating: bool = _player.get("is_dead") == true or _player.get("is_downed") == true
	if not spectating:
		if _spectate_view:
			_spectate_view = false
			_apply_view(bool(_player.get("is_indoors")) and in_interior(_player.global_position))
		return
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return
	var view_in: bool = in_interior(cam.global_position)
	if _spectate_view and view_in == _spectate_view_in:
		return
	_spectate_view = true
	_spectate_view_in = view_in
	_apply_view(view_in)


func _apply_view(inside: bool) -> void:
	_interior_instance.visible = inside
	_set_outdoor_atmosphere_enabled(not inside)


func _enter_house() -> void:
	_near_entrance = false
	_transitioning = true
	await _fade_transition(_do_enter_house)
	_transitioning = false


var _auto_enter_block_until_msec: int = 0
const AUTO_ENTER_COOLDOWN_MSEC := 1200
const DOOR_ENTER_FRAME_W := 8.0
const DOOR_ENTER_MIN_HALF_W := 10.0
const DOOR_ENTER_MAX_DY := 44.0


func door_center_x() -> float:
	return (_door_x_min + _door_x_max) * 0.5


func _walking_into_door(feet: Vector2, input: Vector2) -> bool:
	if input.y > -0.5 or absf(input.x) >= -input.y:
		return false
	var half_w: float = maxf(DOOR_ENTER_MIN_HALF_W, (_door_x_max - _door_x_min) * 0.5 - DOOR_ENTER_FRAME_W)
	if absf(feet.x - door_center_x()) > half_w:
		return false
	var dy: float = feet.y - _exterior_entrance_pos.y
	return dy >= -8.0 and dy <= DOOR_ENTER_MAX_DY


func _exit_house() -> void:
	_transitioning = true
	await _fade_transition(_do_exit_house)
	_auto_enter_block_until_msec = Time.get_ticks_msec() + AUTO_ENTER_COOLDOWN_MSEC
	_transitioning = false


func _do_enter_house() -> void:
	_exterior_return_pos = _player.global_position
	_player.global_position = INTERIOR_OFFSET + _lay_spawn
	_player.reset_physics_interpolation()
	_player.is_indoors = true
	_set_indoor_collider(true)
	_player.collision_mask = int(_player.collision_mask) | INTERIOR_COLLISION_LAYER
	_interior_instance.visible = true
	_near_entrance = false
	_set_combat_visuals_hidden(true)
	_set_outdoor_atmosphere_enabled(false)


func _do_exit_house() -> void:
	if "intro_seat_face" in _player:
		_player.set("intro_seat_face", "")
	_player.global_position = _exterior_return_pos
	_player.reset_physics_interpolation()
	_player.is_indoors = false
	_set_indoor_collider(false)
	_player.collision_mask = int(_player.collision_mask) & ~INTERIOR_COLLISION_LAYER
	_interior_instance.visible = false
	_set_combat_visuals_hidden(false)
	_set_outdoor_atmosphere_enabled(true)


func _ensure_fade_overlay() -> void:
	if _fade_layer and is_instance_valid(_fade_layer):
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "HouseFadeLayer"
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer.layer = 95
	add_child(_fade_layer)
	_fade_overlay = ColorRect.new()
	_fade_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_overlay)


func _fade_transition(apply_change: Callable) -> void:
	_ensure_fade_overlay()
	var tw_in := create_tween()
	tw_in.tween_property(_fade_overlay, "color:a", 1.0, FADE_DURATION)
	await tw_in.finished
	apply_change.call()
	var tw_out := create_tween()
	tw_out.tween_property(_fade_overlay, "color:a", 0.0, FADE_DURATION)
	await tw_out.finished


func _set_combat_visuals_hidden(hidden: bool) -> void:
	if not is_instance_valid(_player):
		return
	if _player.has_method("set_combat_active"):
		_player.set_combat_active(not hidden)


var _babaanne: BabaanneNpc = null
var _room_doors: Array[Dictionary] = []
var _windows: Array[Dictionary] = []
var _window_frame: int = -1
var _window_check: float = 0.0


func get_babaanne() -> BabaanneNpc:
	return _babaanne


var _light: CozyEvLight = null


func get_light() -> CozyEvLight:
	return _light


func _setup_lighting() -> void:
	if OS.get_environment("EV_ISIK") == "0":
		return
	_light = CozyEvLightScript.new()
	_interior_instance.add_child(_light)
	_light.setup(_interior_instance)


func _spawn_babaanne() -> void:
	var walk: Dictionary = walkable_cells()
	if walk.is_empty():
		return
	var door_local: Vector2 = _lay_exit
	var exit_layer: TileMapLayer = _interior_instance.get_node_or_null(INTERIOR_DOOR_LAYER) as TileMapLayer
	if exit_layer != null and not exit_layer.get_used_cells().is_empty():
		door_local = Vector2.ZERO
		for c: Vector2i in exit_layer.get_used_cells():
			door_local += exit_layer.position + exit_layer.map_to_local(c)
		door_local /= float(exit_layer.get_used_cells().size())
	_babaanne = BabaanneNpcScript.new()
	_babaanne.house = self
	_interior_instance.add_child(_babaanne)
	_babaanne.window_feet = window_spot(walk)
	_babaanne.configure(_interior_instance, walk, Vector2(16.0, 16.0), _lay_spawn, door_local)
	if GameManager.babaanne_dead:
		_babaanne.queue_free()
		_babaanne = null


func _setup_room_doors() -> void:
	_room_doors.clear()
	var layer: TileMapLayer = _interior_instance.get_node_or_null(ROOM_DOOR_LAYER) as TileMapLayer
	if layer == null or layer.tile_set == null:
		return
	for c: Vector2i in layer.get_used_cells():
		if layer.get_cell_atlas_coords(c) != Vector2i(0, 0):
			continue
		var sid: int = layer.get_cell_source_id(c)
		var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
		if src == null:
			continue
		for k in ROOM_DOOR_FRAMES:
			for j in 3:
				for i in 2:
					var a := Vector2i(2 * k + i, j)
					if not src.has_tile(a):
						src.create_tile(a)
		_room_doors.append({"layer": layer, "sid": sid, "origin": c, "frame": 0, "acc": 0.0})


func _process_room_doors(delta: float) -> void:
	if _room_doors.is_empty() or not _interior_instance.visible:
		return
	var feet_pts: Array[Vector2] = []
	for p: Node2D in NpcActor.live_players(get_tree()):
		feet_pts.append(p.global_position)
	if is_instance_valid(_babaanne):
		feet_pts.append(_babaanne.global_position)
	for d: Dictionary in _room_doors:
		var layer: TileMapLayer = d["layer"]
		var origin: Vector2i = d["origin"]
		var top: Vector2 = layer.to_global(layer.map_to_local(origin) + Vector2(8.0, -8.0))
		var bottom: Vector2 = top + Vector2(0.0, 48.0)
		var want_open: bool = false
		for q: Vector2 in feet_pts:
			var cy: float = clampf(q.y, top.y, bottom.y)
			if q.distance_to(Vector2(top.x, cy)) <= ROOM_DOOR_OPEN_RADIUS:
				want_open = true
				break
		var target: int = ROOM_DOOR_FRAMES - 1 if want_open else 0
		var frame: int = d["frame"]
		if frame == target:
			d["acc"] = 0.0
			continue
		d["acc"] = float(d["acc"]) + delta
		if float(d["acc"]) < ROOM_DOOR_FRAME_TIME:
			continue
		d["acc"] = 0.0
		frame += 1 if target > frame else -1
		d["frame"] = frame
		for j in 3:
			for i in 2:
				layer.set_cell(origin + Vector2i(i, j), int(d["sid"]), Vector2i(2 * frame + i, j))


func room_door_frames() -> Array[int]:
	var out: Array[int] = []
	for d: Dictionary in _room_doors:
		out.append(int(d["frame"]))
	return out


func _setup_windows() -> void:
	_windows.clear()
	for child: Node in _interior_instance.get_children():
		var layer := child as TileMapLayer
		if layer == null or layer.tile_set == null:
			continue
		for c: Vector2i in layer.get_used_cells():
			var sid: int = layer.get_cell_source_id(c)
			var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
			if src == null or src.texture == null or src.texture.resource_path.get_file() != WINDOW_TEX_NAME:
				continue
			if not src.has_tile(Vector2i(1, 0)):
				src.create_tile(Vector2i(1, 0))
			_windows.append({"layer": layer, "sid": sid, "cell": c})


func _process_windows(delta: float) -> void:
	if _windows.is_empty():
		return
	_window_check -= delta
	if _window_check > 0.0:
		return
	_window_check = 1.0
	var atmo: Node = get_tree().get_first_node_in_group("atmosphere")
	var dark: float = AtmosphereMath.darkness(float(atmo.get("cycle_time"))) if atmo != null else 0.0
	var frame: int = 1 if dark < WINDOW_DAY_BELOW else 0
	if frame == _window_frame:
		return
	_window_frame = frame
	for w: Dictionary in _windows:
		(w["layer"] as TileMapLayer).set_cell(w["cell"], int(w["sid"]), Vector2i(frame, 0))


const HouseSiegeScript := preload("res://scripts/house_siege.gd")
const HouseIntroScript := preload("res://scripts/house_intro.gd")
const HouseDamageFxScript := preload("res://scripts/house_damage_fx.gd")
const PLAYER_FEET_OFFSET: float = 15.0 * 0.85
const INTRO_SPOTS: Array = [
	["seat", 0], [Vector2(440.0, 120.0), "left"], ["seat", 1], [Vector2(286.0, 262.0), "left"],
	["seat", 2], [Vector2(140.0, 252.0), "left"], [Vector2(148.0, 150.0), "left"], [Vector2(578.0, 292.0), "up"],
]
const INTRO_SPOTS_C: Array = [
	["seat", 0], [Vector2(392.0, 120.0), "left"], ["seat", 1], [Vector2(280.0, 232.0), "left"],
	[Vector2(440.0, 200.0), "left"], [Vector2(120.0, 150.0), "left"], [Vector2(500.0, 150.0), "left"], [Vector2(136.0, 248.0), "up"],
]
const PLAYER_SEAT_SHIFT := Vector2(1.0, -3.0)
const COLLAPSE_EJECT_DELAY := 1.1
const GRANNY_OUT_OFFSET := Vector2(30.0, -4.0)

const HouseHpBarScript := preload("res://scripts/house_hp_bar.gd")
const HOUSE_BAR_WORLD_W := 96
const HOUSE_BAR_WORLD_OFFSET := Vector2(0.0, -84.0)

var _siege: HouseSiege = null
var _intro: HouseIntro = null
var _damage_fx: HouseDamageFx = null
var _hp_bar: Control = null
var _hp_bar_world: Control = null
var _seat_release_pending: bool = false


func get_siege() -> HouseSiege:
	return _siege


func get_intro() -> HouseIntro:
	return _intro


func get_damage_fx() -> HouseDamageFx:
	return _damage_fx


func _setup_siege() -> void:
	_siege = HouseSiegeScript.new()
	_siege.house_rect = exterior_house_rect
	add_child(_siege)
	_siege.collapsed_changed.connect(_on_siege_collapsed)
	_siege.granny_hp_changed.connect(_on_granny_hp_changed)
	_siege.attack_started.connect(_on_siege_attack_started)
	_intro = HouseIntroScript.new()
	add_child(_intro)
	_intro.setup(self)
	_damage_fx = HouseDamageFxScript.new()
	_interior_instance.add_child(_damage_fx)
	_damage_fx.setup(self, _siege, walkable_cells(), Vector2(16.0, 16.0))
	var hp_layer := CanvasLayer.new()
	hp_layer.name = "HouseHpLayer"
	hp_layer.layer = 38
	UiHideScript.mark_layer(hp_layer)
	add_child(hp_layer)
	_hp_bar = HouseHpBarScript.new()
	_hp_bar.name = "HouseHpBar"
	_hp_bar.siege = _siege
	_hp_bar.house = self
	hp_layer.add_child(_hp_bar)
	UISound.register_ui_opacity(_hp_bar)
	_hp_bar_world = HouseHpBarScript.new()
	_hp_bar_world.name = "HouseHpBarWorld"
	_hp_bar_world.world = true
	_hp_bar_world.bar_w = HOUSE_BAR_WORLD_W
	_hp_bar_world.siege = _siege
	_hp_bar_world.house = self
	_hp_bar_world.z_index = 60
	_hp_bar_world.z_as_relative = false
	add_child(_hp_bar_world)
	_hp_bar_world.position = (_exterior_entrance_pos + HOUSE_BAR_WORLD_OFFSET - Vector2(HOUSE_BAR_WORLD_W * 0.5, 0.0)).round()
	_damage_fx.hp_bar = _hp_bar


func _intro_wanted() -> bool:
	var main: Node = get_parent()
	if main == null or not main.has_method("_show_banner_notice"):
		return false
	return not NetworkManager.has_pending_rejoin() and NetworkManager.get("_is_rejoining_midgame") != true \
			and not GameManager.endless_active and GameManager.run_kills == 0


func window_spot(walk: Dictionary = {}) -> Vector2:
	if walk.is_empty():
		walk = walkable_cells()
	var axis: float = _lay_spawn.x
	var best := Vector2.INF
	for w: Dictionary in _windows:
		var layer: TileMapLayer = w["layer"]
		var p: Vector2 = layer.position + layer.map_to_local(w["cell"])
		if p.y > 120.0:
			continue
		if not best.is_finite() or absf(p.x - axis) < absf(best.x - axis):
			best = p
	if not best.is_finite():
		return Vector2.INF
	for dy in range(2, 6):
		var c := Vector2i(floori(best.x / 16.0), floori(best.y / 16.0) + dy)
		if walk.has(c):
			return Vector2(best.x, (float(c.y) + 0.6) * 16.0)
	return Vector2.INF


func intro_spot(index: int) -> Dictionary:
	var spots: Array = INTRO_SPOTS_D if layout_id == "d" else INTRO_SPOTS_E if layout_id == "e" else INTRO_SPOTS_F if layout_id == "f" else (INTRO_SPOTS_C if EV_YERLESIMI_C else INTRO_SPOTS)
	var spec: Array = spots[posmod(index, spots.size())]
	if spec[0] is String and is_instance_valid(_babaanne):
		var seats: Array[Dictionary] = []
		for kind: String in ["fire", "read"]:
			for st: Dictionary in _babaanne.seats:
				if st["kind"] == kind:
					seats.append(st)
		var n: int = int(spec[1])
		if n < seats.size():
			var face: String = seats[n]["face"]
			var shift := Vector2(-PLAYER_SEAT_SHIFT.x if face == "right" else PLAYER_SEAT_SHIFT.x, PLAYER_SEAT_SHIFT.y)
			return {"feet": (seats[n]["feet"] as Vector2) + shift, "face": face, "seat": true, "approach": seats[n]["approach"]}
	if spec[0] is String:
		spec = [Vector2(_lay_spawn.x, 128.0), "up"]
	var feet: Vector2 = spec[0]
	var walk: Dictionary = walkable_cells()
	var c := Vector2i(floori(feet.x / 16.0), floori(feet.y / 16.0))
	if not walk.has(c) and not walk.is_empty():
		var best: Vector2i = c
		var best_d: int = 1 << 30
		for w: Vector2i in walk:
			var d: int = (w - c).length_squared()
			if d < best_d:
				best_d = d
				best = w
		feet = (Vector2(best) + Vector2(0.5, 0.6)) * 16.0
	return {"feet": feet, "face": spec[1], "seat": false}


func intro_player_index() -> int:
	if not NetworkManager.is_multiplayer_active:
		return 0
	var ids: Array = []
	for pid in NetworkManager.lobby_players.keys():
		ids.append(int(pid))
	ids.sort()
	return maxi(0, ids.find(multiplayer.get_unique_id()))


func place_player_for_intro() -> void:
	if not is_instance_valid(_player):
		return
	var spot: Dictionary = intro_spot(intro_player_index())
	_player.global_position = INTERIOR_OFFSET + (spot["feet"] as Vector2) - Vector2(0.0, PLAYER_FEET_OFFSET)
	if _player.has_method("reset_physics_interpolation"):
		_player.reset_physics_interpolation()
	if "facing" in _player:
		_player.set("facing", spot["face"])
	if spot["seat"] and "intro_seat_face" in _player:
		_player.set("intro_seat_face", spot["face"])
		_player.collision_mask = int(_player.collision_mask) & ~INTERIOR_COLLISION_LAYER
		_seat_release_pending = true


func _process_seat_release() -> void:
	if not _seat_release_pending or not is_instance_valid(_player):
		return
	if String(_player.get("intro_seat_face")) != "":
		return
	var indoors: bool = bool(_player.get("is_indoors"))
	var feet: Vector2 = _player.global_position + Vector2(0.0, PLAYER_FEET_OFFSET) - INTERIOR_OFFSET
	if not indoors or walkable_cells().has(Vector2i(floori(feet.x / 16.0), floori(feet.y / 16.0))):
		_seat_release_pending = false
		if indoors:
			_player.collision_mask = int(_player.collision_mask) | INTERIOR_COLLISION_LAYER


func _on_siege_attack_started() -> void:
	if is_instance_valid(_player) and bool(_player.get("is_indoors")) and _player.get("is_dead") != true:
		_notice("warn", "EVE SALDIRIYORLAR!", "Duvarlar çok dayanmaz - dışarı çık ve savaş!", 4.0)


func _on_siege_collapsed(c: bool) -> void:
	if c:
		if _damage_fx != null:
			_damage_fx.collapse_burst()
		var granny_alive: bool = is_instance_valid(_babaanne) and not _babaanne.is_dead
		_banner("fail", "EV YIKILDI!", "Babaanne dışarıda - onu canavarlardan koru!" if granny_alive else "Savaşarak evi onarın.")
		await get_tree().create_timer(COLLAPSE_EJECT_DELAY).timeout
		if not is_instance_valid(self) or _siege == null or not _siege.collapsed:
			return
		if is_instance_valid(_babaanne) and not _babaanne.is_dead and not _babaanne.outside:
			_babaanne.go_outside(get_parent() as Node2D, _granny_outside_pos())
		if is_instance_valid(_player) and bool(_player.get("is_indoors")):
			_transitioning = true
			await _fade_transition(_eject_local_player)
			_transitioning = false
	else:
		_notice("ok", "EV ONARILDI", "Kapı yeniden açıldı.", 3.0)
		if is_instance_valid(_babaanne) and _babaanne.outside and not _babaanne.is_dead:
			_babaanne.come_home(_exterior_entrance_pos)


func _eject_local_player() -> void:
	_do_exit_house()
	var off: Array[Vector2] = [Vector2.ZERO, Vector2(-26.0, 6.0), Vector2(26.0, 10.0), Vector2(-12.0, 26.0), Vector2(14.0, 30.0)]
	var p: Vector2 = _exterior_safe_return_pos + off[posmod(intro_player_index(), off.size())]
	if GameManager.is_position_blocked_by_walls(p):
		p = _exterior_safe_return_pos
	_player.global_position = p
	if _player.has_method("reset_physics_interpolation"):
		_player.reset_physics_interpolation()
	_seat_release_pending = false


func _granny_outside_pos() -> Vector2:
	var p: Vector2 = _exterior_safe_return_pos + GRANNY_OUT_OFFSET
	if GameManager.is_position_blocked_by_walls(p):
		p = _exterior_safe_return_pos + Vector2(-GRANNY_OUT_OFFSET.x, GRANNY_OUT_OFFSET.y)
	return p


func _on_granny_hp_changed(hp: float, dead: bool) -> void:
	if not is_instance_valid(_babaanne):
		return
	var was_dead: bool = _babaanne.is_dead
	_babaanne.on_hp_changed(hp, dead)
	if dead and not was_dead:
		_banner("fail", "BABAANNE ÖLDÜ", "Bir daha dönmeyecek...", 5.0)


func _notice(kind: String, title: String, body: String, hold: float) -> void:
	var main: Node = get_parent()
	if main != null and main.has_method("_show_notice"):
		main.call("_show_notice", kind, title, body, hold)


func _banner(kind: String, title: String, body: String, hold: float = 4.5) -> void:
	var main: Node = get_parent()
	if main != null and main.has_method("_show_banner_notice"):
		main.call("_show_banner_notice", kind, title, body, hold)
