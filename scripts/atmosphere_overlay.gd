extends CanvasLayer


const GradeShader: Shader = preload("res://shaders/atmosphere_grade.gdshader")
const AtmosphereMathRef: GDScript = preload("res://scripts/atmosphere_math.gd")
const NightGlowScript: GDScript = preload("res://scripts/night_glow.gd")
const PhysicsInterpScript: GDScript = preload("res://scripts/physics_interp.gd")

const LIGHT_DOWNSCALE := 4
const LIGHT_TEX_SIZE := 64

const PLAYER_LIGHT_RADIUS := 125.0
const PLAYER_LIGHT_ENERGY := 0.2
const PLAYER_LIGHT_COLOR := Color(1.0, 0.97, 0.92)
const GLOW_ENERGY_SCALE := 0.56
const GLOW_RADIUS_SCALE := 0.65
const GLOW_ENERGY_CAP := 0.4
const LIGHT_MAP_EVERY := 2
const PLAYER_LIGHT_OFFSET := Vector2(0.0, 6.0)
const PLAYER_GROUPS: Array[String] = ["player", "remote_players"]
const LIGHT_PROVIDER_GROUP := &"night_light_provider"
const SEGMENT_SPACING := 0.6
const SEGMENT_MAX_DOTS := 48
const MIN_LIGHT_GAIN := 0.01
const LIGHT_MAP_HEADROOM := 0.5

var _rect: ColorRect = null
var _copy: BackBufferCopy = null
var _material: ShaderMaterial = null
var _light_viewport: SubViewport = null
var _drawer: LightMapDrawer = null
var _light_gain: float = 0.0
var _player_light_k: float = 1.0
var _active: bool = false
var _has_tone: bool = false


class LightMapDrawer extends Node2D:
	var light_tex: Texture2D = null
	var lights: Array = []

	func _draw() -> void:
		for l: Array in lights:
			var c: Vector2 = l[0]
			var r: float = l[1]
			draw_texture_rect(light_tex, Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0), false, l[2])


func _ready() -> void:
	layer = 1
	process_priority = 999

	_light_viewport = SubViewport.new()
	_light_viewport.name = "LightMap"
	_light_viewport.disable_3d = true
	_light_viewport.transparent_bg = true
	_light_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	_light_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_fit_light_map(get_viewport().get_visible_rect().size)
	add_child(_light_viewport)

	_drawer = LightMapDrawer.new()
	_drawer.name = "Lights"
	_drawer.light_tex = _make_light_texture()
	_drawer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_drawer.material = add_mat
	_light_viewport.add_child(_drawer)

	_material = ShaderMaterial.new()
	_material.shader = GradeShader
	_material.set_shader_parameter("light_map", _light_viewport.get_texture())
	_material.set_shader_parameter("light_map_scale", 1.0 / LIGHT_MAP_HEADROOM)

	_copy = BackBufferCopy.new()
	_copy.name = "ScreenCopy"
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_copy.visible = false
	add_child(_copy)

	_rect = ColorRect.new()
	_rect.name = "Grade"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	_rect.visible = false
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func set_tone(colors: Array) -> void:
	_has_tone = colors.size() == 2 and OS.get_environment("HAVA_TONU") != "0"
	if not _has_tone:
		return
	var u: Dictionary = AtmosphereMathRef.tone_uniforms(colors[0], colors[1])
	for k: String in u:
		_material.set_shader_parameter(k, u[k])


static func _make_light_texture() -> ImageTexture:
	var img := Image.create(LIGHT_TEX_SIZE, LIGHT_TEX_SIZE, false, Image.FORMAT_RGBA8)
	var half: float = LIGHT_TEX_SIZE * 0.5
	for y in range(LIGHT_TEX_SIZE):
		for x in range(LIGHT_TEX_SIZE):
			var d: float = Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a: float = 0.0
			if d < 1.0:
				var k: float = 1.0 - d * d
				a = k * k
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _fit_light_map(size: Vector2) -> void:
	var wanted := Vector2i(
		maxi(1, ceili(size.x / float(LIGHT_DOWNSCALE))),
		maxi(1, ceili(size.y / float(LIGHT_DOWNSCALE))))
	if _light_viewport.size != wanted:
		_light_viewport.size = wanted


