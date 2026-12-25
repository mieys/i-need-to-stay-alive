extends VBoxContainer

signal claimed(amount: int)

const Loc := preload("res://scripts/localization.gd")
const DK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const WoodFont := preload("res://scripts/wood_font.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")
const Quests := preload("res://scripts/menu_quests.gd")
const Contracts := preload("res://scripts/contracts.gd")
const MetaProgressScript := preload("res://scripts/meta_progress.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

const T_BOARD := preload("res://assets/ui/gorev_panosu/pano.png")
const T_PLANK := preload("res://assets/ui/gorev_panosu/tahta.png")
const T_CHAIN := preload("res://assets/ui/gorev_panosu/zincir.png")
const T_SEAL := preload("res://assets/ui/gorev_panosu/muhur.png")
const T_PICS := preload("res://assets/ui/gorev_panosu/resimler.png")
const T_PAPERS: Array[Texture2D] = [
	preload("res://assets/ui/gorev_panosu/kagit_0.png"),
	preload("res://assets/ui/gorev_panosu/kagit_1.png"),
	preload("res://assets/ui/gorev_panosu/kagit_2.png"),
]

enum Tab { DAILY, WEEKLY, MAPS }
const TAB_TEXT: Array[String] = ["GÜNLÜK", "HAFTALIK", "HARİTA"]
const W := 408.0
const TOP_CHAIN := 21.0
const GAP := 9.0
const ROW_SEP := 6
const PIC_W := 78.0
const CHAIN_X := 48.0
const PAPER_DIM := Color(0.74, 0.7, 0.67)
const CONTENT_DIM := Color(0.9, 0.88, 0.86)
const USED := Color(0.58, 0.55, 0.53)
const USED_CONTENT := Color(0.74, 0.72, 0.7)

var _big: bool = false
var _tab: int = Tab.DAILY
var _tab_btns: Array[Button] = []
var _corner: Label = null
var _list: VBoxContainer = null
var _scroll: ScrollContainer = null
var _keys: Array[int] = []
var _mult: float = 1.0


class Seal extends Control:
	var show_seal: bool = false
	var pic_h: float = 0.0
	var drop: float = 0.0:
		set(v):
			drop = v
			queue_redraw()

	func _draw() -> void:
		var x: float = floorf(size.x * 0.5 / 3.0) * 3.0 - 6.0
		draw_rect(Rect2(x, 0, 9, 9), HT.OUTLINE)
		draw_rect(Rect2(x + 3, 0, 3, 3), HT.TEXT)
		draw_rect(Rect2(x, 3, 6, 3), HT.DIM)
		if show_seal:
			var at := Vector2(12.0 + PIC_W - 30.0, (size.y - 6.0 + pic_h) * 0.5 - 30.0 - roundf(drop * 12.0) * 3.0)
			draw_texture(T_SEAL, at.round(), Color(1, 1, 1, 1.0 - drop))


class ClaimButton extends Button:
	const LIP := 6.0
	var _box: Control = null

	func _init() -> void:
		clip_contents = true
		for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		button_down.connect(_sink.bind(3.0))
		button_up.connect(_sink.bind(0.0))

	func hold(box: Control) -> void:
		_box = box
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_box)
		_sink(0.0)

	func _sink(by: float) -> void:
		_box.offset_top = by
		_box.offset_bottom = by - LIP

	func _plate(r: Rect2, c: Color) -> void:
		draw_rect(Rect2(r.position + Vector2(3, 0), r.size - Vector2(6, 0)), c)
		draw_rect(Rect2(r.position + Vector2(0, 3), r.size - Vector2(0, 6)), c)

	func _draw() -> void:
		var held: bool = get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
		var hot: bool = is_hovered() or has_focus()
		var top: float = 3.0 if held else 0.0
		var pal: Dictionary = HT.PLANK_BTN
		_plate(Rect2(0, top, size.x, size.y - top), HT.OUTLINE)
		_plate(Rect2(3, top + 3, size.x - 6, size.y - top - 6), pal["lip"])
		var face := Rect2(3, top + 3, size.x - 6, size.y - LIP - 6)
		_plate(face, (pal["face"] as Color).lightened(0.1) if hot else pal["face"])
		draw_rect(Rect2(face.position + Vector2(3, 0), Vector2(face.size.x - 6, 3)), pal["top"] if hot else pal["low"])


