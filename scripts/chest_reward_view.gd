extends Control
const Loc := preload("res://scripts/localization.gd")


signal landed
signal choices_shown

const HT := preload("res://scripts/hud_theme.gd")
const DarkKit := preload("res://scripts/shop_dark_kit.gd")
const ItemStatArt := preload("res://scripts/item_stat_art.gd")
const PlankButton := preload("res://scripts/plank_button.gd")
const GoldBurst := preload("res://scripts/chest_gold_burst.gd")
const NUM_FONT := preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const COIN_SHEET := preload("res://assets/pickups/gold/gold_coin.png")

const ITEM_PX := 192.0
const ITEM_Y := 350.0
const MOUTH_Y := 588.0
const FLY_AT := 0.05
const FLY_TIME := 0.5
const FLY_ARC := 60.0
const NAME_AT := 0.55
const STATS_AT := 0.65
const STAT_GAP := 0.1
const PASSIVE_AT := 0.85
const BUTTONS_AT := 1.0
const FADE := 0.18
const SLIDE := 36.0
const DONE_AT := BUTTONS_AT + FADE
const GOLD_AT := 0.1
const GOLD_COUNT_TIME := 0.8
const SIDE_GAP := 162.0
const EDGE := 48.0
const PASSIVE_WIDTHS := [400.0, 520.0, 640.0]
const PASSIVE_MAX_H := 430.0
const LIGHT_ALPHA := 0.34
const GLOW_ALPHA := 0.30

static var _cone_tex: ImageTexture = null
static var _radial_tex: GradientTexture2D = null

var al_button: Button = null
var sat_button: Button = null
var name_label: Label = null
var stat_rows: Array[Control] = []
var passive_box: Control = null
var gold_row: Control = null

var _font: Font = null
var _phone: bool = false
var _cx: float = 960.0
var _delay: float = 0.0
var _t: float = 0.0
var _gold: int = 0
var _gold_label: Label = null
var _item: Control = null
var _reveals: Array = []
var _light: Control = null
var _landed: bool = false
var _shown: bool = false


static func radial(col: Color, alpha: float, center: Vector2, radius: float) -> TextureRect:
	if _radial_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
		_radial_tex = GradientTexture2D.new()
		_radial_tex.gradient = g
		_radial_tex.fill = GradientTexture2D.FILL_RADIAL
		_radial_tex.fill_from = Vector2(0.5, 0.5)
		_radial_tex.fill_to = Vector2(1.0, 0.5)
		_radial_tex.width = 256
		_radial_tex.height = 256
	return _soft_rect(_radial_tex, Color(col, alpha), Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0))


static func _soft_rect(tex: Texture2D, col: Color, r: Rect2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.modulate = col
	tr.position = r.position
	tr.size = r.size
	return tr


static func _cone() -> ImageTexture:
	if _cone_tex != null:
		return _cone_tex
	var w: int = 64
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var v: float = (float(y) + 0.5) / h
		var half: float = lerpf(190.0, 84.0, v)
		var foot: float = 1.0 - smoothstep(0.93, 1.0, v)
		for x in w:
			var dist: float = absf((float(x) + 0.5) / w - 0.5) * 480.0
			var side: float = 1.0 - smoothstep(half - 36.0, half + 36.0, dist)
			img.set_pixel(x, y, Color(1, 1, 1, v * side * foot))
	_cone_tex = ImageTexture.create_from_image(img)
	return _cone_tex


func setup(item_key: String, gold: int, delay: float, block_text: String, refund: int, elite: bool, phone: bool, light_parent: Control) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIKit.theme()
	_font = theme.default_font
	_phone = phone
	_gold = gold
	_delay = delay
	_cx = roundf(get_viewport().get_visible_rect().size.x * 0.5) if is_inside_tree() else 960.0
	_build_light(HT.CHEST_LIGHT_ELITE if elite else HT.CHEST_LIGHT, light_parent)
	if gold > 0:
		var burst := GoldBurst.new()
		burst.position = Vector2(_cx, MOUTH_Y)
		add_child(burst)
		_build_gold_row()
	_build_item(item_key)
	_build_names(item_key)
	_build_stats(item_key)
	_build_passive(str(Items.get_def(item_key).get("passive", "")))
	_build_buttons(block_text, refund)
	_apply()


func _build_light(col: Color, parent: Control) -> void:
	_light = Control.new()
	_light.name = "ChestLight"
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.add_child(_soft_rect(_cone(), Color(col, LIGHT_ALPHA), Rect2(_cx - 240.0, 190.0, 480.0, 420.0)))
	_light.add_child(radial(col, GLOW_ALPHA, Vector2(_cx, ITEM_Y), 230.0))
	(parent if parent != null else self).add_child(_light)


func _text(parent: Control, s: String, x: float, baseline: float, fs: int, col: Color, centered: bool = false, font: Font = null) -> Label:
	var f: Font = font if font != null else _font
	var l := Label.new()
	l.text = s
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", HT.DEEP)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	var w: float = _width(s, fs, f)
	l.position = Vector2(roundf(x - w * 0.5) if centered else roundf(x), roundf(baseline - f.get_ascent(fs)))
	l.size = Vector2(w, f.get_height(fs))
	return l


func _width(s: String, fs: int, font: Font = null) -> float:
	return (font if font != null else _font).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _group(at: float, slide: float) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	_reveals.append([c, at, slide])
	return c


func _build_item(item_key: String) -> void:
	_item = Control.new()
	_item.name = "Item"
	_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_item)
	var tex: Texture2D = Items.icon(item_key)
	if tex == null:
		return
	var texel: float = ITEM_PX / tex.get_width()
	for off: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		_item.add_child(_icon(tex, off * texel, HT.DEEP))
	_item.add_child(_icon(tex, Vector2.ZERO, Color.WHITE))


