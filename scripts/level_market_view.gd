extends Control


signal continue_pressed
signal market_changed

const Market := preload("res://scripts/level_market.gd")
const MarketColumns := preload("res://scripts/level_market_columns.gd")
const MarketTrade := preload("res://scripts/level_market_trade.gd")
const DarkKit := preload("res://scripts/shop_dark_kit.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const ModalSafeArea := preload("res://scripts/modal_safe_area.gd")
const StatIcon := preload("res://scripts/stat_icon.gd")
const ROW_GLOW := preload("res://assets/ui/game/levelup_row_glow.png")
const DIE := preload("res://assets/ui/game/levelup_reroll_arrow.png")  # Wooden Pixel Art GUI "yeniden" oku (kullanıcı AI zarını istemedi, 2026-12-10)

const TAB_CAPTIONS := {"arms": "SİLAH & KALKAN", "items": "EŞYALAR", "upgrades": "GELİŞTİRME", "trade": "SAT & TAKVİYE"}
const TABS := ["items", "arms", "upgrades", "trade"]
const TAB_ICONS := {
	"arms": preload("res://assets/ui/market_tabs/silah_kalkan.png"),
	"items": preload("res://assets/ui/market_tabs/esyalar.png"),
	"upgrades": preload("res://assets/ui/market_tabs/gelistirme.png"),
	"trade": preload("res://assets/ui/stat_icons/discount.png"),
}
const HEAD_WEAPON_ICON := preload("res://assets/ui/market_tabs/silahlar.png")
const HEAD_SHIELD_ICON := preload("res://assets/ui/market_tabs/kalkanlar.png")
const TAB_ICON := 48.0
const TAB_H := 64.0
const TAB_GAP := 6
const TAB_PAD := 10.0
const TAB_FS := 32
const TAB_FS_SMALL := 16
const TAB_OFF_ALPHA := 0.6
const HEAD_ICON := 32.0

const LEFT_W := 456.0
const PANEL_PAD := 16
const CARD_H := 114.0
const CARD_PAD_X := 21.0
const CARD_PAD_Y := 15.0
const CARD_GAP := 16.0
const CARD_MEDAL := 48.0
const CARD_ICON := 48.0
const CARD_SEP := 12
const CARD_TEXT_W := LEFT_W - 2.0 * PANEL_PAD - 2.0 * CARD_PAD_X - CARD_MEDAL - CARD_GAP
const CARD_EDGE_ALPHA := 0.55
const TIER_RIM := [Color("#dfe4ea"), Color("#9cc4ff"), Color("#dcb0ff"), Color("#ffc65a")]
const GAIN_COL := Color("#a9cf9b")
const COST_COL := Color("#d99386")
const G_UP := ["..#..", ".###.", "#.#.#", "..#..", "..#.."]
const G_DOWN := ["..#..", "..#..", "#.#.#", ".###.", "..#.."]

const MARKET_W := 1300.0
const PANEL_H := 720.0
const MARKET_BOTTOM := 852.0
const MARKET_RECT := Rect2((1920.0 - MARKET_W) * 0.5, MARKET_BOTTOM - PANEL_H, MARKET_W, PANEL_H)
const GO_H := 57.0
const BOTTOM_Y := MARKET_RECT.end.y + 14.0
const GO_W := 300.0
const GO_RECT := Rect2(MARKET_RECT.end.x - GO_W, BOTTOM_Y, GO_W, GO_H)
const LIST_W := 480.0
const BODY_GAP := 18.0
const SEC_PAD := 12
const ROW_H := 58.0
const ROW_PAD_Y := 5.0
const ROW_GAP := 5
const ROW_PRICE_W := 130.0
const WEAPON_FIT := 96.0
const DETAIL_ICON := 144.0
const DETAIL_PAD := 18.0
const DETAIL_TEXT_W := MARKET_W - 2.0 * PANEL_PAD - LIST_W - BODY_GAP - 2.0 * DETAIL_PAD - 6.0
const TOOL_W := 230.0
const TOOL_H := 56.0
const BAN_ARM_SEC := 3.0
const BUY_W := 400.0
const BUY_H := 64.0
const RecipeTree := preload("res://scripts/recipe_tree.gd")
const RECIPE_AREA := Vector2(720.0, 144.0)
const RECIPE_SIDE_W := 470.0
const RECIPE_SIZES := [104.0, 64.0, 56.0]
const RECIPE_FS := 24
const RECIPE_LEVELS := 1
const UPS_SIZES := [104.0, 56.0]
const UPS_GAP := 6.0
const UPS_AREA_H := 220.0
const HudTheme := preload("res://scripts/hud_theme.gd")
const Signpost := preload("res://scripts/pixel_signpost.gd")

var mode: String = ""
var _k = null
var _player: Node = null
var offers: Dictionary = {"arms": [], "items": [], "upgrades": []}
var shop_rerolls: int = 0
var _focus: Array = ["items", 0]
var _hover: Array = []
var _ban_armed: String = ""
var _ban_armed_at: int = 0
var _chosen: int = -1
var _pop: Control = null
var _pop_owner: Control = null
var _pop_key: String = ""

var _cards: Array = []
var _cards_box: VBoxContainer = null
var _free_badge_host: HBoxContainer = null
var _item_box: VBoxContainer = null
var _upg_box: VBoxContainer = null
var _slots: Dictionary = {"arms": [], "items": [], "upgrades": []}
var _tab: String = ""
var _tab_btns: Dictionary = {}
var _pages: Dictionary = {}
var _weapon_box: VBoxContainer = null
var _shield_box: VBoxContainer = null
var _weapon_head: Control = null
var _shield_head: Control = null
var _arms_gap: Control = null
var _detail: VBoxContainer = null
var _detail_box: PanelContainer = null
var _shop_reroll: Button = null
var _cols = null
var _trade = null
var _market_body: Control = null
var _ban_lbl: Label = null
var _countdown: PanelContainer = null
var _countdown_lbl: Label = null
var go_button: Button = null


func _base(player: Node) -> void:
	_player = player
	_k = DarkKit.new(DarkKit.PAL_NIGHT)
	theme = _k.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup_cards(player: Node, level: int, cards: Array, level_reroll: Button) -> void:
	mode = "cards"
	_base(player)
	_cards = cards
	var col: VBoxContainer = _k.v(12)
	col.name = "CardColumn"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	col.resized.connect(func() -> void:
		var p: Vector2 = ((Vector2(1920.0, 1080.0) - col.size) * 0.5).round()
		if side_panel:
			p = Vector2(0.0, SIDE_TOP_Y)
		col.position = p)
	var head: HBoxContainer = _k.h(20)
	var t: Label = _k.lbl(tr("SEVİYE %d") % level, SIDE_TITLE_FS if side_panel else 56, _k.c("accent"))
	t.name = "MarketTitle"
	head.add_child(t)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN if side_panel else BoxContainer.ALIGNMENT_CENTER
	var lb: PanelContainer = _build_left(level_reroll)
	if side_panel:
		lb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var body: Node = lb.get_node("Body")
		body.add_child(head)
		body.move_child(head, 0)
		if level_reroll:
			_build_reroll_ear(head, level_reroll)
	else:
		col.add_child(head)
		lb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(lb)
	var ch: HBoxContainer = _k.h(0)
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_child(_build_countdown())
	col.add_child(ch)
	UISound.connect_all_buttons(self)
	_fit_safe_area()
	if side_panel:
		slide_in()


func slide_in() -> void:
	if not _drawer_set:
		_drawer_set = true
		_drawer_x = position.x
	position.x = drawer_hidden_x()
	create_tween().tween_property(self, "position:x", _drawer_x, SIDE_SLIDE_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func drawer_hidden_x() -> float:
	return _drawer_x - (SIDE_W + SIDE_EAR_W + 24.0) * scale.x


func setup_market(player: Node, _level: int, given: Dictionary = {}) -> void:
	mode = "market"
	_base(player)
	_build_market()
	go_button = _go_signpost()
	go_button.name = "MarketContinue"
	go_button.pressed.connect(func() -> void: continue_pressed.emit())
	_place(self, go_button, GO_RECT.position, GO_RECT.size)
	var ch: HBoxContainer = _k.h(0)
	ch.custom_minimum_size = Vector2(0, GO_H)
	ch.add_child(_build_countdown())
	_place(self, ch, Vector2(GO_RECT.end.x + 16.0, GO_RECT.position.y))
	offers = given if not given.is_empty() else Market.open_offers(_player)
	_rebuild_slots()
	_set_tab(_first_tab())
	UISound.connect_all_buttons(self)
	_fit_safe_area()


func _go_signpost() -> Button:
	var w: int = int(GO_W) / Signpost.PX
	var h: int = int(GO_H) / Signpost.PX
	var b := Button.new()
	b.custom_minimum_size = GO_RECT.size
	b.add_theme_stylebox_override("normal", Signpost.box(w, h, HudTheme.PLANK, HudTheme.OUTLINE))
	b.add_theme_stylebox_override("hover", Signpost.box(w, h, HudTheme.PLANK_HI, HudTheme.OUTLINE))
	for st: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, Signpost.box(w, h, HudTheme.PLANK_LO, HudTheme.OUTLINE))
	b.add_theme_stylebox_override("disabled", Signpost.box(w, h, HudTheme.STRIPE, HudTheme.OUTLINE))
	b.add_theme_stylebox_override("focus", Signpost.box(w, h, HudTheme.PLANK, HudTheme.ACCENT, true))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.offset_right = -float(Signpost.tip_px(h))
	cc.offset_bottom = -float(Signpost.PX)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = _k.lbl("DEVAM ET", 40, HudTheme.TEXT)
	l.name = "Text"
	cc.add_child(l)
	b.add_child(cc)
	return b


func _buy_button(upgrade: bool) -> Button:
	var r: HBoxContainer = _k.h(16)
	r.add_child(_k.glyph(DarkKit.G_HAMMER if upgrade else DarkKit.G_BAG, _k.btn_tc("primary"), 3))
	var l: Label = _k.lbl("GELİŞTİR" if upgrade else "SATIN AL", 32, _k.btn_tc("primary"))
	l.name = "Verb"
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	r.add_child(l)
	return _k.row_btn(r, "primary", BUY_H, BUY_W)


var side_panel: bool = false
var _drawer_x: float = 0.0
var _drawer_set: bool = false
const SIDE_TOP_Y := 300.0
const SIDE_CARD_W := 330.0
const SIDE_W := SIDE_PAD_L + SIDE_CARD_W + SIDE_PAD  # panel kartlarda biter; tuşlar dışarıdaki kulaklarda (madde 1120)
const SIDE_PAD := 15.0
const SIDE_PAD_L := 21.0
const SIDE_PAD_B := 37.0  # alt iç boşluk (SIDE_PAD 15 + 22); 2026-12-10 kullanıcı: "kartlar dar alanda kalmış gibi, arkaplan azıcık alta uzasın"
const SIDE_CARD_H := 96.0
const SIDE_CARD_PAD_X := 12.0
const SIDE_CARD_PAD_Y := 9.0
const SIDE_CARD_GAP := 9.0
const SIDE_CARD_SEP := 12
const SIDE_TITLE_FS := 48
const SIDE_SLIDE_SEC := 0.22
const SIDE_SCALE := 0.9  # madde 1115'te 0.8'e indi; 2026-12-10 kullanıcı: "yazılar zor okunuyor, birazcık büyüt"
# Kullanıcı (2026-12-10): "space ve 1-2-3 yazısını panelin sağ tarafına butonlara yakın bir şekilde simetrik olarak koy".
# Sonra (aynı gün): "1-2-3 ve space panel arkaplanına dahil olmamalı, kulak halinde dış kısmına yapışık olmalılar simetrik olarak".
# -> Her tuş kapağı panelin SAĞ kenarına dışarıdan yapışık, eşit boyutlu bir kulakta (panel dokusu, sol kenarı açık), kendi düğmesinin
# dikey ortasında (_add_side_key + _process).
const SIDE_EAR_W := 87.0  # Space kulağı (en geniş)
const SIDE_EAR_W_NUM := 64.0  # 1-2-3 kulakları: tek haneli kapak, daha dar (kullanıcı: "onlar daha boş")
const SIDE_EAR_H := 54.0
const SIDE_EAR_BW := 3.0
const SIDE_EAR_OVERLAP := 6.0  # panel kenarlığının iç koyu çizgisi de örtülsün (dikiş kalmasın)
const SIDE_CARD_TEXT_W := SIDE_CARD_W - 3.0 - 2.0 * SIDE_CARD_PAD_X - CARD_MEDAL - SIDE_CARD_GAP
const KEY_HINT_FS := 32
const KEY_HINT_SIDE := 36.0
const HudTooltip := preload("res://scripts/hud_tooltip.gd")


func _enter_tree() -> void:
	get_tree().call_group(&"party_panel", &"set_suppressed", "level_market", true)
	if not side_panel:
		get_tree().call_group(&"world_event_banner_layer", &"hide")


func _exit_tree() -> void:
	get_tree().call_group(&"party_panel", &"set_suppressed", "level_market", false)
	if not side_panel:
		get_tree().call_group(&"world_event_banner_layer", &"show")


func _fit_safe_area() -> void:
	if not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = ModalSafeArea.rect(get_tree(), view)
	var need: float = (MARKET_W if mode == "market" else (SIDE_W + SIDE_EAR_W if side_panel else LEFT_W)) + 48.0
	var s: float = minf(1.0, minf(safe.size.x / need, view.y / 1080.0))
	var y: float = (view.y - 1080.0 * s) * 0.5
	if side_panel:
		# Yan panel %20 küçük (kullanıcı 2026-12-09: "ekranı çok kaplıyor"); üst kenarı eski yerinde kalır (Dükkan düğmesinin altı).
		y += SIDE_TOP_Y * s * (1.0 - SIDE_SCALE)
		s *= SIDE_SCALE
	scale = Vector2(s, s)
	var x: float = safe.position.x if side_panel else safe.position.x + safe.size.x * 0.5 - 960.0 * s
	position = Vector2(roundf(x), roundf(y))


func _place(parent: Control, n: Control, pos: Vector2, sz: Vector2 = Vector2.ZERO) -> void:
	parent.add_child(n)
	n.position = pos
	if sz != Vector2.ZERO:
		n.custom_minimum_size = sz
		n.size = sz


func _place_corner(n: Control, right_x: float, bottom_y: float) -> void:
	add_child(n)
	n.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	n.grow_vertical = Control.GROW_DIRECTION_BEGIN
	n.offset_left = right_x
	n.offset_right = right_x
	n.offset_top = bottom_y
	n.offset_bottom = bottom_y


func _build_countdown() -> PanelContainer:
	_countdown = _k.box(_k.c("inset"), _k.c("line_hi"), 8, 3, 6)
	_countdown.name = "Countdown"
	_countdown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cr: HBoxContainer = _k.h(10)
	cr.add_child(_k.lbl("KALAN", 24, _k.c("dim")))
	_countdown_lbl = _k.lbl("", 32, _k.c("accent"))
	cr.add_child(_countdown_lbl)
	_countdown.add_child(cr)
	_countdown.modulate.a = 0.0
	return _countdown


func set_countdown(sec: float) -> void:
	if _countdown == null:
		return
	_countdown.modulate.a = 1.0
	_countdown_lbl.text = tr("%d sn") % int(ceil(maxf(sec, 0.0)))


func _sec_head_icon(tex: Texture2D, title: String) -> HBoxContainer:
	var r: HBoxContainer = _k.h(12)
	var ic: CenterContainer = _k.icon(tex, HEAD_ICON)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(ic)
	r.add_child(_k.lbl(title, 32, _k.c("accent")))
	return r


func _page(section: String, node_name: String, parent: Container) -> VBoxContainer:
	var p: VBoxContainer = _k.v(ROW_GAP)
	p.name = node_name
	p.visible = false
	parent.add_child(p)
	_pages[section] = p
	return p


func _build_tabs() -> HBoxContainer:
	var bar: HBoxContainer = _k.h(TAB_GAP)
	bar.name = "MarketTabs"
	var room: float = MARKET_W - 2.0 * PANEL_PAD - float(TAB_GAP) * float(TABS.size() - 1)
	var need: float = 0.0
	for sec: String in TABS:
		need += _k.tw(tr(TAB_CAPTIONS[sec]), TAB_FS) + 2.0 * TAB_PAD
	var fs: int = TAB_FS if need <= room else TAB_FS_SMALL
	for sec: String in TABS:
		var b := Button.new()
		b.name = "Tab_" + sec
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, TAB_H)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = _k.tw(tr(TAB_CAPTIONS[sec]), fs) + 2.0 * TAB_PAD
		b.tooltip_text = TAB_CAPTIONS[sec]
		var box: HBoxContainer = _k.h(10)
		box.name = "Box"
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ic: CenterContainer = _k.icon(TAB_ICONS[sec], TAB_ICON)
		ic.name = "Icon"
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(ic)
		var cap: Label = _k.lbl(TAB_CAPTIONS[sec], fs, _k.c("dim"), HORIZONTAL_ALIGNMENT_CENTER)
		cap.name = "Caption"
		box.add_child(cap)
		b.add_child(box)
		b.pressed.connect(_set_tab.bind(sec))
		bar.add_child(b)
		_tab_btns[sec] = b
		_style_tab(b, false)
	return bar


