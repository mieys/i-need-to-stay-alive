extends RefCounted

const MenuKit := preload("res://scripts/menu_kit.gd")

const CW := 15
const CH := 30
const COLS := 16
const ASCENT := 24
const GAP := 1
const SPACE_ADV := 7
const SIZE := 60
const CHARS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890abcdefghijklmnopqrstuvwxyz:ıÇŞçşĞğÖÜöüİ-.,!?'()/·"
const DIR := "res://assets/fonts/wood/"

static var _cache := {}


static func font(variant: String = "cream") -> Font:
	if _cache.has(variant):
		return _cache[variant]
	var tex := load(DIR + variant + ".png") as Texture2D
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var f := FontFile.new()
	f.fixed_size = CH
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	var sz := Vector2i(CH, 0)
	f.set_cache_ascent(0, CH, ASCENT)
	f.set_cache_descent(0, CH, CH - ASCENT)
	f.set_texture_image(0, sz, 0, img)
	for k in CHARS.length():
		var cp := CHARS.unicode_at(k)
		var cx := (k % COLS) * CW
		var cy := (k / COLS) * CH
		var x0 := CW
		var x1 := -1
		for x in CW:
			for y in CH:
				if img.get_pixel(cx + x, cy + y).a > 0.0:
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
					break
		if x1 < 0:
			continue
		var w := x1 - x0 + 1
		f.set_glyph_advance(0, CH, cp, Vector2(w + GAP, 0))
		f.set_glyph_offset(0, sz, cp, Vector2(0, -ASCENT))
		f.set_glyph_size(0, sz, cp, Vector2(w, CH))
		f.set_glyph_uv_rect(0, sz, cp, Rect2(cx + x0, cy, w, CH))
		f.set_glyph_texture_idx(0, sz, cp, 0)
	var sp := " ".unicode_at(0)
	f.set_glyph_advance(0, CH, sp, Vector2(SPACE_ADV, 0))
	f.set_glyph_size(0, sz, sp, Vector2.ZERO)
	f.set_glyph_texture_idx(0, sz, sp, -1)
	f.fallbacks = [MenuKit.font()]
	_cache[variant] = f
	return f


static func apply_label(l: Label, variant: String = "cream", fs: int = SIZE) -> void:
	l.add_theme_font_override("font", font(variant))
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.add_theme_constant_override("outline_size", 0)


static func fit_size(text: String, max_w: float) -> int:
	var w: float = font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	return SIZE if w <= max_w else CH


static func tint_button(b: Button, variant: String = "cream", fs: int = SIZE) -> void:
	b.add_theme_font_override("font", font(variant))
	b.add_theme_font_size_override("font_size", fs)
	for fc: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(fc, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
	b.add_theme_constant_override("outline_size", 0)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func apply_button(b: Button, variant: String = "cream", fs: int = SIZE) -> void:
	tint_button(b, variant, fs)
	b.button_down.connect(func() -> void: b.add_theme_font_override("font", font(variant + "_pressed")))
	b.button_up.connect(func() -> void: b.add_theme_font_override("font", font(variant)))
