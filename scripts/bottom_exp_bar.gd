extends Control


const BAR_HEIGHT := 10.0
const OUTLINE := 1.0
const HudTheme := preload("res://scripts/hud_theme.gd")
const C_BG := HudTheme.INSET
const C_OUTLINE := HudTheme.RIM
const C_FILL := Color(0.6, 0.33, 0.93, 1.0)
const C_SHINE := Color(0.82, 0.66, 1.0, 0.9)
const C_FLASH := Color(0.95, 0.86, 1.0, 1.0)

var _display_ratio: float = 0.0
var _target_ratio: float = 0.0
var _tween: Tween = null

var _flash_alpha: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -BAR_HEIGHT
	offset_bottom = 0.0
	offset_left = 0.0
	offset_right = 0.0
	resized.connect(queue_redraw)
	queue_redraw()


func set_xp(current: float, needed: float) -> void:
	var ratio: float = clamp(current / max(needed, 0.001), 0.0, 1.0)
	var leveled_up: bool = ratio < _target_ratio - 0.001
	_target_ratio = ratio
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_OUT)
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.tween_method(_set_display_ratio, _display_ratio, _target_ratio, 0.45)
	if leveled_up:
		_flash_alpha = 1.0
		var flash_tween := create_tween()
		flash_tween.tween_method(_set_flash_alpha, 1.0, 0.0, 0.6)
	queue_redraw()


func _set_display_ratio(v: float) -> void:
	_display_ratio = v
	queue_redraw()


func _set_flash_alpha(v: float) -> void:
	_flash_alpha = v
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = BAR_HEIGHT

	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), C_BG)

	draw_rect(Rect2(Vector2(0, 0), Vector2(w, OUTLINE)), C_OUTLINE)

	if _display_ratio > 0.0:
		var fill_w: float = round(w * _display_ratio)
		var fill_rect := Rect2(Vector2(0, OUTLINE), Vector2(fill_w, h - OUTLINE))
		draw_rect(fill_rect, C_FILL)
		draw_rect(Rect2(Vector2(0, OUTLINE), Vector2(fill_w, max(1.0, h * 0.25))), C_SHINE)
		for i in range(1, 10):
			var seg_x: float = round(w * (i / 10.0))
			if seg_x <= fill_w:
				draw_line(Vector2(seg_x, OUTLINE), Vector2(seg_x, h), Color(0, 0, 0, 0.18), 1.0)

	if _flash_alpha > 0.0:
		draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(C_FLASH.r, C_FLASH.g, C_FLASH.b, 0.35 * _flash_alpha))