func _style_tab(b: Button, on: bool) -> void:
	_k.btn_style(b, "tab_on" if on else "tab", 8)
	var cap: Label = b.get_node_or_null("Box/Caption") as Label
	if cap:
		cap.add_theme_color_override("font_color", _k.c("accent") if on else _k.c("dim"))
	var ic: Control = b.get_node_or_null("Box/Icon") as Control
	if ic:
		ic.modulate = Color(1, 1, 1, 1.0 if on else TAB_OFF_ALPHA)


func _first_tab() -> String:
	for sec: String in Market.SECTIONS:
		if not (offers.get(sec, []) as Array).is_empty():
			return sec
	return str(Market.SECTIONS[0])


func _set_tab(section: String) -> void:
	if not _pages.has(section):
		return
	var owner: Control = get_viewport().gui_get_focus_owner() if get_viewport() else null
	var had_row_focus: bool = owner != null and _list_has(owner)
	_show_tab(section)
	if section != "arms":
		if had_row_focus or (owner == null and not Input.get_connected_joypads().is_empty()):
			_focus_first_column_button(section)
		return
	if _focus.size() != 2 or str(_focus[0]) != section:
		var old: Array = _focus
		_focus = [section, 0]
		if old.size() == 2:
			_fill(str(old[0]), int(old[1]))
		_fill(section, 0)
		_refresh_detail()
	if had_row_focus:
		var first: Control = _slot_node(section, 0)
		if first:
			first.grab_focus()


func _show_tab(section: String) -> void:
	if not _pages.has(section):
		return
	_tab = section
	for sec: String in _pages:
		(_pages[sec] as Control).visible = sec == section
		_style_tab(_tab_btns[sec], sec == section)
	if is_instance_valid(_market_body):
		_market_body.visible = section == "arms"
	if is_instance_valid(_shop_reroll):
		_shop_reroll.visible = section == "items" or section == "arms"
	if is_instance_valid(_ban_lbl):
		(_ban_lbl.get_parent() as CanvasItem).visible = section == "arms"


func _focus_first_column_button(section: String) -> void:
	var page: Control = _pages.get(section)
	if page == null:
		return
	for b in page.find_children("*", "Button", true, false):
		var bb := b as Button
		if bb.is_visible_in_tree() and not bb.disabled and bb.focus_mode == Control.FOCUS_ALL:
			bb.grab_focus.call_deferred()
			return


func on_columns_bought() -> void:
	offers["upgrades"] = Market.upgrade_offers(_player)
	refresh()
	market_changed.emit()


func _cycle_tab(step: int) -> void:
	var n: int = TABS.size()
	var at: int = maxi(0, TABS.find(_tab))
	_set_tab(str(TABS[(at + step + n) % n]))


func _list_has(c: Control) -> bool:
	for sec: String in _pages:
		if (_pages[sec] as Control).is_ancestor_of(c):
			return true
	return false


func _build_left(level_reroll: Button) -> PanelContainer:
	var pad: float = SIDE_PAD if side_panel else float(PANEL_PAD)
	var w: float = SIDE_W if side_panel else LEFT_W
	var card_h: float = SIDE_CARD_H if side_panel else CARD_H
	var sep: int = SIDE_CARD_SEP if side_panel else CARD_SEP
	var lb: PanelContainer = _k.box(_k.c("panel"), _k.c("line_hi"), pad, 3, 8)
	lb.name = "LevelCards"
	lb.custom_minimum_size = Vector2(w, 0.0)
	if side_panel:
		_side_box = lb
		var dsb = lb.get_theme_stylebox("panel")
		dsb.border_width_left = 0
		dsb.corner_radius_top_left = 0
		dsb.corner_radius_bottom_left = 0
		dsb.content_margin_left = SIDE_PAD_L
		dsb.content_margin_bottom = SIDE_PAD_B  # kullanıcı: "alttan çok dar hissettirdi, birazcık mesafe olsun"
	var lv: VBoxContainer = _k.v(sep)
	lv.name = "Body"
	lb.add_child(lv)
	_cards_box = _k.v(sep)
	lv.add_child(_cards_box)
	for card: Button in _cards:
		if not is_instance_valid(card):
			continue
		card.reparent(_cards_box, false)
		card.custom_minimum_size = Vector2(SIDE_CARD_W if side_panel else 0.0, card_h)
		card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if side_panel else Control.SIZE_FILL
		card.flat = true
		for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			card.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for c in card.get_children():
			if c is CanvasItem:
				(c as CanvasItem).visible = false
		card.set_meta("glow_texture", ROW_GLOW)
		card.set_meta("glow_card_size", Vector2(SIDE_CARD_W if side_panel else w - pad - pad, card_h))
		card.set_meta("glow_colors", TIER_RIM)
		UiAnim.skip(card)
	# Yan panelde karıştır düğmesi alt şeritte değil, başlığın karşısındaki kulakta (setup_cards -> _build_reroll_ear).
	if level_reroll and not side_panel:
		lv.add_child(_k.sp(0, 4))
		level_reroll.reparent(lv, false)
		level_reroll.set_anchors_preset(Control.PRESET_TOP_LEFT)
		level_reroll.custom_minimum_size = Vector2(0, 48)
		level_reroll.size_flags_horizontal = Control.SIZE_FILL
		_k.btn_style(level_reroll, "ghost")
		level_reroll.icon = DIE
		level_reroll.add_theme_font_size_override("font_size", 24)
		level_reroll.remove_theme_constant_override("outline_size")
	_refresh_free_badge()
	return lb


