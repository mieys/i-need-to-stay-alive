extends PanelContainer

const Loc := preload("res://scripts/localization.gd")
const DK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const WoodFont := preload("res://scripts/wood_font.gd")
const Quests := preload("res://scripts/menu_quests.gd")
const Contracts := preload("res://scripts/contracts.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

enum Tab { DAILY, WEEKLY, MAPS }
const TAB_TEXT: Array[String] = ["GÜNLÜK", "HAFTALIK", "HARİTA"]

var _big: bool = false
var _tab: int = Tab.DAILY
var _tab_btns: Array[Button] = []
var _corner: Label = null
var _list: VBoxContainer = null
var _scroll: ScrollContainer = null
var _keys: Array[int] = []


func _init(big: bool = false) -> void:
	_big = big


func _fs() -> int:
	return DK.FS_BODY if _big else DK.FS_LABEL


func _row_h() -> float:
	return 100.0 if _big else 78.0


func _ready() -> void:
	theme = DK.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", DK.sb(Color(HT.WIN_PANEL, 0.95), HT.WIN_LINE_HI, 3, 6, 15.0))
	var v := DK.v(12)
	add_child(v)
	var top := DK.h(12)
	var title := DK.lbl("GÖREVLER", DK.FS_TITLE, HT.ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WoodFont.apply_label(title, "gold", 40)
	top.add_child(title)
	_corner = DK.lbl("", _fs(), HT.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_corner.name = "Corner"
	top.add_child(_corner)
	v.add_child(top)
	var tabs := DK.h(6)
	for i in TAB_TEXT.size():
		var b := DK.btn(TAB_TEXT[i], "tile", _fs(), 72.0 if _big else 45.0)
		b.name = "Tab%d" % i
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(show_tab.bind(i))
		tabs.add_child(b)
		_tab_btns.append(b)
	v.add_child(tabs)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size.y = _row_h() * 3.0 + 16.0
	v.add_child(_scroll)
	_list = DK.v(8)
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	var tm := Timer.new()
	tm.wait_time = 5.0
	tm.autostart = true
	tm.timeout.connect(_tick)
	add_child(tm)
	show_tab(Tab.DAILY)


func show_tab(i: int) -> void:
	_tab = i
	for k in _tab_btns.size():
		DK.style_button(_tab_btns[k], "tile_on" if k == i else "tile")
	_rebuild()


func _period_keys() -> Array[int]:
	var now: int = Quests.local_now()
	return [Quests.period_key(Quests.DAY, now), Quests.period_key(Quests.WEEK, now)]


func _tick() -> void:
	if _period_keys() != _keys:
		_rebuild()
	else:
		_refresh_corner()


func _refresh_corner() -> void:
	if _tab == Tab.MAPS:
		return
	_corner.text = Quests.left_text(Quests.DAY if _tab == Tab.DAILY else Quests.WEEK, Quests.local_now())
	_corner.tooltip_text = Loc.t("Yeni görevlere kalan süre")
	_corner.mouse_filter = Control.MOUSE_FILTER_PASS


func _rebuild() -> void:
	_keys = _period_keys()
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	if _tab == Tab.MAPS:
		_build_maps()
		return
	_refresh_corner()
	var now: int = Quests.local_now()
	var data: Dictionary = Quests.load_all(now)
	for d: Dictionary in Quests.defs(Quests.DAY if _tab == Tab.DAILY else Quests.WEEK, now):
		var row := _row(d, Quests.text_of(d), Quests.is_done(data, d), Quests.frac(data, d), Quests.count_text(Quests.progress_of(data, d), d))
		row.tooltip_text = Quests.hint_of(d)
		_list.add_child(row)


func _build_maps() -> void:
	var data: Dictionary = Contracts.load_all()
	var open_maps: Array = MapProfilesScript.open_ids()
	var groups: Dictionary = {}
	var done: int = 0
	var total: int = 0
	for d: Dictionary in Contracts.DEFS:
		if not Contracts.is_visible(d, open_maps):
			continue
		var fin: bool = Contracts.is_done(data, str(d["id"]))
		total += 1
		done += 1 if fin else 0
		var m: String = str(d["map"])
		if not groups.has(m):
			groups[m] = [[], []]
		(groups[m][1 if fin else 0] as Array).append(d)
	_corner.text = "%d / %d" % [done, total]
	_corner.tooltip_text = ""
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for m: String in groups:
		var head := DK.lbl(Loc.t("Tüm haritalar") if m == "" else tr(Contracts.map_name(m)), _fs(), HT.ACCENT)
		_list.add_child(head)
		for d: Dictionary in groups[m][0] + groups[m][1]:
			var row := _row(d, Quests.text_of(d), Contracts.is_done(data, str(d["id"])), Contracts.frac(data, d), Contracts.count_text(data, d))
			row.focus_mode = Control.FOCUS_ALL
			row.focus_entered.connect(func() -> void: row.self_modulate = Color(1.25, 1.2, 1.1))
			row.focus_exited.connect(func() -> void: row.self_modulate = Color.WHITE)
			_list.add_child(row)


func _row(d: Dictionary, text: String, done: bool, frac: float, count: String) -> PanelContainer:
	var p := DK.box(HT.WIN_INSET if done else HT.WIN_PANEL2, HT.WIN_LINE, 9, 3, 6)
	p.name = "Quest_" + str(d["id"])
	p.custom_minimum_size.y = _row_h()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := DK.v(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var top := DK.h(8)
	var l := DK.lbl(text, _fs(), HT.DIM if done else HT.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(l)
	top.add_child(DK.ShardIcon.new(46.0 if _big else 23.0, done))
	top.add_child(DK.lbl("+%d" % int(d["shards"]), _fs(), HT.DIM if done else HT.PRICE))
	v.add_child(top)
	var low := DK.h(12)
	if done:
		low.add_child(DK.glyph(DK.G_CHECK, HT.GOOD, 3))
		low.add_child(DK.lbl("Tamamlandı", _fs(), HT.GOOD))
	else:
		var bar := DK.Bar.new(frac, HT.ACCENT, HT.OUTLINE, 15.0 if _big else 9.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		low.add_child(bar)
		low.add_child(DK.lbl(count, _fs(), HT.DIM, HORIZONTAL_ALIGNMENT_RIGHT))
	v.add_child(low)
	return p
