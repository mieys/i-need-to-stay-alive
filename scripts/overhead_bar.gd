extends Node2D


const HudTheme := preload("res://scripts/hud_theme.gd")
const PembeMath := preload("res://scripts/pembe_math.gd")

const WIDTH := 44.0
const HEIGHT := 7.0
const GAP := 2.0
const SHADOW_OFFSET := Vector2(1.0, 1.0)
const OUTLINE := 2.0
const NAME_GAP := 8.0
const NAME_ICON_GAP := 2.0

const SEGMENT_HP := 40.0
const MAX_SEGMENT_LINES := 20

var y_offset: float = -62.0

const UiHideScript := preload("res://scripts/ui_hide.gd")


func _ready() -> void:
	set_process(false)


const CHARACTER_Y_OFFSET := -68.0

var health_current: float = 1.0
var health_max: float = 1.0
var health_ratio: float = 1.0
const HEALTH_COLOR_DEFAULT := Color(0.30, 0.82, 0.24, 1.0)
const HEALTH_COLOR_ENEMY := Color(0.88, 0.2, 0.17, 1.0)
var health_color: Color = HEALTH_COLOR_DEFAULT

var shield_current: float = 0.0
var shield_max: float = 0.0
var shield_ratio: float = 0.0
var show_shield: bool = false
var armor_current: float = 0.0


func set_offset(offset: float) -> void:
	y_offset = offset
	_place_icons()
	queue_redraw()


func _icon_bar_top() -> float:
	return y_offset - (float(GUARD_LIFT) if mana_guard_on else 0.0)


func _place_icons() -> void:
	if _brush_icon != null:
		_brush_icon.set_bar_top(_icon_bar_top())
	if _time_icon != null:
		_time_icon.set_bar_top(_icon_bar_top(), _time_icon_lift())
	_lift_name()


func name_lift() -> float:
	var top: float = 0.0
	var texel: float = 1.0 / maxf(absf(global_scale.y), 0.01)
	if _brush_icon != null and int(_brush_icon.get("state")) != 0:
		top = BrushStatusIconScript.GAP + float(BrushStatusIconScript.EYE.size()) * texel
	if _time_icon != null and _time_on:
		top = maxf(top, TimeFrozenIconScript.GAP + _time_icon_lift() + float(TimeFrozenIconScript.GLASS.size() + 1) * texel)
	if top <= 0.0:
		return 0.0
	return maxf(0.0, top + (float(GUARD_LIFT) if mana_guard_on else 0.0) + NAME_ICON_GAP - NAME_GAP)


func _lift_name() -> void:
	var label: Control = get_node_or_null("../NameLabel") as Control
	if label == null:
		return
	var lift: float = name_lift()
	label.offset_transform_enabled = lift > 0.0
	label.offset_transform_position = Vector2(0.0, -lift)


const GUARD_OPEN_TIME := 0.25
const GUARD_FLASH_TIME := 0.15
const GUARD_GLINT_SPEED := 30.0
const GUARD_LIFT := 2
var mana_guard_on: bool = false
var _guard_p: float = 0.0
var _guard_flash: float = 0.0
var _guard_t: float = 0.0


func set_mana_guard(on: bool) -> void:
	if on == mana_guard_on:
		return
	mana_guard_on = on
	_place_icons()
	set_process(true)
	queue_redraw()


func guard_hit() -> void:
	if not mana_guard_on:
		return
	_guard_flash = GUARD_FLASH_TIME
	set_process(true)


func _process(delta: float) -> void:
	_guard_p = move_toward(_guard_p, 1.0 if mana_guard_on else 0.0, delta / GUARD_OPEN_TIME)
	_guard_flash = maxf(0.0, _guard_flash - delta)
	_guard_t += delta
	queue_redraw()
	if not mana_guard_on and _guard_p <= 0.0:
		_guard_flash = 0.0
		set_process(false)


const BrushStatusIconScript := preload("res://scripts/brush_status_icon.gd")
var _brush_icon: Sprite2D = null


