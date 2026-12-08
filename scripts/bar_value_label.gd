extends Control


const FONT_PATH := "res://assets/fonts/m5x7.ttf"
const SIZES: Array[int] = [32, 24, 16]
const CAP_RATIO := 7.0 / 16.0
const PAD_X := 8.0
const PAD_Y := 4.0
const TEXT_COLOR := Color(1.0, 1.0, 1.0, 1.0)
const OUTLINE_COLOR := Color(0, 0, 0, 1)

static var _font: Font = null

var max_font: int = 32
var text: String = "":
	set(v):
		if v != text:
			text = v
			queue_redraw()


static func font() -> Font:
	if _font == null:
		_font = load(FONT_PATH) as Font
	return _font


static func pick_size(str_: String, avail_w: float, avail_h: float, max_fs: int = 32) -> int:
	for fs in SIZES:
		if fs > max_fs:
			continue
		var w: float = font().get_string_size(str_, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w <= avail_w and roundf(float(fs) * CAP_RATIO) + PAD_Y <= avail_h:
			return fs
	return SIZES[SIZES.size() - 1]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	if text.is_empty():
		return
	var fs: int = pick_size(text, size.x - PAD_X * 2.0, size.y, max_font)
	var f: Font = font()
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var cap: float = roundf(float(fs) * CAP_RATIO)
	var pos := Vector2(roundf((size.x - tw) * 0.5), roundf((size.y + cap) * 0.5))
	var o: float = 1.0 if fs <= 24 else float(maxi(1, int(roundf(float(fs) / 16.0))))
	for off in [Vector2(0.0, -o), Vector2(-o, 0.0), Vector2(o, 0.0), Vector2(0.0, o)]:
		draw_string(f, pos + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OUTLINE_COLOR)
	draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TEXT_COLOR)
