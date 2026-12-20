extends Node2D


signal collected

const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")
const LOG_TEX: Texture2D = preload("res://assets/map/kale_kampi/kutuk.png")
const TREE_SHADER_PATH := "res://scenes/sallanan ağaç.gdshader"
const OUTER_LAYERS: Array[String] = ["Orman parçaları/Dış orman 1", "Orman parçaları/Dış orman 2", "Orman parçaları/Dış orman 3", "Orman parçaları/Dış orman 4"]

const FALL_ANGLE := 88.0
const IMPACT := 3.4
const LOG_LEAVE := 4.45
const LOG_GAP := 0.22
const LOG_FLIGHT := 0.45
const END := 5.4
const PARTS_END := 6.2
const CUT_UP := 12
const CHUNKS := 30
const COVER_HALF := 40.0

static var _art_cache: Dictionary = {}
static var _images: Dictionary = {}

var art: Dictionary = {}
var age: float = -1.0
var dir: int = 1
var _target: Node2D = null
var _target_offset := Vector2.ZERO
var _stump: Sprite2D = null
var _body: Node2D = null
var _crown: Sprite2D = null
var _dust: Node2D = null
var _chunks: Array = []
var _logs: Array = []
var _parts: Array = []
var _rng := RandomNumberGenerator.new()
var _shed: int = 0
var _hit: bool = false
var _got: bool = false


static func find_stamp(harita: Node, at: Vector2) -> Dictionary:
	if harita == null:
		return {}
	for path: String in OUTER_LAYERS:
		var layer := harita.get_node_or_null(path) as TileMapLayer
		if layer == null:
			continue
		var local: Vector2 = layer.to_local(at)
		var cx: int = roundi(local.x / 16.0)
		var cy: int = floori(local.y / 16.0)
		for probe: Vector2i in [Vector2i(cx - 1, cy), Vector2i(cx, cy)]:
			if layer.get_cell_source_id(probe) == -1:
				continue
			var sid: int = layer.get_cell_source_id(probe)
			var shift: Vector2i = layer.get_cell_atlas_coords(probe) - probe
			var tiles: Array = []
			for y in range(cy - 3, cy + 1):
				for x in range(cx - 2, cx + 2):
					var c := Vector2i(x, y)
					if layer.get_cell_source_id(c) == sid and layer.get_cell_atlas_coords(c) - c == shift:
						tiles.append({"cell": c, "sid": sid, "atlas": layer.get_cell_atlas_coords(c), "alt": layer.get_cell_alternative_tile(c)})
			return {"layer": layer, "tiles": tiles}
	return {}


static func set_tiles(layer: TileMapLayer, tiles: Array, present: bool) -> void:
	if layer == null or not is_instance_valid(layer):
		return
	for d: Dictionary in tiles:
		if present:
			layer.set_cell(d["cell"], int(d["sid"]), d["atlas"], int(d["alt"]))
		else:
			layer.erase_cell(d["cell"])


static func make(root: Node, harita: Node, layer: TileMapLayer, tiles: Array) -> Node2D:
	if root == null or layer == null or tiles.is_empty():
		return null
	var data: Dictionary = _art_for(layer, tiles)
	if data.is_empty():
		return null
	var fx: Node2D = (load("res://scripts/tree_fall_fx.gd") as GDScript).new()
	fx.set("art", data["art"])
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.material = _tinted(layer.material)
	root.add_child(fx)
	if harita != null and harita.get_parent() == root:
		root.move_child(fx, harita.get_index() + 1)
	fx.global_position = layer.to_global(data["origin"])
	fx.scale = layer.global_scale
	fx.visible = false
	return fx


static func _tinted(src: Material) -> Material:
	var sm := src as ShaderMaterial
	if sm == null or sm.shader == null:
		return null
	var mat := sm.duplicate() as ShaderMaterial
	if mat.shader.resource_path == TREE_SHADER_PATH:
		mat.set_shader_parameter("veri_var", false)
		mat.set_shader_parameter("on_katman", false)
	return mat


static func _source_image(tex: Texture2D) -> Image:
	if not _images.has(tex):
		var img: Image = tex.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
		_images[tex] = img
	return _images[tex]


