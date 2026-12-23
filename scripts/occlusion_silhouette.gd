extends Node


const DepthScript := preload("res://scripts/depth_occluders.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const SHADER := preload("res://shaders/oyuncu_siluet.gdshader")

const SIL_Z := 4
const NODE_NAME := "OrtuSiluet"
const CHAR_GROUPS: Array[String] = ["player", "remote_players"]
const OCCLUDER_GROUPS: Array[String] = ["player_allies"]
const SCAN_RADIUS := 110.0
const UPDATE_FRAMES := 2
const ON_COVER := 0.5
const OFF_COVER := 0.4
const FADE_IN := 6.0
const FADE_OUT := 4.0
const MIN_ROOT_ALPHA := 0.6
const OPAQUE_ALPHA := 0.4
const SAMPLE_GRID := Vector2i(7, 11)
const DECOY_GROUP := &"player_decoys"

var _frame: int = 0
var _state: Dictionary = {}
var _body_px: Dictionary = {}
var _images: Dictionary = {}
var _depth: Node = null
var _used: Dictionary = {}


func _process(delta: float) -> void:
	_frame += 1
	var measure: bool = _frame % UPDATE_FRAMES == 0
	var tree: SceneTree = get_tree()
	var depths: Array = tree.get_nodes_in_group("depth_occluders")
	var chars: Array[Node2D] = _characters(tree)
	var alive: Dictionary = {}
	for g in CHAR_GROUPS:
		for n in tree.get_nodes_in_group(g):
			if n is Node2D and _is_dead_char(n):
				_state.erase(n.get_instance_id())
				_apply(n as Node2D, 0.0)
	for n: Node2D in chars:
		var id: int = n.get_instance_id()
		alive[id] = true
		var st: Array = _state.get(id, [false, 0.0])
		if measure:
			if _suppressed(n, tree):
				st[0] = false
			else:
				st[0] = want_on(cover_of(n, depths, tree), bool(st[0]))
		st[1] = move_toward(float(st[1]), 1.0 if st[0] else 0.0, delta * (FADE_IN if st[0] else FADE_OUT))
		_state[id] = st
		_apply(n, float(st[1]))
	if _state.size() > alive.size():
		for id: int in _state.keys():
			if not alive.has(id):
				_state.erase(id)


static func want_on(cover: float, was_on: bool) -> bool:
	return cover >= OFF_COVER if was_on else cover > ON_COVER


static func _characters(tree: SceneTree) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for g in CHAR_GROUPS:
		for n in tree.get_nodes_in_group(g):
			if n is Node2D and is_instance_valid(n) and not _is_dead_char(n):
				out.append(n as Node2D)
	return out


static func _is_dead_char(n: Node) -> bool:
	return n.get("is_dead") == true


static func _suppressed(n: Node2D, tree: SceneTree) -> bool:
	if not n.is_visible_in_tree() or n.modulate.a < MIN_ROOT_ALPHA:
		return true
	var a: AnimatedSprite2D = n.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if a == null or not a.visible or a.self_modulate.a < MIN_ROOT_ALPHA:
		return true
	if n.get("is_invisible") == true:
		return true
	return HideBrushScript.contains(tree, n.global_position + Vector2(0.0, DepthScript.FEET_OFFSET))


func _image_of(tex: Texture2D) -> Image:
	if is_instance_valid(_depth):
		return _depth.call("_image_of", tex)
	if not _images.has(tex):
		var img: Image = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_images[tex] = img
	return _images[tex]


func body_points(n: Node2D) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a: AnimatedSprite2D = n.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if a == null or a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation):
		return out
	var key: String = "%d|%s" % [a.sprite_frames.get_instance_id(), String(a.animation)]
	if not _body_px.has(key):
		_body_px[key] = _sample_body(a.sprite_frames.get_frame_texture(a.animation, 0))
	var entry: Array = _body_px[key]
	var size: Vector2 = entry[0]
	var origin: Vector2 = a.offset - (size * 0.5 if a.centered else Vector2.ZERO)
	var xf: Transform2D = a.global_transform
	for p: Vector2 in entry[1]:
		out.append(xf * (origin + Vector2(size.x - p.x if a.flip_h else p.x, size.y - p.y if a.flip_v else p.y)))
	return out


static func _sample_body(tex: Texture2D) -> Array:
	var pts := PackedVector2Array()
	var img: Image = tex.get_image() if tex != null else null
	if img == null or img.is_empty():
		return [Vector2.ZERO, pts]
	if img.is_compressed():
		img.decompress()
	var used := Rect2(img.get_used_rect())
	for gy in range(SAMPLE_GRID.y):
		for gx in range(SAMPLE_GRID.x):
			var p: Vector2 = used.position + used.size * (Vector2(gx, gy) + Vector2(0.5, 0.5)) / Vector2(SAMPLE_GRID)
			if used.has_area() and img.get_pixelv(Vector2i(p)).a > OPAQUE_ALPHA:
				pts.append(p)
	return [Vector2(img.get_size()), pts]


static func _creature_visual(n: Node2D) -> Node2D:
	if n.has_meta("_foot_visual"):
		var v: Variant = n.get_meta("_foot_visual")
		if is_instance_valid(v):
			var body: Node = n.get_node_or_null("Sprite") if v == n else null
			return body as Node2D if body is AnimatedSprite2D else v as Node2D
	for child_name in ["Sprite2D", "AnimatedSprite2D"]:
		var c: Node = n.get_node_or_null(child_name)
		if c is Sprite2D or c is AnimatedSprite2D:
			return c as Node2D
	return null


