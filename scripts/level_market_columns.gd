extends RefCounted

const Market := preload("res://scripts/level_market.gd")
const Logic := preload("res://scripts/weapon_shop_logic.gd")
const DarkKit := preload("res://scripts/shop_dark_kit.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const WeaponTraits := preload("res://scripts/weapon_traits/weapon_traits.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")

const COL_GAP := 16
const HERO_ICON := 96.0
const PART_ROW_H := 40.0
const PART_ICON := 36.0
const BUY_ROW_H := 48.0
const FAV_W := 128.0
const W_ICON := 48.0
const UP_ROW_H := 48.0
const UP_SMALL_H := 40.0
const UP_DESC_LINES := 8
## 32 puntoluk sarılan açıklamalarda satır arası: yazının kendi boşluğu yeter, sıkıştırınca 3 satır bir satır kadar yer kazanır.
const DESC_LINE_SPACING := -8
const COL_H := 590.0
const COL_TEXT_W := 384.0
const COL_BASE_H := 191.0
const PART_GAP := 3
const PART_STEP := PART_ROW_H + float(PART_GAP)
const PASSIVE_LINE_H := 24.0
const UP_TAKEN := 0
const UP_OPEN := 1
const UP_LOCKED := 2
const CAPS_LIFT := 3.0

var view: Control = null
var _k = null
var items_page: Control = null
var upgrades_page: Control = null


func _init(v: Control) -> void:
	view = v
	_k = v.get("_k")


func build(parent: Control) -> void:
	items_page = _page("ItemsPage", parent)
	upgrades_page = _page("UpgradesPage", parent)


func _page(n: String, parent: Control) -> Control:
	var p: PanelContainer = _k.box(_k.c("inset"), _k.c("line"), 12, 3, 6)
	p.name = n
	p.visible = false
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	return p


func refresh() -> void:
	var focus_name: String = ""
	var vp: Viewport = view.get_viewport()
	var owner: Control = vp.gui_get_focus_owner() if vp else null
	if owner != null and (items_page.is_ancestor_of(owner) or upgrades_page.is_ancestor_of(owner)):
		focus_name = str(owner.name)
	_fill_items()
	_fill_upgrades()
	if focus_name != "":
		var page: Control = items_page if items_page.visible else upgrades_page
		var again: Node = page.find_child(focus_name, true, false)
		if again is Control and (again as Control).focus_mode != Control.FOCUS_NONE:
			(again as Control).grab_focus.call_deferred()


func _clear(p: Control) -> void:
	for c in p.get_children():
		p.remove_child(c)
		c.queue_free()


func _player() -> Node:
	return view.get("_player")


func _buy(e: Dictionary, src: Control) -> bool:
	if Market.buy(_player(), e):
		view.call("on_columns_bought")
		return true
	if is_instance_valid(src):
		src.modulate = Color(1.5, 0.75, 0.7)
		src.create_tween().tween_property(src, "modulate", Color.WHITE, 0.3)
	return false


func _row_style(b: Button, fill: Color, rim: Color) -> void:
	b.add_theme_stylebox_override("normal", _k.sb(fill, rim, 3, 6, 8.0))
	b.add_theme_stylebox_override("hover", _k.sb(_k.c("panel2"), _k.c("accent") if rim.a < 0.01 else rim.lightened(0.2), 3, 6, 8.0))
	b.add_theme_stylebox_override("pressed", _k.sb(_k.c("panel3"), _k.c("accent"), 3, 6, 8.0))
	b.add_theme_stylebox_override("focus", _k.sb(Color(0, 0, 0, 0), _k.c("accent").lightened(0.3), 3, 6, 8.0))
	b.add_theme_stylebox_override("disabled", _k.sb(fill, rim, 3, 6, 8.0))


func _row_button(n: String, h: float) -> Button:
	var b := Button.new()
	b.name = n
	b.custom_minimum_size = Vector2(0, h)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_row_style(b, _k.c("panel2"), Color(0, 0, 0, 0))
	UiAnim.skip(b)
	return b


## Button çocuklarının boyuna bakmaz: sarılan 32'lik açıklama kaç satır tutarsa satır o kadar uzasın (madde: pazar okunurluk 2026-12-14).
func _grow_with_content(b: Button, min_h: float) -> void:
	var m: Control = b.get_child(0) as Control
	var fit := func() -> void:
		if is_instance_valid(b) and is_instance_valid(m):
			b.custom_minimum_size.y = maxf(min_h, m.get_combined_minimum_size().y - DESC_LINE_SPACING)
	m.minimum_size_changed.connect(fit)
	fit.call_deferred()


func _row_inner(b: Button, sep: int = 10) -> HBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 8)
	for side2: String in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side2, 3)
	b.add_child(m)
	var r: HBoxContainer = _k.h(sep)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(r)
	return r


