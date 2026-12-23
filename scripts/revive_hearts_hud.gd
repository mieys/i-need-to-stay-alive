extends Control
class_name ReviveHeartsHUD


const MAX_REVIVES := 5
const BASE_SLOTS := 3
var revives_remaining: int = 3
var _slots_shown: int = BASE_SLOTS
var _regen_left: float = -1.0
var _regen_label: Label = null

func _ready() -> void:
	custom_minimum_size = Vector2(90, 32)
	size = Vector2(90, 32)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_regen_label = Label.new()
	_regen_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.style_label(_regen_label, 24, Color(1.0, 0.72, 0.76), 3)
	_regen_label.position = Vector2(0.0, 28.0)
	_regen_label.visible = false
	add_child(_regen_label)
	queue_redraw()


func _process(_delta: float) -> void:
	var left: float = GameManager.get_local_revive_regen_left()
	if _dock_mode:
		_process_dock(left)
		return
	var shown: bool = left >= 0.0
	if shown != _regen_label.visible:
		_regen_label.visible = shown
	if shown:
		var secs: int = int(ceil(left))
		var text: String = "%d:%02d" % [secs / 60, secs % 60]
		var rate: float = GameManager.get_local_revive_regen_rate()
		if rate > 1.01:
			text += " x%.1f" % rate
		if _regen_label.text != text:
			_regen_label.text = text
	if absf(left - _regen_left) >= 0.5 or (left < 0.0) != (_regen_left < 0.0):
		_regen_left = left
		queue_redraw()

const DOCK_FONT: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const DOCK_FONT_SIZE := 18
const DOCK_CAP := 14.0
const DOCK_H := 30.0
const DOCK_PAD := 9.0
const DOCK_HEART := Vector2(18.0, 16.0)
const DOCK_HEART_GAP := 6.0
const DOCK_TIME_GAP := 9.0
const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTrayKit := preload("res://scripts/hud_tray_kit.gd")
const HEART_TEX: Array[Texture2D] = [
	preload("res://assets/ui/house_bar/heart_small_red_0.png"),
	preload("res://assets/ui/house_bar/heart_small_red_25.png"),
	preload("res://assets/ui/house_bar/heart_small_red_50.png"),
	preload("res://assets/ui/house_bar/heart_small_red_75.png"),
	preload("res://assets/ui/house_bar/heart_small_red_100.png"),
]
const DOCK_TIMER_BOOST := HudTheme.GOOD
var _dock_mode: bool = false
var _dock_text: String = ""
var _dock_color: Color = HudTheme.TEXT
var _dock_box: StyleBox = null


func set_dock_mode(on: bool) -> void:
	if on == _dock_mode:
		return
	_dock_mode = on
	if on:
		custom_minimum_size = Vector2.ZERO
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_dock_box = HudTrayKit.plate("normal")
		if _regen_label:
			_regen_label.visible = false
	queue_redraw()


func _process_dock(left: float) -> void:
	var text: String = ""
	var color: Color = HudTheme.TEXT
	if left >= 0.0:
		var secs: int = int(ceil(left))
		text = "%d:%02d" % [secs / 60, secs % 60]
		if GameManager.get_local_revive_regen_rate() > 1.01:
			color = DOCK_TIMER_BOOST
	if text != _dock_text or color != _dock_color or absf(left - _regen_left) >= 0.5 or (left < 0.0) != (_regen_left < 0.0):
		_dock_text = text
		_dock_color = color
		_regen_left = left
		queue_redraw()


static func heart_step(fill: float) -> int:
	return clampi(int(floorf(fill * 4.0)), 0, 3)


func _dock_time_w() -> float:
	return DOCK_FONT.get_string_size(_dock_text, HORIZONTAL_ALIGNMENT_LEFT, -1, DOCK_FONT_SIZE).x if _dock_text != "" else 0.0


func _draw_dock(slots: int) -> void:
	var hearts_w: float = float(slots) * DOCK_HEART.x + float(slots - 1) * DOCK_HEART_GAP
	var w: float = hearts_w + 2.0 * DOCK_PAD
	if _dock_text != "":
		w += DOCK_TIME_GAP + _dock_time_w()
	w = ceilf(w / 3.0) * 3.0
	var x: float = size.x - w
	draw_style_box(_dock_box, Rect2(x, 0.0, w, DOCK_H))
	for i in slots:
		var step: int = 4 if i < revives_remaining else 0
		if i == revives_remaining and _regen_left >= 0.0:
			step = heart_step(1.0 - _regen_left / GameManager.revive_regen_interval(revives_remaining))
		var p := Vector2(x + DOCK_PAD + float(i) * (DOCK_HEART.x + DOCK_HEART_GAP), 6.0)
		draw_texture_rect(HEART_TEX[step], Rect2(p, DOCK_HEART), false)
	if _dock_text == "":
		return
	var base := Vector2(x + DOCK_PAD + hearts_w + DOCK_TIME_GAP, floorf((DOCK_H + DOCK_CAP) * 0.5) - 1.0)
	draw_string_outline(DOCK_FONT, base, _dock_text, HORIZONTAL_ALIGNMENT_LEFT, -1, DOCK_FONT_SIZE, 6, HudTheme.OUTLINE)
	draw_string(DOCK_FONT, base, _dock_text, HORIZONTAL_ALIGNMENT_LEFT, -1, DOCK_FONT_SIZE, _dock_color)