const REROLL_KEY_TEXT := "Space"
const REROLL_EAR_H := 56.0
const REROLL_EAR_PAD := 8
const REROLL_EAR_GAP := 8


var _side_box: PanelContainer = null
var _ears_layer: Control = null
var _ears: Array = []  # [hedef düğme, kulak, ipucu kimliği]


# Hedef düğmenin (kart / karıştır) tuş kulağı: panelin sağ kenarına dışarıdan yapışık (sol kenarı açık, panel kenarlığının
# üstünü örter), hepsi aynı boyda -> simetrik. Konum / solma her karede hedeften alınır (_process); kulaklar panel kutusunun
# DIŞINDA olduğundan ayrı katmanda (KeyEars) durur. Aynı hedefe ikinci çağrı (kart yeniden dolunca) mevcut kulağı döndürür.
func _add_side_key(target: Control, text: String, hint_id: String, ear_w: float = SIDE_EAR_W) -> Control:
	if target.has_meta("key_ear") and is_instance_valid(target.get_meta("key_ear")):
		return target.get_meta("key_ear")
	if _ears_layer == null:
		_ears_layer = Control.new()
		_ears_layer.name = "KeyEars"
		_ears_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_ears_layer)
	var ear := PanelContainer.new()
	ear.name = "KeyEar_" + text
	ear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st = _k.sb(_k.c("panel"), _k.c("line_hi"), int(SIDE_EAR_BW), 8, 0.0)
	st.border_width_left = 0
	st.corner_radius_top_left = 0
	st.corner_radius_bottom_left = 0
	ear.add_theme_stylebox_override("panel", st)
	ear.custom_minimum_size = Vector2(ear_w, SIDE_EAR_H)
	ear.size = ear.custom_minimum_size
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ear.add_child(cc)
	var key: PanelContainer = HudTooltip.make_keycap(text, KEY_HINT_SIDE, KEY_HINT_FS)
	key.name = "KeyHint"
	cc.add_child(key)
	_ears_layer.add_child(ear)
	target.set_meta("key_ear", ear)
	_ears.append([target, ear, hint_id])
	# Konteyner yerleşimi kare sonunda (ertelenmiş) olur: yer değişince hemen eşitle, yoksa kulak bir kare geride kalır.
	var n: Node = target
	while n != null and n != self:
		if n is Control and not (n as Control).item_rect_changed.is_connected(_queue_sync_ears):
			(n as Control).item_rect_changed.connect(_queue_sync_ears)
		n = n.get_parent()
	set_process(true)
	_queue_sync_ears()
	return ear


var _ears_sync_queued: bool = false


func _queue_sync_ears() -> void:
	if not _ears_sync_queued:
		_ears_sync_queued = true
		_sync_ears.call_deferred()


func _process(_dt: float) -> void:
	_sync_ears()


func _sync_ears() -> void:
	_ears_sync_queued = false
	if _ears.is_empty() or not is_instance_valid(_side_box) or not _side_box.is_inside_tree():
		return
	var inv: Transform2D = get_global_transform().affine_inverse()
	var right: float = (inv * _side_box.get_global_rect().end).x - SIDE_EAR_OVERLAP
	for pair: Array in _ears:
		var t: Control = pair[0] as Control
		var ear: Control = pair[1] as Control
		if not (is_instance_valid(t) and is_instance_valid(ear)):
			continue
		# Tuş ipucu ayarı kapalıysa ya da oyuncu bu tuşu öğrendiyse (UISound.key_hint_visible, madde 1121) kulak yok.
		ear.visible = t.is_visible_in_tree() and UISound.key_hint_visible(str(pair[2]))
		var cy: float = (inv * t.get_global_rect().get_center()).y
		ear.position = Vector2(roundf(right), roundf(cy - SIDE_EAR_H * 0.5))
		var m: Color = t.modulate
		if t is BaseButton and (t as BaseButton).disabled:
			m.a *= 0.5
		ear.modulate = m


# Kullanıcı (2026-12-10): karıştır düğmesi "SEVİYE N" başlığının karşısında; "yenileme butonu ile altın miktarını birleştir" ->
# TEK düğme: Wooden GUI oku + para + bedel (bedava hakta "ÜCRETSİZ"). Sağ kenarı kartlarla hizalı, Space kapağı 1-2-3 sütununda.
# Düğmenin kendi yazısı ipucuna taşınır (level_up_screen._refresh_reroll_button, "icon_only").
func _build_reroll_ear(head: HBoxContainer, b: Button) -> void:
	head.custom_minimum_size.x = SIDE_CARD_W
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var fill: Control = _k.sp(0, 0, true)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(fill)
	b.reparent(head, false)
	b.set_anchors_preset(Control.PRESET_TOP_LEFT)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_k.btn_style(b, "ghost")
	b.icon = null
	b.remove_theme_constant_override("outline_size")
	b.set_meta("icon_only", true)
	if b.text != "":
		b.tooltip_text = b.text
		b.text = ""
	var inner: HBoxContainer = _k.h(REROLL_EAR_GAP)
	inner.name = "RerollEar"
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(inner)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arrow := TextureRect.new()
	arrow.name = "Arrow"
	arrow.texture = DIE
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inner.add_child(arrow)
	_reroll_cost_box = _k.h(0)
	_reroll_cost_box.name = "RerollCost"
	_reroll_cost_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reroll_cost_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(_reroll_cost_box)
	var fit := func() -> void:
		b.custom_minimum_size = Vector2(inner.get_combined_minimum_size().x + 2.0 * REROLL_EAR_PAD, REROLL_EAR_H)
	inner.minimum_size_changed.connect(fit)
	fit.call()
	_add_side_key(b, REROLL_KEY_TEXT, "reroll")
	b.draw.connect(func() -> void: inner.modulate.a = 0.5 if b.disabled else 1.0)


var _reroll_cost_box: HBoxContainer = null
const REROLL_COST_FS := 32
const REROLL_FREE_FS := 24


# level_up_screen._refresh_reroll_button çağırır; bedava hak varsa "ÜCRETSİZ", yoksa para + bedel (yetmiyorsa kırmızı).
func set_reroll_cost(cost: int, free: bool, affordable: bool) -> void:
	if not is_instance_valid(_reroll_cost_box):
		return
	for c in _reroll_cost_box.get_children():
		_reroll_cost_box.remove_child(c)
		c.queue_free()
	var row: Control
	if free:
		row = _k.lbl("ÜCRETSİZ", REROLL_FREE_FS, _k.c("good"))
	else:
		row = _k.amt(cost, REROLL_COST_FS, _k.c("price") if affordable else _k.c("bad"))
	row.name = "Amount"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reroll_cost_box.add_child(row)


func fill_card(card: Button, data: Dictionary) -> void:
	var old: Node = card.get_node_or_null("MarketFace")
	if old:
		card.remove_child(old)
		old.queue_free()
	var tier: int = clampi(int(data.get("tier", 1)), 1, 4)
	var face := PanelContainer.new()
	face.name = "MarketFace"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(face)
	var r: HBoxContainer = _k.h(int(SIDE_CARD_GAP if side_panel else CARD_GAP))
	face.add_child(r)
	var med := PanelContainer.new()
	med.name = "Medal"
	med.mouse_filter = Control.MOUSE_FILTER_IGNORE
	med.custom_minimum_size = Vector2(CARD_MEDAL, CARD_MEDAL)
	med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mc := CenterContainer.new()
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_child(_card_icon(_stat_tex(str(data.get("icon", "")))))
	med.add_child(mc)
	r.add_child(med)
	var v: VBoxContainer = _k.v(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = _k.clip(str(data.get("title", "")), 32, _k.c("text"), SIDE_CARD_TEXT_W if side_panel else CARD_TEXT_W)
	title.name = "Title"
	v.add_child(title)
	var gain_txt: String = str(data.get("value", ""))
	if str(data.get("label", "")) != "":
		gain_txt += " " + str(data["label"])
	var gain: HBoxContainer = _sign_line(G_UP, GAIN_COL, gain_txt)
	gain.name = "Gain"
	v.add_child(gain)
	var cost: HBoxContainer
	if bool(data.get("cost_red", true)):
		cost = _sign_line(G_DOWN, COST_COL, str(data.get("cost", "")))
	else:
		cost = _k.h(6)
		cost.add_child(_k.lbl(str(data.get("cost", "")), 24, _k.c("dim")))
	cost.name = "Cost"
	cost.visible = bool(data.get("cost_red", true))
	v.add_child(cost)
	r.add_child(v)
	if side_panel:
		_add_side_key(card, str(_cards.find(card) + 1), "pick%d" % (_cards.find(card) + 1), SIDE_EAR_W_NUM)
	card.set_meta("mk_tier", tier)
	_style_card(card, _cards.find(card) == _chosen and _chosen >= 0)
	card.modulate = Color(1, 1, 1, card.modulate.a)


func _sign_line(pat: Array, col: Color, t: String) -> HBoxContainer:
	var r: HBoxContainer = _k.h(6)
	var g: Control = _k.glyph(pat, col, 2)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(g)
	r.add_child(_k.lbl(t, 24, col))
	return r


func _card_icon(t: Texture2D) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = t
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(CARD_ICON, CARD_ICON)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if t:
		var ts: Vector2 = t.get_size()
		var exact: bool = int(ts.x) % int(CARD_ICON) == 0 and int(ts.y) % int(CARD_ICON) == 0
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if exact else CanvasItem.TEXTURE_FILTER_LINEAR
	return tr


func _style_card(card: Button, on: bool) -> void:
	var face: PanelContainer = card.get_node_or_null("MarketFace") as PanelContainer
	if face == null:
		return
	var tier: int = int(card.get_meta("mk_tier", 1))
	var edge: Color = _k.c("accent") if on else Color(HudTheme.LEVEL_TIER_EDGE[tier - 1], CARD_EDGE_ALPHA)
	var fs = _k.sb(_k.c("panel3") if on else Color(_k.c("inset"), 0.6), edge, 3, 8)
	var px: float = SIDE_CARD_PAD_X if side_panel else CARD_PAD_X
	var py: float = SIDE_CARD_PAD_Y if side_panel else CARD_PAD_Y
	fs.content_margin_left = px
	fs.content_margin_right = px
	fs.content_margin_top = py
	fs.content_margin_bottom = py
	face.add_theme_stylebox_override("panel", fs)
	var med: PanelContainer = face.find_child("Medal", true, false) as PanelContainer
	if med:
		med.add_theme_stylebox_override("panel", StyleBoxEmpty.new())


func hover_card(card: Button, on: bool) -> void:
	if _chosen >= 0 or not is_instance_valid(card):
		return
	_style_card(card, on)


func _desc_line(text: String, icon_id: String, fs: int, w: float) -> Control:
	var tex: Texture2D = _stat_tex(icon_id) if icon_id != "" else null
	if tex == null:
		return _k.wrap(_txt(text), fs, _k.c("text"), w)
	var row: HBoxContainer = _k.h(DESC_ICON_GAP)
	row.name = "StatLine"
	var ic: TextureRect = TextureRect.new()
	ic.name = "StatIcon"
	ic.texture = tex
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(DESC_ICON, DESC_ICON)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)
	var lb: Label = _k.wrap(_txt(text), fs, _k.c("text"), w - DESC_ICON - DESC_ICON_GAP)
	lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lb)
	return row


