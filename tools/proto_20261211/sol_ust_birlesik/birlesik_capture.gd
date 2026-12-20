extends SceneTree

## Sol üst: Envanter + altın/parça/ruh + Dükkan tek parça prototipleri (A Tek Sütun / B Geniş Pano / C Kare Düğmeler / D Uzun Şerit).
## Oyuna bağlı DEĞİL; gerçek kit dokuları (HudTrayKit) ve gerçek ikonlarla oyun içinde yakalar. Çıktı out/*.png, sheet.py özet.

const HudTrayKit := preload("res://scripts/hud_tray_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
var HudTooltip: GDScript = null
var ChestArt: GDScript = null
var DKs: GDScript = null
const PixeloidBold: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const SHOP_ICON: Texture2D = preload("res://assets/ui/kit/hud_icon_shop.png")
const SHARD_ICON: Texture2D = preload("res://assets/pickups/weapon_shard/shard_icon.png")
const CHEST_REGION := Rect2(3.0, 7.0, 27.0, 24.0)
const GOLD_V := 1480
const SHARD_V := 60
const SOUL_V := 37
const TIMER_TXT := "2:52"

var GM: Node = null
var _gold_tex: Texture2D = null
var _ready := false
var _chests := Vector2i.ZERO
var _key := "B"
var _inv_key := "I"


class _Div extends Control:
	func _draw() -> void:
		HudTrayKit.draw_divider(self, 0.0, size.x, 0.0)


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _out() -> String:
	var d: String = OS.get_environment("BIRLESIK_DIR")
	if d == "":
		d = ProjectSettings.globalize_path("res://tools/proto_20261211/sol_ust_birlesik/out")
	DirAccess.make_dir_recursive_absolute(d)
	return d


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_BILINEAR)
	img.save_png(_out().path_join(name))
	print("SHOT %s" % name)