func _icon(tex: Texture2D, off: Vector2, col: Color) -> TextureRect:
	var tr: TextureRect = _soft_rect(tex, col, Rect2(off - Vector2.ONE * ITEM_PX * 0.5, Vector2.ONE * ITEM_PX))
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return tr


func _build_names(item_key: String) -> void:
	var g: Control = _group(NAME_AT, 0.0)
	var tier: int = clampi(Items.kademe(item_key) - 1, 0, 2)
	_text(g, Loc.t(DarkKit.TIER_NAME[tier]), _cx, 132.0 if _phone else 148.0, 48 if _phone else 32, DarkKit.TIER_COL[tier], true)
	name_label = _text(g, str(Items.get_def(item_key).get("name", item_key.capitalize())), _cx, 196.0, 64 if _phone else 48, HT.TEXT, true)


func _build_stats(item_key: String) -> void:
	var rows: Array = ItemStatArt.rows(item_key)
	var vs: int = 45 if _phone else 27
	var ls: int = 48 if _phone else 32
	var icon: float = 72.0 if _phone else 48.0
	var step: float = 80.0 if _phone else 54.0
	var widest: float = _stats_width(rows, icon, vs, ls)
	if _phone and widest > _cx - SIDE_GAP - EDGE:
		ls = 32
		widest = _stats_width(rows, icon, vs, ls)
	var x: float = _cx - SIDE_GAP - widest
	for i in rows.size():
		var r: Dictionary = rows[i]
		var y: float = ITEM_Y + (float(i) - (rows.size() - 1) * 0.5) * step
		var g: Control = _group(STATS_AT + i * STAT_GAP, SLIDE)
		if str(r["icon"]) != "":
			var ic: TextureRect = _soft_rect(load(str(r["icon"])) as Texture2D, Color.WHITE, Rect2(roundf(x), roundf(y - icon * 0.5), icon, icon))
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			g.add_child(ic)
		_text(g, r["value"], x + icon + 12.0, y + (16.0 if _phone else 10.0), vs, r["ink"], false, NUM_FONT)
		_text(g, r["label"], x + icon + 24.0 + _width(r["value"], vs, NUM_FONT), y + (14.0 if ls > 32 else 9.0), ls, HT.TEXT)
		stat_rows.append(g)


func _stats_width(rows: Array, icon: float, vs: int, ls: int) -> float:
	var widest: float = 0.0
	for r: Dictionary in rows:
		widest = maxf(widest, icon + 24.0 + _width(r["value"], vs, NUM_FONT) + _width(r["label"], ls))
	return widest