func set_regen_label_position(p: Vector2) -> void:
	if _regen_label:
		_regen_label.position = p


func is_regen_visible() -> bool:
	return _regen_label != null and _regen_label.visible


func set_revives(count: int) -> void:
	revives_remaining = clamp(count, 0, MAX_REVIVES)
	_slots_shown = maxi(_slots_shown, revives_remaining)
	queue_redraw()

const HEART_ROWS: Array[String] = [
	"..XXX.XXX..",
	".XXXXXXXXX.",
	"XXXXXXXXXXX",
	"XXXXXXXXXXX",
	"XXXXXXXXXXX",
	".XXXXXXXXX.",
	"..XXXXXXX..",
	"...XXXXX...",
	"....XXX....",
	".....X.....",
]
const PX := 2.0
const HEART_SPACING := 26.0
const C_OUTLINE := Color(0.16, 0.04, 0.07, 1.0)
const C_BASE := Color(0.9, 0.2, 0.28, 1.0)
const C_LIGHT := Color(1.0, 0.46, 0.5, 1.0)
const C_SHADE := Color(0.62, 0.09, 0.19, 1.0)
const C_SHINE := Color(1.0, 0.92, 0.9, 1.0)
const C_EMPTY := Color(0.2, 0.18, 0.22, 0.85)
const C_EMPTY_LIGHT := Color(0.34, 0.31, 0.36, 0.85)
const C_REGEN := Color(0.78, 0.34, 0.42, 1.0)


static func _in_heart(x: int, y: int) -> bool:
	return y >= 0 and y < HEART_ROWS.size() and x >= 0 and x < HEART_ROWS[y].length() and HEART_ROWS[y][x] == "X"


func _draw() -> void:
	var slots: int = maxi(BASE_SLOTS, maxi(_slots_shown, mini(GameManager.max_revives, MAX_REVIVES)))
	if _dock_mode:
		_draw_dock(slots)
		return
	var spacing: float = 22.0 if slots > BASE_SLOTS else HEART_SPACING
	if slots >= 5:
		spacing = 17.0
	var left: float = 2.0 if slots > BASE_SLOTS else 4.0
	for i in range(slots):
		var active: bool = i < revives_remaining
		var pos := Vector2(left + float(i) * spacing, 4.0)
		var fill: float = 0.0
		if i == revives_remaining and _regen_left >= 0.0:
			fill = clampf(1.0 - _regen_left / GameManager.revive_regen_interval(revives_remaining), 0.0, 1.0)
		_draw_pixel_heart(pos, active, fill)


func _draw_pixel_heart(pos: Vector2, active: bool, regen_fill: float = 0.0) -> void:
	var h: int = HEART_ROWS.size()
	for y in range(h):
		for x in range(HEART_ROWS[y].length()):
			if _in_heart(x, y):
				draw_rect(Rect2(pos + Vector2(x + 1, y + 1) * PX, Vector2(PX, PX)), Color(0, 0, 0, 0.35))
	for y in range(h):
		var row_filled: bool = regen_fill > 0.0 and float(h - y) <= regen_fill * float(h) + 0.001
		for x in range(HEART_ROWS[y].length()):
			if not _in_heart(x, y):
				continue
			var edge: bool = not (_in_heart(x - 1, y) and _in_heart(x + 1, y) and _in_heart(x, y - 1) and _in_heart(x, y + 1))
			var c: Color
			if edge:
				c = C_OUTLINE
			elif active:
				if not _in_heart(x + 2, y) or not _in_heart(x, y + 2) or not _in_heart(x + 1, y + 1):
					c = C_SHADE
				elif x + y <= 5:
					c = C_LIGHT
				else:
					c = C_BASE
				if (x == 2 and y == 2) or (x == 3 and y == 2) or (x == 2 and y == 3):
					c = C_SHINE
			elif row_filled:
				c = C_REGEN
			else:
				c = C_EMPTY_LIGHT if (x + y <= 5) else C_EMPTY
			draw_rect(Rect2(pos + Vector2(x, y) * PX, Vector2(PX, PX)), c)
