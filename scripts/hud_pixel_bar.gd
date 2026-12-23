extends Control


const HudTheme := preload("res://scripts/hud_theme.gd")
const ArtScript := preload("res://scripts/boss_bar_art.gd")
const FRAME_TEX: Texture2D = preload("res://assets/ui/house_bar/frame_long.png")
const HP_TEX: Texture2D = preload("res://assets/ui/house_bar/fill_long_hp_green.png")
const SHIELD_TEX: Texture2D = preload("res://assets/ui/house_bar/fill_long_shield.png")
const ARMOR_TEX: Texture2D = preload("res://assets/ui/house_bar/fill_long_armor.png")
const HEART_ICON: Texture2D = preload("res://assets/ui/house_bar/heart_small_green_100.png")
const SHIELD_ICON: Texture2D = preload("res://assets/ui/house_bar/shield_small.png")
const VALUE_FONT: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")

const ART_H := 8
const TEX_W := 64
const CAP_L := 5
const TOP_ROWS := 3
const BOTTOM_ROWS := 2
const ICON_SPACE := 30.0
const HEART_RECT := Rect2(1.0, -3.0, 27.0, 24.0)
const SHIELD_RECT := Rect2(3.0, -3.0, 24.0, 27.0)
const VALUE_FS := 18
const VALUE_CAP := 14.0
const VALUE_OUTLINE := 6
const PLUS_PX := 10.0
const PLUS_T := 4.0
const PLUS_ADVANCE := 13.0
const SOFT_BASE: Font = preload("res://assets/fonts/Nunito-SemiBold.ttf")
const SOFT_FS := 13
const SOFT_CAP := 9.0
const SOFT_OUTLINE := 4
const SOFT_EMBOLDEN := 0.8
const REGEN_ALPHA := 0.7
const TRAIL_HOLD := 0.5
const TRAIL_EASE := 5.0
const TRAIL_MIN_SPEED := 0.15
const HEAL_EASE := 8.0
const HEAL_MIN_SPEED := 0.3
const TRAIL_COLOR := HudTheme.ACCENT
const DIM_TINT := Color(0.5, 0.5, 0.55)

var ratio: float = 1.0
var text: String = ""
var shield: bool = false
var show_icon: bool = false
var dim: bool = false
var soft_text: bool = false
var split: float = -1.0
var regen_text: String = ""
var value_center: float = -1.0
## true: çubuk, ikon ve sayı panel birimiyle çizilir, üstteki panel ölçeğiyle birlikte küçülür (alt panel). false: ölçekten bağımsız.
var panel_space: bool = false

var _shown: float = -1.0
var _trail: float = 0.0
var _hold: float = 0.0
var _bar: Rect2 = Rect2()
var _p: float = 1.0
var _text_layer: Control = null
static var _soft_font: Font = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	set_notify_transform(true)
	_text_layer = Control.new()
	_text_layer.name = "Text"
	_text_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if soft_text else CanvasItem.TEXTURE_FILTER_NEAREST
	_text_layer.draw.connect(_draw_value)
	add_child(_text_layer)
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func set_regen(t: String) -> void:
	if t == regen_text:
		return
	regen_text = t
	queue_redraw()


func set_dim(on: bool) -> void:
	if on == dim:
		return
	dim = on
	queue_redraw()


func set_split(new_split: float) -> void:
	if is_equal_approx(new_split, split):
		return
	split = new_split
	queue_redraw()


func set_values(new_ratio: float, new_text: String) -> void:
	new_ratio = clampf(new_ratio, 0.0, 1.0)
	if _shown < 0.0:
		_shown = new_ratio
		_trail = new_ratio
	elif is_equal_approx(new_ratio, ratio) and new_text == text:
		return
	elif new_ratio < _shown - 0.0005:
		_trail = maxf(_trail, _shown)
		_shown = new_ratio
		_hold = TRAIL_HOLD
	ratio = new_ratio
	text = new_text
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	var busy: bool = false
	if _shown >= 0.0 and _shown < ratio:
		_shown = minf(ratio, _shown + maxf(HEAL_MIN_SPEED * delta, (ratio - _shown) * HEAL_EASE * delta))
		busy = true
	if _trail > _shown:
		if _hold > 0.0:
			_hold -= delta
		else:
			_trail = maxf(_shown, _trail - maxf(TRAIL_MIN_SPEED * delta, (_trail - _shown) * TRAIL_EASE * delta))
		busy = true
	if busy:
		queue_redraw()
	else:
		set_process(false)