static func _art_for(layer: TileMapLayer, tiles: Array) -> Dictionary:
	var ts: TileSet = layer.tile_set
	var pieces: Array = []
	var bounds := Rect2i()
	var key: String = str(ts.get_instance_id())
	var first: Vector2i = tiles[0]["cell"]
	for d: Dictionary in tiles:
		var src := ts.get_source(int(d["sid"])) as TileSetAtlasSource
		if src == null or src.texture == null:
			return {}
		var at: Vector2i = d["atlas"]
		var alt: int = int(d["alt"])
		var region: Rect2i = src.get_tile_texture_region(at)
		var td: TileData = src.get_tile_data(at, alt & 0xFFF)
		var shift: Vector2i = td.texture_origin if td != null else Vector2i.ZERO
		var pos: Vector2i = Vector2i(layer.map_to_local(d["cell"])) - region.size / 2 - shift
		var rect := Rect2i(pos, region.size)
		bounds = rect if pieces.is_empty() else bounds.merge(rect)
		pieces.append({"tex": src.texture, "region": region, "pos": pos, "alt": alt})
		key += "|%d,%s,%s,%d" % [int(d["sid"]), at, (d["cell"] as Vector2i) - first, alt]
	if not _art_cache.has(key):
		var full := Image.create(bounds.size.x, bounds.size.y, false, Image.FORMAT_RGBA8)
		for p: Dictionary in pieces:
			var sheet: Image = _source_image(p["tex"])
			if sheet == null:
				return {}
			var cut: Image = sheet.get_region(p["region"])
			var alt: int = p["alt"]
			if alt & TileSetAtlasSource.TRANSFORM_FLIP_H:
				cut.flip_x()
			if alt & TileSetAtlasSource.TRANSFORM_FLIP_V:
				cut.flip_y()
			full.blend_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), (p["pos"] as Vector2i) - bounds.position)
		var used: Rect2i = full.get_used_rect()
		if used.size.y <= CUT_UP * 2:
			return {}
		var built: Dictionary = _split(full.get_region(used))
		built["used"] = used.position
		_art_cache[key] = built
	var art_data: Dictionary = _art_cache[key]
	return {"art": art_data, "origin": Vector2(bounds.position + (art_data["used"] as Vector2i))}


static func _is_bark(c: Color) -> bool:
	return c.a > 0.5 and c.r > c.g


static func _split(img: Image) -> Dictionary:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var cut: int = h - CUT_UP
	var crown := Image.create(w, cut, false, Image.FORMAT_RGBA8)
	var stump := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c: Color = img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var bark: bool = _is_bark(c)
			var grass: bool = not bark and c.g8 > 120 and y >= h - 20
			if grass:
				stump.set_pixel(x, y, c)
			elif y < cut:
				crown.set_pixel(x, y, c)
				if bark and y >= cut - 3:
					stump.set_pixel(x, y, c)
			elif bark or y >= h - 6:
				stump.set_pixel(x, y, c)
	var lo: int = w
	var hi: int = -1
	for y in range(cut - 1, cut + 2):
		for x in w:
			if _is_bark(img.get_pixel(x, y)):
				lo = mini(lo, x)
				hi = maxi(hi, x)
	@warning_ignore("integer_division")
	var mid: int = (lo + hi) / 2 if hi >= 0 else w / 2
	@warning_ignore("integer_division")
	var rad: int = clampi((hi - lo) / 2, 5, 7)
	_cap(stump, mid, cut - 1, rad, 3)
	var leaves: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = w * 1000 + h
	for i in 600:
		var c: Color = img.get_pixel(rng.randi_range(0, w - 1), rng.randi_range(0, cut - 1))
		if c.a > 0.5 and c.g > c.r and c.r8 + c.g8 + c.b8 > 140:
			leaves.append(c)
			if leaves.size() >= 40:
				break
	if leaves.is_empty():
		leaves.append(Color8(60, 130, 60))
	return {
		"size": Vector2i(w, h), "cut": cut, "mid": mid, "rad": rad,
		"crown": ImageTexture.create_from_image(crown), "stump": ImageTexture.create_from_image(stump),
		"chunks": _chunk(crown, rng),
		"leaves": leaves,
	}


