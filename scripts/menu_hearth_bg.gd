extends RefCounted


const HT := preload("res://scripts/hud_theme.gd")
const CampScene := preload("res://scripts/menu_camp_scene.gd")
const BgBlur := preload("res://scripts/menu_bg_blur.gd")
const DIM_COLOR := HT.DEEP
const DIM_DESKTOP := 0.3


static func add_to(root: Control, dim: float = 0.0) -> Control:
	var layer := Control.new()
	layer.name = "BackgroundImage"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.clip_contents = true
	root.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stage)
	stage.size = CampScene.SCREEN
	CampScene.build(stage, false)
	BgBlur.add_to(layer)
	if dim > 0.0:
		var shade := ColorRect.new()
		shade.color = Color(DIM_COLOR, dim)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(shade)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.resized.connect(func() -> void: _fit(layer, stage))
	_fit(layer, stage)
	return layer


static func _fit(layer: Control, stage: Control) -> void:
	if not is_instance_valid(stage) or layer.size.x < 1.0:
		return
	var s: float = maxf(layer.size.x / CampScene.SCREEN.x, layer.size.y / CampScene.SCREEN.y)
	stage.scale = Vector2(s, s)
	stage.position = ((layer.size - CampScene.SCREEN * s) * 0.5).floor()
