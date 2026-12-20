extends Node2D


const HudTheme := preload("res://scripts/hud_theme.gd")

const WIDTH := 44
const HEIGHT := 5
const Y_TOP := 42
const LINGER := 0.3
const FADE_IN := 0.08
const FADE_OUT := 0.2
const FULL_PULSE := 9.0

var _ratio: float = 0.0
var _shown: float = 0.0
var _color: Color = HudTheme.ACCENT
var _holding: bool = false
var _linger_left: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	name = "HoldBar"
	visible = false
	set_process(false)


func show_progress(ratio: float, color: Color = HudTheme.ACCENT) -> void:
	_holding = true
	_linger_left = 0.0
	_ratio = clampf(ratio, 0.0, 1.0)
	_color = color
	if not visible:
		_shown = 0.0
		visible = true
		set_process(true)
	queue_redraw()


func release() -> void:
	if not visible or not _holding:
		return
	_holding = false
	_linger_left = LINGER


func cancel() -> void:
	_holding = false
	_linger_left = 0.0
	_shown = 0.0
	visible = false
	set_process(false)


func is_full() -> bool:
	return _ratio >= 1.0


func _process(delta: float) -> void:
	_t += delta
	if _holding:
		_shown = minf(1.0, _shown + delta / FADE_IN)
	else:
		_linger_left -= delta
		if _linger_left <= 0.0:
			_shown = maxf(0.0, _shown - delta / FADE_OUT)
			if _shown <= 0.0:
				cancel()
				return
	modulate.a = _shown
	queue_redraw()


func _px(x: int, y: int, w: int, h: int, c: Color) -> void:
	if w > 0 and h > 0:
		draw_rect(Rect2(x, y, w, h), c)


func _draw() -> void:
	if not visible:
		return
	var x0: int = -WIDTH / 2
	var y0: int = Y_TOP
	var w: int = WIDTH
	var h: int = HEIGHT
	var full: bool = _ratio >= 1.0
	var pulse: float = 0.5 + 0.5 * sin(_t * FULL_PULSE)
	_px(x0 - 1, y0 + h + 2, w + 2, 1, Color(0, 0, 0, 0.35))
	_px(x0 - 1, y0 - 2, w + 2, h + 4, HudTheme.OUTLINE)
	_px(x0 - 2, y0 - 1, w + 4, h + 2, HudTheme.OUTLINE)
	_px(x0, y0, w, h, HudTheme.INSET)
	_px(x0, y0, w, 1, HudTheme.DEEP)
	_px(x0, y0 + h - 1, w, 1, HudTheme.PLATE_ON)
	var fw: int = int(round(float(w) * _ratio))
	if _ratio > 0.0:
		fw = clampi(fw, 1, w)
	if fw > 0:
		var col: Color = _color
		if full:
			col = col.lerp(HudTheme.PICK_FRAME_HI, 0.35 + 0.4 * pulse)
		_px(x0, y0, fw, h, col)
		_px(x0, y0, fw, 1, col.lightened(0.4))
		_px(x0, y0 + h - 1, fw, 1, col.darkened(0.35))
		if not full and fw >= 2:
			_px(x0 + fw - 1, y0 + 1, 1, h - 2, col.lightened(0.7))
	for i in range(1, 4):
		var tx: int = x0 + int(round(float(w) * float(i) / 4.0))
		_px(tx, y0, 1, h, Color(HudTheme.DEEP, 0.55) if tx >= x0 + fw else Color(HudTheme.DEEP, 0.25))
	if full:
		var rim := Color(HudTheme.PICK_FRAME_HI, 0.35 + 0.5 * pulse)
		_px(x0 - 1, y0 - 2, w + 2, 1, rim)
		_px(x0 - 1, y0 + h + 1, w + 2, 1, rim)
		_px(x0 - 2, y0 - 1, 1, h + 2, rim)
		_px(x0 + w + 1, y0 - 1, 1, h + 2, rim)