func set_brush_state(state: int) -> void:
	if _brush_icon == null:
		if state == 0:
			return
		_brush_icon = BrushStatusIconScript.new()
		add_child(_brush_icon)
	_brush_icon.show_state(state, _icon_bar_top())
	if _time_icon != null:
		_time_icon.set_bar_top(_icon_bar_top(), _time_icon_lift())
	_lift_name()


const TimeFrozenIconScript := preload("res://scripts/time_frozen_status_icon.gd")
var _time_icon: Sprite2D = null
var _time_on: bool = false


func set_time_frozen(on: bool) -> void:
	if _time_icon == null:
		if not on:
			return
		_time_icon = TimeFrozenIconScript.new()
		add_child(_time_icon)
	_time_on = on
	_time_icon.show_state(on, _icon_bar_top(), _time_icon_lift())
	_lift_name()


func _time_icon_lift() -> float:
	if _brush_icon != null and _brush_icon.visible and int(_brush_icon.get("state")) != 0:
		return float(BrushStatusIconScript.EYE.size() + 2)
	return 0.0


const WARMTH_HEIGHT := 3
var warmth_ratio: float = 1.0
var warmth_frozen: bool = false
var show_warmth: bool = false


func set_warmth(ratio: float, frozen: bool, on: bool) -> void:
	if is_equal_approx(ratio, warmth_ratio) and frozen == warmth_frozen and on == show_warmth:
		return
	warmth_ratio = clampf(ratio, 0.0, 1.0)
	warmth_frozen = frozen
	show_warmth = on
	queue_redraw()


func set_health(current: float, max_value: float) -> void:
	health_current = current
	health_max = max(max_value, 0.001)
	health_ratio = clamp(current / health_max, 0.0, 1.0)
	queue_redraw()


func set_armor(current: float) -> void:
	armor_current = maxf(current, 0.0)
	queue_redraw()


func set_shield(current: float, max_value: float) -> void:
	show_shield = max_value > 0.0
	shield_current = current
	shield_max = max(max_value, 0.001)
	shield_ratio = clamp(current / shield_max, 0.0, 1.0) if show_shield else 0.0
	queue_redraw()


const CORNER_RATIO := 0.28

static func draw_pixel_bar(ci: CanvasItem, rect: Rect2, ratio: float, fill_color: Color, bg_color: Color) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	var corner: float = r.size.y * CORNER_RATIO

	var shadow_rect := Rect2(r.position + SHADOW_OFFSET, r.size)
	var shadow_style := StyleBoxFlat.new()
	shadow_style.bg_color = Color(0, 0, 0, 0.5)
	shadow_style.set_corner_radius_all(int(corner))
	ci.draw_style_box(shadow_style, shadow_rect)

	var outer := r.grow(OUTLINE)
	var outline_style := StyleBoxFlat.new()
	outline_style.bg_color = Color(0, 0, 0, 1.0)
	outline_style.set_corner_radius_all(int(corner + OUTLINE))
	ci.draw_style_box(outline_style, outer)

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = bg_color
	bg_style.set_corner_radius_all(int(corner))
	ci.draw_style_box(bg_style, r)

	if ratio > 0.0:
		var fill_w: float = round(r.size.x * ratio)
		if fill_w > 0.0:
			var fill_rect := Rect2(r.position, Vector2(fill_w, r.size.y))
			var fill_style := StyleBoxFlat.new()
			fill_style.bg_color = fill_color
			fill_style.set_corner_radius_all(int(corner))
			ci.draw_style_box(fill_style, fill_rect)
			var glow_rect := Rect2(r.position, Vector2(fill_w, max(1.0, r.size.y * 0.3)))
			var glow_style := StyleBoxFlat.new()
			glow_style.bg_color = fill_color.lightened(0.4)
			glow_style.corner_radius_top_left = int(corner)
			glow_style.corner_radius_top_right = int(corner)
			ci.draw_style_box(glow_style, glow_rect)


static func _segment_line_count(max_health: float) -> int:
	if max_health <= SEGMENT_HP:
		return 0
	return mini(int(ceil(max_health / SEGMENT_HP)) - 1, MAX_SEGMENT_LINES)


