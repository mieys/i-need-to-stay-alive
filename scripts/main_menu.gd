extends Control


const UiAnim := preload("res://scripts/ui_anim.gd")
const ShowcasePreload := preload("res://scripts/showcase_preload.gd")
const SettingsScreenScript := preload("res://scripts/settings_screen.gd")
const RecordsScreenScript := preload("res://scripts/records_screen.gd")
const CreditsScreenScript := preload("res://scripts/credits_screen.gd")
const SoulShopScreenScript := preload("res://scripts/soul_shop_screen.gd")
const DK := preload("res://scripts/menu_dark_kit.gd")
const LobbyUI := preload("res://scripts/menu_lobby_ui.gd")
const WC := preload("res://scripts/weapon_catalog.gd")
const PC := preload("res://scripts/pet_catalog.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const RunRecordsScript: GDScript = preload("res://scripts/run_records.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const PK := preload("res://scripts/phone_menu_kit.gd")
const FM := preload("res://scripts/fire_menu_kit.gd")
const LastLoadout := preload("res://scripts/last_loadout.gd")
const WoodFont := preload("res://scripts/wood_font.gd")

const TITLE := "POTPOURRI"
const SCREEN := Vector2(1920, 1080)
const COL_W := 560.0
const CampScene := preload("res://scripts/menu_camp_scene.gd")
const BgBlur := preload("res://scripts/menu_bg_blur.gd")

var _settings_screen: Control = null
var _bg_blur: Control = null
var _records_screen: Control = null
var _credits_screen: Control = null

var _start_btn: Button
var _multiplayer_btn: Button
var _records_btn: Button
var _soul_shop_btn: Button
var _settings_btn: Button
var _credits_btn: Button
var _exit_btn: Button
var _stage: Control = null
var _shard_label: Label = null


func _ready() -> void:
	DisplayServer.window_set_title("Potpourri")
	GameManager.content_unlock_mode = false
	GameManager.leave_test_map()
	if preload("res://scripts/map_profiles.gd").is_test_map_id(str(GameManager.selected_map)):
		GameManager.selected_map = preload("res://scripts/map_profiles.gd").DEFAULT_ID
	theme = MenuKit.theme()
	_build_scene()
	ShowcasePreload.start(get_tree())
	if MobileUIScript.enabled:
		_build_phone_menu()
	else:
		_build_left_panel()
	UISound.connect_all_buttons(self)
	_start_btn.grab_focus()


func _build_scene() -> void:
	var layer := Control.new()
	layer.name = "BackgroundImage"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.clip_contents = true
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_stage)
	_stage.size = SCREEN
	CampScene.build(_stage)
	var shade := TextureRect.new()
	shade.texture = load(FM.SHADE_PATH)
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(shade)
	shade.position = Vector2.ZERO
	shade.size = SCREEN
	_bg_blur = BgBlur.add_to(layer)
	_bg_blur.visible = false
	layer.resized.connect(_fit_stage.bind(layer))
	_fit_stage(layer)


func _fit_stage(layer: Control) -> void:
	if _stage == null or layer.size.x < 1.0:
		return
	var s: float = maxf(layer.size.x / SCREEN.x, layer.size.y / SCREEN.y)
	_stage.scale = Vector2(s, s)
	_stage.position = ((layer.size - SCREEN * s) * 0.5).floor()


const ITEM_ICON := 48.0
const ITEM_H := 92.0
const HT := preload("res://scripts/hud_theme.gd")
const C_GOLD := HT.ACCENT
const C_GOLD_DIM := HT.ACCENT_SOFT
const C_CREAM := HT.TEXT
const C_SUB := HT.DIM
const C_TAG := HT.DIM
const C_RED := HT.BAD

var _items: Array = []


func _lbl(t: String, fs: int, c: Color) -> Label:
	var l := DK.lbl(t, fs, c)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


