extends Control


const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTrayKit := preload("res://scripts/hud_tray_kit.gd")
const FONT: FontFile = preload("res://assets/fonts/m5x7.ttf")
const FS := 32
const NUM_FONT: FontFile = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const NUM_FS := 18
const CAP := 14.0
const PAD := 15.0
const MIN_W := 30.0
const P := 3.0
const EDGE := 2.0
const VEIL_ALPHA := 0.45
const RING: Array[Vector2] = [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]

const SHADOW: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1)]

var key: String = ""
var down: bool = false
var numeric: bool = false
static var _boxes: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_key(t: String) -> void:
	if t == key:
		return
	key = t
	queue_redraw()


func set_numeric(on: bool) -> void:
	if on == numeric:
		return
	numeric = on
	queue_redraw()


func set_down(on: bool) -> void:
	if on == down:
		return
	down = on
	queue_redraw()


func fit_width(min_w: float = MIN_W) -> float:
	return maxf(min_w, ceilf((_text_w() + PAD) / 6.0) * 6.0)


func _text_w() -> float:
	return _font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs()).x


func _font() -> FontFile:
	return NUM_FONT if numeric else FONT


func _fs() -> int:
	return NUM_FS if numeric else FS


static func _box(state: String) -> StyleBox:
	if not _boxes.has(state):
		_boxes[state] = HudTrayKit.plate(state)
	return _boxes[state]


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(_box("pressed" if down else "normal"), r)
	if down:
		draw_rect(r.grow(-P), Color(HudTheme.OUTLINE, VEIL_ALPHA))
	var top: float = floorf((size.y - CAP) * 0.5) - 1.0 + (EDGE if down else 0.0)
	var base := Vector2(roundf((size.x - _text_w() + EDGE) * 0.5), top + CAP)
	for o: Vector2 in RING if size.y >= MIN_W else SHADOW:
		draw_string(_font(), base + o * EDGE, key, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(), HudTheme.OUTLINE)
	draw_string(_font(), base, key, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(), HudTheme.DIM if down else HudTheme.TEXT)