func _stat_tex(id: String) -> Texture2D:
	var f: String = str(StatIcon.ICON_PATHS.get(id, ""))
	return load(StatIcon.ICON_DIR + f) as Texture2D if f != "" else null


func set_chosen(index: int) -> void:
	_chosen = index
	for i in _cards.size():
		var card: Button = _cards[i]
		if not is_instance_valid(card):
			continue
		var on: bool = i == index
		_style_card(card, on)
		if index >= 0 and not on:
			var tw := card.create_tween()
			tw.tween_property(card, "modulate", Color(1, 1, 1, 0.42), 0.25)
	_refresh_free_badge()


func _refresh_free_badge() -> void:
	if _free_badge_host == null:
		return
	for c in _free_badge_host.get_children():
		c.queue_free()
	var used: bool = _chosen >= 0
	var col: Color = _k.c("dim") if used else _k.c("good")
	var r: HBoxContainer = _k.h(6)
	var g: Control = _k.glyph(DarkKit.G_CHECK if used else DarkKit.G_STAR, col, 2)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(g)
	r.add_child(_k.lbl("KULLANILDI" if used else "1 ÜCRETSİZ", 24, col))
	_free_badge_host.add_child(r)


const FRAME_RIM_PAD := 8.0
const FRAME_WIN_PAD := PANEL_PAD - FRAME_RIM_PAD
const DESC_FS := 32
const DESC_PAD := 18.0
const DESC_GAP := 4
const DETAIL_SEP := 14
const DESC_ICON := 32.0
const DESC_ICON_GAP := 10
const OPT_GAP := 9
const OPT_PAD_X := 18.0
const OPT_PAD_Y := 9.0
const OPT_FLOW_GAP := 28
const OPT_COL_GAP := 18
const OPT_LINE_GAP := 3
const OPT_NAME_FS := 32
const OPT_PIP := 18.0
const OPT_PIP_GAP := 6
const OPT_BTN_W := 240.0
const OPT_BTN_H := 54.0
const OPT_SCROLL_W := 12.0
const DETAIL_ICON_OPTS := 96.0

const POP_W := 640.0
const POP_ICON := 96.0
const POP_WIN_PAD := 14.0
const POP_FS := 32
const POP_NAME_FS := 48
const POP_GAP := 6.0
const POP_SCREEN_PAD := 8.0
const NOTCH_PX := 3.0
const NOTCH_ROWS := 4


func _build_market() -> void:
	var rb: PanelContainer = _k.box(HudTheme.RIM, HudTheme.OUTLINE, FRAME_RIM_PAD, 4, 6)
	rb.name = "Market"
	_place(self, rb, MARKET_RECT.position, MARKET_RECT.size)
	var win: PanelContainer = _k.box(_k.c("panel"), HudTheme.RIM_LO, FRAME_WIN_PAD, 3, 4)
	win.name = "MarketWindow"
	rb.add_child(win)
	var outer: VBoxContainer = _k.v(10)
	outer.name = "MarketOuter"
	win.add_child(outer)
	outer.add_child(_build_tabs())
	var body: HBoxContainer = _k.h(int(BODY_GAP))
	body.name = "MarketBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)
	_market_body = body
	_cols = MarketColumns.new(self)
	_cols.build(outer)
	_pages["items"] = _cols.items_page
	_pages["upgrades"] = _cols.upgrades_page
	_trade = MarketTrade.new(self)
	_trade.build(outer)
	_pages["trade"] = _trade.page
	var lb: PanelContainer = _k.box(_k.c("inset"), _k.c("line"), SEC_PAD, 3, 6)
	lb.name = "MarketList"
	lb.custom_minimum_size.x = LIST_W
	body.add_child(lb)
	var lv: VBoxContainer = _k.v(ROW_GAP)
	lb.add_child(lv)
	var ap: VBoxContainer = _page("arms", "ArmsPage", lv)
	_weapon_head = _sec_head_icon(HEAD_WEAPON_ICON, "SİLAHLAR")
	_weapon_head.name = "WeaponsHead"
	ap.add_child(_weapon_head)
	_weapon_box = _k.v(ROW_GAP)
	_weapon_box.name = "WeaponRows"
	ap.add_child(_weapon_box)
	_arms_gap = _k.sp(0, 12)
	ap.add_child(_arms_gap)
	_shield_head = _sec_head_icon(HEAD_SHIELD_ICON, "MANA KALKANLARI")
	_shield_head.name = "ShieldsHead"
	ap.add_child(_shield_head)
	_shield_box = _k.v(ROW_GAP)
	_shield_box.name = "ShieldRows"
	ap.add_child(_shield_box)
	for sec: String in ["arms"]:
		var el: Label = _k.wrap("Bu bölümde şu an seçenek yok.", DESC_FS, _k.c("dim"), LIST_W - 2.0 * SEC_PAD, HORIZONTAL_ALIGNMENT_CENTER)
		el.name = "Empty"
		el.visible = false
		(_pages[sec] as Control).add_child(el)
	var dbox: PanelContainer = _k.box(_k.c("panel2"), _k.c("line_hi"), DETAIL_PAD, 3, 6)
	dbox.name = "Detail"
	dbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(dbox)
	_detail_box = dbox
	_detail = _k.v(DETAIL_SEP)
	dbox.add_child(_detail)
	var bottom: HBoxContainer = _k.h(20)
	bottom.name = "MarketBottom"
	_shop_reroll = _k.row_btn(_die_row(0), "ghost", GO_H, GO_W)
	_shop_reroll.name = "MarketReroll"
	_shop_reroll.tooltip_text = "Kaydettiklerin yerinde kalır, gerisi yenilenir"
	_shop_reroll.pressed.connect(reroll)
	bottom.add_child(_shop_reroll)
	var br: HBoxContainer = _k.h(8)
	br.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg: Control = _k.glyph(DarkKit.G_X, _k.c("bad"), 3)
	bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	br.add_child(bg)
	_ban_lbl = _k.lbl("", 24, _k.c("text"))
	_ban_lbl.name = "BanCount"
	br.add_child(_ban_lbl)
	bottom.add_child(br)
	_place(self, bottom, Vector2(MARKET_RECT.position.x, BOTTOM_Y))


func _die_row(cost: int) -> HBoxContainer:
	var r: HBoxContainer = _k.h(10)
	r.add_child(_k.icon(DIE, 42))
	r.add_child(_k.lbl("KARIŞTIR", 32, _k.c("text")))
	var a: HBoxContainer = _k.amt(cost, 24, _k.c("price"))
	a.name = "Cost"
	r.add_child(a)
	return r


static func _txt(t: String) -> String:
	return t.replace("→", "»")


static func _is_upgrade(e: Dictionary) -> bool:
	return ["wupgrade", "wplus", "wgroup", "upgrade", "stier", "combo"].has(str(e.get("type", "")))


func _title(e: Dictionary, d: Dictionary, detail: bool = false) -> String:
	match str(e.get("type", "")):
		"wupgrade":
			return str(d.get("row_sub", d["name"]))
		"wplus":
			return str(d["sub"])
		"upgrade":
			return str(d["name"]) if detail else _txt(str(d.get("row_sub", d["name"])))
		"combo":
			return str(d["name"])
	return str(d["name"])


func _rebuild_slots() -> void:
	for section: String in Market.SECTIONS:
		_rebuild_section(section)
	refresh()


func _rebuild_section(section: String) -> void:
	if section != "arms":
		_slots[section] = []
		if _cols != null:
			_cols.refresh()
			UISound.connect_all_buttons(_pages[section])
		return
	var arms: bool = section == "arms"
	var hosts: Array = [_weapon_box, _shield_box] if arms else [_item_box if section == "items" else _upg_box]
	for host: Container in hosts:
		for c in host.get_children():
			host.remove_child(c)
			c.queue_free()
	var list: Array = []
	var arr: Array = offers.get(section, [])
	for i in (arr.size() if section == "upgrades" else int(Market.SECTION_SIZE[section])):
		if i < arr.size():
			var b: Button = _slot_button(section, i)
			var host: Container = hosts[0]
			if arms and str((arr[i] as Dictionary).get("type", "")) == "shield":
				host = _shield_box
			host.add_child(b)
			list.append(b)
		elif not arms and not arr.is_empty():
			var e: Panel = _k.empty_slot(ROW_H)
			e.custom_minimum_size = Vector2(0, ROW_H)
			(hosts[0] as Container).add_child(e)
	_slots[section] = list
	if arms:
		var nw: int = _weapon_box.get_child_count()
		var ns: int = _shield_box.get_child_count()
		_weapon_head.visible = nw > 0
		_shield_head.visible = ns > 0
		_arms_gap.visible = nw > 0 and ns > 0
	var empty: Node = (_pages[section] as Node).get_node_or_null("Empty")
	if empty:
		(empty as CanvasItem).visible = arr.is_empty()
	for host: Container in hosts:
		UISound.connect_all_buttons(host)
		UiAnim.cascade(host)