static func _cap(img: Image, cx: int, cy: int, rx: int, ry: int) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var d: float = Vector2(float(x - cx) / float(rx + 0.4), float(y - cy) / float(ry + 0.4)).length()
			if d > 1.0:
				continue
			var c := Color8(214, 164, 108)
			if d > 0.76:
				c = Color8(62, 34, 30)
			elif d > 0.38 and d < 0.62:
				c = Color8(166, 108, 68)
			img.set_pixel(x, y, c)


static func _chunk(crown: Image, rng: RandomNumberGenerator) -> Array:
	var solid: Array[Vector2i] = []
	for y in crown.get_height():
		for x in crown.get_width():
			if crown.get_pixel(x, y).a > 0.0:
				solid.append(Vector2i(x, y))
	if solid.size() < CHUNKS:
		return []
	var seeds: Array[Vector2i] = []
	for i in CHUNKS:
		seeds.append(solid[rng.randi_range(0, solid.size() - 1)])
	var groups: Array = []
	for i in CHUNKS:
		groups.append([])
	for p: Vector2i in solid:
		var q: Vector2i = p + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
		var best: int = 0
		var best_d: int = 1 << 30
		for i in CHUNKS:
			var d: int = (q - seeds[i]).length_squared()
			if d < best_d:
				best_d = d
				best = i
		(groups[best] as Array).append(p)
	var out: Array = []
	for g: Array in groups:
		if g.is_empty():
			continue
		var box := Rect2i(g[0], Vector2i.ONE)
		for p: Vector2i in g:
			box = box.expand(p).expand(p + Vector2i.ONE)
		var piece := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
		for p: Vector2i in g:
			piece.set_pixelv(p - box.position, crown.get_pixelv(p))
		out.append({"tex": ImageTexture.create_from_image(piece), "center": Vector2(box.position) + Vector2(box.size) * 0.5})
	return out


func fell(fall_dir: int, target: Node2D, target_offset: Vector2, at_age: float = 0.0) -> void:
	clear()
	dir = -1 if fall_dir < 0 else 1
	_target = target
	_target_offset = target_offset
	age = maxf(0.0, at_age)
	visible = true
	_rng.seed = hash(Vector3(global_position.x, global_position.y, float(dir)))
	var cut: int = art["cut"]
	_stump = _sprite(art["stump"], Vector2.ZERO, false)
	if age >= END:
		age = PARTS_END
		set_process(false)
		return
	_body = Node2D.new()
	_body.use_parent_material = true
	add_child(_body)
	_body.position = Vector2(_pivot_x(), cut)
	_crown = _sprite(art["crown"], Vector2(-_pivot_x(), -cut), false, _body)
	_dust = Node2D.new()
	_dust.use_parent_material = true
	_dust.z_index = 3
	_dust.draw.connect(_draw_dust)
	add_child(_dust)
	_shed = 0
	_hit = false
	_got = false
	set_process(true)
	_step()


func clear() -> void:
	for n: Node in get_children():
		remove_child(n)
		n.queue_free()
	_stump = null
	_body = null
	_crown = null
	_dust = null
	_chunks.clear()
	_logs.clear()
	_parts.clear()
	age = -1.0
	visible = false


static func angle_at(u: float) -> float:
	if u < 1.0:
		var a: float = 0.0
		for k: Vector2 in [Vector2(0.0, 3.0), Vector2(0.5, 2.0), Vector2(0.85, 3.5)]:
			if u >= k.x:
				a += k.y * exp(-(u - k.x) * 9.0) * sin((u - k.x) * 34.0)
		return a
	return FALL_ANGLE * pow(clampf((u - 1.0) / (IMPACT - 1.0), 0.0, 1.0), 2.8)


func _pivot_x() -> float:
	return float(int(art["mid"]) + dir * 7)


