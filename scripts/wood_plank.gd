extends RefCounted

const HT := preload("res://scripts/hud_theme.gd")

const DIR := "res://assets/ui/wood_plank/"
const H := 62.0
const CAP := {"pill": 32, "sq": 12}
const EDGE_Y := 10
const PAD_X := 16.0
const PAD_TOP := 2.0
const PAD_BOTTOM := 10.0
const LIP := 3.0
const REST := Color(0.92, 0.92, 0.92)
const LOCKED := Color(0.6, 0.6, 0.6, 0.8)

static var _tex: Dictionary = {}


static func _texture(kind: String, dark: bool) -> Texture2D:
	var key: String = kind + ("_dark" if dark else "")
	if not _tex.has(key):
		_tex[key] = load(DIR + key + ".png") as Texture2D
	return _tex[key]


static func style(kind: String, dark: bool, mod: Color = Color.WHITE, pad: float = -1.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _texture(kind, dark)
	var cap: int = CAP.get(kind, 12)
	s.texture_margin_left = cap
	s.texture_margin_right = cap
	s.texture_margin_top = EDGE_Y
	s.texture_margin_bottom = EDGE_Y
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	var shift: float = 0.0 if dark else LIP
	if pad >= 0.0:
		s.content_margin_left = pad
		s.content_margin_right = pad
		s.content_margin_top = pad - shift
		s.content_margin_bottom = pad + shift
	else:
		s.content_margin_left = PAD_X
		s.content_margin_right = PAD_X
		s.content_margin_top = PAD_TOP + (2.0 if dark else 0.0)
		s.content_margin_bottom = PAD_BOTTOM - (2.0 if dark else 0.0)
	s.modulate_color = mod
	return s


static func apply(b: Button, kind: String, on: bool = false) -> void:
	b.custom_minimum_size.y = H
	skin(b, kind, on)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func skin(b: BaseButton, kind: String = "sq", on: bool = false, pad: float = -1.0, tc: Color = Color(0, 0, 0, 0), locked: bool = false) -> void:
	if locked:
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(st, style(kind, false, LOCKED, pad))
	else:
		b.add_theme_stylebox_override("normal", style(kind, on, REST, pad))
		b.add_theme_stylebox_override("hover", style(kind, on, Color.WHITE, pad))
		b.add_theme_stylebox_override("pressed", style(kind, true, Color.WHITE, pad))
		b.add_theme_stylebox_override("hover_pressed", style(kind, true, Color.WHITE, pad))
		b.add_theme_stylebox_override("disabled", style(kind, false, LOCKED, pad))
	if not (b is Button):
		return
	var btn := b as Button
	var base: Color = tc if tc.a > 0.0 else (HT.DIM if locked else (HT.ACCENT if on else HT.TEXT))
	for fc: String in ["font_color", "font_hover_color", "font_focus_color"]:
		btn.add_theme_color_override(fc, base)
	var press: Color = tc if tc.a > 0.0 else HT.ACCENT
	btn.add_theme_color_override("font_pressed_color", HT.DIM if locked else press)
	btn.add_theme_color_override("font_hover_pressed_color", HT.DIM if locked else press)
	btn.add_theme_color_override("font_disabled_color", HT.DIM)
	btn.add_theme_color_override("font_outline_color", HT.OUTLINE)
	btn.add_theme_constant_override("outline_size", 6)
