extends Node2D
class_name HouseExteriorWear


const DamageFx := preload("res://scripts/house_damage_fx.gd")
const CRACK_SLOTS := 6
const CRACK_DOOR_CLEAR := 18.0
const CRACK_MIN_GAP := 18.0
const CRACK_BAND := Vector2(0.04, 0.6)
const HIT_GAP := Vector2(0.45, 1.1)
const HIT_DB := -9.0
const HIT_MAX_DIST := 900.0
const DOOR_BIAS := 0.6
const DOOR_RATTLE := 0.16
const MAX_DEBRIS := 24
const DEBRIS_LIFE := 6.0
const DOOR_GAP_COLOR := Color(0.055, 0.04, 0.035, 1.0)
const DOOR_GAP_Z := 4
const DOOR_GAP_FADE := 0.16
const DOOR_GAP_SIZE := Vector2(18.0, 26.0)
const DOOR_LUMA := Vector2(0.23, 0.42)
const DOOR_MIN_AREA := 40
const BLOW_DB := -3.0
const SMASH_DEBRIS := 12
const SMASH_DB := -6.0

var door_broken: bool = false
var door_gap: Polygon2D = null

var siege: HouseSiege = null
var house_rect: Rect2 = Rect2()
var door_pos: Vector2 = Vector2.INF
var door_layer: TileMapLayer = null

var _cracks: Array[Sprite2D] = []
var _check: float = 0.0
var _hit_t: float = 0.5
var _rattle: float = 0.0
var _door_base: Vector2 = Vector2.ZERO
var _debris: Array[Dictionary] = []
var _anims: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func setup(s: HouseSiege, rect: Rect2, door: Vector2, door_l: TileMapLayer) -> void:
	siege = s
	house_rect = rect
	door_pos = door
	door_layer = door_l
	if door_layer != null:
		_door_base = door_layer.position
	_rng.seed = hash(Vector2i(rect.position))
	_build_cracks()


func crack_slots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if house_rect.size == Vector2.ZERO:
		return out
	var y0: float = house_rect.end.y - house_rect.size.y * CRACK_BAND.y
	var y1: float = house_rect.end.y - house_rect.size.y * CRACK_BAND.x - 32.0
	var cands: Array[Vector2] = []
	var y: float = y0
	while y <= y1:
		var x: float = house_rect.position.x + 2.0
		while x <= house_rect.end.x - 34.0:
			if not door_pos.is_finite() or absf(x + 16.0 - door_pos.x) >= CRACK_DOOR_CLEAR:
				cands.append(Vector2(x, y).round())
			x += 6.0
		y += 6.0
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(house_rect.position)) + 7
	for k in range(cands.size() - 1, 0, -1):
		var m: int = r.randi_range(0, k)
		var t: Vector2 = cands[k]
		cands[k] = cands[m]
		cands[m] = t
	for p: Vector2 in cands:
		if out.size() >= CRACK_SLOTS:
			break
		var ok: bool = true
		for q: Vector2 in out:
			if q.distance_to(p) < CRACK_MIN_GAP:
				ok = false
				break
		if ok:
			out.append(p)
	return out


func _build_cracks() -> void:
	for c: Sprite2D in _cracks:
		c.queue_free()
	_cracks.clear()
	var slots: Array[Vector2] = crack_slots()
	for i in slots.size():
		var c := Sprite2D.new()
		c.texture = DamageFx.CRACK_TEX
		c.region_enabled = true
		c.centered = false
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.position = to_local(slots[i])
		c.visible = false
		c.set_meta("shape", (i * 5 + 1) % DamageFx.CRACK_SHAPES)
		add_child(c)
		_cracks.append(c)


func wear_ratio() -> float:
	if siege == null:
		return 1.0
	return 0.0 if siege.collapsed else siege.ratio()


func visible_crack_count() -> int:
	var n: int = 0
	for c: Sprite2D in _cracks:
		if c.visible:
			n += 1
	return n


func _update_cracks() -> void:
	var r: float = wear_ratio()
	for i in _cracks.size():
		var st: int = DamageFx.crack_stage(i, r)
		var c: Sprite2D = _cracks[i]
		c.visible = st >= 0
		if st >= 0:
			c.region_rect = Rect2(st * DamageFx.CRACK_CELL, int(c.get_meta("shape")) * DamageFx.CRACK_CELL, DamageFx.CRACK_CELL, DamageFx.CRACK_CELL)


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.25
		_update_cracks()
	_step_debris(delta)
	_step_anims(delta)
	if _rattle > 0.0 and door_layer != null:
		_rattle -= delta
		door_layer.position = _door_base + (Vector2(float(_rng.randi_range(-1, 1)), 0.0) if _rattle > 0.0 else Vector2.ZERO)
	if siege == null or not siege.raided or siege.collapsed:
		_hit_t = minf(_hit_t, 0.4)
		return
	_hit_t -= delta
	if _hit_t <= 0.0:
		_hit_t = _rng.randf_range(HIT_GAP.x, HIT_GAP.y)
		hit()