static func fill_px(inner: int, value: float) -> int:
	var fw: int = int(roundf(float(inner) * clampf(value, 0.0, 1.0)))
	return maxi(fw, 1) if value > 0.0 else fw


func _space() -> Transform2D:
	return Transform2D.IDENTITY if panel_space else get_global_transform()


func _draw() -> void:
	var left: float = ICON_SPACE if show_icon else 0.0
	var xf: Transform2D = _space()
	var a: Vector2 = (xf * Vector2(left, 0.0)).round()
	var b: Vector2 = (xf * size).round()
	var p: float = floorf((b.y - a.y) / float(ART_H))
	var art_w: int = int((b.x - a.x) / maxf(p, 1.0))
	_bar = Rect2()
	_text_layer.queue_redraw()
	if p < 1.0 or art_w < 2 * CAP_L:
		return
	var bar := Rect2(a, Vector2(float(art_w) * p, b.y - a.y))
	_bar = bar
	_p = p
	draw_set_transform_matrix(xf.affine_inverse())
	if show_icon:
		_draw_icon((xf * Vector2.ZERO).round())
	_slice(FRAME_TEX, bar, p, 0, 1, 0, 1)
	_slice(FRAME_TEX, bar, p, 1, art_w - 2, 1, TEX_W - 2)
	_slice(FRAME_TEX, bar, p, art_w - 1, 1, TEX_W - 1, 1)
	_draw_fill(bar, p, art_w - 2)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_icon(o: Vector2) -> void:
	if shield:
		draw_texture_rect(SHIELD_ICON, Rect2(o + SHIELD_RECT.position, SHIELD_RECT.size), false, DIM_TINT if dim else Color.WHITE)
	else:
		draw_texture_rect(HEART_ICON, Rect2(o + HEART_RECT.position, HEART_RECT.size), false)


func _draw_fill(bar: Rect2, p: float, inner: int) -> void:
	var shown: float = clampf(ratio if _shown < 0.0 else _shown, 0.0, 1.0)
	var fw: int = fill_px(inner, shown)
	var tw: int = fill_px(inner, maxf(_trail, shown))
	var tex: Texture2D = SHIELD_TEX if shield else HP_TEX
	var tint: Color = DIM_TINT if dim else Color.WHITE
	if tw > fw:
		var tr := Rect2(bar.position + Vector2(float(1 + fw) * p, p), Vector2(float(tw - fw) * p, bar.size.y - 2.0 * p))
		draw_rect(tr, TRAIL_COLOR)
		draw_rect(Rect2(tr.position.x, tr.end.y - p, tr.size.x, p), HudTheme.SPOT)
	if fw <= 0:
		return
	var cap: int = mini(fw, CAP_L - 1)
	_slice(tex, bar, p, 1, cap, 1, cap, tint)
	if fw > cap:
		_slice(tex, bar, p, 1 + cap, fw - cap, CAP_L, 1, tint)
	var edge_tex: Texture2D = tex
	if split >= 0.0:
		var sx: int = clampi(int(roundf(float(inner) * split)), 0, fw - 1)
		_slice(ARMOR_TEX, bar, p, 1 + sx, fw - sx, CAP_L, 1, tint)
		edge_tex = ARMOR_TEX
	if fw < inner:
		draw_texture_rect_region(edge_tex, Rect2(bar.position + Vector2(float(fw) * p, p), Vector2(p, bar.size.y - 2.0 * p)), Rect2(CAP_L, 1, 1, 1), tint)