func _slot_button(section: String, i: int) -> Button:
	var b := Button.new()
	b.name = "%s%d" % [{"arms": "Arms", "items": "Slot"}.get(section, "Upgrade"), i]
	b.flat = true
	b.custom_minimum_size = Vector2(0, ROW_H)
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	UiAnim.skip(b)
	b.pressed.connect(_on_slot_pressed.bind(section, i))
	b.mouse_entered.connect(_set_hover.bind(section, i, true))
	b.mouse_exited.connect(_on_slot_mouse_exited.bind(section, i))
	b.focus_entered.connect(_set_hover.bind(section, i, true))
	b.focus_exited.connect(_set_hover.bind(section, i, false))
	return b


func _on_slot_mouse_exited(section: String, i: int) -> void:
	_check_hover_left.call_deferred(section, i)


func _check_hover_left(section: String, i: int) -> void:
	if _hover != [section, i]:
		return
	var b: Control = _slot_node(section, i)
	var vp: Viewport = get_viewport()
	if b != null and vp != null:
		var h: Control = vp.gui_get_hovered_control()
		if h != null and (h == b or b.is_ancestor_of(h)):
			return
	_set_hover(section, i, false)


func _set_hover(section: String, i: int, on: bool) -> void:
	var prev: Array = _hover
	if on:
		_hover = [section, i]
	elif _hover == [section, i]:
		_hover = []
	if prev.size() == 2 and prev != _hover and prev != [section, i]:
		_fill(str(prev[0]), int(prev[1]))
	_fill(section, i)


func _key(section: String, i: int) -> String:
	return "%s:%d" % [section, i]


func _offer(section: String, i: int) -> Dictionary:
	var arr: Array = offers.get(section, [])
	return arr[i] if i >= 0 and i < arr.size() else {}


func _on_slot_pressed(section: String, i: int) -> void:
	_select(section, i)


func _select(section: String, i: int) -> void:
	if _tab != "" and section != _tab:
		_show_tab(section)
	var old: Array = _focus
	_focus = [section, i]
	if old.size() == 2 and old != _focus:
		_fill(str(old[0]), int(old[1]))
	_fill(section, i)
	_refresh_detail()


func _on_buy_pressed() -> void:
	if _focus.size() != 2:
		return
	var section: String = str(_focus[0])
	var i: int = int(_focus[1])
	if not buy(section, i):
		var s: Control = _slot_node(section, i)
		if s:
			s.modulate = Color(1.5, 0.75, 0.7)
			s.create_tween().tween_property(s, "modulate", Color.WHITE, 0.3)
		_refresh_detail()


func _slot_node(section: String, i: int) -> Control:
	var list: Array = _slots.get(section, [])
	return list[i] if i < list.size() and is_instance_valid(list[i]) else null


func buy(section: String, i: int) -> bool:
	var e: Dictionary = _offer(section, i)
	var ident: String = Market.upgrade_ident(e)
	if e.is_empty() or not Market.buy(_player, e):
		return false
	var arr: Array = Market.upgrade_offers(_player)
	var resized: bool = arr.size() != (offers.get("upgrades", []) as Array).size()
	offers["upgrades"] = arr
	if resized:
		_rebuild_section("upgrades")
	if section == "upgrades":
		i = clampi(i, 0, maxi(0, arr.size() - 1))
		for j in arr.size():
			if Market.upgrade_ident(arr[j]) == ident:
				i = j
		if not arr.is_empty():
			_focus = [section, i]
	refresh.call_deferred()
	market_changed.emit()
	var s: Control = _slot_node(section, i)
	if s:
		s.modulate = Color(1.6, 1.45, 0.9)
		s.create_tween().tween_property(s, "modulate", Color.WHITE, 0.35)
	return true


func toggle_save(section: String, i: int) -> void:
	var e: Dictionary = _offer(section, i)
	if e.is_empty() or bool(e.get("sold", false)):
		return
	Market.set_saved(e, not Market.is_saved(e))
	_select(section, i)


func press_ban(section: String, i: int) -> void:
	var e: Dictionary = _offer(section, i)
	if e.is_empty() or bool(e.get("sold", false)) or Market.bans_left() <= 0:
		return
	var k: String = _key(section, i)
	if _ban_armed != k or Time.get_ticks_msec() - _ban_armed_at > int(BAN_ARM_SEC * 1000.0):
		_ban_armed = k
		_ban_armed_at = Time.get_ticks_msec()
		get_tree().create_timer(BAN_ARM_SEC, true).timeout.connect(_disarm_ban.bind(k, section, i))
		_select(section, i)
		return
	_ban_armed = ""
	if not Market.ban(e):
		return
	offers[section] = Market.replace_at(_player, offers, section, i)
	_rebuild_section(section)
	refresh()
	market_changed.emit()


func _disarm_ban(k: String, section: String, i: int) -> void:
	if _ban_armed == k and Time.get_ticks_msec() - _ban_armed_at >= int(BAN_ARM_SEC * 1000.0) - 50:
		_ban_armed = ""
		_fill(section, i)
		_refresh_detail()


func reroll() -> void:
	var cost: int = Market.reroll_cost(shop_rerolls)
	if GameManager.gold < cost:
		return
	GameManager.spend_shop_gold(cost)
	shop_rerolls += 1
	offers = Market.reroll(_player, offers)
	_hover = []
	_ban_armed = ""
	_rebuild_slots()
	market_changed.emit()


func refresh() -> void:
	if mode != "market":
		return
	for section: String in Market.SECTIONS:
		for i in (_slots[section] as Array).size():
			_fill(section, i)
	var cost: int = Market.reroll_cost(shop_rerolls)
	var amt: Node = _shop_reroll.get_meta("row").get_node("Cost")
	var lab: Label = amt.get_meta("label")
	lab.text = str(cost)
	_shop_reroll.disabled = GameManager.gold < cost
	lab.add_theme_color_override("font_color", _k.c("dim") if _shop_reroll.disabled else _k.c("price"))
	_ban_lbl.text = tr("YASAK HAKKI %d/%d") % [Market.bans_left(), Market.BAN_LIMIT]
	_ban_lbl.add_theme_color_override("font_color", _k.c("dim") if Market.bans_left() <= 0 else _k.c("text"))
	if _cols != null:
		_cols.refresh()
		UISound.connect_all_buttons(_cols.items_page)
		UISound.connect_all_buttons(_cols.upgrades_page)
	if _trade != null:
		_trade.refresh()
	_refresh_detail()


func _fill(section: String, i: int) -> void:
	var b: Control = _slot_node(section, i)
	if b == null:
		return
	var old: Node = b.get_node_or_null("Face")
	if old:
		b.remove_child(old)
		old.queue_free()
	var e: Dictionary = _offer(section, i)
	if e.is_empty():
		return
	var d: Dictionary = Market.describe(e, _player)
	var col: Color = d["tag_col"]
	var sold: bool = bool(e.get("sold", false))
	var saved: bool = Market.is_saved(e)
	var hov: bool = _hover == [section, i]
	var sel: bool = _focus == [section, i]
	var fill: Color = Color(_k.c("panel3"), 0.35) if i % 2 == 0 else Color(0, 0, 0, 0)
	var rim: Color = Color(0, 0, 0, 0)
	if hov:
		fill = _k.c("panel2")
		rim = Color(col, 0.75)
	if sel:
		fill = _k.c("panel3")
		rim = _k.c("accent")
	if saved:
		rim = HudTheme.SAVED_EDGE if hov or sel else Color(HudTheme.SAVED_EDGE, 0.9)
		fill = HudTheme.SAVED_FILL_HOVER if hov or sel else HudTheme.SAVED_FILL
	if _ban_armed == _key(section, i):
		rim = _k.c("bad")
	var face: PanelContainer = _k.box(fill, rim, 8, 3, 6)
	var fsb: StyleBox = face.get_theme_stylebox("panel")
	fsb.content_margin_top = ROW_PAD_Y
	fsb.content_margin_bottom = ROW_PAD_Y
	face.name = "Face"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(face)
	b.move_child(face, 0)
	var r: HBoxContainer = _k.h(14)
	face.add_child(r)
	var stripe := ColorRect.new()
	stripe.name = "TierStripe"
	stripe.color = Color(col, 0.35 if sold else 0.85)
	stripe.custom_minimum_size = Vector2(6, 0)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(stripe)
	var ic: CenterContainer = _k.center(_icon(d, 48.0, sold))
	ic.custom_minimum_size.x = 52
	r.add_child(ic)
	var title: Label = _k.lbl(_title(e, d), 32, _k.c("dim") if sold else _k.c("text"))
	title.name = "Title"
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(title)
	if saved:
		var g: Control = _k.glyph(DarkKit.G_LOCK, HudTheme.SAVED, 3)
		g.name = "SavedLock"
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(g)
	if not sold and str(e["type"]) == "item":
		var want: String = str(Market.saved_part_targets().get(str(e["key"]), ""))
		if want != "" and want != str(e["key"]):
			var rg: Control = _k.glyph(DarkKit.G_DIAMOND, HudTheme.ACCENT_SOFT, 3)
			rg.name = "SavedPartHint"
			rg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rg.mouse_filter = Control.MOUSE_FILTER_PASS
			rg.tooltip_text = tr("Kayıtlı %s için alt parça") % tr(Items.item_name(want))
			r.add_child(rg)
	if sold:
		var st: HBoxContainer = _k.h(8)
		st.name = "Sold"
		st.alignment = BoxContainer.ALIGNMENT_END
		st.custom_minimum_size.x = ROW_PRICE_W
		var cg: Control = _k.glyph(DarkKit.G_CHECK, _k.c("good"), 3)
		cg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		st.add_child(cg)
		st.add_child(_k.lbl("ALINDI", 32, _k.c("good")))
		r.add_child(st)
	else:
		var pr: HBoxContainer = _price_row(e, 32, false)
		pr.name = "Price"
		pr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pr.custom_minimum_size.x = ROW_PRICE_W
		pr.alignment = BoxContainer.ALIGNMENT_END
		r.add_child(pr)


func _icon(d: Dictionary, s: float, dim: bool = false) -> Control:
	if int(d["wtier"]) > 0:
		return _weapon_icon(d["tex"], s, dim)
	return _k.icon(d["tex"], s, dim)


func _weapon_icon(t: Texture2D, box: float, dim: bool) -> Control:
	var host := Control.new()
	host.custom_minimum_size = Vector2(box, box)
	host.size = host.custom_minimum_size
	host.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if t == null:
		return host
	var region: Rect2 = _used_region(t)
	var at := AtlasTexture.new()
	at.atlas = t
	at.region = region
	var fit: float = minf(box, WEAPON_FIT)
	var big: float = maxf(region.size.x, region.size.y)
	var shrink: bool = big > fit
	var k: float = fit / big if shrink else maxf(1.0, floorf(fit / big))
	var sz: Vector2 = (region.size * k).floor()
	var tr := TextureRect.new()
	tr.texture = at
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if shrink else CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size = sz
	tr.position = ((host.size - sz) * 0.5).floor()
	if dim:
		tr.modulate = Color(0.45, 0.45, 0.5, 1.0)
	host.add_child(tr)
	return host


