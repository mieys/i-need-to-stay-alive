extends PanelContainer
const Loc := preload("res://scripts/localization.gd")


const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const LockBadgeScript: GDScript = preload("res://scripts/lock_badge.gd")

signal picked(id: String)

const ICON_SIZE := 96

var _frames: Dictionary = {}
var _buttons: Dictionary = {}
var _rings: Dictionary = {}

const SELECT_RING_COLOR := Color(1.0, 0.78, 0.22)
const SELECT_RING_SHADOW := Color(0.35, 0.21, 0.06)
const UNSELECTED_MODULATE := Color(0.62, 0.6, 0.58)
const HOVER_MODULATE := Color(0.88, 0.87, 0.85)
var _hover_id: String = ""
var _name_label: Label = null
var _desc_label: Label = null
var _desc_scroll: ScrollContainer = null
const DESC_MIN_FONT_SIZE := 24
const DESC_MIN_HEIGHT := 72.0
var _fit_queued: bool = false
var _columns: int = 3
var _solo: bool = true


func setup(columns: int = 3) -> void:
	_columns = columns
	_solo = not NetworkManager.net_active(self)
	_build()
	var prev: String = GameManager.selected_spiritual
	if not SpiritualSkillsScript.is_valid(prev) or not MetaProgressScript.is_unlocked(MetaProgressScript.SPIRIT, prev):
		prev = SpiritualSkillsScript.DEFAULT_ID
	select(SpiritualSkillsScript.resolve_for_mode(prev, _solo))


func _build() -> void:
	add_theme_stylebox_override("panel", MenuKit.style("panel_tight"))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	vbox.add_child(MenuKit.make_section_header(Loc.t("Ruhani Yetenek (%s)") % GameManager.get_action_key_label("skill4")))

	var grid := GridContainer.new()
	grid.columns = _columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(grid)

	for id: String in SpiritualSkillsScript.ORDER:
		var def: Dictionary = SpiritualSkillsScript.get_def(id)
		var frame := MenuKit.make_panel("slot_normal")
		var btn := TextureButton.new()
		btn.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_SCALE
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tex_path: String = str(def.get("icon", ""))
		if ResourceLoader.exists(tex_path):
			btn.texture_normal = load(tex_path)
		var locked: bool = not MetaProgressScript.is_unlocked(MetaProgressScript.SPIRIT, id)
		btn.tooltip_text = str(def.get("name", ""))
		if locked:
			btn.tooltip_text += "
" + MetaProgressScript.lock_text(MetaProgressScript.SPIRIT, id)
		if SpiritualSkillsScript.solo_blocked(id, _solo):
			btn.tooltip_text += "\n" + tr(SpiritualSkillsScript.SOLO_LOCK_TEXT)
		btn.pressed.connect(_on_icon_pressed.bind(id))
		btn.mouse_entered.connect(_set_hover.bind(id))
		btn.mouse_exited.connect(_set_hover.bind(""))
		btn.focus_entered.connect(_set_hover.bind(id))
		btn.focus_exited.connect(_set_hover.bind(""))
		frame.add_child(btn)
		if locked or SpiritualSkillsScript.solo_blocked(id, _solo):
			LockBadgeScript.attach(frame)
		frame.add_child(_make_select_ring())
		grid.add_child(frame)
		_frames[id] = frame
		_buttons[id] = btn
		_rings[id] = frame.get_child(frame.get_child_count() - 1)

	_name_label = MenuKit.make_label("", MenuKit.FS_BODY, MenuKit.C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_name_label)

	var desc_box := MenuKit.make_panel("inset")
	desc_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(desc_box)
	_desc_scroll = ScrollContainer.new()
	_desc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_desc_scroll.custom_minimum_size = Vector2(0, DESC_MIN_HEIGHT)
	desc_box.add_child(_desc_scroll)
	_desc_label = MenuKit.make_label("", MenuKit.FS_BODY, MenuKit.C_TEXT_DIM)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desc_label.size_flags_vertical = Control.SIZE_FILL
	_desc_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_desc_scroll.add_child(_desc_label)
	_desc_scroll.resized.connect(_queue_fit_desc)


func _on_icon_pressed(id: String) -> void:
	if not MetaProgressScript.is_unlocked(MetaProgressScript.SPIRIT, id) or SpiritualSkillsScript.solo_blocked(id, _solo):
		return
	SpiritualSkillsScript.forget_parked()
	select(id)
	picked.emit(id)


func _set_hover(id: String) -> void:
	_hover_id = id
	_refresh_frames()


func _make_select_ring() -> Panel:
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", _ring_style(9.0, 2, SELECT_RING_SHADOW))
	for layer: Array in [[7.0, 5, SELECT_RING_COLOR], [2.0, 2, SELECT_RING_SHADOW]]:
		var p := Panel.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", _ring_style(float(layer[0]), int(layer[1]), layer[2]))
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		ring.add_child(p)
	ring.visible = false
	return ring


static func _ring_style(expand: float, width: int, col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_border_width_all(width)
	sb.border_color = col
	sb.set_expand_margin_all(expand)
	sb.anti_aliasing = false
	return sb


func _refresh_frames() -> void:
	for k: String in _frames.keys():
		var selected: bool = k == GameManager.selected_spiritual
		var kind: String = "slot_selected" if selected else ("slot_hover" if k == _hover_id else "slot_normal")
		(_frames[k] as PanelContainer).add_theme_stylebox_override("panel", MenuKit.style(kind))
		if _rings.has(k):
			(_rings[k] as Control).visible = selected
		if _buttons.has(k):
			(_buttons[k] as CanvasItem).modulate = Color.WHITE if selected else (HOVER_MODULATE if k == _hover_id else UNSELECTED_MODULATE)


func select(id: String) -> void:
	if not SpiritualSkillsScript.is_valid(id):
		return
	GameManager.selected_spiritual = id
	_refresh_frames()
	var def: Dictionary = SpiritualSkillsScript.get_def(id)
	if _name_label:
		_name_label.text = "%s%s" % [str(def.get("name", "")), "" if bool(def.get("active", false)) else " (Pasif)"]
	if _desc_label:
		_desc_label.text = str(def.get("desc", ""))
		if _desc_scroll:
			_desc_scroll.scroll_vertical = 0
		_queue_fit_desc()


func _queue_fit_desc() -> void:
	if _fit_queued:
		return
	_fit_queued = true
	_fit_desc.call_deferred()


func _fit_desc() -> void:
	_fit_queued = false
	if not is_instance_valid(_desc_label) or not is_instance_valid(_desc_scroll) or _desc_scroll.size.y <= 0.0:
		return
	var room: float = _desc_scroll.size.y
	for fs: int in [MenuKit.FS_BODY, DESC_MIN_FONT_SIZE]:
		_desc_label.add_theme_font_size_override("font_size", fs)
		if _desc_text_height() <= room:
			return


func _desc_text_height() -> float:
	var font: Font = _desc_label.get_theme_font("font")
	var fs: int = _desc_label.get_theme_font_size("font_size")
	var width: float = maxf(_desc_scroll.size.x - 4.0, 1.0)
	var h: float = font.get_multiline_string_size(_desc_label.text, HORIZONTAL_ALIGNMENT_LEFT, width, fs,
		-1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	return h + float(_desc_label.get_theme_constant("line_spacing")) * 2.0