func _sprite(tex: Texture2D, at: Vector2, centered: bool, parent: Node = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = centered
	s.position = at
	s.use_parent_material = true
	(parent if parent != null else self).add_child(s)
	return s


func _turned(local: Vector2, deg: float) -> Vector2:
	var cut: float = float(art["cut"])
	var from := Vector2(local.x - _pivot_x(), local.y - cut)
	return Vector2(_pivot_x(), cut) + from.rotated(deg_to_rad(deg * dir))


func _process(delta: float) -> void:
	age += delta
	_step()


func _step() -> void:
	var cut: int = art["cut"]
	var size: Vector2i = art["size"]
	var deg: float = angle_at(minf(age, IMPACT))
	if _body != null:
		if age < IMPACT:
			_body.rotation = deg_to_rad(deg * dir)
		else:
			_body.queue_free()
			_body = null
	while _shed < 34 and age >= 1.4 + 2.0 * pow(float(_shed) / 34.0, 0.7):
		var at: Vector2 = _turned(Vector2(_rng.randf_range(4.0, size.x - 5.0), _rng.randf_range(0.0, cut * 0.75)), deg)
		_leaves(age, at, 2, 20.0, cut - 4.0, cut + 18.0, 3.0, 1.8)
		_shed += 1
	if age >= IMPACT and not _hit and _dust != null:
		_hit = true
		if age < IMPACT + 0.5:
			_burst()
	_move_chunks()
	_move_logs()
	if _dust != null:
		_dust.queue_redraw()
	var covered: bool = false
	if _body != null and is_inside_tree() and Engine.get_process_frames() % 6 == 0:
		var base: Vector2 = to_global(Vector2(float(art["mid"]), float(cut) + 6.0))
		for c: Vector4 in DepthOccludersScript.collect_characters(get_tree()):
			if c.y < base.y and c.y > base.y - float(size.y) and absf(c.x - base.x) < COVER_HALF + c.z:
				covered = true
		_body.z_index = 2 if covered else 0
	if age >= END and not _got:
		_got = true
		collected.emit()
	if age >= PARTS_END:
		if _dust != null:
			_dust.queue_free()
			_dust = null
		_parts.clear()
		set_process(false)


func _burst() -> void:
	var cut: int = art["cut"]
	var far: float = _pivot_x() + dir * cut
	_impact(minf(_pivot_x(), far) + 4.0, maxf(_pivot_x(), far), cut + 16.0)
	for i in 70:
		var at: Vector2 = _turned(Vector2(_rng.randf_range(4.0, art["size"].x - 5.0), _rng.randf_range(0.0, cut * 0.75)), FALL_ANGLE)
		_leaves(age, at, 1, 60.0, cut - 2.0, cut + 30.0, 2.0, 1.7)
	var centre_x: float = (_pivot_x() + far) * 0.5
	for piece: Dictionary in art["chunks"]:
		var at: Vector2 = _turned(piece["center"], FALL_ANGLE)
		var s: Sprite2D = _sprite(piece["tex"], at, true)
		s.rotation = deg_to_rad(FALL_ANGLE * dir)
		var vel := Vector2(_rng.randf_range(-40.0, 40.0) + (at.x - centre_x) * 0.9, _rng.randf_range(-75.0, -15.0))
		_chunks.append({"node": s, "from": at, "vel": vel, "life": _rng.randf_range(0.35, 0.8)})
	var reach: float = float(cut)
	for i in 3:
		var at := Vector2(_pivot_x() + dir * reach * (0.18 + 0.33 * i), cut + 8.0 + (i % 2) * 5.0)
		var s: Sprite2D = _sprite(LOG_TEX, at, true)
		s.use_parent_material = false
		s.z_index = 3
		_logs.append({"node": s, "from": at})


func _move_chunks() -> void:
	var v: float = age - IMPACT
	for c: Dictionary in _chunks:
		if not is_instance_valid(c["node"]):
			continue
		var s: Sprite2D = c["node"]
		var life: float = c["life"]
		if v >= life:
			s.queue_free()
			continue
		s.position = ((c["from"] as Vector2) + (c["vel"] as Vector2) * v + Vector2(0.0, 110.0 * v * v)).round()
		s.modulate.a = minf(1.0, (life - v) / 0.3)


func _move_logs() -> void:
	var v: float = age - IMPACT
	for i in _logs.size():
		if not is_instance_valid(_logs[i]["node"]):
			continue
		var s: Sprite2D = _logs[i]["node"]
		var from: Vector2 = _logs[i]["from"]
		var k: float = minf(v, 0.75) / 0.75
		var at: Vector2 = from - Vector2(0.0, absf(sin(k * TAU)) * (1.0 - k) * 14.0)
		var go: float = age - (LOG_LEAVE + LOG_GAP * i)
		var alpha: float = 1.0
		if go > 0.0:
			var q: float = minf(1.0, go / LOG_FLIGHT)
			if q >= 1.0:
				s.queue_free()
				continue
			if _target != null and is_instance_valid(_target):
				var to: Vector2 = to_local(_target.global_position + _target_offset)
				at = from.lerp(to, q * q) - Vector2(0.0, sin(q * PI) * 22.0)
				alpha = 1.0 if q < 0.85 else (1.0 - q) / 0.15
			else:
				alpha = 1.0 - q
		s.position = at.round()
		s.modulate.a = alpha


func _leaves(t0: float, at: Vector2, n: int, speed: float, floor_lo: float, floor_hi: float, spread: float, life: float) -> void:
	var colors: Array[Color] = art["leaves"]
	var sizes: Array[Vector2] = [Vector2(3, 2), Vector2(2, 2), Vector2(2, 1), Vector2(3, 1), Vector2(2, 3)]
	for i in n:
		_parts.append({
			"t": t0, "at": at + Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread)),
			"vel": Vector2(_rng.randf_range(-speed, speed), _rng.randf_range(-speed * 1.1, speed * 0.2)), "g": 90.0,
			"floor": _rng.randf_range(floor_lo, floor_hi), "color": colors[_rng.randi_range(0, colors.size() - 1)],
			"size": sizes[_rng.randi_range(0, sizes.size() - 1)], "life": _rng.randf_range(life * 0.6, life), "sway": 2.0,
		})