static var _region_cache: Dictionary = {}
func _used_region(t: Texture2D) -> Rect2:
	var key: String = t.resource_path if t.resource_path != "" else str(t.get_rid().get_id())
	if not _region_cache.has(key):
		var img: Image = t.get_image()
		var r: Rect2i = img.get_used_rect() if img else Rect2i()
		_region_cache[key] = Rect2(r) if r.size.x > 0 and r.size.y > 0 else Rect2(Vector2.ZERO, t.get_size())
	return _region_cache[key]


func _price_row(e: Dictionary, fs: int, center: bool) -> HBoxContainer:
	var r: HBoxContainer = _k.h(14)
	if center:
		r.alignment = BoxContainer.ALIGNMENT_CENTER
	if str(e.get("type", "")) == "item":
		var full: int = Market.full_price(e)
		if full > 0:
			r.add_child(_k.strike_lbl(str(full), mini(fs, 32), _k.c("dim")))
		var cost: int = Market.price(e)
		r.add_child(_k.amt(cost, fs, _k.c("bad") if GameManager.gold < cost else _k.c("price")))
		return r
	var sh: int = Market.shards(e)
	r.add_child(_k.amt(sh, fs, _k.c("bad") if GameManager.weapon_shards < sh else DarkKit.SHARD_TEXT, "shard"))
	return r


func _refresh_detail() -> void:
	if _detail == null:
		return
	_close_item_popup()
	_detail.add_theme_constant_override("separation", DETAIL_SEP)
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var section: String = str(_focus[0]) if _focus.size() == 2 else "items"
	var i: int = int(_focus[1]) if _focus.size() == 2 else 0
	var e: Dictionary = _offer(section, i)
	if e.is_empty():
		for s: String in ([_tab] if _tab != "" else Market.SECTIONS):
			if not (offers.get(s, []) as Array).is_empty():
				section = s
				i = 0
				e = _offer(s, 0)
				_focus = [s, 0]
				break
	if e.is_empty():
		var msg: String = "Bu bölümde şu an seçenek yok." if _tab != "" else "Pazarda alınabilecek bir şey kalmadı."
		_detail.add_child(_k.wrap(msg, DESC_FS, _k.c("dim"), DETAIL_TEXT_W, HORIZONTAL_ALIGNMENT_CENTER))
		return
	var d: Dictionary = Market.describe(e, _player)
	var saved: bool = Market.is_saved(e)
	var sold: bool = bool(e.get("sold", false))
	var opts: Array = [] if sold else Market.stat_opts(e)
	var head: HBoxContainer = _k.h(20)
	head.name = "DetailHead"
	var well: PanelContainer = _k.box(HudTheme.SAVED_FILL if saved else _k.c("inset"),
			HudTheme.SAVED_EDGE if saved else Color(d["tag_col"], 0.75), 14, 3, 6)
	well.name = "DetailWell"
	well.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	well.add_child(_k.center(_icon(d, DETAIL_ICON_OPTS if not opts.is_empty() else DETAIL_ICON, sold)))
	head.add_child(well)
	var tv: VBoxContainer = _k.v(6)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(_kind_row(e, d))
	var nm: Label = null
	var lines: Array = d["lines"]
	if opts.is_empty():
		nm = _k.wrap(_title(e, d, true), 48, _k.c("text"), 10.0)
		nm.name = "DetailName"
		nm.max_lines_visible = 2
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tv.add_child(nm)
		tv.add_child(_k.sp(0, 0, false, true))
		tv.add_child(_price_row(e, 48, false))
	else:
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		var gw: float = floorf((DETAIL_TEXT_W - DETAIL_ICON_OPTS - 2.0 * 14.0 - 20.0 - float(OPT_FLOW_GAP)) * 0.5)
		var fl := HFlowContainer.new()
		fl.name = "DescLines"
		fl.add_theme_constant_override("h_separation", OPT_FLOW_GAP)
		fl.add_theme_constant_override("v_separation", DESC_GAP)
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icons0: Array = d.get("icons", [])
		for n in lines.size():
			fl.add_child(_desc_line(str(lines[n]), str(icons0[n]) if n < icons0.size() else "", DESC_FS, gw))
		tv.add_child(fl)
		lines = []
	head.add_child(tv)
	if section != "upgrades":
		var tools: VBoxContainer = _k.v(10)
		tools.add_child(_save_button(section, i, saved, sold))
		tools.add_child(_ban_button(section, i, sold))
		head.add_child(tools)
	_detail.add_child(head)
	if not lines.is_empty():
		var dw: PanelContainer = _k.box(HudTheme.WIN_INSET, Color(0, 0, 0, 0), DESC_PAD, 0, 12)
		dw.name = "DescWell"
		var dv: Container = _k.v(DESC_GAP)
		var lw: float = DETAIL_TEXT_W - 2.0 * DESC_PAD
		if not opts.is_empty():
			var fl := HFlowContainer.new()
			fl.add_theme_constant_override("h_separation", OPT_FLOW_GAP)
			fl.add_theme_constant_override("v_separation", DESC_GAP)
			fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dv = fl
			lw = floorf((lw - OPT_FLOW_GAP) * 0.5)
		dv.name = "DescLines"
		var icons: Array = d.get("icons", [])
		for n in lines.size():
			dv.add_child(_desc_line(str(lines[n]), str(icons[n]) if n < icons.size() else "", DESC_FS, lw))
		dw.add_child(dv)
		_detail.add_child(dw)
	if not opts.is_empty():
		var sc := ScrollContainer.new()
		sc.name = "StatScroll"
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.follow_focus = true
		sc.add_child(_stat_opts_box(section, i, e, opts))
		_detail.add_child(sc)
	if _ban_armed == _key(section, i):
		_detail.add_child(_status_line(DarkKit.G_X, _k.c("bad"),
			tr("Yasaklamak için tekrar bas: bu oyun boyunca bir daha çıkmaz (kalan hak %d)") % Market.bans_left()))
	if str(e["type"]) == "item":
		var want: String = str(Market.saved_part_targets().get(str(e["key"]), ""))
		if want != "" and want != str(e["key"]) and not sold:
			_detail.add_child(_status_line(DarkKit.G_DIAMOND, HudTheme.ACCENT_SOFT,
				tr("Kayıtlı %s için alt parça: almanı öneririm") % tr(Items.item_name(want))))
		_add_recipe(str(e["key"]))
	if opts.is_empty():
		_detail.add_child(_k.sp(0, 0, false, true))
	var foot: HBoxContainer = _k.h(18)
	foot.name = "DetailFoot"
	var have: HBoxContainer = _k.h(12)
	have.name = "Purse"
	have.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	have.add_child(_k.lbl("ELİNDE", 32, _k.c("dim")))
	have.add_child(_k.amt(GameManager.gold, 32, _k.c("price")))
	have.add_child(_k.amt(GameManager.weapon_shards, 32, DarkKit.SHARD_TEXT, "shard"))
	foot.add_child(have)
	foot.add_child(_k.sp(0, 0, true))
	if sold:
		var br: HBoxContainer = _k.h(8)
		br.alignment = BoxContainer.ALIGNMENT_CENTER
		br.custom_minimum_size = Vector2(BUY_W, BUY_H)
		br.add_child(_k.glyph(DarkKit.G_CHECK, _k.c("good"), 3))
		br.add_child(_k.lbl("ALINDI", 32, _k.c("good")))
		foot.add_child(br)
	elif opts.is_empty():
		var reason: String = Market.block_reason(_player, e)
		var bb: Button = _k.btn(reason, "primary", 32, BUY_H, BUY_W) if reason != "" else _buy_button(_is_upgrade(e))
		bb.name = "BuyButton"
		bb.disabled = reason != ""
		bb.pressed.connect(_on_buy_pressed)
		foot.add_child(bb)
	_detail.add_child(foot)
	if str(e["type"]) == "item":
		_fit_recipe(str(e["key"]), nm, head)
	UISound.connect_all_buttons(_detail)


func _kind_row(e: Dictionary, d: Dictionary) -> HBoxContainer:
	var r: HBoxContainer = _k.h(12)
	r.name = "KindRow"
	var col: Color = Color(d["tag_col"]).lerp(_k.c("text"), 0.3)
	var upg: bool = _is_upgrade(e)
	var g: Control = _k.glyph(DarkKit.G_HAMMER if upg else DarkKit.G_BAG, col, 3)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(g)
	if upg:
		if str(e["type"]) == "combo":
			r.add_child(_k.lbl("KOMBO", 32, col))
		elif str(e["type"]) != "upgrade":
			r.add_child(_k.lbl(str(d["name"]), 32, col))
		var bl: Label = _k.lbl(_txt(str(d.get("row_badge", ""))), 32, _k.c("dim"))
		bl.name = "Badge"
		r.add_child(bl)
	else:
		var kl: Label = _k.lbl(str(d.get("kind", "")), 32, col)
		kl.name = "Kind"
		r.add_child(kl)
		if str(e["type"]) == "weapon":
			r.add_child(_k.lbl(str(d["sub"]), 32, _k.c("dim")))
	return r