func hit_point() -> Vector2:
	var y: float = house_rect.end.y - 2.0
	if door_pos.is_finite() and _rng.randf() < DOOR_BIAS:
		return Vector2(door_pos.x + _rng.randf_range(-14.0, 14.0), y)
	return Vector2(_rng.randf_range(house_rect.position.x + 6.0, house_rect.end.x - 6.0), y)


func _sound_at(stream: AudioStream, at: Vector2, db: float) -> void:
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = stream
	sfx.volume_db = db
	sfx.pitch_scale = _rng.randf_range(0.9, 1.1)
	sfx.max_distance = HIT_MAX_DIST
	add_child(sfx)
	sfx.position = to_local(at)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


func door_point() -> Vector2:
	if not door_pos.is_finite():
		return hit_point()
	return Vector2(door_pos.x, house_rect.end.y - 2.0)


func door_blow(strength: float) -> void:
	var at: Vector2 = door_point() + Vector2(_rng.randf_range(-6.0, 6.0), 0.0)
	_sound_at(DamageFx.THUMPS[_rng.randi() % DamageFx.THUMPS.size()], at, BLOW_DB + 3.0 * strength + _rng.randf_range(-1.5, 1.0))
	_rattle = DOOR_RATTLE * (1.0 + strength)
	_spawn_dust(at)
	for i in 2 + int(3.0 * strength):
		_spawn_debris(at + Vector2(_rng.randf_range(-10.0, 10.0), 0.0))


func smash_door() -> void:
	if door_broken:
		return
	door_broken = true
	var at: Vector2 = door_point()
	door_blow(1.0)
	_sound_at(DamageFx.COLLAPSE_SOUND, at, SMASH_DB)
	for i in SMASH_DEBRIS:
		_spawn_debris(at + Vector2(_rng.randf_range(-16.0, 16.0), 0.0))
	_spawn_dust(at + Vector2(-10.0, 0.0))
	_spawn_dust(at + Vector2(10.0, 0.0))
	_open_door_gap()


func _open_door_gap() -> void:
	if door_layer == null or door_gap != null:
		return
	var box: Rect2 = door_opening()
	door_gap = Polygon2D.new()
	door_gap.name = "KapiBoslugu"
	door_gap.polygon = PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	door_gap.color = DOOR_GAP_COLOR
	door_gap.z_as_relative = false
	door_gap.z_index = DOOR_GAP_Z
	door_gap.modulate = Color(1.0, 1.0, 1.0, 0.0)
	door_layer.add_child(door_gap)
	door_gap.create_tween().tween_property(door_gap, "modulate:a", 1.0, DOOR_GAP_FADE)


func door_opening() -> Rect2:
	if door_layer == null:
		return Rect2()
	var found: Rect2 = _door_leaf_rect()
	if found.has_area():
		return found
	var foot: Vector2 = door_layer.to_local(door_point())
	return Rect2(foot - Vector2(DOOR_GAP_SIZE.x * 0.5, DOOR_GAP_SIZE.y), DOOR_GAP_SIZE)


func _door_leaf_rect() -> Rect2:
	var ts: TileSet = door_layer.tile_set
	var used: Rect2i = door_layer.get_used_rect()
	if ts == null or not used.has_area():
		return Rect2()
	var cell: Vector2i = ts.tile_size
	var img := Image.create(used.size.x * cell.x, used.size.y * cell.y, false, Image.FORMAT_RGBA8)
	var sheets: Dictionary = {}
	for c: Vector2i in door_layer.get_used_cells():
		var src := ts.get_source(door_layer.get_cell_source_id(c)) as TileSetAtlasSource
		if src == null or src.texture == null:
			continue
		var sheet: Image = sheets.get(src)
		if sheet == null:
			sheet = src.texture.get_image()
			if sheet == null:
				continue
			if sheet.is_compressed():
				sheet.decompress()
			sheet.convert(Image.FORMAT_RGBA8)
			sheets[src] = sheet
		img.blend_rect(sheet, src.get_tile_texture_region(door_layer.get_cell_atlas_coords(c)), (c - used.position) * cell)
	var leaf: Rect2i = _largest_door_patch(img)
	if not leaf.has_area():
		return Rect2()
	var origin: Vector2 = door_layer.map_to_local(used.position) - Vector2(cell) * 0.5
	return Rect2(origin + Vector2(leaf.position), Vector2(leaf.size))


