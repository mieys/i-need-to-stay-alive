extends RefCounted


const HT := preload("res://scripts/hud_theme.gd")
const PixelBox := preload("res://scripts/pixel_box.gd")
const GrainBox := preload("res://scripts/grain_box.gd")

const SB_NAMES: Array[String] = ["panel", "normal", "hover", "pressed", "hover_pressed", "disabled", "focus",
	"background", "fill", "tab_selected", "tab_unselected", "tab_hovered", "embedded_border", "panel_disabled"]

static var _cols: Dictionary = {}
static var _installed := false


static func on() -> bool:
	return HT.THIN_FRAMES


static func _sample(tex: Texture2D) -> Array:
	var key: String = tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if _cols.has(key):
		return _cols[key]
	var out: Array = [HT.INSET, HT.RIM]
	var img: Image = tex.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		var w: int = img.get_width()
		var h: int = img.get_height()
		var edge: Color = HT.RIM
		for x in range(mini(7, w - 1), -1, -1):
			var c: Color = img.get_pixel(x, h / 2)
			if c.a > 0.5:
				edge = c
				break
		out = [img.get_pixel(w / 2, h / 2), edge]
	_cols[key] = out
	return out


static func from_texture(sb: StyleBoxTexture, edge: Color = Color(0, 0, 0, 0)) -> StyleBox:
	var cols: Array = _sample(sb.texture)
	var p := PixelBox.new()
	var fill: Color = cols[0] * sb.modulate_color
	p.draw_center = fill.a > 0.02
	p.bg_color = fill
	p.border_color = (edge if edge.a > 0.0 else cols[1]) * sb.modulate_color
	p.set_border_width_all(HT.THIN_FRAME_W)
	p.set_corner_radius_all(6)
	p.grain = false
	for side in 4:
		p.set_content_margin(side, sb.get_margin(side))
	p.expand_margin_left = sb.expand_margin_left
	p.expand_margin_top = sb.expand_margin_top
	p.expand_margin_right = sb.expand_margin_right
	p.expand_margin_bottom = sb.expand_margin_bottom
	return p


static func tray(sb: StyleBoxTexture) -> StyleBox:
	var t: float = float(HT.THIN_FRAME_W)
	return GrainBox.new().setup(from_texture(sb, HT.RIM), t, t, t, t)


static func flat(sb: StyleBoxFlat) -> StyleBoxFlat:
	if not on() or sb == null:
		return sb
	var sides: Array[int] = [sb.border_width_left, sb.border_width_top, sb.border_width_right, sb.border_width_bottom]
	if sb.border_color.a <= 0.0 or sides.min() <= 0 or sides.max() <= HT.THIN_FRAME_W:
		return sb
	sb.set_border_width_all(HT.THIN_FRAME_W)
	return sb


static func install(tree: SceneTree) -> void:
	if _installed or not on() or tree == null:
		return
	_installed = true
	tree.node_added.connect(_on_node_added)


static func _on_node_added(n: Node) -> void:
	if n is Control:
		_fix_control.call_deferred(n.get_instance_id())


static func _fix_control(id: int) -> void:
	var c := instance_from_id(id) as Control
	if c == null:
		return
	for k: String in SB_NAMES:
		if not c.has_theme_stylebox_override(k):
			continue
		var sb: StyleBoxFlat = c.get_theme_stylebox(k) as StyleBoxFlat
		if sb == null:
			continue
		var sides: Array[int] = [sb.border_width_left, sb.border_width_top, sb.border_width_right, sb.border_width_bottom]
		if sb.border_color.a <= 0.0 or sides.min() <= 0 or sides.max() <= HT.THIN_FRAME_W:
			continue
		var d: StyleBoxFlat = sb.duplicate()
		d.set_border_width_all(HT.THIN_FRAME_W)
		c.add_theme_stylebox_override(k, d)
