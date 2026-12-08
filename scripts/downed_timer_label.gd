extends Label


const OverheadBarScript := preload("res://scripts/overhead_bar.gd")
const LABEL_SIZE := Vector2(120.0, 34.0)


const UiHideScript := preload("res://scripts/ui_hide.gd")


func _ready() -> void:
	UiHideScript.mark_world(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 32)
	size = LABEL_SIZE
	position = Vector2(-LABEL_SIZE.x * 0.5, OverheadBarScript.CHARACTER_Y_OFFSET + OverheadBarScript.HEIGHT * 0.5 - size.y * 0.5)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_color_override("font_color", Color(1.0, 0.35, 0.3, 1.0))
	add_theme_constant_override("outline_size", 4)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	visible = false


func set_remaining_seconds(seconds: float) -> void:
	if seconds <= 0.0:
		visible = false
		return
	visible = true
	text = "%ds" % int(ceil(seconds))
