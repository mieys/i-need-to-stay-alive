extends Control

const Loc := preload("res://scripts/localization.gd")
const HudTheme := preload("res://scripts/hud_theme.gd")
const HudTooltip := preload("res://scripts/hud_tooltip.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const LevelUpScreen := preload("res://scripts/level_up_screen.gd")
const PixelBox := preload("res://scripts/pixel_box.gd")
const ARROW: Texture2D = preload("res://assets/ui/kit/hud_evo_arrow_temel.png")
const ARROW_FINAL: Texture2D = preload("res://assets/ui/kit/hud_evo_arrow_final.png")
const PICK_STREAM: AudioStream = preload("res://assets/audio/evrim_kart_secme.wav")
const PICK_DB := -3.3

const EAR := Vector2(60.0, 50.0)
const EAR_BW := 3
const EAR_R := 8
const EAR_SINK := 5.75
const REF_ICON_PX := 96.0
const MobileUI := preload("res://scripts/mobile_ui.gd")
const EAR_HOVER_LIGHTEN := 0.25
const ARROW_SIZE := Vector2(48.0, 33.0)
const ARROW_Y := 9.0
const LIFT := 16.0
const BOB_PX := 3.0
const BOB_HZ := 1.4
const KEY_FS := 16
const TIP_W := 516.0
const TIP_ICON := 72.0
const TIP_KEYCAP := 39.0
const TIP_KEYCAP_OUT := 9.0
const TIP_PAD := 18.0
const TIP_RADIUS := 12
const TIP_EDGE_ALPHA := 0.8
const TIP_WELL_PAD := 15.0
const TIP_WELL_RADIUS := 9
const NOTCH_ROWS := 4
const NOTCH_PX := 3.0
const POP_TIME := 0.18
const NUM_COLOR := HudTheme.PRICE

var slot_icons: Dictionary = {}
var _marks: Dictionary = {}
var _next: Dictionary = {}
var _hover_slot: String = ""
var _sig: String = ""
var _t: float = 0.0
var _tip: PanelContainer = null
var _tip_slot: String = ""
var _sfx: AudioStreamPlayer = null


func setup(icons: Dictionary) -> void:
	slot_icons = icons


func _ready() -> void:
	name = "EvoUpgrade"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for slot: String in SkillEvolutions.SLOTS:
		_marks[slot] = _make_mark(slot)
	_sfx = AudioStreamPlayer.new()
	_sfx.stream = PICK_STREAM
	_sfx.volume_db = PICK_DB
	add_child(_sfx)


func _make_mark(slot: String) -> Panel:
	var m := Panel.new()
	m.name = "Evo_" + slot
	m.custom_minimum_size = EAR
	m.size = EAR
	m.mouse_filter = Control.MOUSE_FILTER_STOP
	m.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	m.visible = false
	m.set_meta("final", false)
	_style_ear(m, false, false)
	var arrow := TextureRect.new()
	arrow.name = "Arrow"
	arrow.texture = ARROW
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	arrow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arrow.size = ARROW_SIZE
	arrow.position = Vector2(roundf((EAR.x - ARROW_SIZE.x) * 0.5), ARROW_Y)
	m.add_child(arrow)
	var key := Label.new()
	key.name = "Key"
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.add_theme_font_size_override("font_size", KEY_FS)
	key.add_theme_color_override("font_color", HudTheme.TEXT)
	key.add_theme_color_override("font_outline_color", HudTheme.OUTLINE)
	key.add_theme_constant_override("outline_size", 6)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	key.set_anchors_preset(Control.PRESET_FULL_RECT)
	key.visible = false
	m.add_child(key)
	m.mouse_entered.connect(func() -> void:
		_hover_slot = slot
		_style_ear(m, bool(m.get_meta("final")), true)
		_open_tip(slot))
	m.mouse_exited.connect(func() -> void:
		if _hover_slot == slot:
			_hover_slot = ""
		_style_ear(m, bool(m.get_meta("final")), false)
		if _tip_slot == slot:
			_close_tip())
	m.gui_input.connect(_on_mark_input.bind(slot))
	add_child(m)
	return m


func _style_ear(m: Panel, final_evo: bool, hover: bool) -> void:
	var st := StyleBoxFlat.new()
	var edge: Color = HudTheme.EVO_BAR_FINAL_EDGE if final_evo else HudTheme.EVO_BAR_BASIC_EDGE
	var fill: Color = HudTheme.EVO_BAR_FINAL_FILL if final_evo else HudTheme.EVO_BAR_BASIC_FILL
	if hover:
		edge = edge.lightened(EAR_HOVER_LIGHTEN)
		fill = fill.lightened(EAR_HOVER_LIGHTEN * 0.4)
	st.bg_color = fill
	st.border_color = edge
	st.border_width_left = EAR_BW
	st.border_width_top = EAR_BW
	st.border_width_right = EAR_BW
	st.border_width_bottom = 0
	st.corner_radius_top_left = EAR_R
	st.corner_radius_top_right = EAR_R
	st.anti_aliasing = false
	m.add_theme_stylebox_override("panel", st)


func _attach_y(icon_rect: Rect2) -> float:
	var hud: Node = get_parent()
	var dock: Control = hud.get("dock_frame") as Control if hud != null else null
	if dock != null and is_instance_valid(dock) and dock.is_visible_in_tree():
		var k: float = dock.get_global_transform().get_scale().y
		return dock.get_global_rect().position.y + (EAR_SINK - UIKit.DOCK_TRAY_GROW) * k
	return icon_rect.position.y - LIFT


func has_marks() -> bool:
	for slot: String in _marks:
		if (_marks[slot] as Control).visible:
			return true
	return false


func _player() -> Node:
	return get_tree().get_first_node_in_group("player") if is_inside_tree() else null


func _process(delta: float) -> void:
	_t += delta
	var p: Node = _player()
	_refresh_state(p)
	var ctrl: bool = p != null and p.has_method("evo_ctrl_held") and bool(p.call("evo_ctrl_held"))
	var bob: float = BOB_PX * float(roundf(sin(_t * TAU * BOB_HZ)))
	for slot: String in SkillEvolutions.SLOTS:
		var m: Panel = _marks[slot]
		var icon: Control = slot_icons.get(slot) as Control
		var want: bool = _next.has(slot) and icon != null and is_instance_valid(icon) and icon.is_visible_in_tree()
		if m.visible != want:
			m.visible = want
			if not want and _tip_slot == slot:
				_close_tip()
		if not want:
			continue
		var r: Rect2 = icon.get_global_rect()
		var s: float = r.size.x / (REF_ICON_PX if MobileUI.enabled else icon.size.x)
		m.scale = Vector2(s, s)
		m.global_position = Vector2(roundf(r.position.x + r.size.x * 0.5 - EAR.x * s * 0.5), roundf(_attach_y(r) - EAR.y * s))
		(m.get_node("Arrow") as Control).position.y = ARROW_Y + bob
		var key: Label = m.get_node("Key") as Label
		if key.visible != ctrl:
			key.visible = ctrl
		if ctrl:
			key.text = GameManager.get_action_hint_label(slot)
	if _tip != null and is_instance_valid(_tip):
		HudTooltip.place_above(_tip, _marks[_tip_slot])


func _refresh_state(p: Node) -> void:
	var sig: String = ""
	if p != null and is_instance_valid(p) and p.has_method("can_upgrade_evolution"):
		sig = "%d|%d|%d|%s" % [int(p.get("evo_points")), (p.get("skill_evolutions") as Dictionary).size(), GameManager.team_level, bool(p.get("is_dead"))]
	if sig == _sig:
		return
	_sig = sig
	_next.clear()
	if sig == "":
		return
	for slot: String in SkillEvolutions.SLOTS:
		if bool(p.call("can_upgrade_evolution", slot)):
			_next[slot] = p.call("next_evolution", slot)
			var final_evo: bool = bool((_next[slot] as Dictionary).get("final", false))
			var m: Panel = _marks[slot]
			m.set_meta("final", final_evo)
			_style_ear(m, final_evo, _hover_slot == slot)
			(m.get_node("Arrow") as TextureRect).texture = ARROW_FINAL if final_evo else ARROW
	if _tip_slot != "" and _next.has(_tip_slot):
		_open_tip(_tip_slot)


func _on_mark_input(event: InputEvent, slot: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		upgrade(slot)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or not (event as InputEventKey).ctrl_pressed:
		return
	var p: Node = _player()
	if p == null or bool(p.get("is_chat_typing")) or get_tree().paused:
		return
	for slot: String in SkillEvolutions.SLOTS:
		if event.is_action_pressed(slot):
			get_viewport().set_input_as_handled()
			upgrade(slot)
			return


func upgrade(slot: String) -> bool:
	var p: Node = _player()
	if p == null or not p.has_method("upgrade_evolution") or not bool(p.call("upgrade_evolution", slot)):
		return false
	_sfx.pitch_scale = randf_range(0.96, 1.04)
	_sfx.play()
	_pop_icon(slot_icons.get(slot) as Control)
	_close_tip()
	_sig = ""
	return true


func _pop_icon(icon: Control) -> void:
	if icon == null or not is_instance_valid(icon):
		return
	var tw: Tween = icon.create_tween()
	icon.modulate = Color(1.6, 1.35, 1.9)
	tw.tween_property(icon, "modulate", Color.WHITE, POP_TIME * 2.0).set_ease(Tween.EASE_OUT)


func _skill_title(slot: String) -> String:
	var icon: Control = slot_icons.get(slot) as Control
	if icon != null and is_instance_valid(icon) and str(icon.get("name_override")) != "":
		return str(icon.get("name_override"))
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	return tr(str(def.get(slot + "_name", "")))


static func desc_bbcode(text: String, num_col: Color = NUM_COLOR) -> String:
	var regex := RegEx.new()
	if regex.compile("%?\\d+(?:[.,]\\d+)?(?:\\s*saniye)?%?") != OK:
		return text
	var out: String = ""
	var last: int = 0
	for m in regex.search_all(text):
		out += text.substr(last, m.get_start() - last)
		out += "[color=#%s]%s[/color]" % [num_col.to_html(false), m.get_string()]
		last = m.get_end()
	return out + text.substr(last)


func _open_tip(slot: String) -> void:
	var rebuilding: bool = _tip != null and is_instance_valid(_tip)
	_close_tip()
	if not _next.has(slot):
		return
	var e: Dictionary = _next[slot]
	var final_evo: bool = bool(e.get("final", false))
	var edge: Color = HudTheme.EVO_BAR_FINAL_EDGE if final_evo else HudTheme.EVO_BAR_BASIC_EDGE
	var fill: Color = HudTheme.EVO_BAR_FINAL_FILL if final_evo else HudTheme.EVO_BAR_BASIC_FILL
	var key_txt: String = GameManager.get_action_hint_label(slot)
	_tip_slot = slot
	_tip = PanelContainer.new()
	_tip.name = "EvoTip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.custom_minimum_size = Vector2(TIP_W, 0)
	_tip.add_theme_stylebox_override("panel", _tip_box(fill, Color(edge, TIP_EDGE_ALPHA), 3, TIP_RADIUS, TIP_PAD))
	_tip.set_meta("evo_fill", fill)
	_tip.set_meta("evo_edge", Color(edge, TIP_EDGE_ALPHA))
	_tip.draw.connect(_draw_tip_notch.bind(_tip))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 12)
	_tip.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 15)
	v.add_child(head)
	var slot_box := Control.new()
	slot_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_box.custom_minimum_size = Vector2.ONE * (TIP_ICON + TIP_KEYCAP_OUT)
	head.add_child(slot_box)
	var ic := TextureRect.new()
	ic.name = "EvoTipIcon"
	ic.texture = _skill_texture(slot)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.position = Vector2.ZERO
	ic.size = Vector2.ONE * TIP_ICON
	slot_box.add_child(ic)
	var cap := LevelUpScreen.EvoKeyCap.new()
	cap.name = "EvoTipKey"
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.box = UIKit.button_style("hud", "normal", true)
	cap.key = key_txt
	cap.position = Vector2.ONE * (TIP_ICON - TIP_KEYCAP + TIP_KEYCAP_OUT)
	cap.size = Vector2.ONE * TIP_KEYCAP
	slot_box.add_child(cap)
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	head.add_child(info)
	var tier_txt: String = tr("FİNAL EVRİM") if final_evo else tr("EVRİM %d/%d") % [int(e.get("index", 1)), int(e.get("count", 1))]
	info.add_child(HudTooltip.make_label(tier_txt, UIKit.FS_BODY, HudTheme.ACCENT))
	info.add_child(HudTooltip.make_label(_skill_title(slot), 16, HudTheme.DIM))
	var pips := LevelUpScreen.EvoPips.new()
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var total: int = maxi(1, int(e.get("count", 1)))
	pips.setup(total, total - 1 if final_evo else int(e.get("index", 1)) - 1, edge)
	var pip_row := MarginContainer.new()
	pip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip_row.add_theme_constant_override("margin_top", 6)
	pip_row.add_child(pips)
	info.add_child(pip_row)
	var well := PanelContainer.new()
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_theme_stylebox_override("panel", _tip_box(HudTheme.WIN_INSET, Color(0, 0, 0, 0), 0, TIP_WELL_RADIUS, TIP_WELL_PAD))
	v.add_child(well)
	var wv := VBoxContainer.new()
	wv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wv.add_theme_constant_override("separation", 6)
	well.add_child(wv)
	var name_lbl := HudTooltip.make_label(tr(str(e.get("name", ""))), UIKit.FS_BODY, HudTheme.ACCENT)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wv.add_child(name_lbl)
	var body: RichTextLabel = HudTooltip.make_rich(UIKit.FS_BODY, HudTheme.TEXT)
	body.text = desc_bbcode(Loc.pct(tr(str(e.get("desc", "")))))
	wv.add_child(body)
	var hint: RichTextLabel = HudTooltip.make_rich(16, HudTheme.DIM)
	var pts: int = 0
	var p: Node = _player()
	if p != null:
		pts = int(p.get("evo_points"))
	var hint_txt: String = tr("Tıkla ya da Ctrl+%s ile evrilt") % key_txt
	if pts > 1:
		hint_txt += "  ·  [color=#%s]%s[/color]" % [HudTheme.ACCENT.to_html(false), tr("%d evrim hakkın var") % pts]
	hint.text = "[center]%s[/center]" % hint_txt
	v.add_child(hint)
	var layer: Node = get_parent()
	if layer == null:
		return
	layer.add_child(_tip)
	HudTooltip.place_above(_tip, _marks[slot])
	if not rebuilding:
		UiAnim.reveal(_tip, 0.0, 0.12)


