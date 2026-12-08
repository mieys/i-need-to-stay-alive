extends Label

const UiHideScript := preload("res://scripts/ui_hide.gd")
const OverheadBarScript := preload("res://scripts/overhead_bar.gd")
const WIDTH := 220.0
const FONT_SIZE := 32

func _ready() -> void:
	UiHideScript.mark_world(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", Color(1.0, 0.95, 0.75, 1.0))
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	size = Vector2(WIDTH, 0.0)
	position = Vector2(-WIDTH * 0.5, OverheadBarScript.CHARACTER_Y_OFFSET - OverheadBarScript.NAME_GAP - size.y)
