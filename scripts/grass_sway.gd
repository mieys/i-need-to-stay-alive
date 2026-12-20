extends Node


const SHADER_PATH := "res://scenes/sallanan ot.gdshader"
const DepthScript := preload("res://scripts/depth_occluders.gd")
const LAYER_PARENT := "Shader Eklenecek"
const LAYER_NAMES: Array[String] = ["Çalılar", "Çalılar1", "Çiçekler 1"]
const STATIC_WIDE_TEXTURES: Array[String] = ["Objects.png", "sade ağaç ve taş.png", "b_nesne.png", "c_nesne.png", "k_nesne.png"]
const STATIC_FLAG := 128
const MAX_CHARACTERS := 8
const FEET_OFFSET := 15.0 * EntityScale.BODY_REL
const BODY_HALF_WIDTH := 11.0 * EntityScale.BODY_REL
const BODY_HEIGHT := 34.0 * EntityScale.BODY_REL
const TOUCH_HALF_WIDTH := 9.0
const TOUCH_ABOVE := 10.0
const TOUCH_BELOW := 5.0
const BEND_MAX := 3.5
const BEND_IMPULSE_RATIO := 0.08
const BEND_IMPULSE_MAX := 18.0
const SPRING_K := 140.0
const SPRING_DAMP := 8.0
const BEND_TEX_SCALE := 16.0

var _materials: Array[ShaderMaterial] = []
var _front_materials: Array[ShaderMaterial] = []
var _base_strength: float = 1.35
var _last_mult: float = -1.0
var _atmosphere: Node = null
var _image_cache: Dictionary = {}
var _layer_states: Array[Dictionary] = []
var _prev_feet: Dictionary = {}


func setup(harita: Node) -> void:
	var parent: Node = harita.get_node_or_null(LAYER_PARENT)
	if parent == null:
		return
	name = "GrassSway"
	harita.add_child(self)
	var front_root := Node2D.new()
	front_root.name = "OtOnKatman"
	front_root.z_index = 2
	parent.add_child(front_root)
	for layer_name in LAYER_NAMES:
		var layer := parent.get_node_or_null(layer_name) as TileMapLayer
		if layer == null or layer.tile_set == null:
			continue
		var mat: ShaderMaterial
		var cur := layer.material as ShaderMaterial
		if cur and cur.shader and cur.shader.resource_path == SHADER_PATH:
			mat = _copy_material(cur)
		else:
			mat = ShaderMaterial.new()
			mat.shader = load(SHADER_PATH)
		layer.material = mat
		layer.use_parent_material = false
		if layer_name == "Çiçekler 1":
			mat.set_shader_parameter("hue_shift_amount", 0.0)
			mat.set_shader_parameter("sat_shift_amount", 0.0)
			mat.set_shader_parameter("val_shift_amount", 0.0)
		if _materials.is_empty():
			var s: Variant = mat.get_shader_parameter("strength")
			if s == null and mat.shader:
				s = RenderingServer.shader_get_parameter_default(mat.shader.get_rid(), "strength")
			_base_strength = float(s) if s != null else 1.35
		var state: Dictionary = _write_cell_data(mat, layer, layer_name == "Çiçekler 1")
		if not state.is_empty():
			_layer_states.append(state)
		_materials.append(mat)
		var front := layer.duplicate() as TileMapLayer
		front.name = String(layer.name) + " ön"
		front.transform = layer.transform
		var fmat := _copy_material(mat)
		fmat.set_shader_parameter("on_katman", true)
		front.material = fmat
		front_root.add_child(front)
		_front_materials.append(fmat)


func _copy_material(src: ShaderMaterial) -> ShaderMaterial:
	var dst := ShaderMaterial.new()
	dst.shader = src.shader
	if src.shader:
		for u: Dictionary in src.shader.get_shader_uniform_list():
			var v: Variant = src.get_shader_parameter(u["name"])
			if v != null:
				dst.set_shader_parameter(u["name"], v)
	return dst


