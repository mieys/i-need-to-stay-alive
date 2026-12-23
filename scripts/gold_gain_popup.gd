extends Label


const GoldRewardFx := preload("res://scripts/gold_reward_fx.gd")

const MERGE_WINDOW := 0.8
const HOLD := 1.1
const FADE := 0.45
const GAP := 8.0
const WELL_PAD := 9.0
const TEXT_COLOR := Color(1.0, 0.85, 0.25)
const OUTLINE_COLOR := Color(0, 0, 0, 1)
const OUTLINE_SIZE := 3

var anchor: Control = null
var well: Control = null
var value_label: Label = null

var _prev: int = -1
var _prev_silent: int = -1
var _silent_debt: int = 0
var _silent_age: float = 0.0
const SILENT_DEBT_TTL := 0.5
var _sum: int = 0
var _age: float = 99.0


func _init() -> void:
	name = "GoldGainPopup"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_color_override("font_color", TEXT_COLOR)
	add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	add_theme_constant_override("outline_size", OUTLINE_SIZE)
	visible = false


func note_value(value: int, silent: int = 0) -> void:
	if _prev < 0 or _prev_silent < 0:
		_prev = value
		_prev_silent = silent
		return
	var ds: int = maxi(0, silent - _prev_silent)
	_prev_silent = silent
	if ds > 0:
		_silent_debt += ds
		_silent_age = 0.0
	var d: int = value - _prev
	_prev = value
	if d > 0 and _silent_debt > 0:
		var eat: int = mini(d, _silent_debt)
		d -= eat
		_silent_debt -= eat
	if d <= 0:
		return
	_sum = _sum + d if _age <= MERGE_WINDOW and visible else d
	_age = 0.0
	text = "+%d" % _sum
	reset_size()


static func alpha_at(age: float) -> float:
	if age < HOLD:
		return 1.0
	var t: float = (age - HOLD) / FADE
	return cos(clampf(t, 0.0, 1.0) * PI * 0.5)


func _process(delta: float) -> void:
	note_value(GoldRewardFx.display_gold(), GameManager.passive_gold_total)
	_silent_age += delta
	if _silent_age > SILENT_DEBT_TTL:
		_silent_debt = 0
	_age += delta
	var a: float = alpha_at(_age)
	var show_now: bool = a > 0.0 and _age < HOLD + FADE and anchor != null and is_instance_valid(anchor) and anchor.is_visible_in_tree()
	if show_now != visible:
		visible = show_now
		if show_now:
			reset_size()
	if not show_now:
		return
	self_modulate.a = a
	_place_beside_anchor()


func _place_beside_anchor() -> void:
	if is_instance_valid(well) and is_instance_valid(value_label):
		var w: Rect2 = well.get_global_rect()
		var y: float = roundf(w.position.y + (w.size.y - size.y) * 0.5)
		var x_in: float = w.end.x - WELL_PAD - size.x
		if x_in < value_label.get_global_rect().end.x + WELL_PAD:
			x_in = anchor.get_global_rect().end.x + GAP
		global_position = Vector2(roundf(x_in), y)
		return
	var r: Rect2 = anchor.get_global_rect()
	var vw: float = get_viewport_rect().size.x
	var x: float = r.end.x + GAP
	if r.get_center().x > vw * 0.5:
		x = r.position.x - GAP - size.x
	global_position = Vector2(x, r.position.y + (r.size.y - size.y) * 0.5)