func _fill_items() -> void:
	_clear(items_page)
	var row: HBoxContainer = _k.h(COL_GAP)
	row.name = "ItemColumns"
	items_page.add_child(row)
	var arr: Array = (view.get("offers") as Dictionary).get("items", [])
	if arr.is_empty():
		var el: Label = _k.wrap("Şu an alınabilecek efsanevi eşya yok.", 32, _k.c("dim"), 600.0, HORIZONTAL_ALIGNMENT_CENTER)
		el.name = "Empty"
		el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(el)
		return
	for i in Market.ITEM_COUNT:
		if i < arr.size():
			row.add_child(_item_column(arr[i], i))
		else:
			var e: Control = _k.sp(0, 0, true, true)
			e.name = "ItemColumn%d" % i
			row.add_child(e)
	_level_passives(row)


func _lift_caps(l: Label) -> void:
	var s := StyleBoxEmpty.new()
	s.content_margin_bottom = CAPS_LIFT * 2.0
	l.add_theme_stylebox_override("normal", s)


func _passive_cap(rows: int) -> int:
	return floori((COL_H - COL_BASE_H - PART_STEP * float(rows)) / PASSIVE_LINE_H)


func _passive_height(lines: int) -> float:
	return 0.0 if lines <= 0 else PASSIVE_LINE_H * float(lines) - float(DESC_LINE_SPACING)


func _level_passives(row: Control) -> void:
	var boxes: Array = row.find_children("PassiveBox", "MarginContainer", true, false)
	var want: int = 0
	var room: int = 99
	for b: Control in boxes:
		want = maxi(want, int(b.get_meta("lines")))
		room = mini(room, int(b.get_meta("cap")))
	for b: Control in boxes:
		b.custom_minimum_size.y = _passive_height(maxi(mini(want, room), int(b.get_meta("lines"))))
		b.visible = want > 0


func _passive_text(key: String, shown_lines: Array) -> String:
	var texts: PackedStringArray = []
	for ln: String in str(Items.get_def(key).get("passive", "")).split("\n", false):
		var bare: String = ln.strip_edges()
		if not shown_lines.any(func(l: String) -> bool: return l.replace("+", "").trim_suffix(".") == bare.trim_suffix(".")):
			texts.append(bare)
	return "\n".join(texts)


func _line_count(text: String) -> int:
	if text == "":
		return 0
	var p := TextParagraph.new()
	p.width = COL_TEXT_W
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(text, view.get_theme_font("font", "Label"), 32)
	return p.get_line_count()


