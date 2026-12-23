extends Button


const HT := preload("res://scripts/hud_theme.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const NUM_FONT := preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const BAG := preload("res://assets/ui/kit/hud_icon_bag.png")
const COIN := preload("res://assets/pickups/gold/gold_coin.png")
const GRAIN := preload("res://assets/ui/panel_doku/ahsap_damar_paket_3x.png")
const PX := 3.0
const LIP := 12.0
const SINK := 9.0
const RISE := 3.0
const CORNERS := {3: [3, 1, 1], 2: [2, 1]}
const PAD := 48.0
const MIN_SIZE := Vector2(285, 93)
const MIN_SIZE_PHONE := Vector2(460, 160)

var caption: String = ""
var price: int = 0
var gold: bool = false
var _font: Font = null
var _u: float = 1.0
var _shine: Control = null
var _shine_jobs: Array = []
var _time: float = 0.0


func _init() -> void:
	UiAnim.skip(self)


func setup(text_: String, primary: bool, refund: int, blocked: bool, phone: bool) -> void:
	caption = text_
	gold = primary
	price = refund
	disabled = blocked
	_u = 2.0 if phone else 1.0
	focus_mode = Control.FOCUS_NONE if phone else Control.FOCUS_ALL
	_font = UIKit.theme().default_font
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var base: Vector2 = MIN_SIZE_PHONE if phone else MIN_SIZE
	custom_minimum_size = Vector2(maxf(base.x, ceilf((_content_width() + PAD) / PX) * PX), base.y)
	size = custom_minimum_size
	_shine = Control.new()
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.clip_contents = true
	_shine.draw.connect(_draw_shine)
	add_child(_shine)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _hot():
		return
	_time += delta
	queue_redraw()


func _hot() -> bool:
	return not disabled and (is_hovered() or has_focus())


func _fs() -> int:
	return int(48.0 * _u)


func _text_w(s: String, fs: int, font: Font = _font) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _bag_px() -> float:
	return 96.0 if _u > 1.0 else 64.0


func _coin_px() -> float:
	return 80.0 if _u > 1.0 else 48.0


func _content_width() -> float:
	if disabled:
		return _text_w(caption, int(32.0 * _u))
	var w: float = _text_w(caption, _fs())
	if gold:
		return w + _bag_px() + 12.0 * _u
	return w + 18.0 * _u + _coin_px() + 6.0 * _u + _text_w("+%d" % price, int(27.0 * _u), NUM_FONT)


func _draw() -> void:
	var held: bool = not disabled and get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var hot: bool = _hot() and not held
	var top: float = -RISE if hot else 0.0
	var down: float = SINK if held else 0.0
	var w: float = size.x
	var h: float = size.y
	var pal: Dictionary = HT.PLANK_BTN_OFF if disabled else (HT.PLANK_BTN if gold else HT.PLANK_BTN_DARK)
	_shape(Rect2(3, top + 6, w - 6, h + 3), 3, Color(0, 0, 0, 0.4))
	_shape(Rect2(0, top + down, w, h - down), 3, HT.OUTLINE)
	_shape(Rect2(3, top + 3 + down, w - 6, h - 6 - down), 2, pal["lip"])
	var face_h: float = h - 6.0 - LIP
	_shape(Rect2(3, top + 3 + down, w - 6, face_h), 2, pal["low"])
	_shape(Rect2(3, top + 3 + down, w - 6, face_h - 3), 2, pal["top"])
	var face := Rect2(6, top + 6 + down, w - 12, face_h - 9)
	draw_rect(face, pal["face"])
	draw_texture_rect(GRAIN, face, true)
	if hot:
		draw_rect(face, HT.PLANK_BTN_HOVER)
	_shine_jobs.clear()
	var mid: float = top + 3.0 + down + roundf(face_h * 0.5)
	if disabled:
		var fs: int = int(32.0 * _u)
		_outlined(_font, Vector2(roundf((w - _text_w(caption, fs)) * 0.5), mid + 9.0 * _u), caption, fs, HT.BAD)
	else:
		_draw_content(mid, hot)
	_shine.queue_redraw()


func _draw_content(mid: float, hot: bool) -> void:
	var x: float = roundf((size.x - _content_width()) * 0.5)
	var base: float = mid + 12.0 * _u
	var text_w: float = _text_w(caption, _fs())
	if gold:
		var bag: float = _bag_px()
		var hop: float = -absf(snappedf(sin(_time * 7.0) * 6.0, PX)) if hot else 0.0
		draw_texture_rect(BAG, Rect2(x, mid - roundf(bag * 0.5) + hop, bag, bag), false)
		_emboss(Vector2(x + bag + 12.0 * _u, base), HT.EMBOSS_GOLD)
		return
	_emboss(Vector2(x, base), HT.EMBOSS_CREAM)
	x += text_w + 18.0 * _u
	var coin: float = _coin_px()
	var f: int = int(_time * 11.0) % 5 if hot else 0
	draw_texture_rect_region(COIN, Rect2(roundf(x), mid - coin * 0.5, coin, coin), Rect2(f * 16, 0, 16, 16))
	_outlined(NUM_FONT, Vector2(roundf(x + coin + 6.0 * _u), mid + 10.0 * _u), "+%d" % price, int(27.0 * _u), HT.PRICE)


func _outlined(font: Font, at: Vector2, s: String, fs: int, col: Color) -> void:
	var p: float = PX * _u
	for off: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		draw_string(font, at + off * p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, HT.OUTLINE)
	draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _emboss(at: Vector2, tones: Array) -> void:
	var p: float = PX * _u
	draw_string(_font, at + Vector2(0, 2.0 * p), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(), HT.OUTLINE)
	_outlined(_font, at, caption, _fs(), tones[1])
	_shine.position = Vector2(0, at.y - 60.0 * _u)
	_shine.size = Vector2(size.x, 60.0 * _u - 3.0 * p)
	_shine_jobs.append([Vector2(at.x, 60.0 * _u), tones[0]])


func _draw_shine() -> void:
	for job: Array in _shine_jobs:
		_shine.draw_string(_font, job[0], caption, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(), job[1])


func _shape(r: Rect2, corner: int, col: Color) -> void:
	var steps: Array = CORNERS[corner]
	for i in steps.size():
		var inset: float = float(steps[i]) * PX
		draw_rect(Rect2(r.position.x + inset, r.position.y + i * PX, r.size.x - inset * 2.0, PX), col)
		draw_rect(Rect2(r.position.x + inset, r.end.y - (i + 1) * PX, r.size.x - inset * 2.0, PX), col)
	var edge: float = steps.size() * PX
	draw_rect(Rect2(r.position.x, r.position.y + edge, r.size.x, r.size.y - edge * 2.0), col)