func _write_cell_data(mat: ShaderMaterial, layer: TileMapLayer, generic_links: bool = false) -> Dictionary:
	var rect: Rect2i = layer.get_used_rect()
	if rect.size.x <= 0 or rect.size.y <= 0:
		return {}
	var data := Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_RGBA8)
	var ts: TileSet = layer.tile_set
	var src_for_padding: TileSetAtlasSource = null
	var infos: Dictionary = {}
	for cell in layer.get_used_cells():
		var src := ts.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
		if src == null or src.texture == null:
			continue
		if src_for_padding == null:
			src_for_padding = src
		var img: Image = _image_of(src.texture)
		if img == null:
			continue
		var coords: Vector2i = layer.get_cell_atlas_coords(cell)
		var region: Rect2i = src.get_tile_texture_region(coords)
		var rows: Vector2i = _opaque_rows(img, region)
		if rows.x < 0:
			continue
		var root: int = rows.y
		var top: int = rows.x
		var below: Vector2i = cell + Vector2i(0, 1)
		var above: Vector2i = cell + Vector2i(0, -1)
		if _is_continuation(layer, cell, below, img, src, coords, 1):
			var rb: Vector2i = _opaque_rows(img, src.get_tile_texture_region(coords + Vector2i(0, 1)))
			if rb.y >= 0:
				root = 16 + rb.y
		if _is_continuation(layer, cell, above, img, src, coords, -1):
			var ra: Vector2i = _opaque_rows(img, src.get_tile_texture_region(coords + Vector2i(0, -1)))
			if ra.x >= 0:
				top = ra.x - 16
		var td: TileData = layer.get_cell_tile_data(cell)
		infos[cell] = {"root": root, "top": top, "sid": layer.get_cell_source_id(cell), "alt": layer.get_cell_alternative_tile(cell),
				"coords": coords, "flip": td != null and td.flip_h, "flat": td == null or not (td.flip_v or td.transpose),
				"region": region, "img": img}
	var parent: Dictionary = {}
	for cell: Vector2i in infos:
		parent[cell] = cell
	for cell: Vector2i in infos:
		var a: Dictionary = infos[cell]
		var right: Vector2i = cell + Vector2i(1, 0)
		if infos.has(right):
			var b: Dictionary = infos[right]
			if b["sid"] == a["sid"] and b["alt"] == a["alt"] and b["coords"] == a["coords"] + (Vector2i(-1, 0) if a["flip"] else Vector2i(1, 0)):
				_union(parent, cell, right)
		var down: Vector2i = cell + Vector2i(0, 1)
		if infos.has(down):
			var c: Dictionary = infos[down]
			if c["sid"] == a["sid"] and c["alt"] == a["alt"] and c["coords"] == a["coords"] + Vector2i(0, 1):
				_union(parent, cell, down)
	if generic_links:
		for cell: Vector2i in infos:
			var a2: Dictionary = infos[cell]
			if not a2["flat"]:
				continue
			var right2: Vector2i = cell + Vector2i(1, 0)
			if infos.has(right2) and _link_ok(a2, infos[right2]) and _edge_touches(a2, infos[right2], true):
				_union(parent, cell, right2)
			var down2: Vector2i = cell + Vector2i(0, 1)
			if infos.has(down2) and _link_ok(a2, infos[down2]) and _edge_touches(a2, infos[down2], false):
				_union(parent, cell, down2)
	var groups: Dictionary = {}
	for cell: Vector2i in infos:
		var r: Vector2i = _find(parent, cell)
		if not groups.has(r):
			groups[r] = {"cells": [], "root": -1000000, "top": 1000000, "min_x": 1000000, "max_x": -1000000}
		var g: Dictionary = groups[r]
		(g["cells"] as Array).append(cell)
		g["root"] = maxi(int(g["root"]), cell.y * 16 + int(infos[cell]["root"]))
		g["top"] = mini(int(g["top"]), cell.y * 16 + int(infos[cell]["top"]))
		g["min_x"] = mini(int(g["min_x"]), cell.x)
		g["max_x"] = maxi(int(g["max_x"]), cell.x)
	var wide_group: Dictionary = {}
	var static_cells: Dictionary = {}
	for r: Vector2i in groups:
		var g: Dictionary = groups[r]
		if not generic_links and int(g["max_x"]) > int(g["min_x"]) and _is_static_group(layer, g["cells"]):
			for cell: Vector2i in g["cells"]:
				static_cells[cell] = true
			continue
		if int(g["max_x"]) > int(g["min_x"]) or (generic_links and (g["cells"] as Array).size() > 1):
			for cell: Vector2i in g["cells"]:
				wide_group[cell] = r
	var nb := Image.create(rect.size.x * 2, rect.size.y, false, Image.FORMAT_RGBA8)
	var members: Dictionary = {}
	var rep_of: Dictionary = {}
	for cell: Vector2i in infos:
		var inf: Dictionary = infos[cell]
		var p: Vector2i = cell - rect.position
		var root: int = int(inf["root"])
		var top: int = int(inf["top"])
		var phase: int = 0
		var flags: int = 0
		if static_cells.has(cell):
			var sg: Dictionary = groups[_find(parent, cell)]
			root = int(sg["root"]) - cell.y * 16
			top = int(sg["top"]) - cell.y * 16
			flags = STATIC_FLAG
		elif wide_group.has(cell):
			var g: Dictionary = groups[wide_group[cell]]
			root = int(g["root"]) - cell.y * 16
			top = int(g["top"]) - cell.y * 16
			phase = 1 + (absi(int(g["min_x"]) * 73 + int(g["root"]) * 131) % 255)
			var left_cell: Vector2i = cell + Vector2i(1, 0) if inf["flip"] else cell + Vector2i(-1, 0)
			var right_cell: Vector2i = cell + Vector2i(-1, 0) if inf["flip"] else cell + Vector2i(1, 0)
			if wide_group.get(left_cell, Vector2i(-9999, -9999)) == wide_group[cell]:
				flags |= 1
			if wide_group.get(right_cell, Vector2i(-9999, -9999)) == wide_group[cell]:
				flags |= 2
			var rep: Vector2i = wide_group[cell] - rect.position
			rep_of[p] = rep
			if not members.has(rep):
				members[rep] = []
			(members[rep] as Array).append(p)
			for side in 2:
				var nc: Vector2i = cell + Vector2i(-1 if side == 0 else 1, 0)
				if wide_group.get(nc, Vector2i(-9999, -9999)) == wide_group[cell]:
					var ni: Dictionary = infos[nc]
					var nco: Vector2i = ni["coords"]
					if nco.x < 256 and nco.y < 256:
						nb.set_pixel(p.x * 2 + side, p.y, Color8(nco.x, nco.y, 255 if ni["flip"] else 0, 255))
		data.set_pixel(p.x, p.y, Color8(clampi(root, 0, 255), clampi(maxi(1, root - top), 1, 255), phase, flags))
	mat.set_shader_parameter("veri", ImageTexture.create_from_image(data))
	mat.set_shader_parameter("komsu_veri", ImageTexture.create_from_image(nb))
	var bend_img := Image.create(rect.size.x, rect.size.y, false, Image.FORMAT_R8)
	bend_img.fill(Color8(128, 0, 0))
	var bend_tex := ImageTexture.create_from_image(bend_img)
	mat.set_shader_parameter("egilme_veri", bend_tex)
	mat.set_shader_parameter("veri_var", true)
	mat.set_shader_parameter("veri_baslangic", Vector2(rect.position))
	mat.set_shader_parameter("veri_boyut", Vector2(rect.size))
	var ofset: Vector2 = layer.to_global(layer.map_to_local(Vector2i.ZERO)) - Vector2(ts.tile_size) * 0.5
	mat.set_shader_parameter("hucre_ofset", ofset)
	if src_for_padding:
		mat.set_shader_parameter("karo_hucre", float(src_for_padding.texture_region_size.x + (2 if src_for_padding.use_texture_padding else 0)))
		mat.set_shader_parameter("karo_dolgu", 1.0 if src_for_padding.use_texture_padding else 0.0)
	return {"rect": rect, "ofset": ofset, "data": data, "bend_img": bend_img, "bend_tex": bend_tex, "plants": {}, "touching": {}, "rep_of": rep_of, "members": members}


