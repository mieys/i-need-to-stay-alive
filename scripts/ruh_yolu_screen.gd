extends CanvasLayer

signal closed
signal confirmed
signal cancelled

const MU: GDScript = preload("res://scripts/meta_upgrades.gd")
const HT := preload("res://scripts/hud_theme.gd")
const DK := preload("res://scripts/menu_dark_kit.gd")
const Loc := preload("res://scripts/localization.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")
const WoodFont := preload("res://scripts/wood_font.gd")
const HudTooltip := preload("res://scripts/hud_tooltip.gd")
const HearthBg := preload("res://scripts/menu_hearth_bg.gd")
const PortraitFace := preload("res://scripts/portrait_face.gd")
const TreeView := preload("res://scripts/ruh_tree_view.gd")

const SCREEN := Vector2(1920, 1080)
const PX := 3.0
const FLAME_PX := 2.25
const FS := 24
const FS_LEVEL := 36
const FS_TITLE := 45
const ICON := 48.0
const ROW_Y := 120.0
const ROW_H := 84.0
const CELL := Vector2(504, 78)
const BAND_X := 204.0
const TEXT_X := 72.0
const TEXT_W := 423.0
const LINE_H := 21.0
const BTN_SIZE := Vector2(171, 54)
const BTN_Y := 972.0
const TICK := 1.0 / 12.0
const BG_DIM := 0.62
const LOW_TIME := 10
const FACE := 33.0
const PICK_COLS := 6

var check: bool = false
var timed: bool = false
var can_cancel: bool = true
var char_id: int = 0

var _prev_view: int = 0
var _time: float = 0.0
var _tick: float = 0.0
var _picks: Dictionary = {}
var _level: int = 0
var _open_n: int = 0
var _cards: Array = []
var _stage: Control = null
var _base: Control = null
var _flame: Control = null
var _level_l: Label = null
var _next_l: Label = null
var _name_l: Label = null
var _face_btn: Button = null
var _ready_btn: Button = null
var _back_btn: Button = null
var _time_l: Label = null
var _faces: HBoxContainer = null
var _picker: Control = null
var _last_sec: int = -1
var _solo_done: bool = false


class Levha:
	static func plaque(ci: CanvasItem, r: Rect2, rim: Color, fill: Color) -> void:
		var w: float = PX
		ci.draw_rect(Rect2(r.position + Vector2(w, 0), r.size - Vector2(w * 2.0, 0)), HT.OUTLINE)
		ci.draw_rect(Rect2(r.position + Vector2(0, w), r.size - Vector2(0, w * 2.0)), HT.OUTLINE)
		var a := r.grow(-w)
		ci.draw_rect(Rect2(a.position + Vector2(w, 0), a.size - Vector2(w * 2.0, 0)), rim)
		ci.draw_rect(Rect2(a.position + Vector2(0, w), a.size - Vector2(0, w * 2.0)), rim)
		ci.draw_rect(a.grow(-w), fill)


class Kart extends Button:
	var nid: String = ""
	var row: int = 0
	var opened: bool = false
	var chosen: bool = false
	var flash: float = 0.0:
		set(v):
			flash = v
			queue_redraw()
	var icon_tex: Texture2D = null
	var title: String = ""
	var plain: String = ""
	var desc: RichTextLabel = null

	func line_count() -> int:
		return roundi(MenuKit.font().get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, FS).y / MenuKit.font().get_height(FS))

	func set_desc(text: String, rich: String) -> void:
		plain = text
		desc = HudTooltip.make_rich(FS, HT.DIM)
		desc.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		desc.add_theme_font_override("normal_font", MenuKit.font())
		desc.add_theme_constant_override("line_separation", roundi(LINE_H - MenuKit.font().get_height(FS)))
		desc.text = rich
		add_child(desc)
		desc.position = Vector2(TEXT_X, _top() + 24.0)
		desc.size = Vector2(TEXT_W, LINE_H * 2.0)

	func _top() -> float:
		return 15.0 if line_count() < 2 else 5.0

	func _draw() -> void:
		var lit: bool = (is_hovered() or has_focus()) and opened
		if chosen:
			Levha.plaque(self, Rect2(Vector2.ZERO, size), HT.ACCENT, HT.WIN_PANEL3.lerp(HT.ACCENT, 0.35 * flash))
		elif lit:
			Levha.plaque(self, Rect2(Vector2.ZERO, size), HT.RIM_HI, HT.WIN_PANEL2)
		else:
			Levha.plaque(self, Rect2(Vector2.ZERO, size), HT.RIM_LO if opened else HT.WIN_PANEL2, HT.WIN_INSET)
		if icon_tex != null:
			draw_texture_rect(icon_tex, Rect2(Vector2(12, (size.y - ICON) * 0.5), Vector2(ICON, ICON)), false, Color(1, 1, 1, 1.0 if opened else 0.4))
		var ink: Color = HT.ACCENT if chosen else HT.TEXT
		draw_string(MenuKit.font(), Vector2(TEXT_X, _top() + 19.0), title, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, FS, ink if opened else Color(HT.DIM, 0.75))


