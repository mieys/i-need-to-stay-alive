extends Node


const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")
const FireLightScript := preload("res://scripts/kale_mesale_isik.gd")
const ATLAS_PATH := "res://assets/map/kale_sus/sus.png"
const STATUE_PATH := "res://assets/map/kale_sus/alevli_heykel.png"
const WALL_FIRE_PATH := "res://assets/map/kale_sus/duvar_alevi.png"
const GROUP := &"kale_sus_mgr"
const MapColorGradeScript := preload("res://scripts/map_color_grade.gd")
const FIELD_PX := 8.0
const PLATEAU := "Orman parçaları 2"
const PLATEAU_TREES := "Dış orman tepe"
const PLATEAU_Z := 2
const TILE := 16.0
const PX := 4.0
const FLAT := 0
const STANDING := 1
const ON_WALL := 2
const STATUE := 3
const WALL_FIRE := 4
const FRAMES := 6
const FRAME_SEC := 0.15
const FIRE_COLOR := Color(0.36, 1.0, 0.86)
const STATUE_RADIUS := 105.0
const WALL_RADIUS := 70.0
const WALL_FOOT_LIFT := 6.0
const DEPTH_EVERY := 3
const CULL_EVERY := 8
const CULL_MARGIN := 160.0

var pieces: Array = []
var _fires: Array[Sprite2D] = []
var _tick: int = 0
var _t: float = 0.0


static func attach(root: Node, harita: Node, profile: Dictionary) -> Node:
	var list: Array = profile.get("susler", [])
	if list.is_empty() or root == null or harita == null:
		return null
	var m: Node = (load("res://scripts/kale_sus.gd") as GDScript).new()
	m.name = "KaleSus"
	root.add_child(m)
	m.call("build", root, harita, profile)
	return m


func _enter_tree() -> void:
	add_to_group(GROUP)


func build(root: Node, harita: Node, profile: Dictionary) -> void:
	var ground := Node2D.new()
	ground.name = "KaleZeminSusu"
	var plateau: Node = harita.get_node_or_null("Orman parçaları/" + PLATEAU)
	if plateau != null:
		plateau.add_sibling(ground)
	else:
		harita.add_child(ground)
	var stain_path: String = str(profile.get("zemin_lekesi", ""))
	if stain_path != "" and ResourceLoader.exists(stain_path):
		var stain := Sprite2D.new()
		stain.name = "LanetLekesi"
		stain.texture = load(stain_path) as Texture2D
		stain.centered = false
		stain.scale = Vector2.ONE * (TILE / PX)
		stain.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ground.add_child(stain)
	var hill: Array = profile.get("tepe_lekesi", [])
	if hill.size() == 2 and ResourceLoader.exists(str(hill[0])):
		var cap := Sprite2D.new()
		cap.name = "TepeLekesi"
		cap.texture = load(str(hill[0])) as Texture2D
		cap.centered = false
		cap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cap.z_index = PLATEAU_Z
		cap.position = hill[1]
		ground.add_child(cap)
	var hill_trees := harita.get_node_or_null("Orman parçaları/" + PLATEAU_TREES) as CanvasItem
	if hill_trees != null:
		hill_trees.z_index = PLATEAU_Z
	var field_path: String = str(profile.get("lanet_alani", ""))
	if field_path != "" and ResourceLoader.exists(field_path):
		_curse(harita, load(field_path) as Texture2D)
		_curse.call_deferred(harita, load(field_path) as Texture2D)
	var atlas := load(ATLAS_PATH) as Texture2D
	var statue := load(STATUE_PATH) as Texture2D
	var wall_fire := load(WALL_FIRE_PATH) as Texture2D
	var parts: Dictionary = profile.get("sus_parcalar", {})
	for q: Array in profile.get("susler", []):
		var kind: int = q[3]
		var s := Sprite2D.new()
		s.name = "Sus_%s_%d" % [q[0], pieces.size()]
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if kind == STATUE or kind == WALL_FIRE:
			s.texture = statue if kind == STATUE else wall_fire
			s.hframes = FRAMES
			_fires.append(s)
		else:
			s.texture = atlas
			s.region_enabled = true
			s.region_rect = parts[q[0]]
		var at: Vector2 = q[1]
		var size: Vector2 = Vector2(s.texture.get_width() / float(FRAMES), s.texture.get_height()) if s.hframes > 1 else s.region_rect.size
		if kind == FLAT:
			ground.add_child(s)
			s.position = at
			continue
		root.add_child(s)
		s.global_position = at
		var foot: float = float(q[2])
		if kind == ON_WALL or kind == WALL_FIRE:
			foot -= WALL_FOOT_LIFT
		s.add_to_group("ysort_props")
		s.set_meta("_foot_visual", s)
		s.set_meta("_foot_local", foot - at.y)
		pieces.append({"node": s, "x": at.x + size.x * 0.5, "base": foot, "top": at.y, "half": size.x * 0.5, "rect": Rect2(at, size)})
		if s.hframes > 1:
			s.frame = int(absf(at.x + at.y) / 8.0) % FRAMES
			var light: Node2D = FireLightScript.new()
			light.set("glow_color", FIRE_COLOR)
			light.set("glow_radius", STATUE_RADIUS if kind == STATUE else WALL_RADIUS)
			light.position = Vector2(size.x * 0.5, size.y * (0.3 if kind == STATUE else 0.5))
			s.add_child(light)


func _curse(harita: Node, field: Texture2D) -> void:
	if is_instance_valid(harita) and field != null:
		MapColorGradeScript.set_curse(harita, field, field.get_size() * FIELD_PX)


func _process(delta: float) -> void:
	_tick += 1
	_t += delta
	if _t >= FRAME_SEC:
		_t = fmod(_t, FRAME_SEC)
		for s: Sprite2D in _fires:
			if s.visible:
				s.frame = (s.frame + 1) % FRAMES
	if _tick % CULL_EVERY == 1:
		_cull()
	if _tick % DEPTH_EVERY == 0:
		_sort_depth()


func _cull() -> void:
	var vp: Viewport = get_viewport()
	var view: Rect2 = vp.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	view = view.grow(CULL_MARGIN)
	for p: Dictionary in pieces:
		var on: bool = view.intersects(p["rect"])
		var n: Sprite2D = p["node"]
		if n.visible != on:
			n.visible = on


func _sort_depth() -> void:
	var chars: Array[Vector4] = []
	var ready: bool = false
	for p: Dictionary in pieces:
		var n: Sprite2D = p["node"]
		if not n.visible:
			continue
		if not ready:
			chars = DepthOccludersScript.collect_characters(get_tree())
			ready = true
		n.z_index = 2 if covered(chars, p) else 0


static func covered(chars: Array[Vector4], p: Dictionary) -> bool:
	for c: Vector4 in chars:
		if c.y < p["base"] and c.y > p["top"] and absf(c.x - p["x"]) < p["half"] + c.z:
			return true
	return false