func _impact(x0: float, x1: float, ground: float) -> void:
	var clods: Array[Color] = [Color8(150, 122, 90), Color8(176, 148, 108), Color8(96, 140, 72)]
	var centre: float = (x0 + x1) * 0.5
	for i in 46:
		var x: float = _rng.randf_range(x0, x1)
		var side: float = -1.0 if x < centre else 1.0
		var side_len: float = float(_rng.randi_range(1, 2))
		_parts.append({
			"t": age, "at": Vector2(x, ground + _rng.randf_range(-5.0, 7.0)),
			"vel": Vector2(side * _rng.randf_range(8.0, 60.0), -_rng.randf_range(15.0, 75.0)), "g": 230.0,
			"floor": ground + _rng.randf_range(-4.0, 9.0), "color": clods[_rng.randi_range(0, 2)],
			"size": Vector2(side_len, float(_rng.randi_range(1, 2))), "life": _rng.randf_range(0.45, 0.9), "sway": 0.0,
		})
	for i in 14:
		var x: float = _rng.randf_range(x0 - 4.0, x1 + 4.0)
		var side: float = -1.0 if x < centre else 1.0
		_parts.append({
			"t": age, "at": Vector2(x, ground + _rng.randf_range(2.0, 10.0)),
			"vel": Vector2(side * _rng.randf_range(25.0, 55.0), 0.0), "g": 0.0,
			"floor": ground + 40.0, "color": Color8(196, 186, 138),
			"size": Vector2(float(_rng.randi_range(4, 7)), 1.0), "life": _rng.randf_range(0.2, 0.4), "sway": 0.0,
		})


func _draw_dust() -> void:
	for p: Dictionary in _parts:
		var u: float = age - float(p["t"])
		var life: float = p["life"]
		if u < 0.0 or u > life:
			continue
		var at: Vector2 = p["at"]
		var vel: Vector2 = p["vel"]
		var g: float = p["g"]
		var ground: float = p["floor"]
		var pos := Vector2(at.x + vel.x * u, at.y + vel.y * u + 0.5 * g * u * u)
		if pos.y >= ground and vel.y + g * u > 0.0 and g > 0.0:
			var a: float = 0.5 * g
			var land: float = (-vel.y + sqrt(maxf(0.0, vel.y * vel.y - 4.0 * a * (at.y - ground)))) / (2.0 * a)
			pos = Vector2(at.x + vel.x * land, ground)
		elif float(p["sway"]) > 0.0:
			pos.x += sin(u * 7.0 + at.x) * float(p["sway"])
		var color: Color = p["color"]
		color.a = minf(1.0, (life - u) / 0.35)
		_dust.draw_rect(Rect2(pos.round(), p["size"]), color)