class YuzButton extends Button:
	var cid: int = 1
	var on: bool = false

	func _draw() -> void:
		var lit: bool = on or is_hovered() or has_focus()
		TreeView.draw_face(self, cid, Rect2(Vector2.ZERO, size), HT.ACCENT if lit else HT.RIM)


func _ready() -> void:
	add_to_group(&"gamepad_modal")
	add_to_group(&"ruh_yolu_screen")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 95
	_prev_view = MU.view_char
	if char_id <= 0 and not check:
		char_id = MU.default_view_char()
	if char_id > 0:
		MU.set_view_char(char_id)
	var root := Control.new()
	root.name = "Root"
	root.theme = DK.theme()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	HearthBg.add_to(root, BG_DIM)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = SCREEN
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(_stage)
	_base = _canvas(_draw_base)
	_flame = _canvas(_draw_flame_mark)
	_build_cards()
	_build_top()
	if check:
		_build_check()
	_reload()
	_fit()
	get_viewport().size_changed.connect(_fit)
	if check and timed:
		NetworkManager.soul_path_ready_changed.connect(_refresh_ready)
		_refresh_ready()
		if char_id <= 0 or _open_n == 0:
			NetworkManager.set_soul_path_ready.call_deferred(true)
	UISound.connect_all_buttons(self)
	UiAnim.window_in(self)
	EventSfx.play(get_tree(), &"shop_open")
	_focus_first.call_deferred()


func _exit_tree() -> void:
	MU.set_view_char(_prev_view)


func _fit() -> void:
	if _stage == null or not is_inside_tree():
		return
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var s: float = minf(1.0, minf(vs.x / SCREEN.x, vs.y / SCREEN.y))
	_stage.scale = Vector2(s, s)
	_stage.position = ((vs - SCREEN * s) * 0.5).floor()


func _canvas(fn: Callable) -> Control:
	var c := Control.new()
	c.size = SCREEN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(fn)
	_stage.add_child(c)
	return c