func _put(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
	c.custom_minimum_size = r.size


func _tray(parent: Control, r: Rect2) -> void:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", HudTrayKit.tray(15.0, 15.0))
	_put(p, r)
	parent.add_child(p)


func _div(parent: Control, r: Rect2) -> void:
	var d := _Div.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(d, r)
	parent.add_child(d)


func _icon(tex: Texture2D, side: float, alpha: float = 1.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = Vector2(side, side)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.self_modulate = Color(1.0, 1.0, 1.0, alpha)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _num(text: String, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", PixeloidBold)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _txt(text: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _well(parent: Control, r: Rect2, tex: Variant, side: float, text: String, col: Color, center: bool = false) -> void:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", HudTrayKit.well())
	_put(box, r)
	var m := MarginContainer.new()
	for s: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 6)
	box.add_child(m)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER if center else BoxContainer.ALIGNMENT_BEGIN
	hb.add_theme_constant_override("separation", 6)
	m.add_child(hb)
	if tex is Texture2D:
		hb.add_child(_icon(tex, side))
	else:
		var ic: Control = DKs.ShardIcon.new(side)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(ic)
	hb.add_child(_num(text, col))
	parent.add_child(box)


func _chest_tex(elite: bool) -> Texture2D:
	var at := AtlasTexture.new()
	at.atlas = ChestArt.sheet(elite)
	at.region = Rect2(Vector2(ChestArt.FRAME_CLOSED * ChestArt.FRAME_PX, 0.0) + CHEST_REGION.position, CHEST_REGION.size)
	return at


func _chest_wells(parent: Control, a: Rect2, b: Rect2) -> void:
	_well(parent, a, _chest_tex(false), 27.0, "x%d" % _chests.x, HT.PRICE, true)
	_well(parent, b, _chest_tex(true), 27.0, "x%d" % _chests.y, HT.SOUL, true)


func _currency(parent: Control, g: Rect2, s: Rect2, k: Rect2, side: float) -> void:
	_well(parent, g, _gold_tex, side, str(GOLD_V), HT.PRICE)
	_well(parent, s, SHARD_ICON, side, str(SHARD_V), HT.SHARD)
	_well(parent, k, null, side, str(SOUL_V), HT.SOUL)


func _plate(parent: Control, r: Rect2) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudTrayKit.style_plate_button(b)
	_put(b, r)
	parent.add_child(b)
	return b


func _inv_plate(parent: Control, r: Rect2) -> void:
	var b := _plate(parent, r)
	b.text = tr("Envanter")
	b.icon = HudTrayKit.BAG_ICON
	b.expand_icon = false
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_constant_override("h_separation", 6)
	b.add_theme_font_size_override("font_size", 32)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _shop_tail(hb: Container) -> void:
	if _ready:
		var k: PanelContainer = HudTooltip.make_keycap(_key, 33.0, 32)
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		hb.add_child(k)
	else:
		hb.add_child(_num(TIMER_TXT, HT.DIM))


func _shop_plate(parent: Control, r: Rect2, with_name: bool) -> void:
	var b := _plate(parent, r)
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 9.0
	hb.offset_right = -9.0
	hb.add_theme_constant_override("separation", 6)
	if not with_name:
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(hb)
	hb.add_child(_icon(SHOP_ICON, 32.0, 1.0 if _ready else 0.55))
	if with_name:
		var n := _txt(tr("Dükkan"), 32, HT.ACCENT if _ready else HT.DIM)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(n)
	_shop_tail(hb)


func _square(parent: Control, r: Rect2, tex: Texture2D, alpha: float, caption: Control) -> void:
	var b := _plate(parent, r)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	b.add_child(vb)
	vb.add_child(_icon(tex, 32.0, alpha))
	caption.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(caption)


func _has_chests() -> bool:
	return _chests.x > 0 or _chests.y > 0


func _build_a(c: Control) -> void:
	var h: float = 234.0 if _has_chests() else 183.0
	_tray(c, Rect2(0, 0, 276, h))
	_inv_plate(c, Rect2(15, 15, 246, 45))
	_div(c, Rect2(15, 63, 246, 6))
	_currency(c, Rect2(15, 72, 102, 39), Rect2(120, 72, 69, 39), Rect2(192, 72, 69, 39), 27.0)
	_div(c, Rect2(15, 114, 246, 6))
	_shop_plate(c, Rect2(15, 123, 246, 45), true)
	if _has_chests():
		_div(c, Rect2(15, 171, 246, 6))
		_chest_wells(c, Rect2(15, 180, 120, 39), Rect2(138, 180, 123, 39))


func _build_b(c: Control) -> void:
	_tray(c, Rect2(0, 0, 456, 126))
	_inv_plate(c, Rect2(15, 15, 210, 45))
	_shop_plate(c, Rect2(231, 15, 210, 45), true)
	_div(c, Rect2(15, 63, 426, 6))
	_currency(c, Rect2(15, 72, 108, 39), Rect2(126, 72, 84, 39), Rect2(213, 72, 84, 39), 32.0)
	if _has_chests():
		_chest_wells(c, Rect2(300, 72, 69, 39), Rect2(372, 72, 69, 39))


func _build_c(c: Control) -> void:
	var h: float = 237.0 if _has_chests() else 186.0
	_tray(c, Rect2(0, 0, 222, h))
	_square(c, Rect2(15, 15, 75, 75), HudTrayKit.BAG_ICON, 1.0, HudTooltip.make_keycap(_inv_key, 33.0, 32))
	var cap: Control
	if _ready:
		cap = HudTooltip.make_keycap(_key, 33.0, 32)
	else:
		cap = _num(TIMER_TXT, HT.DIM)
	_square(c, Rect2(15, 96, 75, 75), SHOP_ICON, 1.0 if _ready else 0.55, cap)
	_currency(c, Rect2(96, 15, 111, 48), Rect2(96, 69, 111, 48), Rect2(96, 123, 111, 48), 32.0)
	if _has_chests():
		_div(c, Rect2(15, 174, 192, 6))
		_chest_wells(c, Rect2(15, 183, 96, 39), Rect2(114, 183, 93, 39))


func _build_d(c: Control) -> void:
	var w: float = 633.0 if _has_chests() else 480.0
	_tray(c, Rect2(0, 0, w, 75))
	var b := _plate(c, Rect2(15, 15, 54, 45))
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(cc)
	cc.add_child(_icon(HudTrayKit.BAG_ICON, 32.0))
	_currency(c, Rect2(75, 15, 102, 45), Rect2(180, 15, 84, 45), Rect2(267, 15, 84, 45), 32.0)
	_shop_plate(c, Rect2(357, 15, 108, 45), false)
	if _has_chests():
		_chest_wells(c, Rect2(471, 15, 72, 45), Rect2(546, 15, 72, 45))


func _set_state(main: Node, ready: bool) -> void:
	_ready = ready
	_chests = Vector2i(2, 1) if ready else Vector2i.ZERO
	main.set("_shop_charge_left", 0.0 if ready else 172.4)
	GM.set("pending_chest_tiers", [1, 1] if ready else [])
	GM.set("pending_elite_chests", 1 if ready else 0)


func _run() -> void:
	await process_frame
	HudTooltip = load("res://scripts/hud_tooltip.gd")
	ChestArt = load("res://scripts/chest_art.gd")
	DKs = load("res://scripts/menu_dark_kit.gd")
	GM = root.get_node("GameManager")
	AudioServer.set_bus_mute(0, true)
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	GM.call("reset")
	GM.set("selected_char_id", 2)
	GM.set("selected_character", (load("res://scripts/characters.gd") as GDScript).call("get_def", 2).get("skill", 1))
	GM.set("selected_start_weapon", "uzunkilic")
	GM.set("selected_pet", "kirpi")
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await _wait(2.5)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(1.0)
	var main: Node = current_scene
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	for n in main.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.ends_with("house_intro.gd"):
			n.set_process(false)
	await _wait(2.0)
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	var hud: Node = main.get_node("HUD")
	GM.gold = GOLD_V
	GM.call("add_weapon_shards", SHARD_V - int(GM.weapon_shards))
	_key = str(GM.call("get_action_hint_label", "shop"))
	_inv_key = str(GM.call("get_action_hint_label", "inventory"))
	var st: Node = hud.get_node_or_null("SoulTab")
	if st:
		st.call("_set_shown", SOUL_V)
	var gi: Node = hud.get("gold_indicator")
	for tr2 in gi.find_children("*", "TextureRect", true, false):
		_gold_tex = (tr2 as TextureRect).texture
		break
	var lc: Control = hud.get("_left_console")
	var origin: Vector2 = lc.position
	print("VERI origin=", origin, " gold_tex=", _gold_tex, " key=", _key)
	for ready: bool in [false, true]:
		_set_state(main, ready)
		await _wait(0.8)
		await _shot("simdi_%s.png" % ("hazir" if ready else "bekle"))
	var sc: Node = hud.get("shop_console")
	for n2: Variant in [lc, hud.get("envanter_toggle_button"), gi, hud.get("_shard_indicator"), st, sc, hud.get_node_or_null("GoldGainPopup")]:
		if n2 is CanvasItem and is_instance_valid(n2):
			(n2 as Node).set_process(false)
			(n2 as CanvasItem).visible = false
	if OS.get_environment("BIRLESIK_ONLY") == "oyun":
		quit()
		return
	var only: String = OS.get_environment("BIRLESIK_ONLY")
	for v: String in ["A", "B", "C", "D"]:
		if only != "" and not only.contains(v):
			continue
		for ready2: bool in [false, true]:
			_set_state(main, ready2)
			var c := Control.new()
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.position = origin
			hud.add_child(c)
			call("_build_" + v.to_lower(), c)
			await _wait(0.5)
			await _shot("%s_%s.png" % [v, "hazir" if ready2 else "bekle"])
			c.queue_free()
			await process_frame
	quit()