static func _segment_line_offsets(width: float, lines: int) -> Array[float]:
	var out: Array[float] = []
	if lines <= 0:
		return out
	var slices: int = lines + 1
	var gap: float = floor(width / float(slices))
	if gap < 1.0:
		return out
	var leftover: float = width - gap * float(slices)
	var first: float = gap + floor(leftover * 0.5)
	for i in range(lines):
		out.append(first + gap * float(i))
	return out


func _health_fill_color() -> Color:
	if health_color.is_equal_approx(HEALTH_COLOR_DEFAULT):
		return HudTheme.hp_color(health_ratio)
	return health_color


func _px(x: int, y: int, w: int, h: int, c: Color) -> void:
	if w > 0 and h > 0:
		draw_rect(Rect2(x, y, w, h), c)


func _draw_carved_bar(r: Rect2i, ratio: float, col: Color, segmented: bool, split: float = -1.0, col2: Color = Color.WHITE) -> void:
	var x0: int = r.position.x
	var y0: int = r.position.y
	var w: int = r.size.x
	var h: int = r.size.y
	_px(x0 - 1, y0 + h + 2, w + 2, 1, Color(0, 0, 0, 0.35))
	_px(x0 - 1, y0 - 2, w + 2, h + 4, HudTheme.OUTLINE)
	_px(x0 - 2, y0 - 1, w + 4, h + 2, HudTheme.OUTLINE)
	_px(x0, y0, w, h, HudTheme.DEEP)
	var cuts: Array[int] = [0]
	if segmented:
		for off: float in _segment_line_offsets(float(w), _segment_line_count(health_max)):
			cuts.append(int(off))
	cuts.append(w)
	var fw: int = 0
	if ratio > 0.0:
		fw = clampi(int(round(float(w) * ratio)), 1, w)
	var hi: Color = col.lightened(0.35)
	var lo: Color = col.darkened(0.35)
	for i in range(cuts.size() - 1):
		var a: int = cuts[i] + (1 if i > 0 else 0)
		var b: int = cuts[i + 1]
		var tw: int = b - a
		if tw <= 0:
			continue
		var tx: int = x0 + a
		_px(tx, y0, tw, h, HudTheme.INSET)
		_px(tx, y0, tw, 1, HudTheme.DEEP)
		_px(tx, y0 + h - 1, tw, 1, HudTheme.PLATE_ON)
		var fill_end: int = mini(b, fw)
		var fl: int = fill_end - a
		if fl <= 0:
			continue
		_px(tx, y0, fl, h, col)
		_px(tx, y0, fl, 1, hi)
		_px(tx, y0 + h - 1, fl, 1, lo)
		if split >= 0.0:
			var sp: int = clampi(int(round(float(w) * split)), 0, maxi(fw - 1, 0))
			var s0: int = maxi(a, sp)
			if fill_end > s0:
				_px(x0 + s0, y0, fill_end - s0, h, col2)
				_px(x0 + s0, y0, fill_end - s0, 1, col2.lightened(0.35))
				_px(x0 + s0, y0 + h - 1, fill_end - s0, 1, col2.darkened(0.35))
		if tw >= 4:
			_px(tx, y0 + 1, 1, h - 2, hi)
			if fill_end == b:
				_px(tx + tw - 1, y0 + 1, 1, h - 1, lo)
		if fill_end < b and fl >= 2:
			_px(tx + fl - 1, y0 + 1, 1, h - 2, col.lightened(0.5))
	for i in range(1, cuts.size() - 1):
		var c: int = cuts[i]
		if c < fw:
			_px(x0 + c, y0, 1, h, filled_seam_color(col))


