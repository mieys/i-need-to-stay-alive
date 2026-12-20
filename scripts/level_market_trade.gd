extends RefCounted


const Logic := preload("res://scripts/weapon_shop_logic.gd")
const DarkKit := preload("res://scripts/shop_dark_kit.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const StatIcon := preload("res://scripts/stat_icon.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")

const GAP := 16
const LEFT_W := 430.0
const ROW_H := 72.0
const ROW_ICON := 48.0
const ARM_SEC := 3.0

var view: Control = null
var page: PanelContainer = null
var _k = null
var _armed: String = ""
var _armed_serial: int = 0


func _init(v: Control) -> void:
	view = v
	_k = v.get("_k")


func build(parent: Control) -> void:
	page = _k.box(_k.c("inset"), _k.c("line"), 12, 3, 6)
	page.name = "TradePage"
	page.visible = false
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(page)
	GameManager.revives_updated.connect(_on_revives_updated)


func _on_revives_updated(_left: int) -> void:
	if is_instance_valid(page) and page.is_inside_tree():
		refresh()


func refresh() -> void:
	var vp: Viewport = page.get_viewport()
	var owner: Control = vp.gui_get_focus_owner() if vp else null
	var focus_name: String = str(owner.name) if owner != null and page.is_ancestor_of(owner) else ""
	var old_scroll: ScrollContainer = page.find_child("ItemScroll", true, false) as ScrollContainer
	var scroll_y: int = old_scroll.scroll_vertical if old_scroll else 0
	_armed = ""
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()
	var cols: HBoxContainer = _k.h(GAP)
	page.add_child(cols)
	var left: VBoxContainer = _k.v(6)
	left.custom_minimum_size.x = LEFT_W
	cols.add_child(left)
	left.add_child(_k.lbl("SATIN AL", 32, _k.c("accent")))
	left.add_child(_heart_row())
	left.add_child(_shard_row())
	left.add_child(_k.sp(0, 10))
	left.add_child(_k.lbl("SİLAHLARINI SAT", 32, _k.c("accent")))
	for i in GameManager.owned_weapons.size():
		left.add_child(_weapon_row(i))
	var right: VBoxContainer = _k.v(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	right.add_child(_k.lbl("EŞYALARINI SAT", 32, _k.c("accent")))
	if GameManager.owned_items.is_empty():
		var el: Label = _k.wrap("Satılacak eşyan yok.", 32, _k.c("dim"), 600.0)
		el.name = "Empty"
		right.add_child(el)
	else:
		var sc := ScrollContainer.new()
		sc.name = "ItemScroll"
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.follow_focus = true
		right.add_child(sc)
		var grid := GridContainer.new()
		grid.name = "ItemGrid"
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		sc.add_child(grid)
		for i in GameManager.owned_items.size():
			grid.add_child(_item_row(i))
		if scroll_y > 0:
			sc.set_deferred("scroll_vertical", scroll_y)
	if focus_name != "":
		var again: Control = page.find_child(focus_name, true, false) as Control
		if again == null or again.focus_mode == Control.FOCUS_NONE:
			again = page.find_child("BuyHeart", true, false) as Control
		if again:
			(func() -> void:
				if is_instance_valid(again) and again.is_inside_tree():
					again.grab_focus()).call_deferred()
	UISound.connect_all_buttons(page)


func _style(b: Button, rim: Color) -> void:
	b.add_theme_stylebox_override("normal", _k.sb(_k.c("panel2"), rim, 3, 6, 8.0))
	b.add_theme_stylebox_override("hover", _k.sb(_k.c("panel3"), _k.c("accent") if rim.a < 0.01 else rim, 3, 6, 8.0))
	b.add_theme_stylebox_override("pressed", _k.sb(_k.c("panel3"), _k.c("accent"), 3, 6, 8.0))
	b.add_theme_stylebox_override("focus", _k.sb(Color(0, 0, 0, 0), _k.c("accent").lightened(0.3), 3, 6, 8.0))
	b.add_theme_stylebox_override("disabled", _k.sb(_k.c("inset"), rim, 3, 6, 8.0))


func _row(n: String, icon: Control, title: String, sub: Control, right: Control) -> Button:
	var b := Button.new()
	b.name = n
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style(b, Color(0, 0, 0, 0))
	UiAnim.skip(b)
	var r: HBoxContainer = _k.h(10)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.offset_left = 10.0
	r.offset_right = -10.0
	b.add_child(r)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(icon)
	var tv: VBoxContainer = _k.v(0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(tv)
	var tl: Label = _k.lbl(title, 32, _k.c("text"))
	tl.name = "Title"
	tl.clip_text = true
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(tl)
	tv.add_child(sub)
	if right:
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(right)
	b.set_meta("title", tl)
	for c in r.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _buy_row(n: String, icon: Control, title: String, sub: String, cost: int, reason: String, on_press: Callable) -> Button:
	var price: HBoxContainer = _k.amt(cost, 32, _k.c("bad") if GameManager.gold < cost else _k.c("price"))
	var b: Button = _row(n, icon, title, _k.lbl(sub, 32, _k.c("dim")), price)
	b.tooltip_text = view.tr(reason)
	b.disabled = reason != ""
	if b.disabled:
		b.focus_mode = Control.FOCUS_NONE
		b.modulate.a = 0.7
	b.pressed.connect(on_press)
	return b


func _heart_row() -> Button:
	var sub: String = view.tr("Dirilme hakkı %d/%d") % [GameManager.local_revives(), GameManager.local_revive_cap()]
	return _buy_row("BuyHeart", _k.icon(load(StatIcon.ICON_DIR + str(StatIcon.ICON_PATHS["revive"])), ROW_ICON),
			"1 Kalp", sub, Logic.heart_gold_cost(), Logic.heart_block_reason(), _on_buy_heart)


func _shard_row() -> Button:
	var sub: String = view.tr("Sende %d tane var") % GameManager.weapon_shards
	return _buy_row("BuyShard", _k.shard(ROW_ICON), "1 Silah Parçacığı", sub, Logic.shard_gold_cost(), Logic.shard_gold_block_reason(), _on_buy_shard)


func _on_buy_heart() -> void:
	if Logic.heart_block_reason() != "":
		return
	GameManager.buy_revive_heart(Logic.heart_gold_cost())
	view.call("on_columns_bought")


func _on_buy_shard() -> void:
	if Logic.buy_shard_with_gold():
		view.call("on_columns_bought")


func _refund_line(gold: int, shards: int) -> HBoxContainer:
	var s: HBoxContainer = _k.h(14)
	s.name = "Refund"
	if gold > 0 or shards <= 0:
		s.add_child(_k.amt(gold, 32, _k.c("price")))
	if shards > 0:
		s.add_child(_k.amt(shards, 32, DarkKit.SHARD_TEXT, "shard"))
	return s


func _weapon_row(i: int) -> Button:
	var e: Dictionary = GameManager.owned_weapons[i]
	var key: String = str(e.get("key", ""))
	var last: bool = GameManager.owned_weapons.size() <= 1
	var sub: Control = _k.lbl("Son silah satılamaz.", 32, _k.c("dim")) if last \
			else _refund_line(EnchantDefs.sell_refund_gold(e), EnchantDefs.sell_refund_shards(e))
	var b: Button = _row("SellWeapon%d" % i, view.call("_weapon_icon", WeaponCatalog.icon(key), ROW_ICON, false),
			WeaponCatalog.display_name(key), sub, null if last else _sell_tag())
	b.disabled = last
	if last:
		b.focus_mode = Control.FOCUS_NONE
		return b
	b.pressed.connect(_press_sell.bind(b, func() -> bool: return not Logic.sell_weapon(view.get("_player"), i).is_empty()))
	return b


func _item_row(i: int) -> Button:
	var key: String = str((GameManager.owned_items[i] as Dictionary).get("key", ""))
	var b: Button = _row("SellItem%d" % i, _k.icon(Items.icon(key), ROW_ICON), Items.item_name(key),
			_refund_line(Items.sell_refund(key), 0), _sell_tag())
	b.tooltip_text = view.tr(Items.item_name(key)) + "\n" + Items.describe(key)
	b.pressed.connect(_press_sell.bind(b, func() -> bool:
		var p: Node = view.get("_player")
		if not is_instance_valid(p) or not p.has_method("sell_owned_item") or i >= GameManager.owned_items.size():
			return false
		p.call("sell_owned_item", i)
		return true))
	return b


func _sell_tag() -> Label:
	var l: Label = _k.lbl("SAT", 32, _k.c("accent"))
	l.name = "SellTag"
	return l


func _press_sell(b: Button, sell: Callable) -> void:
	if _armed != str(b.name):
		_disarm()
		_armed = str(b.name)
		_armed_serial += 1
		_mark(b, true)
		page.get_tree().create_timer(ARM_SEC, true).timeout.connect(_on_arm_timeout.bind(_armed_serial))
		return
	_armed = ""
	if bool(sell.call()):
		view.call("on_columns_bought")


func _on_arm_timeout(serial: int) -> void:
	if serial == _armed_serial:
		_disarm()


func _disarm() -> void:
	if _armed == "" or not is_instance_valid(page):
		return
	var b: Button = page.find_child(_armed, true, false) as Button
	_armed = ""
	if b:
		_mark(b, false)


func _mark(b: Button, on: bool) -> void:
	_style(b, _k.c("bad") if on else Color(0, 0, 0, 0))
	var tag: Label = b.find_child("SellTag", true, false) as Label
	if tag:
		tag.text = "EMİN MİSİN?" if on else "SAT"
		tag.add_theme_color_override("font_color", _k.c("bad") if on else _k.c("accent"))