func creature_cover(n: Node2D, points: PackedVector2Array, rect: Rect2, hit: PackedByteArray) -> PackedByteArray:
	var vis: Node2D = _creature_visual(n)
	if vis == null:
		return hit
	var sheet: Array = n.get_meta("_sil_sheet", [])
	if sheet.is_empty():
		sheet = _sheet_of(vis)
		if sheet.is_empty():
			return hit
		n.set_meta("_sil_sheet", sheet)
	var tex: Texture2D = sheet[0]
	var grid: Vector2i = sheet[1]
	var img: Image = _image_of(tex)
	if img == null or img.is_empty():
		return hit
	var cell := Vector2i(img.get_size() / grid)
	var fc := Vector2i.ZERO
	if vis is Sprite2D:
		fc = (vis as Sprite2D).frame_coords
		fc = Vector2i(fc.x % grid.x, fc.y % grid.y)
	var key := [tex, fc, grid]
	if not _used.has(key):
		_used[key] = img.get_region(Rect2i(fc * cell, cell)).get_used_rect()
	var used := Rect2(_used[key] as Rect2i)
	if not used.has_area():
		return hit
	var flip_h: bool = vis.get("flip_h")
	var size := Vector2(cell)
	var origin: Vector2 = vis.get("offset") - (size * 0.5 if vis.get("centered") else Vector2.ZERO)
	var local: Rect2 = used
	if flip_h:
		local.position.x = size.x - used.end.x
	var xf: Transform2D = vis.global_transform
	if is_zero_approx(xf.determinant()) or not (xf * Rect2(origin + local.position, local.size)).intersects(rect):
		return hit
	var inv: Transform2D = xf.affine_inverse()
	for i in range(points.size()):
		if hit[i] != 0:
			continue
		var l: Vector2 = inv * points[i] - origin
		if flip_h:
			l.x = size.x - l.x
		if used.has_point(l) and img.get_pixelv(fc * cell + Vector2i(l)).a > OPAQUE_ALPHA:
			hit[i] = 1
	return hit


static func _sheet_of(vis: Node2D) -> Array:
	if vis is Sprite2D:
		var s := vis as Sprite2D
		return [s.texture, Vector2i(maxi(s.hframes, 1), maxi(s.vframes, 1))] if s.texture != null else []
	var a := vis as AnimatedSprite2D
	if a == null or a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation) or a.sprite_frames.get_frame_count(a.animation) <= 0:
		return []
	var tex: Texture2D = a.sprite_frames.get_frame_texture(a.animation, 0)
	return [tex, Vector2i.ONE] if tex != null else []


func cover_of(n: Node2D, depths: Array, tree: SceneTree) -> float:
	var points: PackedVector2Array = body_points(n)
	var total: int = points.size()
	if total == 0:
		return 0.0
	var rect := Rect2(points[0], Vector2.ZERO)
	for p: Vector2 in points:
		rect = rect.expand(p)
	rect = rect.grow(0.5)
	var feet_y: float = DepthScript.feet_of(n).y
	var hit := PackedByteArray()
	hit.resize(total)
	for d in depths:
		if is_instance_valid(d) and d.has_method("front_cover_points"):
			_depth = d
			hit = d.call("front_cover_points", points, rect, feet_y, hit)
	var share: float = float(hit.count(1)) / float(total)
	if share > ON_COVER:
		return share
	var main: Node = get_parent()
	var center: Vector2 = rect.get_center()
	var cand: Array = EnemyQueryScript.candidates(tree, center, SCAN_RADIUS)
	for g in OCCLUDER_GROUPS:
		cand = cand + tree.get_nodes_in_group(g)
	for c in cand:
		if not is_instance_valid(c):
			continue
		var c2 := c as Node2D
		if c2 == null or c2 == n or not c2.visible or c2.get("is_dead") == true or c2.is_in_group(DECOY_GROUP):
			continue
		var p: Vector2 = c2.global_position
		if absf(p.x - center.x) > SCAN_RADIUS or absf(p.y - center.y) > SCAN_RADIUS:
			continue
		var foot: float = float(main.call("_creature_foot_y", c2)) if main != null and main.has_method("_creature_foot_y") else p.y
		if foot <= feet_y + 0.5:
			continue
		hit = creature_cover(c2, points, rect, hit)
		share = float(hit.count(1)) / float(total)
		if share > ON_COVER:
			return share
	return share


func _apply(n: Node2D, power: float) -> void:
	var s: Sprite2D = n.get_node_or_null(NODE_NAME) as Sprite2D
	if power <= 0.001:
		if s != null and s.visible:
			s.visible = false
		return
	var a: AnimatedSprite2D = n.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if a == null or a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation):
		return
	if s == null:
		s = Sprite2D.new()
		s.name = NODE_NAME
		s.z_as_relative = false
		s.z_index = SIL_Z
		var m := ShaderMaterial.new()
		m.shader = SHADER
		s.material = m
		n.add_child(s)
	s.texture = a.sprite_frames.get_frame_texture(a.animation, a.frame)
	s.centered = a.centered
	s.offset = a.offset
	s.flip_h = a.flip_h
	s.flip_v = a.flip_v
	s.position = a.position
	s.rotation = a.rotation
	s.scale = a.scale
	s.skew = a.skew
	(s.material as ShaderMaterial).set_shader_parameter("guc", power)
	s.visible = true