static func mana_guard_pixels(x0: int, y0: int, w: int, h: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for x in range(x0 - 1, x0 + w + 1):
		out.append(Vector3i(x, y0 - 3, 0))
	out.append(Vector3i(x0 - 2, y0 - 2, 1))
	out.append(Vector3i(x0 + w + 1, y0 - 2, 1))
	for y in range(y0 - 1, y0 + h + 2):
		out.append(Vector3i(x0 - 3, y, 1))
		out.append(Vector3i(x0 + w + 2, y, 1))
	return out


static func mana_guard_outline_pixels(x0: int, y0: int, w: int, h: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(x0 - 1, x0 + w + 1):
		out.append(Vector2i(x, y0 - 4))
	for x: int in [x0 - 2, x0 + w + 1]:
		out.append(Vector2i(x, y0 - 3))
	for x: int in [x0 - 3, x0 + w + 2]:
		out.append(Vector2i(x, y0 - 2))
	for y in range(y0 - 1, y0 + h + 2):
		out.append(Vector2i(x0 - 4, y))
		out.append(Vector2i(x0 + w + 3, y))
	return out


static func _guard_reveal(x: int, y: int, x0: int, y0: int, w: int, h: int) -> float:
	var cx: float = float(x0) + float(w) * 0.5
	return float(y0 + h + 1 - y) + maxf(0.0, float(w) * 0.5 + 3.0 - absf(float(x) + 0.5 - cx))


func _draw_mana_guard(x0: int, y0: int, w: int, h: int) -> void:
	var lim: float = _guard_p * _guard_reveal(x0 + w / 2, y0 - 3, x0, y0, w, h)
	var base: Color = HudTheme.SHIELD_BAR
	var dim: bool = shield_current <= 0.0
	var flash: float = _guard_flash / GUARD_FLASH_TIME
	var gx: float = float(x0) + float(w) * 0.5 - 40.0 + fmod(_guard_t * GUARD_GLINT_SPEED, 80.0)
	var shade: Color = HudTheme.OUTLINE
	shade.a = 0.55
	for p: Vector2i in mana_guard_outline_pixels(x0, y0, w, h):
		if _guard_reveal(p.x, p.y, x0, y0, w, h) <= lim + 1.0:
			_px(p.x, p.y, 1, 1, shade)
	for p: Vector3i in mana_guard_pixels(x0, y0, w, h):
		if _guard_reveal(p.x, p.y, x0, y0, w, h) > lim:
			continue
		var c: Color = base.lightened(0.3) if p.z == 0 else base
		if p.z == 0 and not dim and absf(float(p.x) - gx) < 1.5:
			c = base.lightened(0.8)
		if dim:
			c = c.lerp(HudTheme.MANA_GUARD_DIM, 0.7)
		if flash > 0.0:
			c = c.lerp(Color.WHITE, 0.65 * flash)
		_px(p.x, p.y, 1, 1, c)


static func filled_seam_color(col: Color) -> Color:
	return col.darkened(0.4)


func _draw() -> void:
	var x0: int = int(round(-WIDTH * 0.5))
	var y0: int = int(round(y_offset))
	_draw_carved_bar(Rect2i(x0, y0, int(WIDTH), int(HEIGHT)), health_ratio, _health_fill_color(), true)
	var bottom: int = y0 + int(HEIGHT)
	if show_shield or armor_current > 0.0:
		var sh_rect := Rect2i(x0, y0 + int(HEIGHT + GAP), int(WIDTH), int(round(HEIGHT * 0.72)))
		if armor_current > 0.0:
			var sp: Vector2 = PembeMath.shield_bar_split(shield_current if show_shield else 0.0, shield_max if show_shield else 0.0, armor_current)
			_draw_carved_bar(sh_rect, sp.x, HudTheme.SHIELD_BAR, false, sp.y, HudTheme.ARMOR_BAR)
		else:
			_draw_carved_bar(sh_rect, shield_ratio, HudTheme.SHIELD_BAR, false)
		bottom = sh_rect.end.y
	if _guard_p > 0.0:
		_draw_mana_guard(x0, y0, int(WIDTH), int(HEIGHT))
	if show_warmth:
		var wr := Rect2i(x0, bottom + int(GAP), int(WIDTH), WARMTH_HEIGHT)
		var col: Color = HudTheme.WARMTH_BAR if warmth_ratio > HudTheme.WARMTH_COLD_BELOW else HudTheme.WARMTH_BAR_COLD
		_draw_carved_bar(wr, warmth_ratio, col, false)
		if warmth_frozen:
			_px(wr.position.x, wr.position.y, wr.size.x, wr.size.y, HudTheme.WARMTH_FROST)
			_px(wr.position.x, wr.position.y, wr.size.x, 1, HudTheme.WARMTH_FROST.lightened(0.5))