func _init(big: bool = false) -> void:
	_big = big


func _fs() -> int:
	return DK.FS_BODY if _big else DK.FS_LABEL


func _plank_h() -> float:
	return 72.0 if _big else 54.0


func _row_h() -> float:
	return 132.0 if _big else 111.0


func _low_h() -> float:
	return 42.0 if _big else 30.0


func _pic_size() -> Vector2:
	return Vector2(PIC_W, 102.0 if _big else 81.0)


static func top_space(big: bool) -> float:
	return 0.0 if big else TOP_CHAIN


static func _tex_box(tex: Texture2D, edge: float) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.set_texture_margin_all(edge)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return s


static func _plate(tex: Texture2D, edge: float, pad: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var s := _tex_box(tex, edge)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	p.add_theme_stylebox_override("panel", s)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


static func board_plate(pad: Vector2, bottom: float) -> PanelContainer:
	var p := _plate(T_BOARD, 42.0, pad)
	p.get_theme_stylebox("panel").content_margin_bottom = bottom
	return p


func _ready() -> void:
	theme = DK.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation", 0)
	add_child(DK.sp(0, top_space(_big)))
	var plank := _plate(T_PLANK, 24.0, Vector2(24, 6) if _big else Vector2(18, 3))
	plank.custom_minimum_size.y = _plank_h()
	var top := DK.h(12)
	var title := DK.lbl("GÖREV PANOSU", 30, HT.ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	WoodFont.apply_label(title, "gold", 30)
	top.add_child(title)
	_corner = DK.lbl("", _fs(), HT.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_corner.name = "Corner"
	top.add_child(_corner)
	plank.add_child(top)
	add_child(plank)
	add_child(DK.sp(0, GAP))
	var board := _plate(T_BOARD, 42.0, Vector2(24, 24))
	board.name = "Board"
	add_child(board)
	var v := DK.v(9)
	board.add_child(v)
	var tabs := DK.h(6)
	for i in TAB_TEXT.size():
		var b := DK.btn(TAB_TEXT[i], "tile", _fs(), 72.0 if _big else 42.0)
		b.name = "Tab%d" % i
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		b.clip_text = true
		b.pressed.connect(show_tab.bind(i))
		b.draw.connect(_draw_tab_mark.bind(b))
		tabs.add_child(b)
		_tab_btns.append(b)
	v.add_child(tabs)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size.y = _row_h() * 3.0 + ROW_SEP * 2.0
	v.add_child(_scroll)
	_list = DK.v(ROW_SEP)
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	var tm := Timer.new()
	tm.wait_time = 5.0
	tm.autostart = true
	tm.timeout.connect(_tick)
	add_child(tm)
	show_tab(Tab.DAILY)


func _draw() -> void:
	var y1: float = top_space(_big)
	for x: float in [CHAIN_X, size.x - CHAIN_X - T_CHAIN.get_width()]:
		if not _big:
			draw_texture(T_CHAIN, Vector2(x, y1 - T_CHAIN.get_height() + 3.0))
		draw_texture(T_CHAIN, Vector2(x, y1 + _plank_h() + GAP - 42.0))


func _draw_tab_mark(b: Button) -> void:
	if not bool(b.get_meta("ready", false)):
		return
	var at := Vector2(b.size.x - 21.0, 6.0)
	b.draw_rect(Rect2(at, Vector2(15, 15)), HT.OUTLINE)
	b.draw_rect(Rect2(at + Vector2(3, 3), Vector2(9, 9)), HT.ACCENT)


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


func _refresh_marks() -> void:
	var q: Dictionary = Quests.load_all()
	var on: Array[bool] = [
		not Quests.ready_defs(q, Quests.DAY).is_empty(),
		not Quests.ready_defs(q, Quests.WEEK).is_empty(),
		not (Contracts.load_all()["ready"] as Dictionary).is_empty(),
	]
	for i in _tab_btns.size():
		_tab_btns[i].set_meta("ready", on[i])
		_tab_btns[i].queue_redraw()


func _rebuild() -> void:
	_keys = _period_keys()
	_mult = MetaProgressScript.harvest_mult()
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	_refresh_marks()
	if _tab == Tab.MAPS:
		_build_maps()
		return
	_refresh_corner()
	var now: int = Quests.local_now()
	var period: String = Quests.DAY if _tab == Tab.DAILY else Quests.WEEK
	var data: Dictionary = Quests.load_all(now)
	var live: Array[Dictionary] = Quests.defs(period, now)
	var ids: Array = live.map(func(d: Dictionary) -> String: return str(d["id"]))
	for d: Dictionary in Quests.ready_defs(data, period):
		if not ids.has(str(d["id"])):
			_list.add_child(_quest_row(data, d))
	for d: Dictionary in live:
		_list.add_child(_quest_row(data, d))


func _quest_row(data: Dictionary, d: Dictionary) -> PanelContainer:
	var row := _row(d, Quests.is_done(data, d), Quests.is_ready(data, d), Quests.frac(data, d), Quests.count_text(Quests.progress_of(data, d), d))
	row.tooltip_text = Quests.hint_of(d)
	return row


func _map_row(data: Dictionary, d: Dictionary) -> PanelContainer:
	var id: String = str(d["id"])
	var row := _row(d, Contracts.is_done(data, id), Contracts.is_ready(data, id), Contracts.frac(data, d), Contracts.count_text(data, d))
	if not Contracts.is_ready(data, id):
		row.focus_mode = Control.FOCUS_ALL
		row.focus_entered.connect(func() -> void: row.self_modulate = (row.get_meta("base", PAPER_DIM) as Color) * Color(1.18, 1.16, 1.12))
		row.focus_exited.connect(func() -> void: row.self_modulate = row.get_meta("base", PAPER_DIM))
	return row


func _build_maps() -> void:
	var data: Dictionary = Contracts.load_all()
	var open_maps: Array = MapProfilesScript.open_ids()
	var groups: Dictionary = {}
	var ready: Array[Dictionary] = []
	var done: int = 0
	var total: int = 0
	for d: Dictionary in Contracts.DEFS:
		var fin: bool = Contracts.is_done(data, str(d["id"]))
		if Contracts.is_ready(data, str(d["id"])):
			ready.append(d)
		if not Contracts.is_visible(d, open_maps):
			continue
		total += 1
		done += 1 if fin else 0
		if Contracts.is_ready(data, str(d["id"])):
			continue
		var m: String = str(d["map"])
		if not groups.has(m):
			groups[m] = [[], []]
		(groups[m][1 if fin else 0] as Array).append(d)
	_corner.text = "%d / %d" % [done, total]
	_corner.tooltip_text = ""
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for d: Dictionary in ready:
		_list.add_child(_map_row(data, d))
	for m: String in groups:
		_list.add_child(DK.lbl(Loc.t("Tüm haritalar") if m == "" else tr(Contracts.map_name(m)), _fs(), HT.ACCENT))
		for d: Dictionary in groups[m][0] + groups[m][1]:
			_list.add_child(_map_row(data, d))


static func _pic_of(d: Dictionary) -> int:
	var single: bool = str(d["mode"]) == Quests.RUN
	match str(d["kind"]):
		Quests.KILLS:
			return 1 if single else 0
		Quests.TIME:
			return 3 if single else 2
		Quests.BOSS:
			return 4
		Quests.TIER:
			return 5
		Quests.LEVEL:
			return 6
		Quests.RUNS:
			return 7
		Quests.CHARS:
			return 8
	return 9


func _ink(t: String, c: Color) -> Label:
	var l := DK.lbl(t, _fs(), c)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	return l


func _paper_title(t: String) -> Label:
	var l := _ink(t, HT.PAPER_INK)
	for i in t.length():
		if t[i] != " " and not WoodFont.CHARS.contains(t[i]):
			return l
	WoodFont.apply_label(l, "dark", 30)
	return l


func _reward(n: int, c: Color, dim: bool = false) -> HBoxContainer:
	var h := DK.h(5)
	h.add_child(DK.ShardIcon.new(23.0, dim))
	h.add_child(_ink("+%d" % roundi(n * _mult), c))
	return h


func _claim_button(d: Dictionary, row: PanelContainer) -> Button:
	var b := ClaimButton.new()
	b.name = "Claim"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box: BoxContainer = DK.v(0) if _big else DK.h(12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := _ink(Loc.t("ÖDÜLÜ AL"), HT.PRICE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	var pay := _reward(int(d["shards"]), HT.PRICE)
	pay.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(pay)
	b.hold(box)
	b.custom_minimum_size = Vector2(maxf(216.0, ceilf(DK.font().get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs()).x) + 36.0), 96) if _big else Vector2(0, _low_h() + 3.0)
	b.pressed.connect(_on_claim.bind(d, row))
	return b


func _row(d: Dictionary, done: bool, ready: bool, frac: float, count: String) -> PanelContainer:
	var used: bool = done and not ready
	var id: String = str(d["id"])
	var p := PanelContainer.new()
	p.name = "Quest_" + id
	var s := _tex_box(T_PAPERS[absi(id.hash()) % T_PAPERS.size() if _tab == Tab.MAPS else _list.get_child_count() % T_PAPERS.size()], 36.0)
	s.set_content_margin_all(0.0)
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.y = _row_h()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.set_meta("base", USED if used else PAPER_DIM)
	p.self_modulate = p.get_meta("base")
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: Array in [["left", 12], ["right", 30 if _big else 27], ["top", 12 if _big else 9], ["bottom", 15]]:
		m.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
	m.modulate = USED_CONTENT if used else CONTENT_DIM
	p.add_child(m)
	var h := DK.h(9 if not _big else 18)
	m.add_child(h)
	h.add_child(_picture(_pic_of(d)))
	var v := DK.v(0 if _big else -1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(_paper_title(Quests.title_of(d)))
	var body := _ink(Quests.text_of(d), HT.PAPER_INK)
	body.clip_text = true
	body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(body)
	if ready:
		var b := _claim_button(d, p)
		if _big:
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			h.add_child(b)
		else:
			v.add_child(b)
	elif used:
		v.add_child(_ink(Loc.t("Tamamlandı"), HT.PAPER_INK))
	else:
		var low := DK.h(9)
		low.custom_minimum_size.y = _low_h()
		var bar := DK.Bar.new(frac, HT.PAPER_RED, HT.PAPER_WELL, 15.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		low.add_child(bar)
		low.add_child(_ink(count, HT.PAPER_INK2))
		low.add_child(_reward(int(d["shards"]), HT.PAPER_INK))
		v.add_child(low)
	var seal := Seal.new()
	seal.name = "Seal"
	seal.show_seal = used
	seal.pic_h = _pic_size().y
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(seal)
	return p


func _picture(i: int) -> Control:
	var c := Control.new()
	var pic: Vector2 = _pic_size()
	c.custom_minimum_size = pic
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_texture_rect_region(T_PICS, Rect2(Vector2.ZERO, pic), Rect2(Vector2(i * PIC_W, 6.0 if i < 2 and not _big else 0.0), pic))
		c.draw_rect(Rect2(0, 0, pic.x, 3), HT.PAPER_INK2)
		c.draw_rect(Rect2(0, pic.y - 3, pic.x, 3), HT.PAPER_INK2)
		c.draw_rect(Rect2(0, 0, 3, pic.y), HT.PAPER_INK2)
		c.draw_rect(Rect2(pic.x - 3, 0, 3, pic.y), HT.PAPER_INK2))
	return c


func _on_claim(d: Dictionary, row: PanelContainer) -> void:
	if not is_instance_valid(row) or row.is_queued_for_deletion():
		return
	var id: String = str(d["id"])
	var is_map: bool = d.has("map")
	var base: int = Contracts.claim(id) if is_map else Quests.claim(id)
	if base <= 0:
		_rebuild()
		return
	var got: int = MetaProgressScript.grant_contracts(base)
	EventSfx.play(get_tree(), &"crystal_collect")
	var fresh: PanelContainer = _map_row(Contracts.load_all(), d) if is_map else _quest_row(Quests.load_all(), d)
	var at: int = row.get_index()
	(fresh.get_theme_stylebox("panel") as StyleBoxTexture).texture = (row.get_theme_stylebox("panel") as StyleBoxTexture).texture
	_list.remove_child(row)
	row.queue_free()
	_list.add_child(fresh)
	_list.move_child(fresh, at)
	var seal: Seal = fresh.get_node("Seal")
	seal.drop = 1.0
	create_tween().tween_property(seal, "drop", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_refresh_marks()
	var next: Control = _list.find_child("Claim", true, false) as Control
	(next if next != null else _tab_btns[_tab] as Control).grab_focus()
	claimed.emit(got)