func _item_icon(spec: String) -> Control:
	var box := CenterContainer.new()
	box.custom_minimum_size = Vector2(ITEM_ICON * 1.6, ITEM_ICON)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match spec:
		"face1":
			box.add_child(DK.icon(_face_tex(1), ITEM_ICON))
		"faces":
			var c := Control.new()
			c.custom_minimum_size = Vector2(ITEM_ICON * 1.6, ITEM_ICON)
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for i in 3:
				var f: Control = DK.icon(_face_tex([4, 8, 1][i]), ITEM_ICON * 0.75)
				f.position = Vector2(i * ITEM_ICON * 0.42, ITEM_ICON * 0.25 if i == 1 else 0.0)
				c.add_child(f)
			box.add_child(c)
		"shard":
			box.add_child(DK.ShardIcon.new(ITEM_ICON * 0.66))
		_:
			box.add_child(DK.icon(load(spec) as Texture2D, ITEM_ICON))
	return box


func _face_tex(id: int) -> Texture2D:
	return LobbyUI.face_texture(str(Characters.get_def(id).get("portrait", "")))


func _record_text() -> String:
	var data: Dictionary = RunRecordsScript.load_all()
	if int(data.get("runs", 0)) <= 0:
		return "Henüz koşu yok"
	var t: int = int(float(data.get("best_time", 0.0)))
	return tr("En iyi: Kademe %d · %d:%02d") % [int(data.get("best_tier", 0)), t / 60, t % 60]