func _build_passive(passive: String) -> void:
	var fs: int = 48 if _phone else 32
	var line: float = 45.0 if _phone else 30.0
	var body: String = passive if passive != "" else Loc.t("Yok")
	var width: float = PASSIVE_WIDTHS[0]
	var lines: int = 1
	for w: float in PASSIVE_WIDTHS:
		width = w
		var h: float = _font.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
		lines = maxi(1, roundi(h / _font.get_height(fs)))
		if (lines + 1) * line <= PASSIVE_MAX_H:
			break
	passive_box = _group(PASSIVE_AT, -SLIDE)
	var x: float = _cx + SIDE_GAP
	var base: float = ITEM_Y + 9.0 * (1.5 if _phone else 1.0) - lines * line * 0.5
	_text(passive_box, Loc.t("Pasif"), x, base, fs, Color(HT.INK["passive"]))
	var l: Label = _text(passive_box, body, x, base + line, fs, HT.TEXT if passive != "" else HT.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", int(line - _font.get_height(fs)))
	l.size = Vector2(width, lines * line)


func _build_gold_row() -> void:
	gold_row = Control.new()
	gold_row.name = "GoldRow"
	gold_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gold_row)
	var vs: int = 45 if _phone else 27
	var ls: int = 48 if _phone else 32
	var coin: float = 80.0 if _phone else 48.0
	var value_w: float = _width("+%d" % _gold, vs, NUM_FONT)
	var word: String = Loc.t("Altın")
	var x: float = roundf(_cx - (coin + 24.0 + value_w + _width(word, ls)) * 0.5)
	var at := AtlasTexture.new()
	at.atlas = COIN_SHEET
	at.region = Rect2(0, 0, 16, 16)
	var y: float = 804.0 if _phone else 792.0
	var c: TextureRect = _soft_rect(at, Color.WHITE, Rect2(x, y - coin * 0.5, coin, coin))
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gold_row.add_child(c)
	_gold_label = _text(gold_row, "+%d" % _gold, x + coin + 12.0, y + (15.0 if _phone else 9.0), vs, HT.PRICE, false, NUM_FONT)
	_text(gold_row, word, x + coin + 24.0 + value_w, y + (14.0 if _phone else 9.0), ls, HT.TEXT)


func _build_buttons(block_text: String, refund: int) -> void:
	var holder: Control = _group(BUTTONS_AT, 0.0)
	holder.name = "Buttons"
	var al := PlankButton.new()
	holder.add_child(al)
	al.setup(Loc.t(block_text) if block_text != "" else Loc.t("AL"), true, 0, block_text != "", _phone)
	al.add_to_group(&"gamepad_first_focus")
	var sat := PlankButton.new()
	holder.add_child(sat)
	sat.setup(Loc.t("SAT"), false, refund, false, _phone)
	var gap: float = 180.0 if _phone else 150.0
	var y: float = 630.0 if _phone else 603.0
	al.position = Vector2(_cx + gap, y)
	sat.position = Vector2(_cx - gap - sat.size.x, y)
	al.focus_neighbor_left = al.get_path_to(sat)
	sat.focus_neighbor_right = sat.get_path_to(al)
	al_button = al
	sat_button = sat


func skip() -> void:
	_t = maxf(_t, _delay + DONE_AT + 0.05)
	_apply()


func is_ready_to_choose() -> bool:
	return _shown


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	_apply()


func _input(event: InputEvent) -> void:
	if _shown or not is_visible_in_tree():
		return
	var pressed: bool = (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		get_viewport().set_input_as_handled()
		skip()


func _apply() -> void:
	var it: float = _t - _delay
	if is_instance_valid(_light):
		_light.modulate.a = clampf(_t / 0.3, 0.0, 1.0)
	if gold_row:
		gold_row.modulate.a = clampf((_t - GOLD_AT) / FADE, 0.0, 1.0)
		var k: float = 1.0 - pow(1.0 - clampf((_t - GOLD_AT) / GOLD_COUNT_TIME, 0.0, 1.0), 3.0)
		_gold_label.text = "+%d" % roundi(_gold * k)
	var p: float = clampf((it - FLY_AT) / FLY_TIME, 0.0, 1.0)
	var e: float = 1.0 - (1.0 - p) * (1.0 - p)
	var bob: float = snappedf(sin(_t * 2.4) * 5.0, 3.0) if p >= 1.0 else 0.0
	_item.visible = it >= FLY_AT
	_item.position = Vector2(_cx, roundf(lerpf(MOUTH_Y - 8.0, ITEM_Y, e) - sin(p * PI) * FLY_ARC + bob))
	for r: Array in _reveals:
		var node: Control = r[0]
		var a: float = clampf((it - float(r[1])) / FADE, 0.0, 1.0)
		node.visible = a > 0.0
		node.modulate.a = a
		node.position.x = snappedf((1.0 - a) * float(r[2]), 3.0)
	if not _landed and it >= NAME_AT:
		_landed = true
		landed.emit()
	if not _shown and it >= DONE_AT:
		_shown = true
		choices_shown.emit()
