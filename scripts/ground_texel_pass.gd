extends Sprite2D


const LAYER_BIT := 1 << 19
const NODE_NAME := "ZeminDunyaPikseli"
const PARENT_NAME := "Yer"
const ZEMIN_KATMANLARI: Array[String] = ["Zemin Toprak", "Çimen gölge", "Zemin Çimen", "Zemin Çimen 2"]
const MARGIN := 8
const MAX_PIXEL_RATIO := 0.6
const GROUP := &"ground_texel_pass"
const MapColorGradeScript := preload("res://scripts/map_color_grade.gd")
const DETAIL_LAYER_PATHS: Array[String] = ["Yer/Zemin Toprak", "Yer/Zemin Çimen", "Yer/Zemin Çimen 2", "Su/Su ayrıntılar 2"]

var enabled: bool = true
var _sub: SubViewport = null
var _layers: Array[CanvasItem] = []
var _on: bool = false
var _detail_materials: Dictionary = {}
const PLATEAU_LAYER_PATH := "Orman parçaları/Orman parçaları 2"
var _plateau_material: ShaderMaterial = null


static func attach(harita: Node) -> Node:
	var yer: Node = harita.get_node_or_null(PARENT_NAME) if harita else null
	if yer == null or yer.get_node_or_null(NODE_NAME) != null:
		return null
	var layers: Array[CanvasItem] = []
	for n: String in ZEMIN_KATMANLARI:
		var ci := yer.get_node_or_null(n) as CanvasItem
		if ci:
			layers.append(ci)
	if layers.is_empty():
		return null
	var pass_node: Sprite2D = load("res://scripts/ground_texel_pass.gd").new()
	pass_node.name = NODE_NAME
	pass_node._layers = layers
	yer.add_child(pass_node)
	yer.move_child(pass_node, layers[0].get_index())
	return pass_node


func _ready() -> void:
	process_priority = 997
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	_sub = SubViewport.new()
	_sub.name = "ZeminGorunumu"
	_sub.world_2d = get_viewport().world_2d
	_sub.transparent_bg = true
	_sub.disable_3d = true
	_sub.canvas_cull_mask = LAYER_BIT
	_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sub)
	texture = _sub.get_texture()
	visible = false
	var anc := get_parent() as CanvasItem
	while anc:
		anc.visibility_layer |= LAYER_BIT
		anc = anc.get_parent() as CanvasItem
	add_to_group(GROUP)
	var harita: Node = get_parent().get_parent()
	for path: String in DETAIL_LAYER_PATHS:
		var ci := harita.get_node_or_null(path) as CanvasItem
		if ci and ci.material:
			_detail_materials[ci] = ci.material
			MapColorGradeScript.apply_calm(ci.material)
	var plateau := harita.get_node_or_null(PLATEAU_LAYER_PATH) as CanvasItem
	if plateau:
		_plateau_material = plateau.material as ShaderMaterial
	UISound.graphics_changed.connect(_apply_detail)
	_apply_detail()


func is_on() -> bool:
	return _on


func _apply_detail() -> void:
	for ci: CanvasItem in _detail_materials:
		if is_instance_valid(ci):
			var off: ShaderMaterial = MapColorGradeScript.water_plain_material() if ci.name == "Su ayrıntılar 2" else (MapColorGradeScript.dirt_plain_material() if ci.name == "Zemin Toprak" else MapColorGradeScript.plain_material())
			ci.material = _detail_materials[ci] if UISound.gfx_ground_detail else off
	if _plateau_material:
		_plateau_material.set_shader_parameter("cim_efekt", 1.0 if UISound.gfx_ground_detail else 0.0)


func _exit_tree() -> void:
	_set_on(false)
	if UISound.graphics_changed.is_connected(_apply_detail):
		UISound.graphics_changed.disconnect(_apply_detail)


func _set_on(on: bool) -> void:
	if on == _on:
		return
	_on = on
	for ci: CanvasItem in _layers:
		if is_instance_valid(ci):
			ci.visibility_layer = LAYER_BIT if on else 1
	var vp: Viewport = get_viewport()
	if vp:
		vp.canvas_cull_mask = (vp.canvas_cull_mask & ~LAYER_BIT) if on else (vp.canvas_cull_mask | LAYER_BIT)
	visible = on
	if _sub:
		_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _process(_delta: float) -> void:
	var vp: Viewport = get_viewport()
	var screen: Vector2 = vp.get_visible_rect().size
	var inv: Transform2D = vp.get_canvas_transform().affine_inverse()
	var a: Vector2 = inv * Vector2.ZERO
	var b: Vector2 = inv * screen
	var tl := Vector2(minf(a.x, b.x), minf(a.y, b.y))
	var world: Vector2 = (a - b).abs()
	var want := Vector2i(ceili(world.x) + MARGIN * 2 + 1, ceili(world.y) + MARGIN * 2 + 1)
	var ok: bool = enabled and screen.x > 0.0 and float(want.x * want.y) <= screen.x * screen.y * MAX_PIXEL_RATIO
	_set_on(ok)
	if not ok:
		return
	if _sub.size != want:
		_sub.size = want
	var grid: Vector2 = get_parent().global_position if get_parent() is Node2D else Vector2.ZERO
	var frac := grid - grid.floor()
	var origin: Vector2 = (tl - frac).floor() + frac - Vector2(MARGIN, MARGIN)
	_sub.canvas_transform = Transform2D(0.0, -origin)
	global_transform = Transform2D(0.0, origin)