func apply(grade: Dictionary, suppressed: bool) -> void:
	if _material == null:
		return
	var identity: bool = AtmosphereMathRef.is_identity(grade)
	var tone: float = float(grade.get("tone", 0.0)) if _has_tone else 0.0
	if tone < 0.004:
		tone = 0.0
	_active = not suppressed and (not identity or tone > 0.0)
	_rect.visible = _active
	_copy.visible = _active
	if not _active:
		_light_gain = 0.0
		_light_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_light_gain = float(grade["light_gain"])
	_player_light_k = float(grade.get("player_light_k", 1.0))
	var a: Color = grade["ambient"]
	var l: Color = grade["lift"]
	_material.set_shader_parameter("tone_k", tone)
	_material.set_shader_parameter("ambient", Vector3(a.r, a.g, a.b))
	_material.set_shader_parameter("saturation", float(grade["saturation"]))
	_material.set_shader_parameter("lift", Vector3(l.r, l.g, l.b))
	_material.set_shader_parameter("light_gain", _light_gain)
	_material.set_shader_parameter("glow_gain", float(grade["glow_gain"]))
	_material.set_shader_parameter("day_glow", float(grade.get("day_glow", 0.0)))


func is_active() -> bool:
	return _active


func _process(_delta: float) -> void:
	if not _active or _light_gain < MIN_LIGHT_GAIN:
		if _light_viewport:
			_light_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var vp: Viewport = get_viewport()
	var size: Vector2 = vp.get_visible_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var xf: Transform2D = vp.get_canvas_transform()
	_material.set_shader_parameter("view_origin", xf.origin)
	_material.set_shader_parameter("view_zoom", absf(xf.get_scale().x))
	_material.set_shader_parameter("view_size", size)
	if Engine.get_process_frames() % LIGHT_MAP_EVERY != 0:
		_light_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_fit_light_map(size)
	_light_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_drawer.lights = _gather_lights(xf, Vector2(_light_viewport.size))
	_drawer.queue_redraw()
	_material.set_shader_parameter("map_origin", xf.origin)
	_material.set_shader_parameter("map_zoom", absf(xf.get_scale().x))
	_material.set_shader_parameter("map_uv_scale", Vector2.ONE / (Vector2(_light_viewport.size) * float(LIGHT_DOWNSCALE)))


func _gather_lights(xf: Transform2D, map_size: Vector2) -> Array:
	var out: Array = []
	var inv: float = 1.0 / float(LIGHT_DOWNSCALE)
	var zoom: float = absf(xf.get_scale().x)
	var tree: SceneTree = get_tree()

	for group_name: String in PLAYER_GROUPS:
		for n: Node in tree.get_nodes_in_group(group_name):
			var body := n as Node2D
			if body == null or not body.is_visible_in_tree():
				continue
			if body.get("is_indoors") == true:
				continue
			if body.get("is_dead") == true and body.get("is_downed") != true:
				continue
			var wp: Vector2 = PhysicsInterpScript.visual_position(body) + PLAYER_LIGHT_OFFSET
			if _player_light_k > 0.001:
				_push(out, (xf * wp) * inv, PLAYER_LIGHT_RADIUS * zoom * inv, PLAYER_LIGHT_COLOR * (PLAYER_LIGHT_ENERGY * _player_light_k), map_size)

	var fog: Node = tree.get_first_node_in_group("vision_fog")
	var fog_active: bool = fog != null and fog.has_method("is_active") and bool(fog.call("is_active"))
	for n: Node in tree.get_nodes_in_group(NightGlowScript.GROUP):
		var glow := n as Node2D
		if glow == null or glow.get_canvas_layer_node() != null:
			continue
		var own_cap: float = float(glow.get("energy_cap"))
		var e: float = minf(float(glow.call("current_energy")) * GLOW_ENERGY_SCALE, own_cap if own_cap > 0.0 else GLOW_ENERGY_CAP)
		if e <= 0.01:
			continue
		if bool(glow.get("hide_in_fog")) and fog_active and not bool(fog.call("is_world_pos_visible", glow.global_position)):
			continue
		var col: Color = glow.call("current_color")
		col = Color(col.r * e, col.g * e, col.b * e, 1.0)
		var r_px: float = float(glow.get("radius")) * GLOW_RADIUS_SCALE * zoom * inv
		if bool(glow.call("is_segment_light")):
			var seg: Array = glow.call("current_segment")
			if seg.size() > 2:
				var pts: Array = []
				for sp in seg:
					pts.append((xf * Vector2(sp)) * inv)
				_push_polyline(out, pts, r_px, col, map_size)
			elif seg.size() >= 2:
				_push_segment(out, (xf * Vector2(seg[0])) * inv, (xf * Vector2(seg[1])) * inv, r_px, col, map_size)
		else:
			_push(out, (xf * glow.global_position) * inv, r_px, col, map_size)
	for p: Node in tree.get_nodes_in_group(LIGHT_PROVIDER_GROUP):
		for l: Array in p.call("get_night_lights"):
			var pe: float = minf(float(l[3]) * GLOW_ENERGY_SCALE, GLOW_ENERGY_CAP)
			if pe <= 0.01:
				continue
			var pc: Color = l[2]
			_push(out, (xf * Vector2(l[0])) * inv, float(l[1]) * GLOW_RADIUS_SCALE * zoom * inv, Color(pc.r * pe, pc.g * pe, pc.b * pe, 1.0), map_size)
	return out