func _menu_item(title: String, sub: String, icon_spec: String, danger: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(COL_W, ITEM_H)
	b.flat = true
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var row := DK.h(14)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(64, 64)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slot)
	row.add_child(_item_icon(icon_spec))
	var v := DK.v(-2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var tl := _lbl(title, DK.FS_TITLE, C_RED if danger else C_CREAM)
	WoodFont.apply_label(tl, "red" if danger else "cream")
	v.add_child(tl)
	var sl := _lbl(sub, DK.FS_LABEL, C_SUB)
	v.add_child(sl)
	row.add_child(v)
	b.add_child(row)
	var it := {"btn": b, "title": tl, "sub": sl, "danger": danger, "row": row}
	_items.append(it)
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.focus_entered.connect(_set_item_selected.bind(it, true))
	b.focus_exited.connect(_set_item_selected.bind(it, false))
	return b


func _set_item_selected(it: Dictionary, on: bool) -> void:
	var tl: Label = it["title"]
	UiAnim.slide_x(it["row"] as Control, 12.0 if on else 0.0)
	if on:
		tl.add_theme_font_override("font", WoodFont.font("gold"))
		(it["sub"] as Label).add_theme_color_override("font_color", C_GOLD_DIM)
	else:
		tl.add_theme_font_override("font", WoodFont.font("red" if bool(it["danger"]) else "cream"))
		(it["sub"] as Label).add_theme_color_override("font_color", C_SUB)


const QuestPanelScript := preload("res://scripts/menu_quest_panel.gd")
const PotpourriLogo := preload("res://scripts/potpourri_logo.gd")
const LOGO_K := PotpourriLogo.K
const LOGO_FACE := Vector2(1.0, 11.0)
const SIGN_WEAPONS := false
const SIGN_WEAPON_K := 3.0
const SIGN_GAP := 6.0


func _title_sign(tag_col: Color) -> Control:
	var root := Control.new()
	root.name = "TitleSign"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lsz: Vector2 = PotpourriLogo.TEX.get_size() * LOGO_K
	var face_mid: float = (LOGO_FACE.x + LOGO_FACE.y * 0.5) * LOGO_K
	var wpn: Array[TextureRect] = []
	for key: String in (["dagger", "fire_staff"] if SIGN_WEAPONS else []):
		var t: Texture2D = WC.icon(key)
		var tr := TextureRect.new()
		tr.texture = t
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.size = t.get_size() * SIGN_WEAPON_K
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(tr)
		wpn.append(tr)
	var top: float = 0.0
	var lx: float = 0.0
	if not wpn.is_empty():
		wpn[0].flip_h = true
		top = maxf(0.0, wpn[0].size.y * 0.5 - face_mid)
		lx = wpn[0].size.x + SIGN_GAP
	var logo: Control = PotpourriLogo.new()
	logo.name = "Logo"
	logo.position = Vector2(lx, top - PotpourriLogo.art_top())
	root.add_child(logo)
	var right: float = lsz.x
	if not wpn.is_empty():
		wpn[0].position = Vector2(0.0, top + face_mid - wpn[0].size.y * 0.5).round()
		wpn[1].position = Vector2(lx + lsz.x + SIGN_GAP, top + face_mid - wpn[1].size.y * 0.5).round()
		right = wpn[1].position.x + wpn[1].size.x
	var tag := _lbl("Eğlenceli olan her şey", DK.FS_BODY, tag_col)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var fv := FontVariation.new()
	fv.base_font = tag.get_theme_font("font")
	fv.spacing_glyph = 2
	tag.add_theme_font_override("font", fv)
	var tag_y: float = top + lsz.y + PotpourriLogo.art_top() - 2.0
	tag.position = Vector2(lx, tag_y)
	tag.custom_minimum_size = Vector2(lsz.x, 0.0)
	tag.resized.connect(func() -> void: tag.position = Vector2(roundf(lx + (lsz.x - tag.size.x) * 0.5), tag_y))
	root.add_child(tag)
	root.custom_minimum_size = Vector2(right, tag_y + DK.FS_BODY)
	return root


func _build_left_panel() -> void:
	var logo := _title_sign(C_TAG)
	add_child(logo)
	MenuKit.place(logo, Vector2(40, 62), Vector2(0, 0))

	var v := DK.v(0)
	v.name = "MenuPanel"
	_start_btn = _menu_item("TEK OYUNCULU", "Tek başına hayatta kal", "face1")
	_multiplayer_btn = _menu_item("ÇOK OYUNCULU", "Oda kur ya da arkadaşına katıl", "faces")
	_soul_shop_btn = _menu_item("RUH MAĞAZASI", "", "shard")
	_shard_label = _items[_items.size() - 1]["sub"]
	_refresh_shards()
	_records_btn = _menu_item("REKORLAR", _record_text(), "res://assets/items/kralin_kadehi.png")
	_settings_btn = _menu_item("AYARLAR", "Ses, görüntü, tuşlar", "res://assets/items/tornavida.png")
	_credits_btn = _menu_item("EMEĞİ GEÇENLER", "Teşekkürler ve iletişim", "res://assets/items/urkek_yurek.png")
	_exit_btn = _menu_item("ÇIKIŞ", "Masaüstüne dön", "res://assets/items/ruzgar_yuruyen_cizmeleri.png", true)
	for b: Button in [_start_btn, _multiplayer_btn, _soul_shop_btn, _records_btn, _settings_btn, _credits_btn, _exit_btn]:
		v.add_child(b)
	add_child(v)
	MenuKit.place(v, Vector2(40, 320), Vector2(COL_W, 0))
	UiAnim.cascade(v, 0.05)
	_start_btn.pressed.connect(_on_start_pressed)
	_multiplayer_btn.pressed.connect(_on_multiplayer_pressed)
	_soul_shop_btn.pressed.connect(_on_soul_shop_pressed)
	_records_btn.pressed.connect(_on_records_pressed)
	_settings_btn.pressed.connect(_on_settings_pressed)
	_credits_btn.pressed.connect(_on_credits_pressed)
	_exit_btn.pressed.connect(_on_exit_pressed)

	var quests := QuestPanelScript.new()
	quests.name = "QuestPanel"
	add_child(quests)
	quests.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quests.offset_left = -TREE_CARD_MARGIN.x - QuestPanelScript.W
	quests.offset_right = -TREE_CARD_MARGIN.x
	quests.claimed.connect(_on_quest_claimed)
	_build_tree_card()
	_create_debug_mode_button()


func _on_quest_claimed(_amount: int) -> void:
	_refresh_shards()
	if is_instance_valid(_tree_card):
		_build_tree_card()


func _refresh_shards() -> void:
	if is_instance_valid(_shard_label):
		_shard_label.text = "Kilit aç, kalıcı geliştir" if MobileUIScript.enabled else tr("%d kıymık · kilit aç") % MetaProgressScript.shards()
	if is_instance_valid(_ph_shard_value):
		_ph_shard_value.text = str(MetaProgressScript.shards())


const PH_ITEM_W := 900.0
const PH_ITEM_H := 132.0
const PH_ITEMS_TOP := 352.0
const PH_CARD_W := 700.0
const PH_CREDITS_W := 400.0
var _ph_items: Array[Button] = []
var _ph_shard_value: Label = null


func _build_phone_menu() -> void:
	var root := Control.new()
	root.name = "PhoneMenu"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	PK.fit(root)
	var shade := FM.StepShade.new()
	shade.name = "PhoneShade"
	shade.col = Color(PK.DIMBG, 0.9)
	shade.x0 = 700.0
	shade.step_w = 80.0
	shade.steps = 10
	root.add_child(shade)
	var logo := _title_sign(DK.C_DIM)
	logo.position = Vector2(PK.SIDE + 8.0, 25.0)
	root.add_child(logo)
	var v := DK.v(8)
	v.name = "MenuPanel"
	v.position = Vector2(PK.SIDE, PH_ITEMS_TOP)
	var shard_icon := DK.ShardIcon.new(52.0)
	_start_btn = _ph_item("TEK OYUNCU", "Tek başına hayatta kal", PK.glyph(PK.G_PLAY, DK.C_TEXT, 7))
	_multiplayer_btn = _ph_item("ÇOK OYUNCU", "İnternet ya da LAN odası", PK.glyph(PK.G_USERS, DK.C_TEXT, 7))
	_soul_shop_btn = _ph_item("RUH MAĞAZASI", "Kilit aç, kalıcı geliştir", shard_icon)
	_records_btn = _ph_item("REKORLAR", "En iyiler ve başarımlar", PK.glyph(PK.G_TROPHY, DK.C_TEXT, 7))
	_settings_btn = _ph_item("AYARLAR", "Ses, grafik, dokunmatik", PK.glyph(PK.G_GEAR, DK.C_TEXT, 7))
	for b: Button in [_start_btn, _multiplayer_btn, _soul_shop_btn, _records_btn, _settings_btn]:
		v.add_child(b)
	root.add_child(v)
	_start_btn.pressed.connect(_on_start_pressed)
	_multiplayer_btn.pressed.connect(_on_multiplayer_pressed)
	_soul_shop_btn.pressed.connect(_on_soul_shop_pressed)
	_records_btn.pressed.connect(_on_records_pressed)
	_settings_btn.pressed.connect(_on_settings_pressed)
	UiAnim.cascade(v, 0.05)
	var chip := PK.inset(0.85, 0.0, DK.C_LINE)
	chip.name = "ShardChip"
	chip.get_theme_stylebox("panel").content_margin_left = 20
	chip.get_theme_stylebox("panel").content_margin_right = 24
	var ch := DK.h(14)
	ch.add_child(DK.ShardIcon.new(40.0))
	_ph_shard_value = PK.lbl(str(MetaProgressScript.shards()), PK.FS_BODY, PK.C_SOUL)
	ch.add_child(_ph_shard_value)
	chip.add_child(ch)
	chip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	chip.offset_right = -PK.SIDE
	chip.offset_left = -PK.SIDE - 10.0
	chip.offset_top = PK.TOP + 8.0
	chip.offset_bottom = PK.TOP + 8.0 + 88.0
	root.add_child(chip)
	_credits_btn = PK.button("EMEĞİ GEÇENLER", "secondary", PK.FS_SMALL, PK.G_HEART, PH_CREDITS_W, 88.0)
	_credits_btn.name = "CreditsButton"
	_credits_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_credits_btn.offset_left = -(PK.SIDE + PH_CARD_W)
	_credits_btn.offset_right = -(PK.SIDE + PH_CARD_W) + PH_CREDITS_W
	_credits_btn.offset_top = PK.TOP + 8.0
	_credits_btn.offset_bottom = PK.TOP + 8.0 + 88.0
	_credits_btn.pressed.connect(_on_credits_pressed)
	root.add_child(_credits_btn)
	var quests := QuestPanelScript.new(true)
	quests.name = "QuestPanel"
	root.add_child(quests)
	quests.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quests.offset_left = -(PK.SIDE + PH_CARD_W)
	quests.offset_right = -PK.SIDE
	quests.offset_top = PK.TOP + 8.0 + 88.0 + 12.0
	quests.claimed.connect(_on_quest_claimed)
	var lo: Dictionary = LastLoadout.load_valid()
	var card := PK.panel(0.85, 16.0)
	card.name = "LastPick"
	card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	card.offset_left = -(PK.SIDE + PH_CARD_W)
	card.offset_right = -PK.SIDE
	card.offset_top = -(PK.BOTTOM + PK.BTN_H + 20.0 + 136.0)
	card.offset_bottom = -(PK.BOTTOM + PK.BTN_H + 20.0)
	var crow := DK.h(20)
	crow.add_child(PK.portrait(_face_tex(int(lo["char"])), 104.0))
	var cv := DK.v(0)
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_child(PK.lbl("Son seçim", PK.FS_SMALL, DK.C_DIM))
	var sl := PK.lbl(LastLoadout.summary(lo), PK.FS_BODY, DK.C_TEXT)
	sl.clip_text = true
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cv.add_child(sl)
	crow.add_child(cv)
	card.add_child(crow)
	root.add_child(card)
	var quick := PK.button("HIZLI BAŞLA", "primary", PK.FS_TITLE, PK.G_PLAY, PH_CARD_W, PK.BTN_H)
	quick.name = "QuickStart"
	quick.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	quick.offset_left = -(PK.SIDE + PH_CARD_W)
	quick.offset_right = -PK.SIDE
	quick.offset_top = -(PK.BOTTOM + PK.BTN_H)
	quick.offset_bottom = -PK.BOTTOM
	quick.pressed.connect(_on_quick_start_pressed)
	root.add_child(quick)
	_create_debug_mode_button()
	var dbg: Control = get_node_or_null("DebugButton") as Control
	if dbg:
		dbg.reparent(root, false)
		dbg.position = Vector2(PK.SIDE, 1080.0 - 64.0)


func _ph_item(title: String, sub: String, icon: Control) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(PH_ITEM_W, PH_ITEM_H)
	b.flat = true
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var sel := Panel.new()
	sel.name = "Sel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(DK.C_ACCENT, 0.14)
	sb.border_width_left = 8
	sb.border_color = DK.C_ACCENT
	sel.add_theme_stylebox_override("panel", sb)
	sel.set_anchors_preset(Control.PRESET_FULL_RECT)
	sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel.visible = false
	b.add_child(sel)
	var dia := PK.glyph(PK.G_DIAMOND, Color(DK.C_DIM, 0.6), 5)
	dia.position = (Vector2(72, PH_ITEM_H * 0.5) - dia.custom_minimum_size * 0.5).floor()
	dia.size = dia.custom_minimum_size
	b.add_child(dia)
	var ib := CenterContainer.new()
	ib.position = Vector2(192 - 40, PH_ITEM_H * 0.5 - 40)
	ib.size = Vector2(80, 80)
	ib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ib.add_child(icon)
	b.add_child(ib)
	var tl := PK.lbl(title, PK.FS_TITLE, DK.C_TEXT)
	tl.position = Vector2(264, 8)
	tl.size = Vector2(620, 72)
	b.add_child(tl)
	var sl := PK.lbl(sub, PK.FS_SMALL, DK.C_DIM)
	sl.position = Vector2(264, 76)
	sl.size = Vector2(620, 44)
	b.add_child(sl)
	if title == "RUH MAĞAZASI":
		_shard_label = sl
	b.set_meta("ph", {"sel": sel, "dia": dia, "icon": icon, "title": tl})
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.focus_entered.connect(_ph_item_selected.bind(b, true))
	b.focus_exited.connect(_ph_item_selected.bind(b, false))
	_ph_items.append(b)
	return b


func _ph_item_selected(b: Button, on: bool) -> void:
	var it: Dictionary = b.get_meta("ph")
	(it["sel"] as Control).visible = on
	(it["title"] as Label).add_theme_color_override("font_color", DK.C_ACCENT if on else DK.C_TEXT)
	var ic: Control = it["icon"]
	if ic is PK.PGlyph:
		(ic as PK.PGlyph).set_color(DK.C_ACCENT if on else DK.C_TEXT)


func _on_quick_start_pressed() -> void:
	var lo: Dictionary = LastLoadout.load_valid()
	NetworkManager.disconnect_from_room()
	GameManager.reset()
	LastLoadout.apply(lo)
	await ShowcasePreload.pause(get_tree())
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


func _create_debug_mode_button() -> void:
	var btn := Button.new()
	btn.name = "DebugButton"
	btn.text = "Debug Modu"
	btn.add_theme_font_override("font", DK.font())
	btn.add_theme_font_size_override("font_size", DK.FS_LABEL)
	btn.custom_minimum_size = Vector2(168, 40)
	DK.style_button_colors(btn, Color(HT.WIN_INSET, 0.7), HT.WIN_LINE, C_SUB, C_GOLD, 2, 4, 6.0)
	btn.pressed.connect(_on_debug_mode_pressed)
	add_child(btn)
	MenuKit.place(btn, Vector2(40, SCREEN.y - 64.0), btn.custom_minimum_size)


func _on_debug_mode_pressed() -> void:
	GameManager.content_unlock_mode = true
	_on_multiplayer_pressed()


func _on_start_pressed() -> void:
	NetworkManager.disconnect_from_room()
	GameManager.reset()
	await ShowcasePreload.pause(get_tree())
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")


func _on_multiplayer_pressed() -> void:
	NetworkManager.disconnect_from_room(false)
	await ShowcasePreload.pause(get_tree())
	get_tree().change_scene_to_file("res://scenes/room_browser.tscn")


func _on_exit_pressed() -> void:
	get_tree().quit()


func _sub_screen_open() -> bool:
	return is_instance_valid(_settings_screen) or is_instance_valid(_records_screen) or is_instance_valid(_credits_screen)


func _on_credits_pressed() -> void:
	if _sub_screen_open():
		return
	_set_menu_parts_visible(false)
	_credits_screen = CreditsScreenScript.new()
	_credits_screen.closed.connect(func() -> void:
		_credits_screen = null
		_set_menu_parts_visible(true)
		if is_instance_valid(_credits_btn) and _credits_btn.focus_mode != Control.FOCUS_NONE:
			_credits_btn.grab_focus.call_deferred()
	)
	add_child(_credits_screen)
	_credits_screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_credits_screen.position = Vector2.ZERO
	_credits_screen.size = SCREEN


func _on_records_pressed() -> void:
	if _sub_screen_open():
		return
	_set_menu_parts_visible(false)
	_records_screen = RecordsScreenScript.new()
	_records_screen.closed.connect(func() -> void:
		_records_screen = null
		_set_menu_parts_visible(true)
		if is_instance_valid(_records_btn):
			_records_btn.grab_focus.call_deferred()
	)
	add_child(_records_screen)
	_records_screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_records_screen.position = Vector2.ZERO
	_records_screen.size = SCREEN


const RuhTreeView := preload("res://scripts/ruh_tree_view.gd")
const MetaUpgradesScript: GDScript = preload("res://scripts/meta_upgrades.gd")
const TREE_CARD_MARGIN := Vector2(48, 56)
const TREE_CARD_SIZE := Vector2(460, 192)
var _tree_card: Button = null
var _tree_pulse: Tween = null


class TreeCardIcon extends Control:
	const STAR := 69.0
	static var _glow_tex: GradientTexture2D = null
	var bob: float = 0.0
	var ready_mark: bool = false
	var _t: float = 0.0

	static func glow_tex() -> GradientTexture2D:
		if _glow_tex == null:
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.55, 0.85, 1.0])
			g.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
			_glow_tex = GradientTexture2D.new()
			_glow_tex.gradient = g
			_glow_tex.fill = GradientTexture2D.FILL_RADIAL
			_glow_tex.fill_from = Vector2(0.5, 0.5)
			_glow_tex.fill_to = Vector2(1.0, 0.5)
			_glow_tex.width = 128
			_glow_tex.height = 128
		return _glow_tex

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or not UiAnim.is_enabled():
			return
		_t += delta
		bob = roundf(sin(_t * 1.8)) * 3.0
		queue_redraw()

	func _draw() -> void:
		var tv = load("res://scripts/ruh_tree_view.gd")
		var s: float = minf(size.x, size.y)
		var at := ((size - Vector2(s, s)) * 0.5).floor()
		var rims: Array = [HT.OUTLINE, HT.ACCENT if ready_mark else HT.PICK_FRAME_LO, HT.ACCENT_DK, HT.WIN_INSET]
		for i in rims.size():
			draw_colored_polygon(tv._offset(tv.stairs(tv.shape_points("root", s, s, 3.0 * i)), at), rims[i])
		var mid: Vector2 = at + Vector2(s, s) * 0.5
		var r: float = s * 0.5 - 9.0
		draw_texture_rect(glow_tex(), Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(HT.EVO_EDGE.lerp(HT.SOUL, 0.35), 0.88 + sin(_t * 1.8) * 0.12))
		DK.ShardIcon.paint(self, (mid - Vector2(STAR, STAR) * 0.5 - Vector2(0, bob)).floor(), STAR)