func _lbl(text: String, pos: Vector2, fs: int, col: Color, w: float, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = DK.lbl(text, fs, col, align)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(l)
	l.position = pos
	l.size.x = w
	return l


func _bare(b: Button) -> void:
	b.flat = true
	for sname: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(sname, StyleBoxEmpty.new())
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.focus_entered.connect(b.queue_redraw)
	b.focus_exited.connect(b.queue_redraw)


func _build_cards() -> void:
	for i in MU.PATH_ROWS.size():
		var ids: Array = MU.PATH_ROWS[i]["nodes"]
		for j in ids.size():
			var b := Kart.new()
			b.name = "Kart_%d_%d" % [i, j]
			b.nid = str(ids[j])
			b.row = i
			_bare(b)
			UiAnim.skip(b)
			b.size = CELL
			b.position = Vector2(BAND_X + j * CELL.x, ROW_Y + i * ROW_H)
			var n: Dictionary = MU.node(b.nid)
			b.icon_tex = TreeView.icon_texture(str(n.get("icon", "")))
			b.title = Loc.t(str(n.get("name", "")))
			b.set_desc(MU.path_text(b.nid), MU.path_text(b.nid, HT.GOOD, HT.BAD, true))
			b.pressed.connect(_on_card.bind(b))
			_stage.add_child(b)
			_cards.append(b)


func _plank(text: String, pos: Vector2, fn: Callable) -> Button:
	var b: Button = DK.btn(text, "primary", WoodFont.CH, BTN_SIZE.y, BTN_SIZE.x)
	WoodFont.apply_button(b, "cream", WoodFont.CH)
	b.pressed.connect(fn)
	_stage.add_child(b)
	b.position = pos
	b.size = BTN_SIZE
	return b


func _build_top() -> void:
	if can_cancel:
		_back_btn = _plank("GERİ", Vector2(33, 27), _on_back)
		_back_btn.name = "Back"
	var t: Label = _lbl("RUH YOLU", Vector2(0, 18), FS_TITLE, HT.ACCENT, SCREEN.x)
	WoodFont.apply_label(t, "gold", FS_TITLE)
	if check:
		_lbl("Oyundan önce son kontrol", Vector2(0, 75), FS, HT.DIM, SCREEN.x)
	_face_btn = YuzButton.new()
	_face_btn.name = "Face"
	_bare(_face_btn)
	_face_btn.size = Vector2(60, 60)
	_face_btn.position = Vector2(1827, 27)
	_stage.add_child(_face_btn)
	_level_l = _lbl("", Vector2(1410, 24), FS_LEVEL, HT.ACCENT, 402.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_next_l = _lbl("", Vector2(1410, 60), FS, HT.DIM, 402.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if check:
		_face_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face_btn.focus_mode = Control.FOCUS_NONE
		return
	_face_btn.tooltip_text = tr("Karakter değiştir")
	_face_btn.pressed.connect(_toggle_picker)
	_name_l = _lbl("", Vector2(0, 75), FS, HT.DIM, SCREEN.x)


func _build_check() -> void:
	_ready_btn = _plank("HAZIRIM", Vector2((SCREEN.x - BTN_SIZE.x) * 0.5, BTN_Y), _on_ready)
	_ready_btn.name = "Ready"
	if not timed:
		return
	_time_l = _lbl("", Vector2((SCREEN.x + BTN_SIZE.x) * 0.5 + 12.0, BTN_Y - 3.0), FS_TITLE, HT.ACCENT, 84.0)
	_time_l.name = "Time"
	WoodFont.apply_label(_time_l, "gold", FS_TITLE)
	_faces = HBoxContainer.new()
	_faces.add_theme_constant_override("separation", 6)
	_faces.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faces.alignment = BoxContainer.ALIGNMENT_END
	_stage.add_child(_faces)
	_faces.position = Vector2(204, BTN_Y + 6.0)
	_faces.size = Vector2((SCREEN.x - BTN_SIZE.x) * 0.5 - 219.0, 45)


func _reload() -> void:
	_level = MU.mastery_level()
	_open_n = MU.path_open_count() if char_id > 0 else 0
	_picks = MU.path_picks().duplicate() if char_id > 0 else {}
	_face_btn.set("cid", maxi(char_id, 1))
	_face_btn.visible = char_id > 0
	_face_btn.queue_redraw()
	var next_lv: int = MU.path_next_level()
	_level_l.text = Loc.t("Ustalık %d") % _level if char_id > 0 else ""
	_next_l.text = "" if char_id <= 0 else (Loc.t("Yolun sonu") if next_lv <= 0 else Loc.t("Yeni sıraya %d") % (next_lv - _level))
	if _name_l != null:
		_name_l.text = str(Characters.get_def(char_id).get("name", ""))
	_refresh_cards()


func _refresh_cards() -> void:
	var reach: int = _reach_count()
	for b: Kart in _cards:
		b.opened = b.row < reach
		b.chosen = b.opened and str(_picks.get(b.row, "")) == b.nid
		b.visible = char_id > 0
		b.desc.modulate.a = 1.0 if b.opened else 0.5
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if b.opened else Control.CURSOR_ARROW
		b.focus_mode = Control.FOCUS_ALL if b.opened else Control.FOCUS_NONE
		b.queue_redraw()
	_base.queue_redraw()
	_flame.queue_redraw()


func _next_empty() -> int:
	for i in _open_n:
		if not _picks.has(i):
			return i
	return -1


func _reach_count() -> int:
	var next: int = _next_empty()
	return _open_n if next < 0 else next + 1


func _process(delta: float) -> void:
	_time += delta
	_tick += delta
	if _tick >= TICK:
		_tick = fmod(_tick, TICK)
		_flame.queue_redraw()
	if _time_l != null:
		var s: int = ceili(maxf(0.0, NetworkManager.soul_path_time_left))
		if s != _last_sec:
			_last_sec = s
			_time_l.text = str(s)
			_time_l.modulate = HT.BAD if s <= LOW_TIME else Color.WHITE


func _draw_base() -> void:
	var f: Font = MenuKit.font()
	if char_id <= 0:
		_base.draw_string(f, Vector2(0, 510), Loc.t("Rastgele karakter: kendi yolu kendiliğinden gelir."), HORIZONTAL_ALIGNMENT_CENTER, SCREEN.x, FS, HT.DIM)
		return
	for i in MU.PATH_ROWS.size():
		var y: float = ROW_Y + i * ROW_H
		_base.draw_rect(Rect2(BAND_X, y, CELL.x * 3.0, CELL.y), Color(HT.WIN_INSET, 0.94 if i < _reach_count() else 0.6))
		if i >= _open_n:
			_base.draw_string(f, Vector2(BAND_X + CELL.x * 3.0 + 24.0, y + 45), Loc.t("Ustalık %d") % MU.path_row_level(i), HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Color(HT.DIM, 0.75))


func _draw_flame_mark() -> void:
	var i: int = _next_empty()
	if char_id <= 0 or i < 0:
		return
	_flame.draw_set_transform(Vector2.ZERO, 0.0, Vector2(FLAME_PX, FLAME_PX))
	draw_flame(_flame, Vector2(BAND_X - 33.0, ROW_Y + i * ROW_H + 54.0) / FLAME_PX, HT.SOUL_FLAME, _time)
	_flame.draw_set_transform(Vector2.ZERO)


static func draw_flame(ci: CanvasItem, foot: Vector2, ramp: Array, t: float) -> void:
	var z: float = floorf(t / 0.085) / 11.8
	var h: float = 14.0 + sin(z * 7.1) * 1.2
	for layer_i in 4:
		var k: float = [1.0, 0.76, 0.52, 0.28][layer_i]
		var hh: int = roundi(h * (k * 0.9 + 0.1) * (0.9 if layer_i == 3 else 1.0))
		var wide: float = 4.6 * k
		for y in hh:
			var u: float = float(y) / float(hh)
			var w: float = wide * (sqrt(u / 0.28) * 0.45 + 0.55 if u < 0.28 else pow(1.0 - (u - 0.28) / 0.72, 0.8))
			var e: float = sin(z * 5.2 + u * 3.4) * u * u * 2.6 + sin(z * 9.0 + u * 6.0) * u * 0.6
			var x0: float = roundf(foot.x + e - w)
			var x1: float = roundf(foot.x + e + w)
			if x1 > x0:
				ci.draw_rect(Rect2(x0, roundf(foot.y - y - mini(layer_i, 2)), x1 - x0, 1), ramp[layer_i])


func _on_card(b: Kart) -> void:
	if b.opened:
		pick(b.row, b.nid)


func pick(i: int, id: String) -> void:
	if char_id <= 0 or str(_picks.get(i, "")) == id or not MU.set_path_pick(i, id):
		return
	EventSfx.play(get_tree(), &"crystal_collect")
	_reload()
	if not UiAnim.is_enabled():
		return
	for b: Kart in _cards:
		if b.nid == id:
			b.flash = 1.0
			b.create_tween().tween_property(b, "flash", 0.0, 0.3)


func _focus_first() -> void:
	if not is_inside_tree():
		return
	var fb: Button = _ready_btn if _ready_btn != null else _back_btn
	if _next_empty() >= 0:
		fb = _cards[_next_empty() * 3]
	if fb != null:
		fb.grab_focus()


func _on_back() -> void:
	if check:
		cancelled.emit()
		return
	closed.emit()
	queue_free()


func _on_ready() -> void:
	if timed:
		NetworkManager.set_soul_path_ready(not NetworkManager.soul_path_ready.has(_me()))
		return
	if _solo_done:
		return
	_solo_done = true
	confirmed.emit()


func _me() -> int:
	return multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0


func _refresh_ready() -> void:
	if _faces == null:
		return
	var mine: bool = NetworkManager.soul_path_ready.has(_me())
	_ready_btn.text = "BEKLENİYOR" if mine else "HAZIRIM"
	_ready_btn.modulate = Color(1, 1, 1, 0.7) if mine else Color.WHITE
	for c in _faces.get_children():
		_faces.remove_child(c)
		c.queue_free()
	var pids: Array = NetworkManager.lobby_players.keys()
	pids.sort()
	for pid in pids:
		var ok: bool = NetworkManager.soul_path_ready.has(pid)
		var box: PanelContainer = DK.box(HT.INSET, HT.GOOD if ok else HT.RIM_LO, 3.0, 3, 3)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(PortraitFace.face_icon(int(NetworkManager.lobby_players[pid].get("char_id", 1)), FACE, not ok))
		_faces.add_child(box)


func _toggle_picker() -> void:
	if is_instance_valid(_picker):
		_close_picker()
		return
	var p: PanelContainer = DK.box(HT.WIN_PANEL, HT.RIM, 12.0)
	p.name = "CharPicker"
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var g := GridContainer.new()
	g.columns = PICK_COLS
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	p.add_child(g)
	for cid: int in MU.owned_chars():
		var b := YuzButton.new()
		b.cid = cid
		b.on = cid == char_id
		b.custom_minimum_size = Vector2(60, 60)
		b.tooltip_text = str(Characters.get_def(cid).get("name", ""))
		_bare(b)
		b.pressed.connect(_pick_char.bind(cid))
		g.add_child(b)
	_stage.add_child(p)
	p.reset_size()
	p.position = Vector2(_face_btn.position.x + _face_btn.size.x - p.size.x, 99)
	_picker = p
	UISound.connect_all_buttons(p)


func _close_picker() -> void:
	if is_instance_valid(_picker):
		_picker.queue_free()
	_picker = null


func _pick_char(cid: int) -> void:
	_close_picker()
	char_id = cid
	MU.set_view_char(cid)
	_reload()


func _input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_picker):
			_close_picker()
		elif can_cancel:
			_on_back()
		return
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and is_instance_valid(_picker):
		if not _picker.get_global_rect().has_point(mb.position) and not _face_btn.get_global_rect().has_point(mb.position):
			_close_picker()
			get_viewport().set_input_as_handled()
