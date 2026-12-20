class_name UIKit
extends RefCounted


const KIT := "res://assets/ui/kit/"
const DOCK_TRAY_GROW := 6.0
const HudTrayKit := preload("res://scripts/hud_tray_kit.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const ThinFrames := preload("res://scripts/thin_frames.gd")
const THIN_KINDS: Array[String] = ["window", "window_tight", "window_small", "inset", "inset_tight", "card", "card_selected", "card_sold",
	"plaque", "hud_inset_tight", "status_badge"]
const PLAQUE_INSET := [6.0, 6.0, 3.0, 3.0]
const GAME := MenuKit.GAME_DIR

const FS_BODY := 32
const FS_TITLE := 48
const FS_BIG := 64

const C_TEXT := Color("#3a2212")
const C_TEXT_DIM := Color("#5e3f24")
const C_ACCENT := Color("#8a3f1e")
const C_GOLD := Color("#8a5608")
const C_OUTLINE := Color("#3a2212")
const C_GOOD := Color("#3d6616")
const C_BAD := Color("#a3301c")
const C_CREAM := Color("#fff0d6")

const INK := {
	"health": "#2f7a1f",
	"damage": "#a82a1e",
	"crit": "#b04a24",
	"speed": "#1f6a96",
	"attack_speed": "#96640a",
	"shield": "#2a58a8",
	"shield_pen": "#80580c",
	"exp": "#6a3496",
	"luck": "#86660a",
	"range": "#a4501e",
	"cooldown": "#3a5a8a",
	"value": "#a0560a",
	"passive": "#86660a",
	"text": "#3a2212",
}
const C_CAT_ATTACK := Color("#9a2e22")
const C_CAT_DEFENSE := Color("#3d6616")
const C_CAT_UTILITY := Color("#2c5c9a")

const STATES := ["normal", "hover", "pressed", "disabled", "focus"]

const VARIANTS := {"wood": "tan", "green": "sage", "red": "rose", "dark": "bark"}
const BTN_MARGINS := [8, 5, 8, 5]
const BTN_CONTENT := [18, 4, 18, 4]
const BTN_CONTENT_PRESSED := [18, 6, 18, 2]
const MINI_MARGINS := [4, 4, 4, 4]
const MINI_CONTENT := [6, 6, 6, 6]
const MINI_CONTENT_PRESSED := [6, 8, 6, 4]

static var _tex_cache: Dictionary = {}
static var _style_cache: Dictionary = {}


static func theme() -> Theme:
	return MenuKit.build_theme(MenuKit.PAL_GAME)


static func tex(file: String) -> Texture2D:
	if _tex_cache.has(file):
		return _tex_cache[file]
	var t: Texture2D = load(KIT + file) as Texture2D
	_tex_cache[file] = t
	return t


static func game_tex(file: String) -> Texture2D:
	return MenuKit.tex(file, GAME)


static func button_style(variant: String = "wood", state: String = "normal", mini: bool = false) -> StyleBox:
	var v: String = VARIANTS.get(variant, variant)
	if mini:
		return MenuKit.btn_style(GAME, "btn_mini_", v, state, MINI_MARGINS, MINI_CONTENT, MINI_CONTENT_PRESSED)
	return MenuKit.btn_style(GAME, "btn_", v, state, BTN_MARGINS, BTN_CONTENT, BTN_CONTENT_PRESSED)


static func style_button(btn: Button, variant: String = "wood", mini: bool = false, font_size: int = -1) -> void:
	if not is_instance_valid(btn):
		return
	for st in STATES:
		btn.add_theme_stylebox_override(st, button_style(variant, st, mini))
	var v: String = VARIANTS.get(variant, variant)
	var cols: Array = MenuKit.BTN_TEXT.get(v, MenuKit.BTN_TEXT["tan"])
	btn.add_theme_color_override("font_color", cols[0])
	btn.add_theme_color_override("font_hover_color", cols[1])
	btn.add_theme_color_override("font_pressed_color", cols[0])
	btn.add_theme_color_override("font_focus_color", cols[0])
	btn.add_theme_color_override("font_hover_pressed_color", cols[0])
	btn.add_theme_color_override("font_disabled_color", MenuKit.PAL_GAME["disabled_text"])
	btn.add_theme_constant_override("outline_size", 0)
	if font_size > 0:
		btn.add_theme_font_size_override("font_size", font_size)


static func panel_style(kind: String = "window") -> StyleBox:
	var key: String = "p|" + kind
	if _style_cache.has(key):
		return _style_cache[key]
	var sb: StyleBox
	match kind:
		"window":
			sb = MenuKit._tex_style("panel.png", [10, 10, 10, 10], [44, 44, 44, 44], true, GAME)
		"window_tight":
			sb = MenuKit._tex_style("panel.png", [10, 10, 10, 10], [18, 18, 18, 18], true, GAME)
		"window_small":
			sb = MenuKit._tex_style("panel.png", [10, 10, 10, 10], [14, 12, 14, 12], true, GAME)
		"inset":
			sb = MenuKit._tex_style("inset.png", [4, 4, 4, 4], [12, 12, 12, 12], true, GAME)
		"inset_tight":
			sb = MenuKit._tex_style("inset.png", [4, 4, 4, 4], [6, 4, 6, 4], true, GAME)
		"card":
			sb = MenuKit._tex_style("card_normal.png", [5, 5, 5, 5], [14, 14, 14, 14], true, GAME)
		"card_selected":
			sb = MenuKit._tex_style("card_selected.png", [5, 5, 5, 5], [14, 14, 14, 14], true, GAME)
		"card_sold":
			sb = MenuKit._tex_style("card_sold.png", [5, 5, 5, 5], [14, 14, 14, 14], true, GAME)
		"plaque":
			sb = MenuKit._tex_style("plaque.png", [6, 5, 6, 5], [22, 6, 22, 6], false, GAME)
		"hud_plaque":
			var hp: StyleBoxTexture = MenuKit._tex_style("hud_plaque_clean.png", [6, 5, 6, 5], [22, 6, 22, 6], false, GAME)
			sb = ThinFrames.tray(hp) if HudTheme.THIN_FRAMES else HudTrayKit.grain(hp, PLAQUE_INSET)
		"hud_inset_tight":
			sb = MenuKit._tex_style("hud_inset.png", [4, 4, 4, 4], [6, 4, 6, 4], true, GAME)
		"banner":
			sb = MenuKit.style("banner", GAME)
		"status_badge":
			var b := StyleBoxTexture.new()
			b.texture = tex("panel_status_badge.png")
			_margins(b, 10.0, 4.0)
			sb = b
		"dock_side_legend", "dock_side_stats":
			var ds := StyleBoxTexture.new()
			ds.texture = tex("hud_dock_tray_side.png")
			ds.texture_margin_left = 18.0
			ds.texture_margin_top = 18.0
			ds.texture_margin_right = 18.0
			ds.texture_margin_bottom = 18.0
			ds.expand_margin_bottom = DOCK_TRAY_GROW
			if kind == "dock_side_legend":
				ds.expand_margin_top = DOCK_TRAY_GROW
				ds.expand_margin_right = DOCK_TRAY_GROW
			else:
				ds.expand_margin_left = DOCK_TRAY_GROW
			sb = ThinFrames.tray(ds) if HudTheme.THIN_FRAMES else HudTrayKit.grain(ds, HudTrayKit.TRAY_INSET)
		"ability_bar":
			var a := StyleBoxTexture.new()
			a.texture = tex("hud_dock_tray.png")
			a.texture_margin_left = 36.0
			a.texture_margin_right = 36.0
			a.texture_margin_top = 76.0
			a.texture_margin_bottom = 75.0
			a.expand_margin_left = DOCK_TRAY_GROW
			a.expand_margin_right = DOCK_TRAY_GROW
			a.expand_margin_top = DOCK_TRAY_GROW
			a.expand_margin_bottom = DOCK_TRAY_GROW
			a.content_margin_left = 10.0
			a.content_margin_right = 10.0
			a.content_margin_top = 6.0
			a.content_margin_bottom = 6.0
			sb = ThinFrames.tray(a) if HudTheme.THIN_FRAMES else HudTrayKit.grain(a, HudTrayKit.TRAY_INSET)
		"hud_flat":
			sb = _flat(HUD_FLAT_BG, HUD_FLAT_BORDER, 8.0, 6.0)
		"hud_flat_btn":
			sb = _flat(Color(0.26, 0.17, 0.1, 0.92), HUD_FLAT_BORDER, 8.0, 2.0)
		"hud_flat_btn_hover":
			sb = _flat(Color(0.36, 0.24, 0.14, 0.95), Color(0.66, 0.48, 0.28), 8.0, 2.0)
		"hud_flat_btn_pressed":
			sb = _flat(Color(0.18, 0.11, 0.06, 0.95), HUD_FLAT_BORDER, 8.0, 2.0)
		_:
			sb = StyleBoxEmpty.new()
	if HudTheme.THIN_FRAMES and sb is StyleBoxTexture and kind in THIN_KINDS:
		sb = ThinFrames.from_texture(sb)
	_style_cache[key] = sb
	return sb


const HUD_FLAT_BG := Color(0.11, 0.075, 0.05, 0.8)
const HUD_FLAT_BORDER := Color(0.47, 0.33, 0.19, 1.0)
const HUD_TEXT_LIGHT := Color(0.95, 0.9, 0.8)
const HUD_TEXT_DIM := Color(0.72, 0.64, 0.52)
const HUD_TEXT_ACCENT := Color(1.0, 0.8, 0.42)


static func _flat(bg: Color, border: Color, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = bg
	f.border_color = border
	f.set_border_width_all(2)
	f.set_corner_radius_all(3)
	f.anti_aliasing = false
	f.content_margin_left = pad_x
	f.content_margin_right = pad_x
	f.content_margin_top = pad_y
	f.content_margin_bottom = pad_y
	return f


static func style_flat_button(btn: Button, font_size: int = 16) -> void:
	btn.add_theme_stylebox_override("normal", panel_style("hud_flat_btn"))
	btn.add_theme_stylebox_override("hover", panel_style("hud_flat_btn_hover"))
	btn.add_theme_stylebox_override("pressed", panel_style("hud_flat_btn_pressed"))
	btn.add_theme_stylebox_override("disabled", panel_style("hud_flat_btn_pressed"))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_size)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(c, HUD_TEXT_LIGHT)
	btn.add_theme_color_override("font_disabled_color", HUD_TEXT_DIM)


static func _margins(sb: StyleBoxTexture, tex_margin: float, content: float) -> void:
	sb.texture_margin_left = tex_margin
	sb.texture_margin_right = tex_margin
	sb.texture_margin_top = tex_margin
	sb.texture_margin_bottom = tex_margin
	sb.content_margin_left = content
	sb.content_margin_right = content
	sb.content_margin_top = content
	sb.content_margin_bottom = content


static func style_label(lbl: Label, font_size: int = FS_BODY, color: Color = C_TEXT, outline: int = 0) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline > 0 and color.get_luminance() > 0.55:
		lbl.add_theme_color_override("font_outline_color", C_OUTLINE)
		lbl.add_theme_constant_override("outline_size", outline)
	else:
		lbl.add_theme_constant_override("outline_size", 0)
