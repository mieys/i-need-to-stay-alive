extends Node2D


const HudTheme := preload("res://scripts/hud_theme.gd")
const ChatEmoji := preload("res://scripts/chat_emoji.gd")
const F: Font = preload("res://assets/fonts/m5x7.ttf")

const DISPLAY_DURATION := 4.0
const FONT_SIZE := 32
const MAX_TEXT_WIDTH := 380.0
const MAX_LINES := 6
const BT := 2.0
const LINE_H := 24.0
const CAP := 14.0
const PAD_X := 12.0
const PAD_TOP := 10.0
const PAD_BOTTOM := 12.0
const TAIL_H := 6.0
const BUBBLE_BOTTOM_Y := -136.0
const TAIL := [".SSS.", "oSSSo", "oSSo.", "oSo..", "oo..."]
const TAIL_MID := [".SSSSS.", "oSSSSSo", "oSSSSSo", ".oSSSo.", ".oSSSo.", "..oSo..", "...o..."]
const EDGE_KEEP := 14.0

var _lines: PackedStringArray = PackedStringArray()
var _box: Rect2 = Rect2()
var _hide_timer: Timer = null
var max_width: float = MAX_TEXT_WIDTH
var tail_centered: bool = false


const UiHideScript := preload("res://scripts/ui_hide.gd")


func _ready() -> void:
	UiHideScript.mark_world(self)
	z_index = 65
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hide_timer = Timer.new()
	_hide_timer.one_shot = true
	_hide_timer.wait_time = DISPLAY_DURATION
	_hide_timer.timeout.connect(func(): visible = false)
	add_child(_hide_timer)


func show_message(text: String) -> void:
	if _hide_timer == null:
		return
	_lines = ChatEmoji.wrap(text, F, FONT_SIZE, max_width, BT, MAX_LINES)
	var wmax: float = 0.0
	for li: String in _lines:
		wmax = maxf(wmax, ChatEmoji.measure(li, F, FONT_SIZE, BT))
	var bw: float = ceilf((wmax + 2.0 * PAD_X) / (2.0 * BT)) * 2.0 * BT
	var bh: float = ceilf((CAP + (_lines.size() - 1) * LINE_H + PAD_TOP + PAD_BOTTOM) / BT) * BT
	_box = Rect2(-bw * 0.5, BUBBLE_BOTTOM_Y - TAIL_H - bh, bw, bh)
	visible = true
	queue_redraw()
	_hide_timer.start()


func slide_box(lo: float, hi: float) -> void:
	var half: float = _box.size.x * 0.5
	var x: float = clampf(clampf(0.0, lo + half, maxf(lo + half, hi - half)), EDGE_KEEP - half, half - EDGE_KEEP)
	var left: float = roundf((x - half) / BT) * BT
	if left != _box.position.x:
		_box.position.x = left
		queue_redraw()


func _draw() -> void:
	if _lines.is_empty():
		return
	_rr(_box, HudTheme.OUTLINE, [2, 1])
	var i2: Rect2 = _box.grow(-BT)
	_rr(i2, HudTheme.STRIPE, [1])
	draw_rect(Rect2(i2.position.x + BT, i2.position.y, i2.size.x - 2.0 * BT, BT), HudTheme.RIM_LO)
	draw_rect(Rect2(i2.position.x + BT, i2.end.y - BT, i2.size.x - 2.0 * BT, BT), HudTheme.DOCK_INSET)
	var tail: Array = TAIL_MID if tail_centered else TAIL
	var tp := Vector2(-3.5 * BT if tail_centered else _box.position.x + 6.0 * BT, _box.end.y - 2.0 * BT)
	var pal := {"o": HudTheme.OUTLINE, "S": HudTheme.STRIPE}
	for y in tail.size():
		var row: String = tail[y]
		for x in row.length():
			if pal.has(row[x]):
				draw_rect(Rect2(tp + Vector2(x, y) * BT, Vector2(BT, BT)), pal[row[x]])
	for j in _lines.size():
		var lw: float = ChatEmoji.measure(_lines[j], F, FONT_SIZE, BT)
		var base := Vector2(roundf((_box.get_center().x - lw * 0.5) / BT) * BT, _box.position.y + PAD_TOP + j * LINE_H + CAP)
		ChatEmoji.draw_line(self, F, FONT_SIZE, base, _lines[j], HudTheme.TEXT, BT, CAP)


func _rr(r: Rect2, c: Color, prof: Array) -> void:
	var n: int = prof.size()
	for i in n:
		var ins: float = float(prof[i]) * BT
		draw_rect(Rect2(r.position.x + ins, r.position.y + i * BT, r.size.x - 2.0 * ins, BT), c)
		draw_rect(Rect2(r.position.x + ins, r.end.y - (i + 1) * BT, r.size.x - 2.0 * ins, BT), c)
	draw_rect(Rect2(r.position.x, r.position.y + n * BT, r.size.x, r.size.y - 2.0 * n * BT), c)


static func wrap_text(text: String, font: Font, font_size: int, max_width: float) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for paragraph: String in text.split("\n"):
		var line: String = ""
		for word: String in paragraph.split(" ", false):
			var candidate: String = word if line == "" else line + " " + word
			if _text_width(font, candidate, font_size) <= max_width:
				line = candidate
				continue
			if line != "":
				lines.append(line)
			var chunk: String = ""
			for ch: String in word:
				if chunk != "" and _text_width(font, chunk + ch, font_size) > max_width:
					lines.append(chunk)
					chunk = ""
				chunk += ch
			line = chunk
		lines.append(line)
	if lines.size() > MAX_LINES:
		lines = lines.slice(0, MAX_LINES)
		lines[MAX_LINES - 1] = lines[MAX_LINES - 1].rstrip(" ") + "..."
	return "\n".join(lines)


static func _text_width(font: Font, s: String, font_size: int) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