func _largest_door_patch(img: Image) -> Rect2i:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var best := Rect2i()
	var best_area: int = DOOR_MIN_AREA - 1
	for y in h:
		for x in w:
			if seen[y * w + x] != 0:
				continue
			seen[y * w + x] = 1
			if not _door_texel(img.get_pixel(x, y)):
				continue
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			var area: int = 0
			var lo := Vector2i(x, y)
			var hi := Vector2i(x, y)
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				area += 1
				lo = lo.min(p)
				hi = hi.max(p)
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q: Vector2i = p + d
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] != 0:
						continue
					seen[q.y * w + q.x] = 1
					if _door_texel(img.get_pixel(q.x, q.y)):
						stack.append(q)
			if area > best_area:
				best_area = area
				best = Rect2i(lo, hi - lo + Vector2i.ONE)
	return best


func _door_texel(c: Color) -> bool:
	if c.a < 0.5:
		return false
	var l: float = c.get_luminance()
	return l >= DOOR_LUMA.x and l <= DOOR_LUMA.y


func hit() -> void:
	var at: Vector2 = hit_point()
	_sound_at(DamageFx.THUMPS[_rng.randi() % DamageFx.THUMPS.size()], at, HIT_DB + _rng.randf_range(-2.0, 1.0))
	if door_pos.is_finite() and absf(at.x - door_pos.x) < 16.0:
		_rattle = DOOR_RATTLE
	_spawn_dust(at)
	var n: int = _rng.randi_range(1, 2 + int(3.0 * (1.0 - wear_ratio())))
	for i in n:
		_spawn_debris(at + Vector2(_rng.randf_range(-8.0, 8.0), 0.0))


func _spawn_debris(ground: Vector2) -> void:
	if _debris.size() >= MAX_DEBRIS:
		var old: Dictionary = _debris.pop_front()
		(old["s"] as Sprite2D).queue_free()
	var s := Sprite2D.new()
	s.texture = DamageFx.DEBRIS_TEX
	s.region_enabled = true
	s.region_rect = Rect2((_rng.randi() % DamageFx.DEBRIS_KINDS) * DamageFx.DEBRIS_CELL, 0, DamageFx.DEBRIS_CELL, DamageFx.DEBRIS_CELL)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.flip_h = _rng.randf() < 0.5
	var g: Vector2 = (ground + Vector2(0.0, _rng.randf_range(2.0, 10.0))).round()
	s.position = to_local(g - Vector2(0.0, _rng.randf_range(10.0, 26.0)))
	add_child(s)
	_debris.append({"s": s, "vy": -_rng.randf_range(20.0, 60.0), "y0": to_local(g).y, "t": 0.0, "landed": false})


func _step_debris(delta: float) -> void:
	var i: int = 0
	while i < _debris.size():
		var d: Dictionary = _debris[i]
		var s: Sprite2D = d["s"]
		d["t"] = float(d["t"]) + delta
		if not d["landed"]:
			d["vy"] = float(d["vy"]) + DamageFx.GRAVITY * delta
			s.position.y += float(d["vy"]) * delta
			if s.position.y >= float(d["y0"]):
				s.position.y = float(d["y0"])
				d["landed"] = true
				d["t"] = 0.0
		elif float(d["t"]) > DEBRIS_LIFE:
			s.modulate.a = maxf(0.0, 1.0 - (float(d["t"]) - DEBRIS_LIFE))
			if float(d["t"]) > DEBRIS_LIFE + 1.0:
				s.queue_free()
				_debris.remove_at(i)
				continue
		i += 1


func _spawn_dust(at: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = DamageFx.DUST_TEX
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 14, 10)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = to_local(at + Vector2(0.0, -4.0))
	add_child(s)
	_anims.append({"s": s, "t": 0.0})


func _step_anims(delta: float) -> void:
	var i: int = 0
	while i < _anims.size():
		var a: Dictionary = _anims[i]
		var s: Sprite2D = a["s"]
		a["t"] = float(a["t"]) + delta
		var f: int = int(float(a["t"]) * 12.0)
		if f >= DamageFx.DUST_FRAMES:
			s.queue_free()
			_anims.remove_at(i)
			continue
		s.region_rect = Rect2(f * 14, 0, 14, 10)
		i += 1


func debris_count() -> int:
	return _debris.size()