func _stat_opts_box(section: String, i: int, e: Dictionary, opts: Array) -> VBoxContainer:
	var box: VBoxContainer = _k.v(OPT_GAP)
	box.name = "StatOpts"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ench: Dictionary = Market.Logic.slot_enchant(int(e.get("slot", -1)))
	var id: String = str(ench.get("id", ""))
	var have: Dictionary = EnchantDefs.stat_units(ench)
	var cost: int = Market.shards(e)
	var reason: String = Market.block_reason(_player, e)
	var text_w: float = DETAIL_TEXT_W - 2.0 * OPT_PAD_X - OPT_BTN_W - float(OPT_COL_GAP) - OPT_SCROLL_W
	for n in opts.size():
		var o: Dictionary = opts[n]
		var line: Dictionary = EnchantDefs.stat_line(id, o)
		if line.is_empty():
			continue
		var cap: int = int(line["cap"])
		var units: int = mini(int(have.get(str(o.get("k", "")), 0)), cap)
		var full: bool = not Market.opt_open(e, n)
		var rare: bool = bool(line["rare"])
		var rim: Color = TIER_RIM[2] if rare else TIER_RIM[1]
		var face := PanelContainer.new()
		face.name = "StatRow%d" % n
		var st = _k.sb(Color(_k.c("inset"), 0.6), HudTheme.RIM_LO if full else Color(rim, CARD_EDGE_ALPHA), 3, 6)
		st.content_margin_left = OPT_PAD_X
		st.content_margin_right = OPT_PAD_X
		st.content_margin_top = OPT_PAD_Y
		st.content_margin_bottom = OPT_PAD_Y
		face.add_theme_stylebox_override("panel", st)
		var row: HBoxContainer = _k.h(OPT_COL_GAP)
		var tv: VBoxContainer = _k.v(OPT_LINE_GAP)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var top: HBoxContainer = _k.h(14)
		var nl: Label = _k.lbl(str(line["name"]), OPT_NAME_FS, rim if rare else (_k.c("dim") if full else _k.c("accent")))
		nl.name = "Name"
		nl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		top.add_child(nl)
		var pc: HBoxContainer = _pips(units, cap, rim)
		pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(pc)
		var text: String = _txt(str(line["text"]))
		var gain: HBoxContainer = _gain_row(text, units, cap, full)
		if gain:
			top.add_child(_k.sp(0, 0, true))
			top.add_child(gain)
		tv.add_child(top)
		tv.add_child(_opt_rt(_num_bb(_bb(text)), text_w, _k.c("text")))
		row.add_child(tv)
		if full:
			var dn: HBoxContainer = _k.h(8)
			dn.name = "Done"
			dn.custom_minimum_size.x = OPT_BTN_W
			dn.alignment = BoxContainer.ALIGNMENT_CENTER
			dn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dn.add_child(_k.glyph(DarkKit.G_CHECK, _k.c("good"), 3))
			dn.add_child(_k.lbl("TAMAMLANDI", 32, _k.c("good")))
			row.add_child(dn)
		else:
			row.add_child(_opt_buy_button(section, i, n, cost, reason))
		face.add_child(row)
		box.add_child(face)
	return box


func _opt_rt(bb: String, w: float, col: Color) -> RichTextLabel:
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rt.custom_minimum_size = Vector2(w, 0)
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt.add_theme_font_size_override("normal_font_size", DESC_FS)
	rt.add_theme_color_override("default_color", col)
	rt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	rt.add_theme_constant_override("shadow_offset_x", 0)
	rt.add_theme_constant_override("shadow_offset_y", 3)
	rt.text = bb
	return rt


func _num_bb(s: String) -> String:
	var re := RegEx.create_from_string("([+-]?%?\\d+(?:[.,]\\d+)?%?)")
	return re.sub(s, "[color=#%s]$1[/color]" % _k.c("accent").to_html(false), true)


func _gain_row(text: String, units: int, cap: int, full: bool) -> HBoxContainer:
	if cap <= 1:
		return null
	var cur: String = EnchantDefs.scaled_numbers(text, units)
	var nxt: String = "" if full else EnchantDefs.scaled_numbers(text, units + 1)
	if (full and cur == "") or (not full and nxt == ""):
		return null
	var r: HBoxContainer = _k.h(10)
	r.name = "Gain"
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if cur != "":
		r.add_child(_gain_lbl(cur, _k.c("text")))
	if not full:
		r.add_child(_gain_lbl("»", _k.c("dim")))
		r.add_child(_gain_lbl(nxt, GAIN_COL))
	return r


func _gain_lbl(t: String, col: Color) -> Label:
	var l: Label = _k.lbl(t, DESC_FS, col)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l


func _pips(n: int, cap: int, rim: Color) -> HBoxContainer:
	var r: HBoxContainer = _k.h(OPT_PIP_GAP)
	r.name = "Pips"
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for j in cap:
		var on: bool = j < n
		var pnl := Panel.new()
		pnl.custom_minimum_size = Vector2(OPT_PIP, OPT_PIP)
		pnl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge: Color = _k.c("accent") if on else (Color(rim, 0.9) if j == n else _k.c("line"))
		pnl.add_theme_stylebox_override("panel", _k.sb(_k.c("accent") if on else _k.c("inset"), edge, 3, 0))
		r.add_child(pnl)
	return r


func _opt_buy_button(section: String, i: int, n: int, cost: int, reason: String) -> Button:
	var r: HBoxContainer = _k.h(14)
	r.add_child(_k.amt(cost, 32, _k.c("bad") if GameManager.weapon_shards < cost else DarkKit.SHARD_TEXT, "shard"))
	var l: Label = _k.lbl("GELİŞTİR", 32, _k.btn_tc("primary"))
	l.name = "Verb"
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	r.add_child(l)
	var b: Button = _k.row_btn(r, "primary", OPT_BTN_H, OPT_BTN_W)
	b.name = "StatOpt%d" % n
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = reason != ""
	b.tooltip_text = tr(reason)
	b.pressed.connect(buy_opt.bind(section, i, n), CONNECT_DEFERRED)
	return b


static func _bb(s: String) -> String:
	return s.replace("[", "[lb]")


func buy_opt(section: String, i: int, n: int) -> bool:
	var e: Dictionary = _offer(section, i)
	if e.is_empty() or not Market.choose_opt(e, n):
		return false
	var vp: Viewport = get_viewport()
	var keep: bool = vp != null and vp.gui_get_focus_owner() != null
	if not buy(section, i):
		e.erase("sel")
		_refresh_detail()
		return false
	if keep:
		_regrab_opt.call_deferred(n)
	return true


func _regrab_opt(n: int) -> void:
	if _detail == null:
		return
	var f: Control = _detail.find_child("StatOpt%d" % n, true, false) as Control
	if f == null or (f is Button and (f as Button).disabled):
		f = _detail.find_child("StatOpt*", true, false) as Control
	if f:
		f.grab_focus()


func _save_button(section: String, i: int, saved: bool, sold: bool) -> Button:
	var r: HBoxContainer = _k.h(10)
	var g: Control = _k.glyph(DarkKit.G_LOCK, _k.c("accent_text") if saved else HudTheme.SAVED, 3)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(g)
	r.add_child(_k.lbl("KAYITLI" if saved else "KAYDET", 32, _k.c("accent_text") if saved else _k.c("text")))
	var b: Button = _k.row_btn(r, "ghost", TOOL_H, TOOL_W)
	b.name = "SaveButton"
	if saved:
		b.add_theme_stylebox_override("normal", _k.sb(HudTheme.SAVED_BTN, HudTheme.SAVED_BTN_EDGE, 3, 6, 10.0))
		b.add_theme_stylebox_override("hover", _k.sb(HudTheme.SAVED_BTN.lightened(0.1), HudTheme.SAVED_BTN_EDGE, 3, 6, 10.0))
		b.add_theme_stylebox_override("pressed", _k.sb(HudTheme.SAVED_BTN.darkened(0.12), HudTheme.SAVED_BTN_EDGE, 3, 6, 10.0))
	b.tooltip_text = "Kaydı kaldır" if saved else "Kaydet: karıştırınca ve sonraki seviyede kaybolmaz"
	b.disabled = sold
	b.pressed.connect(toggle_save.bind(section, i), CONNECT_DEFERRED)
	return b


func _ban_button(section: String, i: int, sold: bool) -> Button:
	var armed: bool = _ban_armed == _key(section, i)
	var r: HBoxContainer = _k.h(10)
	var g: Control = _k.glyph(DarkKit.G_X, Color.WHITE if armed else _k.c("bad"), 3)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(g)
	r.add_child(_k.lbl("TEKRAR BAS" if armed else "YASAKLA", 32, Color.WHITE if armed else _k.c("text")))
	var b: Button = _k.row_btn(r, "ghost", TOOL_H, TOOL_W)
	b.name = "BanButton"
	if armed:
		b.add_theme_stylebox_override("normal", _k.sb(_k.c("bad"), _k.c("bad").darkened(0.3), 3, 6, 10.0))
		b.add_theme_stylebox_override("hover", _k.sb(_k.c("bad").lightened(0.1), _k.c("bad").darkened(0.3), 3, 6, 10.0))
	b.tooltip_text = tr("Yasakla (iki kez bas): bu oyun boyunca bir daha çıkmaz · kalan hak %d") % Market.bans_left()
	b.disabled = sold or Market.bans_left() <= 0
	b.pressed.connect(press_ban.bind(section, i), CONNECT_DEFERRED)
	return b


func _fit_recipe(key: String, nm: Label, head: Control) -> void:
	var row: Control = _detail.get_node_or_null("RecipeRow") as Control
	if row == null:
		return
	var name_w: float = DETAIL_TEXT_W - float(head.get_theme_constant("separation")) * 2.0
	for c: Node in head.get_children():
		if c != nm.get_parent():
			name_w -= (c as Control).get_combined_minimum_size().x
	for l: Node in _detail.find_children("*", "Label", true, false):
		var lb: Label = l as Label
		if lb.autowrap_mode != TextServer.AUTOWRAP_OFF:
			lb.size = Vector2(name_w if lb == nm else lb.custom_minimum_size.x, lb.size.y)
	var room: float = MARKET_RECT.size.y - 2.0 * PANEL_PAD
	var over: float = _detail_box.get_combined_minimum_size().y - room
	if over <= 0.0:
		return
	var at: int = row.get_index()
	var max_h: float = row.get_combined_minimum_size().y - over
	_detail.remove_child(row)
	row.queue_free()
	_add_recipe(key, max_h)
	var nr: Node = _detail.get_child(_detail.get_child_count() - 1)
	_detail.move_child(nr, at)
	over = _detail_box.get_combined_minimum_size().y - room
	if over > 0.0:
		var gaps: int = maxi(1, _detail.get_child_count() - 1)
		_detail.add_theme_constant_override("separation", maxi(6, DETAIL_SEP - ceili(over / float(gaps))))


func _add_recipe(key: String, max_h: float = INF) -> void:
	var has_recipe: bool = not (Items.recipe(key) as Array).is_empty()
	var ups: Array = Items.builds_into(key)
	if not has_recipe and ups.is_empty():
		return
	var row: HBoxContainer = _k.h(24)
	row.name = "RecipeRow"
	var recipe_w: float = 0.0
	var head_h: float = 32.0 + 6.0
	var recipe_h: float = minf(UPS_AREA_H, max_h - head_h)
	if has_recipe:
		var rv: VBoxContainer = _k.v(6)
		rv.add_child(_k.lbl("TARİF", 32, HudTheme.ACCENT_SOFT))
		var area: Vector2 = RECIPE_AREA if ups.is_empty() else Vector2(RECIPE_SIDE_W, RECIPE_AREA.y)
		area.y = minf(area.y, max_h - head_h)
		var tv: Control = RecipeTree.fit_row(_k, RecipeTree.data(key, RecipeTree.owned_pool(), false, true, RECIPE_LEVELS), area,
				RECIPE_SIZES, RECIPE_FS)
		tv.name = "RecipeTree"
		rv.add_child(tv)
		row.add_child(rv)
		recipe_w = maxf(tv.custom_minimum_size.x, _k.tw("TARİF", 32))
		recipe_h = tv.custom_minimum_size.y
	if not ups.is_empty():
		var uv: VBoxContainer = _k.v(6)
		uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uv.add_child(_k.lbl("ŞUNA DÖNÜŞÜR", 32, HudTheme.ACCENT_SOFT))
		var flow := HFlowContainer.new()
		flow.name = "BuildsInto"
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		var ups_w: float = DETAIL_TEXT_W - recipe_w - 24.0 if has_recipe else DETAIL_TEXT_W
		flow.custom_minimum_size.x = ups_w
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip_s: float = _ups_size(ups.size(), ups_w, recipe_h)
		var per_row: int = maxi(1, int(floorf((ups_w + UPS_GAP) / (chip_s + UPS_GAP))))
		var n_rows: int = ceili(float(ups.size()) / float(per_row))
		flow.custom_minimum_size.y = n_rows * chip_s + (n_rows - 1) * UPS_GAP
		for u: String in ups:
			flow.add_child(_item_chip(u, chip_s))
		uv.add_child(flow)
		row.add_child(uv)
	_detail.add_child(row)


