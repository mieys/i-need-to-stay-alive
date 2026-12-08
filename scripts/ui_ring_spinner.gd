extends Control

const HT := preload("res://scripts/hud_theme.gd")
const PX := 3.0
const DOTS := 12
const RADIUS_ART := 9.0
const BLOCK_ART := 2.0
const STEP_SEC := 0.07
const TRAIL := 5

var _t: float = 0.0
var _head: int = 0


func _ready() -> void:
	var d: float = (RADIUS_ART * 2.0 + BLOCK_ART + 2.0) * PX
	custom_minimum_size = Vector2(d, d)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if _t >= STEP_SEC:
		_t = fmod(_t, STEP_SEC)
		_head = (_head + 1) % DOTS
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var b: float = BLOCK_ART * PX
	for i in DOTS:
		var a: float = TAU * float(i) / float(DOTS) - PI * 0.5
		var p: Vector2 = c + Vector2(cos(a), sin(a)) * RADIUS_ART * PX - Vector2(b, b) * 0.5
		p = (p / PX).round() * PX
		var behind: int = (_head - i + DOTS) % DOTS
		var col: Color
		if behind < TRAIL:
			col = HT.ACCENT.lerp(HT.ACCENT_DK, float(behind) / float(TRAIL))
		else:
			col = Color(HT.RIM_LO, 0.8)
		draw_rect(Rect2(p, Vector2(b, b)), col)