func _push(out: Array, center: Vector2, r: float, col: Color, map_size: Vector2) -> void:
	if r < 0.5:
		return
	if center.x < -r or center.y < -r or center.x > map_size.x + r or center.y > map_size.y + r:
		return
	out.append([center, r, Color(col.r * LIGHT_MAP_HEADROOM, col.g * LIGHT_MAP_HEADROOM, col.b * LIGHT_MAP_HEADROOM, 1.0)])


func _push_polyline(out: Array, pts: Array, r: float, col: Color, map_size: Vector2) -> void:
	var total: float = 0.0
	for i in range(1, pts.size()):
		total += Vector2(pts[i - 1]).distance_to(Vector2(pts[i]))
	var spacing: float = maxf(r * SEGMENT_SPACING, 1.0)
	var dots: int = clampi(int(ceil(total / spacing)) + 1, 2, SEGMENT_MAX_DOTS)
	var step: float = total / float(dots - 1)
	var k: float = clampf(step / (r * 16.0 / 15.0), 0.15, 1.0)
	var c := Color(col.r * k, col.g * k, col.b * k, 1.0)
	var seg_i: int = 1
	var seg_start: float = 0.0
	var seg_len: float = Vector2(pts[0]).distance_to(Vector2(pts[1]))
	for d in dots:
		var at: float = step * float(d)
		while seg_i < pts.size() - 1 and at > seg_start + seg_len:
			seg_start += seg_len
			seg_i += 1
			seg_len = Vector2(pts[seg_i - 1]).distance_to(Vector2(pts[seg_i]))
		var w: float = clampf((at - seg_start) / seg_len, 0.0, 1.0) if seg_len > 0.0 else 0.0
		_push(out, Vector2(pts[seg_i - 1]).lerp(Vector2(pts[seg_i]), w), r, c, map_size)


func _push_segment(out: Array, a: Vector2, b: Vector2, r: float, col: Color, map_size: Vector2) -> void:
	var length: float = a.distance_to(b)
	var spacing: float = maxf(r * SEGMENT_SPACING, 1.0)
	var dots: int = clampi(int(ceil(length / spacing)) + 1, 1, SEGMENT_MAX_DOTS)
	if dots == 1:
		_push(out, a, r, col, map_size)
		return
	var step: float = length / float(dots - 1)
	var k: float = clampf(step / (r * 16.0 / 15.0), 0.15, 1.0)
	var c := Color(col.r * k, col.g * k, col.b * k, 1.0)
	for i in range(dots):
		_push(out, a.lerp(b, float(i) / float(dots - 1)), r, c, map_size)