func _is_static_group(layer: TileMapLayer, cells: Array) -> bool:
	var ts: TileSet = layer.tile_set
	for cell: Vector2i in cells:
		var src := ts.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
		if src == null or src.texture == null or not STATIC_WIDE_TEXTURES.has(src.texture.resource_path.get_file()):
			return false
	return true


func _find(parent: Dictionary, c: Vector2i) -> Vector2i:
	var r: Vector2i = c
	while parent[r] != r:
		parent[r] = parent[parent[r]]
		r = parent[r]
	return r


func _union(parent: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var ra: Vector2i = _find(parent, a)
	var rb: Vector2i = _find(parent, b)
	if ra != rb:
		parent[rb] = ra


func _is_continuation(layer: TileMapLayer, cell: Vector2i, other: Vector2i, img: Image, src: TileSetAtlasSource, coords: Vector2i, dir: int) -> bool:
	if layer.get_cell_source_id(other) != layer.get_cell_source_id(cell):
		return false
	if layer.get_cell_alternative_tile(other) != layer.get_cell_alternative_tile(cell):
		return false
	var other_coords: Vector2i = coords + Vector2i(0, dir)
	if layer.get_cell_atlas_coords(other) != other_coords or not src.has_tile(other_coords):
		return false
	var upper: Rect2i = src.get_tile_texture_region(coords if dir == 1 else other_coords)
	var lower: Rect2i = src.get_tile_texture_region(other_coords if dir == 1 else coords)
	return _continues(img, upper, lower)


func _link_ok(a: Dictionary, b: Dictionary) -> bool:
	return a["sid"] == b["sid"] and b["flat"] and a["img"] == b["img"]


func _screen_alpha(inf: Dictionary, sx: int, y: int) -> float:
	var r: Rect2i = inf["region"]
	var x: int = (r.size.x - 1 - sx) if inf["flip"] else sx
	return (inf["img"] as Image).get_pixel(r.position.x + x, r.position.y + clampi(y, 0, r.size.y - 1)).a


func _edge_touches(a: Dictionary, b: Dictionary, horizontal: bool) -> bool:
	var size: Vector2i = (a["region"] as Rect2i).size
	if horizontal:
		for y in size.y:
			if _screen_alpha(a, size.x - 1, y) < 0.1:
				continue
			for dy in [-1, 0, 1]:
				if _screen_alpha(b, 0, y + dy) > 0.1:
					return true
	else:
		for x in size.x:
			if _screen_alpha(a, x, size.y - 1) < 0.1:
				continue
			for dx in [-1, 0, 1]:
				if _screen_alpha(b, clampi(x + dx, 0, size.x - 1), 0) > 0.1:
					return true
	return false


var _rows_cache: Dictionary = {}


func _image_of(tex: Texture2D) -> Image:
	if not _image_cache.has(tex):
		var img: Image = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_image_cache[tex] = img
	return _image_cache[tex]


func _opaque_rows(img: Image, r: Rect2i) -> Vector2i:
	var per_img: Dictionary
	if _rows_cache.has(img):
		per_img = _rows_cache[img]
	else:
		per_img = {}
		_rows_cache[img] = per_img
	var key := Vector4i(r.position.x, r.position.y, r.size.x, r.size.y)
	if per_img.has(key):
		return per_img[key]
	var first: int = -1
	var last: int = -1
	for y in range(r.size.y):
		for x in range(r.size.x):
			if img.get_pixel(r.position.x + x, r.position.y + y).a > 0.1:
				if first < 0:
					first = y
				last = y
				break
	per_img[key] = Vector2i(first, last)
	return Vector2i(first, last)


func _continues(img: Image, upper: Rect2i, lower: Rect2i) -> bool:
	var yu: int = upper.position.y + upper.size.y - 1
	for x in range(upper.size.x):
		if img.get_pixel(upper.position.x + x, yu).a < 0.1:
			continue
		for dx in [-1, 0, 1]:
			var xx: int = clampi(x + dx, 0, lower.size.x - 1)
			if img.get_pixel(lower.position.x + xx, lower.position.y).a > 0.1:
				return true
	return false


func _update_touch(state: Dictionary, touchers: Array, delta: float) -> void:
	var rect: Rect2i = state["rect"]
	var ofset: Vector2 = state["ofset"]
	var data: Image = state["data"]
	var plants: Dictionary = state["plants"]
	var rep_of: Dictionary = state["rep_of"]
	var members: Dictionary = state["members"]
	var touching: Dictionary = {}
	var targets: Dictionary = {}
	for t in touchers:
		var feet: Vector2 = t[0]
		var vel: Vector2 = t[1]
		var fc := Vector2i(floori((feet.x - ofset.x) / 16.0), floori((feet.y - ofset.y) / 16.0))
		for cx in range(fc.x - 1, fc.x + 2):
			for cy in range(fc.y - 1, fc.y + 2):
				var p := Vector2i(cx, cy) - rect.position
				if p.x < 0 or p.y < 0 or p.x >= rect.size.x or p.y >= rect.size.y:
					continue
				var d: Color = data.get_pixel(p.x, p.y)
				var root: int = roundi(d.r * 255.0)
				if roundi(d.g * 255.0) <= 0 or root >= 16 or roundi(d.a * 255.0) >= STATIC_FLAG:
					continue
				var root_y: float = ofset.y + float(cy) * 16.0 + float(root) + 1.0
				var center_x: float = ofset.x + float(cx) * 16.0 + 8.0
				var dx: float = center_x - feet.x
				if absf(dx) > TOUCH_HALF_WIDTH or feet.y < root_y - TOUCH_ABOVE or feet.y > root_y + TOUCH_BELOW:
					continue
				var dir: float = signf(dx) if absf(dx) > 1.5 else signf(vel.x)
				var amt: float = 1.0 - clampf(absf(dx) / TOUCH_HALF_WIDTH, 0.0, 1.0) * 0.5
				var key: Vector2i = rep_of.get(p, p)
				targets[key] = clampf(float(targets.get(key, 0.0)) + dir * amt * BEND_MAX, -BEND_MAX, BEND_MAX)
				touching[key] = true
				if not plants.has(key):
					plants[key] = [0.0, 0.0]
				if not (state["touching"] as Dictionary).has(key):
					var push: float = clampf(vel.length() * BEND_IMPULSE_RATIO, 0.0, BEND_IMPULSE_MAX)
					plants[key][1] = float(plants[key][1]) + (dir if dir != 0.0 else 1.0) * push
	state["touching"] = touching
	if plants.is_empty():
		return
	var img: Image = state["bend_img"]
	var dt: float = minf(delta, 0.05)
	var done: Array = []
	for p: Vector2i in plants.keys():
		var bend: float = plants[p][0]
		var v: float = plants[p][1]
		v += ((float(targets.get(p, 0.0)) - bend) * SPRING_K - v * SPRING_DAMP) * dt
		bend = clampf(bend + v * dt, -7.5, 7.5)
		if not touching.has(p) and absf(bend) < 0.03 and absf(v) < 0.03:
			bend = 0.0
			done.append(p)
		plants[p] = [bend, v]
		var px := Color8(clampi(roundi(128.0 + bend * BEND_TEX_SCALE), 0, 255), 0, 0)
		for m: Vector2i in members.get(p, [p]):
			img.set_pixel(m.x, m.y, px)
		if p.y > 0 and roundi(data.get_pixel(p.x, p.y - 1).r * 255.0) >= 16:
			img.set_pixel(p.x, p.y - 1, px)
	for p in done:
		plants.erase(p)
	(state["bend_tex"] as ImageTexture).update(img)


func _process(_delta: float) -> void:
	if _materials.is_empty():
		return
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = get_tree().get_first_node_in_group(&"atmosphere")
	var mult: float = float(_atmosphere.get_sway_multiplier()) if _atmosphere and _atmosphere.has_method("get_sway_multiplier") else 1.0
	if absf(mult - _last_mult) > 0.005:
		_last_mult = mult
		for m in _materials + _front_materials:
			m.set_shader_parameter("strength", _base_strength * mult)
	var chars: Array[Vector4] = []
	var touchers: Array = []
	var seen: Dictionary = {}
	for group_name in ["player", "remote_players"]:
		for n in get_tree().get_nodes_in_group(group_name):
			if chars.size() >= MAX_CHARACTERS:
				break
			if not (n is Node2D) or not is_instance_valid(n) or n.get("is_dead") == true or not (n as Node2D).is_visible_in_tree():
				continue
			var feet: Vector2 = DepthScript.feet_of(n as Node2D)
			var hb: Vector2 = DepthScript.character_extent(n as Node2D)
			chars.append(Vector4(feet.x, feet.y, maxf(BODY_HALF_WIDTH, hb.x), maxf(BODY_HEIGHT, hb.y)))
			var id: int = n.get_instance_id()
			seen[id] = true
			var prev: Vector2 = _prev_feet.get(id, feet)
			_prev_feet[id] = feet
			touchers.append([feet, (feet - prev) / maxf(_delta, 0.001)])
	for id in _prev_feet.keys():
		if not seen.has(id):
			_prev_feet.erase(id)
	for state in _layer_states:
		_update_touch(state, touchers, _delta)
	var count: int = chars.size()
	while chars.size() < MAX_CHARACTERS:
		chars.append(Vector4.ZERO)
	for m in _front_materials:
		m.set_shader_parameter("karakter_sayisi", count)
		m.set_shader_parameter("karakterler", chars)