func _slice(tex: Texture2D, bar: Rect2, p: float, x: int, w: int, src_x: int, src_w: int, tint: Color = Color.WHITE) -> void:
	var px: float = bar.position.x + float(x) * p
	var pw: float = float(w) * p
	var top: float = float(TOP_ROWS) * p
	var bottom: float = float(BOTTOM_ROWS) * p
	draw_texture_rect_region(tex, Rect2(px, bar.position.y, pw, top), Rect2(src_x, 0, src_w, TOP_ROWS), tint)
	draw_texture_rect_region(tex, Rect2(px, bar.position.y + top, pw, bar.size.y - top - bottom), Rect2(src_x, TOP_ROWS, src_w, ART_H - TOP_ROWS - BOTTOM_ROWS), tint)
	draw_texture_rect_region(tex, Rect2(px, bar.end.y - bottom, pw, bottom), Rect2(src_x, ART_H - BOTTOM_ROWS, src_w, BOTTOM_ROWS), tint)


static func soft_font() -> Font:
	if _soft_font == null:
		var v := FontVariation.new()
		v.base_font = SOFT_BASE
		v.variation_embolden = SOFT_EMBOLDEN
		_soft_font = v
	return _soft_font


func _width(s: String) -> float:
	if soft_text:
		return soft_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, SOFT_FS).x
	var w: float = VALUE_FONT.get_string_size(s.replace("+", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FS).x
	return w + float(s.count("+")) * PLUS_ADVANCE


func _draw_value() -> void:
	if text == "" or _bar.size.x <= 0.0:
		return
	var xf: Transform2D = _space()
	var label: String = text if soft_text else text.replace("/", " / ")
	if not soft_text and _width(label) > _bar.size.x - 4.0 * _p:
		label = text
	var w: float = _width(label)
	var cap: float = SOFT_CAP if soft_text else VALUE_CAP
	var mid: float = _bar.get_center().x if value_center < 0.0 else (xf * Vector2(value_center, 0.0)).x
	var base := Vector2(roundf(mid - w * 0.5), _bar.position.y + floorf((_bar.size.y + cap) * 0.5))
	_text_layer.draw_set_transform_matrix(xf.affine_inverse())
	_string(base, label, HudTheme.DIM if dim else ArtScript.CREAM)
	if regen_text != "":
		var rx: float = roundf(_bar.end.x - 3.0 * _p - _width(regen_text))
		if rx > base.x + w + 4.0 * _p:
			_string(Vector2(rx, base.y), regen_text, Color(HudTheme.DIM, REGEN_ALPHA))
	_text_layer.draw_set_transform_matrix(Transform2D.IDENTITY)


func _string(base: Vector2, s: String, col: Color) -> void:
	var ink := Color(ArtScript.OUT2, col.a)
	if soft_text:
		_text_layer.draw_string_outline(soft_font(), base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, SOFT_FS, SOFT_OUTLINE, ink)
		_text_layer.draw_string(soft_font(), base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, SOFT_FS, col)
		return
	var x: float = base.x
	var parts: PackedStringArray = s.split("+")
	for i in parts.size():
		if i > 0:
			_plus(Vector2(x, base.y), col, ink)
			x += PLUS_ADVANCE
		var p := Vector2(x, base.y)
		_text_layer.draw_string_outline(VALUE_FONT, p, parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FS, VALUE_OUTLINE, ink)
		_text_layer.draw_string(VALUE_FONT, p, parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FS, col)
		x += VALUE_FONT.get_string_size(parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_FS).x


func _plus(p: Vector2, col: Color, ink: Color) -> void:
	var o := Vector2(p.x, p.y - (VALUE_CAP + PLUS_PX) * 0.5)
	var arm: float = (PLUS_PX - PLUS_T) * 0.5
	var h := Rect2(o + Vector2(0.0, arm), Vector2(PLUS_PX, PLUS_T))
	var v := Rect2(o + Vector2(arm, 0.0), Vector2(PLUS_T, PLUS_PX))
	_text_layer.draw_rect(h.grow(2.0), ink)
	_text_layer.draw_rect(v.grow(2.0), ink)
	_text_layer.draw_rect(h, col)
	_text_layer.draw_rect(v, col)