class TreeCardBar extends Control:
	const PARTS := 10
	var frac: float = 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2(3, 0), size - Vector2(6, 0)), HT.OUTLINE)
		draw_rect(Rect2(Vector2(0, 3), size - Vector2(0, 6)), HT.OUTLINE)
		var a := Rect2(Vector2(3, 3), size - Vector2(6, 6))
		draw_rect(a, HT.RIM_LO)
		var w: float = floorf(a.size.x * clampf(frac, 0.0, 1.0) / 3.0) * 3.0
		if w > 0.0:
			draw_rect(Rect2(a.position, Vector2(w, a.size.y)), HT.ACCENT)
			draw_rect(Rect2(a.position, Vector2(w, 3)), HT.PICK_FRAME_HI)
			draw_rect(Rect2(a.position + Vector2(0, a.size.y - 3), Vector2(w, 3)), HT.PICK_FRAME_LO)
		for i in range(1, PARTS):
			var x: float = roundf(size.x * i / PARTS / 3.0) * 3.0
			if absf(x - w) < 9.0:
				continue
			draw_rect(Rect2(x, 3, 3, a.size.y), HT.PICK_FRAME_LO if x < w else HT.OUTLINE)


func _build_tree_card() -> void:
	if is_instance_valid(_tree_card):
		remove_child(_tree_card)
		_tree_card.queue_free()
	var prev_vc: int = MetaUpgradesScript.view_char
	MetaUpgradesScript.set_view_char(MetaUpgradesScript.default_view_char())
	var path_on: bool = MetaUpgradesScript.path_mode
	var free_pts: int = MetaUpgradesScript.path_empty_count() if path_on else MetaUpgradesScript.points_free()
	MetaUpgradesScript.set_view_char(prev_vc)
	var lp: Array = MetaUpgradesScript.level_progress()
	var card := Button.new()
	card.name = "TreeCard"
	card.flat = true
	card.focus_mode = Control.FOCUS_ALL
	card.custom_minimum_size = TREE_CARD_SIZE
	for sname: String in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		card.add_theme_stylebox_override(sname, StyleBoxEmpty.new())
	var panel := QuestPanelScript.board_plate(Vector2(33, 30), 45.0)
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(panel)
	var badge: Control = null
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(h)
	var ic := TreeCardIcon.new()
	ic.name = "Icon"
	ic.custom_minimum_size = Vector2(108, 108)
	ic.ready_mark = free_pts > 0
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_t: String = "RUH YOLU" if path_on else "GELİŞTİRMELER"
	var title := _lbl(title_t, 48, C_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title_w: float = WoodFont.font().get_string_size(tr(title_t), HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	WoodFont.apply_label(title, "gold", 40 if title_w <= (200.0 if free_pts > 0 else 270.0) else WoodFont.CH)
	top.add_child(title)
	if free_pts > 0:
		var bsb := DK.sb(HT.GOOD, HT.OUTLINE, 3, 3, 3.0)
		bsb.content_margin_left = 9.0
		bsb.content_margin_right = 9.0
		var bp := PanelContainer.new()
		bp.add_theme_stylebox_override("panel", bsb)
		bp.name = "Badge"
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bl := DK.lbl("+%d" % free_pts, 32, HT.ACCENT_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		bp.add_child(bl)
		top.add_child(bp)
		badge = bp
	v.add_child(top)
	v.add_child(_lbl(tr("Ustalık Seviyesi %d") % int(lp[0]), 24, C_CREAM))
	var bar := TreeCardBar.new()
	bar.frac = 1.0 if int(lp[2]) <= 0 else float(lp[1]) / float(lp[2])
	bar.custom_minimum_size = Vector2(0, 18)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bar)
	var status: String = tr("%d gelişim puanı seni bekliyor") % free_pts if free_pts > 0 \
			else (tr("Yolun sonu" if path_on else "Ağaç tamamlandı") if int(lp[2]) <= 0 else tr("Sonraki seviye: %d / %d") % [int(lp[1]), int(lp[2])])
	if path_on and free_pts > 0:
		status = tr("%d sıra seçimini bekliyor") % free_pts
	v.add_child(_lbl(status, 24, HT.GOOD if free_pts > 0 else C_SUB))
	add_child(card)
	card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	card.offset_left = -TREE_CARD_MARGIN.x - TREE_CARD_SIZE.x
	card.offset_right = -TREE_CARD_MARGIN.x
	card.offset_top = -TREE_CARD_MARGIN.y - TREE_CARD_SIZE.y
	card.offset_bottom = -TREE_CARD_MARGIN.y
	card.tooltip_text = tr("Her koşu Ustalık Puanı kazandırır; her ustalık seviyesi %d gelişim puanı verir.") % MetaUpgradesScript.POINTS_PER_LEVEL
	if path_on:
		card.tooltip_text = tr("Her koşu Ustalık Puanı kazandırır; her %d ustalık seviyesinde yolda yeni bir sıra açılır.") % MetaUpgradesScript.PATH_GATE_STEP
	card.pressed.connect(_on_tree_pressed)
	card.mouse_entered.connect(_tree_card_hover.bind(true))
	card.mouse_exited.connect(_tree_card_hover.bind(false))
	card.focus_entered.connect(_tree_card_hover.bind(true))
	card.focus_exited.connect(_tree_card_hover.bind(false))
	_tree_card = card
	if is_instance_valid(_tree_pulse):
		_tree_pulse.kill()
	if free_pts > 0 and UiAnim.is_enabled():
		_tree_pulse = create_tween().set_loops()
		_tree_pulse.tween_property(badge, "modulate", Color(1.2, 1.2, 1.1), 0.9).set_trans(Tween.TRANS_SINE)
		_tree_pulse.tween_property(badge, "modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)


func _tree_card_hover(on: bool) -> void:
	if not is_instance_valid(_tree_card):
		return
	var panel := _tree_card.get_node_or_null("Panel") as PanelContainer
	if panel:
		panel.self_modulate = Color(1.15, 1.1, 1.0) if on else Color.WHITE


func _on_tree_pressed() -> void:
	var screen: CanvasLayer = null
	if MetaUpgradesScript.path_mode:
		screen = (load("res://scripts/ruh_yolu_screen.gd") as GDScript).new()
	else:
		screen = SoulShopScreenScript.new()
		screen.set("tree_only", true)
	add_child(screen)
	screen.closed.connect(func() -> void:
		_set_menu_parts_visible(true)
		_build_tree_card()
		if is_instance_valid(_tree_card):
			_tree_card.grab_focus()
	)


func _on_soul_shop_pressed() -> void:
	var screen: CanvasLayer = SoulShopScreenScript.new()
	add_child(screen)
	if MobileUIScript.enabled:
		_set_menu_parts_visible(false)
	screen.closed.connect(func() -> void:
		_set_menu_parts_visible(true)
		_refresh_shards()
		ShowcasePreload.start(get_tree())
		if is_instance_valid(_soul_shop_btn):
			_soul_shop_btn.grab_focus()
	)


const SETTINGS_HIDE := ["TitleSign", "MenuPanel", "PartyLine", "DebugButton", "PhoneMenu", "TreeCard", "QuestPanel"]


func _on_settings_pressed() -> void:
	if _sub_screen_open():
		return
	_set_menu_parts_visible(false)
	_settings_screen = SettingsScreenScript.new("Ana menüye dön", 0.74)
	_settings_screen.closed.connect(_on_settings_closed)
	add_child(_settings_screen)
	_settings_screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_settings_screen.position = Vector2.ZERO
	_settings_screen.size = SCREEN


func _on_settings_closed() -> void:
	_settings_screen = null
	_set_menu_parts_visible(true)
	_settings_btn.grab_focus.call_deferred()


func _set_menu_parts_visible(on: bool) -> void:
	if is_instance_valid(_bg_blur):
		_bg_blur.visible = not on
	for n: String in SETTINGS_HIDE:
		var c := get_node_or_null(n) as CanvasItem
		if c:
			c.visible = on
