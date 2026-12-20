extends Control


const ArtScript: GDScript = preload("res://scripts/boss_bar_art.gd")
const FRAME_TEX: Texture2D = preload("res://assets/ui/house_bar/frame_long.png")
const HP_TEX: Texture2D = preload("res://assets/ui/house_bar/fill_long_hp.png")
const SHIELD_TEX: Texture2D = preload("res://assets/ui/house_bar/fill_long_shield.png")
const VALUE_FONT: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")

const W := 96
const BAR_H := 8
const BAR_GAP := 1
const TOTAL_H := BAR_H * 2 + BAR_GAP
const TEX_W := 64
const CAP_L := 5
const HUD_SCALE := 3.0
const WORLD_SCALE := 1.5
const HUD_FONT := 18
const WORLD_FONT := 9
const TOP_Y := 50.0
const REFRESH := 1.0 / 15.0
const FADE := 0.25
const PULSE_GLOW := Color(1.45, 1.45, 1.45)
const SHIELD_LOAD_STEP := 1.5

var siege: HouseSiege = null
var house: Node = null
var world: bool = false
var scale_px: float = HUD_SCALE
var bar_w: int = W

var _ratio: float = 1.0
var _label: String = ""
var _timer: float = 0.0
var _want: bool = false
var _pulse: float = 0.0
var _shield_ratio: float = 0.0
var _shield_label: String = ""
var _shield_ref: float = 0.0
var _shield_prev: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if world:
		scale_px = WORLD_SCALE
	size = Vector2(bar_w, TOTAL_H) * scale_px
	self_modulate.a = 0.0
	visible = false


func pulse() -> void:
	_pulse = 0.18


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta)
		queue_redraw()
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = REFRESH
	var shield_fill: float = 0.0
	if siege != null:
		shield_fill = track_shield(0.0 if siege.collapsed else siege.shield)
	var want: bool = should_show()
	if want != _want:
		_want = want
		if want:
			visible = true
		var tw: Tween = create_tween()
		tw.tween_property(self, "self_modulate:a", 1.0 if want else 0.0, FADE)
		if not want:
			tw.tween_callback(func() -> void: visible = _want)
	if not visible or siege == null:
		return
	var r: float = siege.ratio()
	var label: String = "%d / %d" % [int(ceilf(siege.hp)), int(HouseSiege.MAX_HP)]
	var sr: float = shield_fill
	var shield_label: String = "%d" % int(floorf(siege.shield))
	if siege.collapsed:
		r = clampf(siege.hp / (HouseSiege.MAX_HP * HouseSiege.REOPEN_RATIO), 0.0, 1.0)
		label = "%%%d" % int(roundf(r * 100.0))
		shield_label = "0"
	if not is_equal_approx(r, _ratio) or not is_equal_approx(sr, _shield_ratio) or label != _label or shield_label != _shield_label:
		_ratio = r
		_shield_ratio = sr
		_label = label
		_shield_label = shield_label
		queue_redraw()
	if not world:
		_layout()


func track_shield(value: float) -> float:
	if value > _shield_prev + SHIELD_LOAD_STEP:
		_shield_ref = value
	else:
		_shield_ref = maxf(_shield_ref, value)
	_shield_prev = value
	if value <= 0.0:
		return 0.0
	return clampf(value / _shield_ref, 0.0, 1.0)


func should_show() -> bool:
	if siege == null or GameManager.invasion_pending:
		return false
	var damaged: bool = siege.under_attack or siege.raided or siege.collapsed or siege.hp < HouseSiege.MAX_HP - 0.5 \
			or siege.shield < HouseSiege.SHIELD_BASE - 0.5 or siege.ward_down
	if world:
		return damaged
	var p: Node = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	return damaged and HouseSiege.in_house(p)


func _layout() -> void:
	var y: float = TOP_Y
	var main: Node = house.get_parent() if house != null else null
	var boss: Variant = main.get("_boss_bar_top") if main != null else null
	if boss is Control and is_instance_valid(boss) and (boss as Control).visible:
		y = (boss as Control).position.y + (boss as Control).size.y + 6.0
	position = Vector2(roundf((get_viewport_rect().size.x - size.x) * 0.5), y)


func _draw() -> void:
	_draw_bar(0, SHIELD_TEX, _shield_ratio, _shield_label)
	_draw_bar(BAR_H + BAR_GAP, HP_TEX, _ratio, _label)


func _draw_bar(y: int, fill_tex: Texture2D, ratio: float, label: String) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale_px, scale_px))
	_slice(FRAME_TEX, 0, 0, 1, y)
	_slice(FRAME_TEX, 1, 1, bar_w - 2, y)
	_slice(FRAME_TEX, TEX_W - 1, bar_w - 1, 1, y)
	var inner: int = bar_w - 2
	var fw: int = int(roundf(float(inner) * clampf(ratio, 0.0, 1.0)))
	if ratio > 0.0:
		fw = maxi(fw, 1)
	if fw > 0:
		var tint: Color = PULSE_GLOW if _pulse > 0.0 else Color.WHITE
		var cap: int = mini(fw, CAP_L - 1)
		draw_texture_rect_region(fill_tex, Rect2(1, y, cap, BAR_H), Rect2(1, 0, cap, BAR_H), tint)
		if fw > cap:
			draw_texture_rect_region(fill_tex, Rect2(1 + cap, y, fw - cap, BAR_H), Rect2(CAP_L, 0, 1, BAR_H), tint)
		if fw < inner:
			for row in range(1, BAR_H - 1):
				draw_texture_rect_region(fill_tex, Rect2(fw, y + row, 1, 1), Rect2(CAP_L, 1, 1, 1), tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_value(y, label)


func _slice(tex: Texture2D, src_x: int, x: int, w: int, y: int) -> void:
	var src_w: int = 1 if w == 1 else TEX_W - 2
	draw_texture_rect_region(tex, Rect2(x, y, w, BAR_H), Rect2(src_x, 0, src_w, BAR_H))


func _draw_value(y: int, label: String) -> void:
	if label.is_empty():
		return
	var fs: int = WORLD_FONT if world else HUD_FONT
	var cap_h: float = 7.0 if world else 14.0
	var tw: float = VALUE_FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := Vector2(roundf((size.x - tw) * 0.5), float(y) * scale_px + floorf((float(BAR_H) * scale_px + cap_h) * 0.5))
	draw_string_outline(VALUE_FONT, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3 if world else 6, ArtScript.OUT2)
	draw_string(VALUE_FONT, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ArtScript.CREAM)
