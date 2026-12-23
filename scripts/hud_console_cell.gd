extends Control


const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTrayFrame := preload("res://scripts/hud_tray_frame.gd")
const HudTooltip := preload("res://scripts/hud_tooltip.gd")
const KeyPlateScript := preload("res://scripts/hud_key_plate.gd")

const SIDE := 78.0
const PLATE_Y := 63.0
const PLATE_H := 30.0
const SIZE := Vector2(SIDE, PLATE_Y + PLATE_H)
const P := 3.0
const TIME_W := 60.0
const VEIL := Color(0.06, 0.04, 0.02, 0.42)
const HOVER_LIGHT := 0.3
const GLOW_BASE := 0.35
const GLOW_SWING := 0.4
const TIP_GAP := 27.0

var icon: Texture2D = null
var art_px: float = 1.0
var icon_center: Vector2 = Vector2.ZERO
var veil_px: float = -1.0
var hop: float = 0.0
var glow: float = -1.0
var plate: Control = null
var _button: Button = null


static func attach(b: Button, tex: Texture2D, px: float, center_y: float) -> Control:
	var c: Control = new()
	c.call("_setup", b, tex, px, center_y)
	return c


func _setup(b: Button, tex: Texture2D, px: float, center_y: float) -> void:
	name = "Cell"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = SIZE
	icon = tex
	art_px = px
	icon_center = Vector2(SIDE * 0.5, center_y)
	_button = b
	b.text = ""
	b.icon = null
	b.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.add_child(self)
	plate = KeyPlateScript.new()
	plate.name = "KeyPlate"
	add_child(plate)
	for sig: Signal in [b.mouse_entered, b.mouse_exited, b.button_down, b.button_up]:
		sig.connect(_on_button_state)


func _on_button_state() -> void:
	plate.call("set_down", _button.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED])
	queue_redraw()


func set_plate(t: String, numeric: bool, min_w: float = PLATE_H) -> void:
	plate.call("set_numeric", numeric)
	plate.call("set_key", t)
	var w: float = plate.call("fit_width", min_w)
	plate.position = Vector2(roundf((SIDE - w) * 0.5), PLATE_Y)
	plate.size = Vector2(w, PLATE_H)


func set_charge(ratio_left: float) -> void:
	var full: float = SIDE - 2.0 * HudTrayFrame.SLOT_INSET
	var v: float = roundf(full * clampf(ratio_left, 0.0, 1.0) / P) * P if ratio_left >= 0.0 else -1.0
	if is_equal_approx(v, veil_px):
		return
	veil_px = v
	queue_redraw()


func set_ready_fx(new_glow: float, new_hop: float) -> void:
	var g: float = snappedf(new_glow, 0.05)
	var h: float = roundf(new_hop / P) * P
	if is_equal_approx(g, glow) and is_equal_approx(h, hop):
		return
	glow = g
	hop = h
	queue_redraw()


func _edge() -> Color:
	var c: Color = HudTheme.PICK_HOVER
	if glow >= 0.0:
		c = c.lerp(HudTheme.PRICE.lerp(HudTheme.TEXT, 0.5), GLOW_BASE + GLOW_SWING * glow)
	elif veil_px >= 0.0:
		c = HudTheme.RIM_LO
	return c.lerp(HudTheme.TEXT, HOVER_LIGHT) if _button != null and _button.is_hovered() else c


func _draw() -> void:
	var r := Rect2(0.0, 0.0, SIDE, SIDE)
	var inner: Rect2 = r.grow(-HudTrayFrame.SLOT_INSET)
	HudTrayFrame.draw_slot(self, r, _edge())
	if icon != null:
		var sz: Vector2 = icon.get_size() * art_px
		draw_texture_rect(icon, Rect2((icon_center - sz * 0.5 - Vector2(0.0, hop)).round(), sz), false)
	if veil_px >= 0.0:
		draw_rect(inner, VEIL)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x, veil_px)), VEIL)
		if veil_px > P and veil_px < inner.size.y:
			draw_rect(Rect2(inner.position.x, inner.position.y + veil_px - P, inner.size.x, P), Color(HudTheme.TEXT, 0.5))
	HudTrayFrame.draw_slot_shade(self, r)


static func make_tip(title: String, key: String, body: String, width: float) -> PanelContainer:
	var tip: PanelContainer = HudTooltip.make_panel(width)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 9)
	tip.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	var t: Label = HudTooltip.make_label(title, UIKit.FS_BODY, HudTheme.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(HudTooltip.make_keycap(key))
	if body != "":
		v.add_child(HudTooltip.make_divider())
		var rich: RichTextLabel = HudTooltip.make_rich(UIKit.FS_BODY, HudTheme.TEXT)
		rich.text = body
		v.add_child(rich)
	return tip


func place_tip(tip: Control) -> void:
	tip.reset_size()
	var o: Vector2 = get_global_rect().position
	tip.global_position = Vector2(o.x, o.y + SIZE.y + TIP_GAP).round()