func _tip_box(fill: Color, edge: Color, bw: int, r: int, pad: float) -> StyleBox:
	var s := PixelBox.new()
	s.bg_color = fill
	if edge.a > 0.0 and bw > 0:
		s.border_color = edge
		s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	return s


func _skill_texture(slot: String) -> Texture2D:
	var icon: Control = slot_icons.get(slot) as Control
	if icon != null and is_instance_valid(icon) and icon.get("custom_texture") is Texture2D:
		return icon.get("custom_texture") as Texture2D
	var path: String = str(Characters.get_def(GameManager.selected_char_id).get(slot + "_icon", ""))
	return (load(path) as Texture2D) if path != "" and ResourceLoader.exists(path) else null


static func _draw_tip_notch(tip: Control) -> void:
	if not tip.has_meta(HudTooltip.META_NOTCH):
		return
	var fill: Color = tip.get_meta("evo_fill", HudTheme.EVO_BAR_BASIC_FILL)
	var edge: Color = tip.get_meta("evo_edge", HudTheme.EVO_BAR_BASIC_EDGE)
	var cx: float = float(tip.get_meta(HudTooltip.META_NOTCH))
	var x0: float = roundf(cx - NOTCH_PX * 0.5)
	var y0: float = tip.size.y - NOTCH_PX
	for r in NOTCH_ROWS:
		var half: int = NOTCH_ROWS - 1 - r
		tip.draw_rect(Rect2(x0 - half * NOTCH_PX, y0 + r * NOTCH_PX, (2 * half + 1) * NOTCH_PX, NOTCH_PX), fill)
	for r in range(1, NOTCH_ROWS + 1):
		var o: int = NOTCH_ROWS - r
		tip.draw_rect(Rect2(x0 - o * NOTCH_PX, y0 + r * NOTCH_PX, NOTCH_PX, NOTCH_PX), edge)
		tip.draw_rect(Rect2(x0 + o * NOTCH_PX, y0 + r * NOTCH_PX, NOTCH_PX, NOTCH_PX), edge)


func _close_tip() -> void:
	if _tip != null and is_instance_valid(_tip):
		_tip.queue_free()
	_tip = null
	_tip_slot = ""


func _exit_tree() -> void:
	_close_tip()