func _passive_box(text: String, lines: int, rows: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.name = "PassiveBox"
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap: int = maxi(1, _passive_cap(rows))
	m.set_meta("cap", cap)
	m.set_meta("lines", mini(lines, cap))
	var l: Label = _k.wrap(text, 32, _k.c("dim"), 0.0)
	l.name = "Passive"
	l.visible = text != ""
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l.add_theme_constant_override("line_spacing", DESC_LINE_SPACING)
	if lines > cap:
		l.max_lines_visible = cap
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		l.tooltip_text = text
		l.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_child(l)
	return m


func _item_column(e: Dictionary, i: int) -> Control:
	var key: String = str(e["key"])
	var sold: bool = bool(e.get("sold", false))
	var fav: bool = Market.is_saved(e)
	var host: PanelContainer = _k.box(HudTheme.SAVED_FILL if fav else _k.c("panel"), HudTheme.SAVED_EDGE if fav else _k.c("line"), 10, 3, 6)
	host.name = "ItemColumn%d" % i
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col: VBoxContainer = _k.v(6)
	host.add_child(col)
	var hero: HBoxContainer = _k.h(12)
	hero.name = "Hero"
	hero.custom_minimum_size.y = HERO_ICON
	col.add_child(hero)
	var chip: Button = view.call("_item_chip", key, HERO_ICON)
	chip.name = "HeroChip"
	chip.focus_mode = Control.FOCUS_NONE
	hero.add_child(chip)
	var info: VBoxContainer = _k.v(0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	hero.add_child(info)
	var full: int = GameManager.apply_shop_discount(Items.cost(key))
	var cost: int = Market.price(e)
	var pr: HBoxContainer = _k.h(8)
	pr.name = "Price"
	if cost != full and not sold:
		pr.add_child(_k.strike_lbl(str(full), 32, _k.c("dim")))
		pr.add_child(_k.amt(cost, 32, _k.c("good")))
		pr.tooltip_text = tr("Elindeki parçalar fiyattan düşüldü")
		pr.mouse_filter = Control.MOUSE_FILTER_PASS
	else:
		pr.add_child(_k.amt(full, 32, _k.c("price")))
	info.add_child(pr)
	var d: Dictionary = Market.describe(e, _player())
	var lines: Array = d.get("lines", [])
	var icons: Array = d.get("icons", [])
	var shown: int = 0
	var shown_lines: Array = []
	for n in lines.size():
		var ic: String = str(icons[n]) if n < icons.size() else ""
		if ic == "" or shown >= 2:
			continue
		var s: HBoxContainer = _k.h(6)
		s.name = "Stat%d" % shown
		var t: Texture2D = view.call("_stat_tex", ic)
		if t:
			s.add_child(_k.icon(t, 24))
		var sl: Label = _k.lbl(str(lines[n]).strip_edges(), 32, _k.c("text"))
		sl.clip_text = true
		sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.add_child(sl)
		info.add_child(s)
		shown_lines.append(str(lines[n]).strip_edges())
		shown += 1
	hero.tooltip_text = "\n".join([tr(Items.item_name(key))] + lines)
	chip.tooltip_text = tr(Items.item_name(key))
	var passive: String = _passive_text(key, shown_lines)
	var passive_lines: int = _line_count(passive)
	var comps: Array = _component_states(key)
	var states: Array = _flat_parts(comps)
	if passive_lines > _passive_cap(states.size()):
		states = _flat_parts(comps, true)
	col.add_child(_passive_box(passive, passive_lines, states.size()))
	var buys: HBoxContainer = _k.h(8)
	buys.name = "BuyRow"
	col.add_child(buys)
	var reason: String = Market.block_reason(_player(), e)
	var br: HBoxContainer = _k.h(10)
	br.add_child(_k.lbl("ALINDI" if sold else "SATIN AL", 32, _k.btn_tc("primary")))
	if not sold:
		br.add_child(_k.amt(cost, 32, _k.c("bad") if GameManager.gold < cost else _k.btn_tc("primary")))
	for l in br.find_children("*", "Label", true, false):
		_lift_caps(l)
	var buy: Button = _k.row_btn(br, "primary" if reason == "" else "off", BUY_ROW_H, 1.0)
	buy.name = "BuyAll"
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy.disabled = sold
	buy.tooltip_text = tr(reason)
	buy.pressed.connect(func() -> void: _buy(e, buy))
	buys.add_child(buy)
	var fb: Button = _k.btn("FAVORİDE" if fav else "FAVORİLE", "ghost", 32, BUY_ROW_H, FAV_W)
	fb.name = "Favorite"
	fb.tooltip_text = tr("Favorideki eşya sonraki dükkan ziyaretinde de burada olur")
	if fav:
		for st: String in ["normal", "hover", "pressed", "focus"]:
			fb.add_theme_stylebox_override(st, _k.sb(HudTheme.SAVED_BTN.lightened(0.1 if st == "hover" else 0.0), HudTheme.SAVED_BTN_EDGE, 3, 6, 10.0))
		for fc: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			fb.add_theme_color_override(fc, HudTheme.TEXT)
		fb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	else:
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var fs: StyleBox = fb.get_theme_stylebox(st)
			fs.content_margin_top -= CAPS_LIFT
			fs.content_margin_bottom += CAPS_LIFT
	fb.disabled = sold
	fb.pressed.connect(func() -> void:
		Market.set_saved(e, not Market.is_saved(e))
		view.call("on_columns_bought"))
	buys.add_child(fb)
	var parts: VBoxContainer = _k.v(PART_GAP)
	parts.name = "Parts"
	col.add_child(parts)
	for n in states.size():
		parts.add_child(_part_row(states[n], n, sold))
	if sold:
		var cover := ColorRect.new()
		cover.color = Color(0.08, 0.05, 0.03, 0.55)
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(cover)
	return host


func _flat_parts(states: Array, merge: bool = false) -> Array:
	var epics: Array = []
	var bases: Array = []
	var owned: Array = []
	for st: Dictionary in states:
		if bool(st["have"]):
			owned.append(str(st["key"]))
			continue
		var subs: Array = st.get("subs", [])
		if subs.is_empty():
			bases.append(str(st["key"]))
			continue
		epics.append(str(st["key"]))
		for sd: Dictionary in subs:
			if bool(sd["have"]):
				owned.append(str(sd["key"]))
			else:
				bases.append(str(sd["key"]))
	var out: Array = []
	for pair: Array in [[epics, false], [bases, false], [owned, true]]:
		var at: Dictionary = {}
		for k: String in pair[0]:
			if merge and bool(pair[1]):
				var open_row: Array = out.filter(func(g: Dictionary) -> bool: return g["key"] == k and not bool(g["have"]))
				if not open_row.is_empty():
					open_row[0]["own"] = int(open_row[0].get("own", 0)) + 1
					continue
			if at.has(k):
				var g: Dictionary = out[at[k]]
				g["count"] = int(g["count"]) + 1
				continue
			at[k] = out.size()
			out.append({"key": k, "have": pair[1], "count": 1})
	return out


func _component_states(key: String) -> Array:
	var avail: Array = []
	for i in GameManager.owned_items.size():
		avail.append(i)
	var take := func(c: String) -> bool:
		for j in avail.size():
			if str((GameManager.owned_items[avail[j]] as Dictionary).get("key", "")) == c:
				avail.remove_at(j)
				return true
		return false
	var out: Array = []
	for c in Items.recipe(key):
		var ck: String = str(c)
		if take.call(ck):
			out.append({"key": ck, "have": true, "subs": []})
			continue
		var subs: Array = []
		for s in Items.recipe(ck):
			subs.append({"key": str(s), "have": take.call(str(s))})
		out.append({"key": ck, "have": false, "subs": subs})
	return out


func _part_row(st: Dictionary, n: int, sold: bool) -> Button:
	var key: String = str(st["key"])
	var have: bool = bool(st["have"])
	var b: Button = _row_button("Part%d" % n, PART_ROW_H)
	b.set_meta("key", key)
	if have:
		_row_style(b, _k.c("inset"), Color(0, 0, 0, 0))
	var r: HBoxContainer = _row_inner(b)
	var chip: Button = view.call("_item_chip", key, PART_ICON)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(chip)
	var name_box: VBoxContainer = _k.v(0)
	name_box.alignment = BoxContainer.ALIGNMENT_CENTER
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(name_box)
	var nm: Label = _k.lbl(tr(Items.item_name(key)), 32, _k.c("dim") if have else _k.c("text"))
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_box.add_child(nm)
	var cnt: int = int(st.get("count", 1))
	var own: int = int(st.get("own", 0))
	if cnt > 1 or own > 0:
		var q: Label = _k.lbl("%d/%d" % [own, own + cnt] if own > 0 else "x%d" % cnt, 32, _k.c("dim") if have else HudTheme.ACCENT_SOFT)
		q.name = "Qty"
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(q)
	var e: Dictionary = {"type": "item", "key": key}
	if have:
		var ok: HBoxContainer = _k.h(6)
		var cg: Control = _k.glyph(DarkKit.G_CHECK, _k.c("good"), 3)
		cg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ok.add_child(cg)
		ok.add_child(_k.lbl("SENDE", 32, _k.c("good")))
		r.add_child(ok)
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
		return b
	var cost: int = Market.price(e)
	var reason: String = Market.block_reason(_player(), e)
	var pr: HBoxContainer = _k.h(6)
	pr.alignment = BoxContainer.ALIGNMENT_END
	pr.custom_minimum_size.x = 96
	pr.add_child(_k.amt(cost, 32, _k.c("bad") if reason != "" else _k.c("price")))
	r.add_child(pr)
	b.tooltip_text = tr("%s · tıkla: 1 tane al") % tr(Items.item_name(key)) if reason == "" else tr(reason)
	b.disabled = sold
	b.pressed.connect(func() -> void: _buy(e, b))
	return b


func _fill_upgrades() -> void:
	_clear(upgrades_page)
	var v: VBoxContainer = _k.v(8)
	v.name = "UpgradeLayout"
	upgrades_page.add_child(v)
	var cols: HBoxContainer = _k.h(COL_GAP)
	cols.name = "WeaponColumns"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	var p: Node = _player()
	var slots: int = maxi(GameManager.owned_weapons.size(), Logic.max_weapons(p))
	for slot in mini(slots, 3):
		cols.add_child(_weapon_column(slot))
	var bottom: HBoxContainer = _k.h(COL_GAP)
	bottom.name = "UpgradeBottom"
	v.add_child(bottom)
	bottom.add_child(_shield_box())


func _weapon_column(slot: int) -> Control:
	var col: VBoxContainer = _k.v(4)
	col.name = "WeaponColumn%d" % slot
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if slot >= GameManager.owned_weapons.size():
		var el: Label = _k.wrap("Boş yuva. Silahlar Silah & Kalkan sekmesinden alınır.", 32, _k.c("dim"), 360.0, HORIZONTAL_ALIGNMENT_CENTER)
		el.name = "Empty"
		col.add_child(el)
		return col
	var wkey: String = str((GameManager.owned_weapons[slot] as Dictionary).get("key", ""))
	var ench: Dictionary = Logic.slot_enchant(slot)
	var tid: String = str(ench.get("id", ""))
	var hero: HBoxContainer = _k.h(12)
	hero.name = "Hero"
	col.add_child(hero)
	var wi: Control = view.call("_weapon_icon", WeaponCatalog.icon(wkey), W_ICON, false)
	wi.tooltip_text = tr(WeaponCatalog.display_name(wkey))
	wi.mouse_filter = Control.MOUSE_FILTER_STOP
	hero.add_child(wi)
	var info: VBoxContainer = _k.v(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_child(info)
	var rows: Array = Logic.slot_upgrade_rows(slot)
	var complete: bool = EnchantDefs.is_complete(ench)
	var done: int = Logic.wupgrade_taken_count(slot) + (1 if complete else 0)
	var tdef: Dictionary = WeaponTraits.DEFS.get(tid, {})
	var head: HBoxContainer = _k.h(8)
	info.add_child(head)
	var tn: Label = _k.lbl(tr(str(tdef.get("name", ""))), 32, HudTheme.ACCENT_SOFT)
	tn.name = "Trait"
	tn.clip_text = true
	tn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tn)
	var pips: HBoxContainer = _k.h(6)
	pips.name = "Pips"
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.tooltip_text = tr("%d / %d geliştirme alındı") % [mini(done, rows.size()), rows.size()]
	pips.mouse_filter = Control.MOUSE_FILTER_PASS
	for n in rows.size():
		pips.add_child(_pip(done > n))
	head.add_child(pips)
	if rows.is_empty():
		col.add_child(_k.wrap("Bu silahın geliştirmesi yok.", 32, _k.c("dim"), 360.0))
		return col
	var first_open: int = 0
	while first_open < rows.size() - 1 and Logic.wupgrade_taken(slot, first_open):
		first_open += 1
	var next_e: Dictionary = {"type": "wplus", "slot": slot, "wkey": wkey} if complete else {"type": "wupgrade", "slot": slot, "index": first_open, "wkey": wkey}
	var tier_txt: String = str(Market.describe(next_e, _player()).get("tier_gain", ""))
	if tier_txt != "":
		var tl: Label = _k.lbl(tr("Sıradaki: %s") % tier_txt, 32, _k.c("good"))
		tl.name = "TierGain"
		tl.clip_text = true
		tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tl.tooltip_text = tr("Sıradaki: %s") % tier_txt
		tl.mouse_filter = Control.MOUSE_FILTER_PASS
		info.add_child(tl)
	var info_box: PanelContainer = _k.box(_k.c("inset"), Color(0, 0, 0, 0), 8, 0, 6)
	info_box.name = "UpInfo"
	info_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tx: Label = _k.wrap("", 32, _k.c("dim"), 360.0)
	tx.name = "Desc"
	tx.max_lines_visible = UP_DESC_LINES
	tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	tx.add_theme_constant_override("line_spacing", DESC_LINE_SPACING)
	info_box.add_child(tx)
	var first_desc: String = ""
	for row: Dictionary in rows:
		var idx: int = int(row["index"])
		var final: bool = bool(row["final"])
		var state: int = UP_OPEN
		if Logic.wupgrade_taken(slot, idx):
			state = UP_TAKEN
		elif final and Logic.wupgrade_taken_count(slot) < rows.size() - 1:
			state = UP_LOCKED
		var desc: String = tr(str(row["text"]))
		if state == UP_LOCKED:
			desc += "\n" + tr("Önce %d geliştirmenin hepsini al (%d/%d)") % [rows.size() - 1, Logic.wupgrade_taken_count(slot), rows.size() - 1]
		if first_desc == "" and state != UP_TAKEN:
			first_desc = desc
		col.add_child(_up_row("Up%d" % idx, str(row["name"]), desc, final, state,
				{"type": "wupgrade", "slot": slot, "index": idx, "wkey": wkey}, tx))
	if complete:
		var plus_desc: String = tr("Sıradaki: %s") % tier_txt if tier_txt != "" else ""
		col.add_child(_up_row("UpPlus", tr("Güçlendirme +%d") % (Logic.wplus_count(slot) + 1), plus_desc, false, UP_OPEN, next_e, tx))
		first_desc = plus_desc
	tx.text = first_desc
	col.add_child(info_box)
	return col


func _done_tag() -> HBoxContainer:
	var ok: HBoxContainer = _k.h(6)
	ok.name = "Done"
	ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var g: Control = _k.glyph(DarkKit.G_CHECK, _k.c("good"), 3)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ok.add_child(g)
	ok.add_child(_k.lbl("ALINDI", 32, _k.c("good")))
	return ok


func _pip(on: bool) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(18, 18)
	p.add_theme_stylebox_override("panel", _k.sb(_k.c("good") if on else _k.c("inset"), HudTheme.SAVED_BTN_EDGE if on else _k.c("line"), 3, 2))
	return p


func _up_row(n: String, title: String, desc: String, final: bool, state: int, e: Dictionary, info: Label) -> Button:
	var b: Button = _row_button(n, UP_ROW_H if state == UP_OPEN else UP_SMALL_H)
	if state != UP_OPEN:
		_row_style(b, _k.c("inset"), Color(0, 0, 0, 0))
	var r: HBoxContainer = _row_inner(b)
	var name_col: Color = _k.c("dim") if state != UP_OPEN else (HudTheme.ACCENT_SOFT if final else _k.c("text"))
	var nm: Label = _k.lbl(tr(title), 32, name_col)
	nm.name = "Name"
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(nm)
	b.tooltip_text = tr(title) + "\n" + desc
	b.mouse_entered.connect(func() -> void: info.text = desc)
	b.focus_entered.connect(func() -> void: info.text = desc)
	if final and state != UP_TAKEN:
		var fl: Label = _k.lbl("FİNAL", 32, HudTheme.ACCENT_SOFT)
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(fl)
	if state != UP_OPEN:
		var g: Control = _k.glyph(DarkKit.G_CHECK if state == UP_TAKEN else DarkKit.G_LOCK, _k.c("good") if state == UP_TAKEN else _k.c("dim"), 3)
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(g)
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
		return b
	var reason: String = Market.block_reason(_player(), e)
	var a: HBoxContainer = _k.amt(Market.shards(e), 32, _k.c("bad") if reason != "" else DarkKit.SHARD_TEXT, "shard")
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(a)
	if reason != "":
		b.tooltip_text += "\n\n" + tr(reason)
	b.pressed.connect(func() -> void: _buy(e, b))
	return b


func _shield_box() -> Control:
	var box: PanelContainer = _k.box(_k.c("panel"), _k.c("line"), 10, 3, 6)
	box.name = "ShieldBox"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var key: String = GameManager.shield_enchant
	var v: BoxContainer = _k.v(6) if key == "" else _k.h(10)
	box.add_child(v)
	if key == "":
		v.add_child(_k.lbl("MANA KALKANI", 32, _k.c("dim")))
		v.add_child(_k.wrap("Kalkan türü Silah & Kalkan sekmesinden alınır; sonra burada güçlenir.", 32, _k.c("dim"), 900.0))
		return box
	var def: Dictionary = ShieldEnchantDefs.TYPES.get(key, {})
	var sname: String = tr(str(def.get("name", "")))
	var ip: String = str(ShieldEnchantDefs.ICONS.get(key, ""))
	var sicon: Texture2D = load(ip) if ip != "" and ResourceLoader.exists(ip) else null
	var lines: Array = Logic.upgrade_lines()
	for i in lines.size():
		if Logic.upgrade_limit(i) > 0:
			continue
		var up: Dictionary = lines[i]
		var e: Dictionary = {"type": "upgrade", "index": i, "stype": key}
		var cnt: int = Logic.upgrade_count(i)
		## Başlık satırı yerine kalkanın adı + simgesi güç satırında (gücünü artırdığın şey o kalkan).
		var cap: String = sname + ((" · " + tr("%d kez") % cnt) if cnt > 0 else "")
		var pr: Button = _shield_row("ShieldPower%d" % i, cap, _gain_text(up), Logic.SHARD_COST_UPGRADE, e, false, sicon)
		pr.tooltip_text = tr("%s gücü, sınırsız alınabilir.\n%s") % [sname, _gain_text(up)]
		v.add_child(pr)
	if not Logic.shield_tier_lines().is_empty():
		var t: int = Logic.shield_tier()
		var top: bool = t >= Logic.SHIELD_TIERS
		var gain: Dictionary = Logic.shield_tier_gain(mini(t + 1, Logic.SHIELD_TIERS))
		var cap: String = tr("Kademe %d/%d") % [Logic.SHIELD_TIERS, Logic.SHIELD_TIERS] if top else tr("Kademe %d → %d") % [t, t + 1]
		var tr_row: Button = _shield_row("ShieldTier", cap, tr("Bütün kademeler alındı") if top else _gain_text(gain), 0 if top else Logic.shield_tier_cost(), {"type": "stier", "stype": key}, top)
		if not top:
			tr_row.tooltip_text = tr("%d kademeden biri. Bu kademe:\n%s") % [Logic.SHIELD_TIERS, _gain_text(gain)]
		v.add_child(tr_row)
	return box


func _gain_text(up: Dictionary) -> String:
	var parts: Array = []
	for k: String in up:
		var val: float = float(up[k])
		match k:
			"power":
				parts.append(tr("+%s kalkan") % _num(val))
			"regen":
				parts.append(tr("+%s yenilenme") % _num(val))
			"absorption":
				parts.append(tr("+%%%s soğurma") % _num(val * 100.0))
			"delay":
				parts.append(tr("%s sn bekleme") % _num(val))
	return ", ".join(parts)


static func _num(v: float) -> String:
	var s: String = str(snappedf(v, 0.01))
	if s.ends_with(".0"):
		s = s.left(s.length() - 2)
	return s.replace(".", ",")


func _shield_row(n: String, cap: String, text: String, cost: int, e: Dictionary, done: bool, icon: Texture2D = null) -> Button:
	var b: Button = _row_button(n, 58.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if done:
		_row_style(b, _k.c("inset"), Color(0, 0, 0, 0))
	var r: HBoxContainer = _row_inner(b)
	var tv: VBoxContainer = _k.v(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(tv)
	var top: HBoxContainer = _k.h(8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(top)
	if icon:
		var ic: Control = _k.icon(icon, 32)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(ic)
	var cl: Label = _k.lbl(cap, 32, HudTheme.ACCENT_SOFT if icon else (_k.c("dim") if done else _k.c("text")))
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl.clip_text = true
	cl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(cl)
	var tl: Label = _k.lbl(text, 32, _k.c("dim"))
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.max_lines_visible = 2
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	tl.add_theme_constant_override("line_spacing", DESC_LINE_SPACING)
	tl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tv.add_child(tl)
	_grow_with_content(b, 58.0)
	b.tooltip_text = text
	if done:
		top.add_child(_done_tag())
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		return b
	var reason: String = Market.block_reason(_player(), e)
	var a: HBoxContainer = _k.amt(cost, 32, _k.c("bad") if reason != "" else DarkKit.SHARD_TEXT, "shard")
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(a)
	if reason != "":
		b.tooltip_text += "\n\n" + tr(reason)
	b.pressed.connect(func() -> void: _buy(e, b))
	return b