func _item_chip(key: String, s: float) -> Button:
	var b := Button.new()
	b.name = "Chip_%s" % key
	b.flat = true
	b.custom_minimum_size = Vector2(s, s)
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	UiAnim.skip(b)
	b.add_child(_k.tile(Items.icon(key), s, DarkKit.TIER_COL[clampi(Items.kademe(key), 1, 3) - 1]))
	b.tooltip_text = tr("%s (%d altın)") % [tr(Items.item_name(key)), Items.cost(key)]
	b.mouse_entered.connect(_chip_ring.bind(b))
	b.mouse_exited.connect(_chip_ring.bind(b))
	b.focus_entered.connect(_chip_ring.bind(b))
	b.focus_exited.connect(_chip_ring.bind(b))
	b.pressed.connect(_toggle_item_popup.bind(key, b))
	return b


func _chip_ring(b: Button) -> void:
	if not is_instance_valid(b) or b.get_child_count() == 0:
		return
	var ring: Node = b.get_child(0).get_node_or_null("SelRing")
	if ring:
		(ring as CanvasItem).visible = b.is_hovered() or b.has_focus() or _pop_owner == b


func _toggle_item_popup(key: String, chip: Button) -> void:
	if _pop != null and _pop_owner == chip:
		_close_item_popup()
	else:
		_open_item_popup(key, chip)


func _open_item_popup(key: String, chip: Button) -> void:
	_close_item_popup()
	var e: Dictionary = {"type": "item", "key": key}
	var d: Dictionary = Market.describe(e, _player)
	var inner_w: float = POP_W - 2.0 * FRAME_RIM_PAD - 2.0 * POP_WIN_PAD
	var rb: PanelContainer = _k.box(HudTheme.RIM, HudTheme.OUTLINE, FRAME_RIM_PAD, 4, 6)
	rb.name = "ItemPopup"
	rb.mouse_filter = Control.MOUSE_FILTER_STOP
	rb.custom_minimum_size.x = POP_W
	var win: PanelContainer = _k.box(_k.c("panel"), HudTheme.RIM_LO, POP_WIN_PAD, 3, 4)
	rb.add_child(win)
	var col: VBoxContainer = _k.v(12)
	win.add_child(col)
	var head: HBoxContainer = _k.h(16)
	var well: PanelContainer = _k.box(_k.c("inset"), Color(Color(d["tag_col"]), 0.75), 10, 3, 6)
	well.name = "PopupWell"
	well.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	well.add_child(_k.center(_icon(d, POP_ICON)))
	head.add_child(well)
	var tv: VBoxContainer = _k.v(4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(_kind_row(e, d))
	var nm: Label = _k.wrap(_title(e, d, true), POP_NAME_FS, _k.c("text"), inner_w - (POP_ICON + 20.0) - 16.0)
	nm.name = "PopupName"
	tv.add_child(nm)
	tv.add_child(_price_row(e, POP_FS, false))
	head.add_child(tv)
	col.add_child(head)
	var lines: Array = d["lines"]
	if not lines.is_empty():
		var dw: PanelContainer = _k.box(HudTheme.WIN_INSET, Color(0, 0, 0, 0), 14, 0, 10)
		dw.name = "PopupDesc"
		var dv: VBoxContainer = _k.v(DESC_GAP)
		var icons: Array = d.get("icons", [])
		for n in lines.size():
			dv.add_child(_desc_line(str(lines[n]), str(icons[n]) if n < icons.size() else "", POP_FS, inner_w - 28.0))
		dw.add_child(dv)
		col.add_child(dw)
	rb.draw.connect(_draw_popup_notch.bind(rb))
	rb.minimum_size_changed.connect(rb.reset_size)
	rb.resized.connect(_place_item_popup)
	_pop = rb
	_pop_owner = chip
	_pop_key = key
	chip.set_meta("tip", chip.tooltip_text)
	chip.tooltip_text = ""
	add_child(rb)
	_chip_ring(chip)
	UiAnim.reveal(rb, 0.2, 0.12)


func _close_item_popup() -> void:
	var owner_chip: Button = _pop_owner as Button if is_instance_valid(_pop_owner) else null
	var pop: Control = _pop if is_instance_valid(_pop) else null
	_pop = null
	_pop_owner = null
	_pop_key = ""
	if pop != null:
		if pop.get_parent() == self:
			remove_child(pop)
		pop.queue_free()
	if owner_chip != null:
		owner_chip.tooltip_text = str(owner_chip.get_meta("tip", owner_chip.tooltip_text))
		_chip_ring(owner_chip)


func _place_item_popup() -> void:
	if not is_instance_valid(_pop) or not is_instance_valid(_pop_owner) or _pop.size.x < 1.0:
		return
	var sz: Vector2 = _pop.size
	var chip_r: Rect2 = get_global_transform().affine_inverse() * _grect(_pop_owner)
	var cx: float = chip_r.position.x + chip_r.size.x * 0.5
	var cy: float = chip_r.position.y + chip_r.size.y * 0.5
	var lo: float = POP_SCREEN_PAD
	var pos := Vector2.ZERO
	var side: String = "above"
	if chip_r.position.y - POP_GAP - sz.y >= lo:
		pos = Vector2(cx - sz.x * 0.5, chip_r.position.y - POP_GAP - sz.y)
	elif chip_r.end.y + POP_GAP + sz.y <= 1080.0 - lo:
		side = "below"
		pos = Vector2(cx - sz.x * 0.5, chip_r.end.y + POP_GAP)
	elif chip_r.position.x - POP_GAP - sz.x >= lo:
		side = "left"
		pos = Vector2(chip_r.position.x - POP_GAP - sz.x, cy - sz.y * 0.5)
	elif chip_r.end.x + POP_GAP + sz.x <= 1920.0 - lo:
		side = "right"
		pos = Vector2(chip_r.end.x + POP_GAP, cy - sz.y * 0.5)
	else:
		pos = Vector2(cx - sz.x * 0.5, lo)
	pos.x = clampf(pos.x, lo, maxf(lo, 1920.0 - sz.x - lo))
	pos.y = clampf(pos.y, lo, maxf(lo, 1080.0 - sz.y - lo))
	pos = pos.round()
	_pop.position = pos
	var vertical: bool = side == "above" or side == "below"
	_pop.set_meta("notch", [roundf((cx - pos.x) if vertical else (cy - pos.y)), side])
	_pop.queue_redraw()


func _draw_popup_notch(pop: Control) -> void:
	if not pop.has_meta("notch"):
		return
	var nm: Array = pop.get_meta("notch")
	var side: String = str(nm[1])
	var vertical: bool = side == "above" or side == "below"
	var edge_len: float = pop.size.x if vertical else pop.size.y
	var c: float = clampf(float(nm[0]), NOTCH_PX * 8.0, edge_len - NOTCH_PX * 8.0)
	var outward: float = 1.0 if (side == "above" or side == "left") else -1.0
	var base: float = pop.size.y if side == "above" else (pop.size.x if side == "left" else 0.0)
	var a0: float = roundf(c - NOTCH_PX * 0.5)
	var rows: Array = [[-4.0, 0.0, 3, -1], [0.0, 3.0, 2, 3], [3.0, 6.0, 1, 2], [6.0, 9.0, 0, 1], [9.0, 12.0, -1, 0]]
	for r: Array in rows:
		var d0: float = float(r[0])
		var d1: float = float(r[1])
		var o0: float = base + d0 if outward > 0.0 else base - d1
		var ext: float = d1 - d0
		var half: int = int(r[2])
		if half >= 0:
			_notch_rect(pop, vertical, a0 - half * NOTCH_PX, (2 * half + 1) * NOTCH_PX, o0, ext, HudTheme.RIM)
		var o: int = int(r[3])
		if o >= 0:
			_notch_rect(pop, vertical, a0 - o * NOTCH_PX, NOTCH_PX, o0, ext, HudTheme.OUTLINE)
			if o > 0:
				_notch_rect(pop, vertical, a0 + o * NOTCH_PX, NOTCH_PX, o0, ext, HudTheme.OUTLINE)


func _notch_rect(pop: Control, vertical: bool, a: float, a_len: float, o: float, o_len: float, col: Color) -> void:
	pop.draw_rect(Rect2(a, o, a_len, o_len) if vertical else Rect2(o, a, o_len, a_len), col)


func _input(event: InputEvent) -> void:
	var jb := event as InputEventJoypadButton
	if jb != null and jb.pressed and mode == "market" and _tab != "" and is_visible_in_tree() \
			and jb.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_close_item_popup()
		_cycle_tab(-1 if jb.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
		get_viewport().set_input_as_handled()
		return
	if _pop == null:
		return
	var mb := event as InputEventMouseButton
	if mb != null:
		if not mb.pressed:
			return
		if _grect(_pop).has_point(mb.position) or (is_instance_valid(_pop_owner) and _grect(_pop_owner).has_point(mb.position)):
			return
		_close_item_popup()
		return
	var key := event as InputEventKey
	var pad_back: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B
	if (key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) or pad_back:
		_close_item_popup()
		get_viewport().set_input_as_handled()
		GameManager.mark_ui_cancel_consumed()


static func _grect(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


func _ups_size(n: int, w: float, h: float) -> float:
	for s: float in UPS_SIZES:
		var per_row: int = maxi(1, int(floorf((w + UPS_GAP) / (s + UPS_GAP))))
		var rows: int = ceili(float(n) / float(per_row))
		if rows * s + (rows - 1) * UPS_GAP <= h:
			return s
	return float(UPS_SIZES[UPS_SIZES.size() - 1])


func _status_line(pat: Array, col: Color, t: String) -> HBoxContainer:
	var r: HBoxContainer = _k.h(10)
	var g: Control = _k.glyph(pat, col, 2)
	g.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	r.add_child(g)
	r.add_child(_k.wrap(t, DESC_FS, col, DETAIL_TEXT_W - 24.0))
	return r
