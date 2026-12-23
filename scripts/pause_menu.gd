extends CanvasLayer
const Loc := preload("res://scripts/localization.gd")


const FM := preload("res://scripts/fire_menu_kit.gd")
const DK := preload("res://scripts/menu_dark_kit.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const SettingsScreenScript := preload("res://scripts/settings_screen.gd")
const TierDisplayScript := preload("res://scripts/tier_display.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const LobbyUI := preload("res://scripts/menu_lobby_ui.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const PK := preload("res://scripts/phone_menu_kit.gd")
const OverheadBarScript := preload("res://scripts/overhead_bar.gd")

const PH_ITEM_W := 900.0
const PH_ITEM_H := 148.0
const PH_ITEMS_TOP := 280.0
const PH_PANEL_W := 864.0
const PH_SUB_TOP := 92.0


class PhTeam extends Control:
	const ROW := 108.0
	const FACE := 96.0
	const BAR_K := 3.0
	const HP_COL := Color(0.30, 0.82, 0.24)
	const HP_BG := Color(0.12, 0.04, 0.04)
	const SH_COL := Color(0.35, 0.72, 1.0)
	const SH_BG := Color(0.04, 0.08, 0.14)
	var _faces: Dictionary = {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		if is_visible_in_tree() and Engine.get_process_frames() % 10 == 0:
			queue_redraw()

	func members() -> Array:
		var out: Array = []
		var me: Node = get_tree().get_first_node_in_group("player")
		if me:
			out.append([me, "Sen", GameManager.selected_char_id])
		for a: Node in get_tree().get_nodes_in_group("remote_allies"):
			if is_instance_valid(a) and int(a.get("peer_id")) > 0:
				out.append([a, str(a.get("player_name")), int(a.get("char_id"))])
		return out

	func _face(cid: int) -> Texture2D:
		if not _faces.has(cid):
			var path: String = str(Characters.get_def(cid).get("portrait", ""))
			_faces[cid] = load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null
		return _faces[cid]

	func _draw() -> void:
		var f: Font = DK.font()
		var y: float = 0.0
		var bx: float = 388.0
		var bw: float = floorf((size.x - bx) / BAR_K)
		for m: Array in members():
			if y + FACE > size.y + 1.0:
				break
			var n: Node = m[0]
			var down: bool = n.get("is_dead") == true or n.get("is_downed") == true
			var r := Rect2(0, y, FACE, FACE)
			draw_rect(r, DK.C_BAD if down else DK.C_LINE_HI)
			draw_rect(r.grow(-3.0), DK.C_INSET)
			var tex: Texture2D = _face(int(m[2]))
			if tex:
				draw_texture_rect_region(tex, Rect2(r.position + Vector2(12, 12), Vector2(72, 72)), Rect2(12, 3, 24, 24),
						Color(0.45, 0.45, 0.5) if down else Color.WHITE)
			draw_string(f, Vector2(FACE + 20.0, y + 46.0), str(m[1]), HORIZONTAL_ALIGNMENT_LEFT, bx - FACE - 32.0, 48,
					DK.C_DIM if down else DK.C_TEXT)
			var mhp: float = maxf(1.0, float(n.get("max_health")))
			var hp: float = 0.0 if down else clampf(float(n.get("health")) / mhp, 0.0, 1.0)
			draw_set_transform(Vector2(bx, y + 30.0), 0.0, Vector2.ONE * BAR_K)
			var hr := Rect2(0, 0, bw, 8)
			OverheadBarScript.draw_pixel_bar(self, hr, hp, HP_COL, HP_BG)
			for off: float in OverheadBarScript._segment_line_offsets(hr.size.x, OverheadBarScript._segment_line_count(mhp)):
				draw_rect(Rect2(off, 0, 1.0, 8.0), Color(0, 0, 0, 0.7))
			var msh: float = float(n.get("item_shield_max")) if n.get("item_shield_max") != null else 0.0
			if msh > 0.0:
				var sh: float = 0.0 if down else clampf(float(n.get("item_shield_hp")) / msh, 0.0, 1.0)
				OverheadBarScript.draw_pixel_bar(self, Rect2(0, 10, bw, 6), sh, SH_COL, SH_BG)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			y += ROW

var _root: Control = null
var _main_view: Control = null
var _items: Array[Button] = []
var _resume_btn: Button = null
var _settings_btn: Button = null
var _restart_btn: Button = null
var _menu_btn: Button = null
var _surrender_btn: Button = null
var _surrender_confirm: bool = false
var _menu_confirm: bool = false
var _restart_confirm: bool = false
var _surrender_refresh_t: float = 0.0
var _settings: Control = null
const G_FLAG := ["##......", "######..", "########", "########", "######..", "#.......", "#.......", "#.......", "#......."]


func _ready() -> void:
	add_to_group(&"gamepad_modal")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 91
	var mp: bool = NetworkManager.net_active(self)
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = DK.theme()
	add_child(_root)
	FM.use_phone_palette(MobileUIScript.enabled)
	if MobileUIScript.enabled:
		_build_phone(mp)
	else:
		_build_desktop(mp)
	UISound.connect_all_buttons(self)

	_resume_btn.pressed.connect(_on_resume)
	_restart_btn.pressed.connect(_on_restart)
	_menu_btn.pressed.connect(_on_menu)
	_settings_btn.pressed.connect(_on_settings_pressed)
	_surrender_btn.pressed.connect(_on_surrender)
	_surrender_btn.focus_exited.connect(func() -> void:
		if _surrender_confirm:
			_surrender_confirm = false
			_refresh_surrender_item())
	_menu_btn.focus_exited.connect(_reset_menu_confirm)
	_restart_btn.focus_exited.connect(_reset_restart_confirm)
	_surrender_btn.visible = not GameManager.is_game_over
	NetworkManager.surrender_vote_changed.connect(_refresh_surrender_item)
	NetworkManager.surrender_vote_ended.connect(func(_p: bool, _y: int, _t: int) -> void: _refresh_surrender_item())
	_refresh_surrender_item()
	if mp and not NetworkManager.is_host:
		_restart_btn.visible = false
	if mp and NetworkManager.is_host:
		NetworkManager.restart_vote_result.connect(func(_approved: bool, _rejecter: String):
			if is_instance_valid(self) and is_instance_valid(_restart_btn):
				_restart_btn.disabled = false
				_set_item_texts(_restart_btn, "YENİDEN BAŞLA", _restart_sub())
				_set_item_selected(_restart_btn, _restart_btn.has_focus())
		)
	UiAnim.cascade(_items[0].get_parent(), 0.04)
	_resume_btn.grab_focus.call_deferred()


func _build_desktop(mp: bool) -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.10, 0.06, 0.03, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	_root.add_child(FM.left_shade())

	_main_view = Control.new()
	_main_view.name = "MainView"
	_main_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_main_view)
	var sub := DK.v(0)
	sub.add_child(_run_line())
	if mp:
		sub.add_child(FM.lbl("Oyun sürüyor - karakterin bekliyor", DK.FS_LABEL, FM.C_RED))
	var logo := FM.title_block("MENÜ" if mp else "DURAKLATILDI", sub)
	_main_view.add_child(logo)
	logo.position = FM.TITLE_POS

	var v := DK.v(0)
	v.name = "MenuPanel"
	var portrait: Texture2D = LobbyUI.face_texture(str(Characters.get_def(GameManager.selected_char_id).get("portrait", "")))
	_resume_btn = FM.item("DEVAM ET", "Kaldığın yerden sürdür",
			FM.tex_icon(portrait) if portrait else null)
	_resume_btn.name = "ResumeButton"
	_settings_btn = FM.item("AYARLAR", "Ses, ekran, grafik, tuşlar", FM.tex_icon(load("res://assets/items/tornavida.png")))
	_settings_btn.name = "SettingsButton"
	_restart_btn = FM.item("YENİDEN BAŞLA", _restart_sub(), FM.tex_icon(load("res://assets/items/zaman_kiran.png")))
	_restart_btn.name = "RestartButton"
	_menu_btn = FM.item("ANA MENÜ", _menu_sub(), FM.tex_icon(load("res://assets/items/ruzgar_yuruyen_cizmeleri.png")), true)
	_menu_btn.name = "MenuButton"
	_surrender_btn = FM.item("TESLİM OL", _surrender_texts()[1], FM.tex_icon(load("res://assets/items/urkek_yurek.png")), true)
	_surrender_btn.name = "SurrenderButton"
	for b: Button in [_resume_btn, _settings_btn, _restart_btn, _surrender_btn, _menu_btn]:
		v.add_child(b)
		_items.append(b)
	_main_view.add_child(v)
	v.position = FM.COL_POS
	v.custom_minimum_size.x = FM.COL_W
	var pad: bool = GameManager.pad_hints_active()
	var hint := FM.hint([[GameManager.get_action_hint_label("pause_game") if pad else "ESC", "devam et"],
			["%s/%s" % [GameManager.get_action_hint_label("move_up"), GameManager.get_action_hint_label("move_down")], "seç"],
			[GameManager.get_action_hint_label("ui_accept") if pad else "Enter", tr("onayla")]])
	hint.name = "KeyHint"
	_main_view.add_child(hint)
	hint.position = Vector2(64, 1000)


func _build_phone(mp: bool) -> void:
	_main_view = Control.new()
	_main_view.name = "MainView"
	_main_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_main_view)
	_main_view.add_child(PK.dim(0.5))
	var shade := FM.StepShade.new()
	shade.name = "PhoneShade"
	shade.col = Color(PK.DIMBG, 0.92)
	shade.x0 = 600.0
	shade.step_w = 70.0
	shade.steps = 10
	_main_view.add_child(shade)
	var title := PK.lbl("MENÜ" if mp else "DURAKLATILDI", PK.FS_HERO, DK.C_ACCENT)
	title.name = "Title"
	title.position = Vector2(PK.SIDE, 40)
	title.size = Vector2(1100, 112)
	_main_view.add_child(title)
	if mp:
		var sub := PK.lbl("Oyun sürüyor - karakterin bekliyor", PK.FS_SMALL, DK.C_BAD)
		sub.name = "MpNote"
		sub.position = Vector2(PK.SIDE, 152)
		sub.size = Vector2(1100, 56)
		_main_view.add_child(sub)
	var v := DK.v(8)
	v.name = "MenuPanel"
	v.position = Vector2(PK.SIDE, PH_ITEMS_TOP)
	_resume_btn = _ph_item("DEVAM ET", PK.G_PLAY, false)
	_resume_btn.name = "ResumeButton"
	_settings_btn = _ph_item("AYARLAR", PK.G_GEAR, false)
	_settings_btn.name = "SettingsButton"
	_restart_btn = _ph_item("YENİDEN BAŞLA", PK.G_REROLL, false)
	_restart_btn.name = "RestartButton"
	_menu_btn = _ph_item("ANA MENÜ", PK.G_HOME, true)
	_menu_btn.name = "MenuButton"
	_surrender_btn = _ph_item("TESLİM OL", G_FLAG, true)
	_surrender_btn.name = "SurrenderButton"
	for b: Button in [_resume_btn, _settings_btn, _restart_btn, _surrender_btn, _menu_btn]:
		v.add_child(b)
		_items.append(b)
	_main_view.add_child(v)
	_main_view.add_child(_ph_run_panel())
	PK.fit(_main_view)


func _ph_item(title: String, pat: Array, danger: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(PH_ITEM_W, PH_ITEM_H)
	b.flat = true
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var sel := Panel.new()
	sel.name = "Sel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(DK.C_ACCENT, 0.16)
	sb.border_width_left = 8
	sb.border_color = DK.C_ACCENT
	sel.add_theme_stylebox_override("panel", sb)
	sel.set_anchors_preset(Control.PRESET_FULL_RECT)
	sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel.visible = false
	b.add_child(sel)
	var g := PK.glyph(pat, DK.C_TEXT, 8)
	g.position = (Vector2(96.0, PH_ITEM_H * 0.5) - g.custom_minimum_size * 0.5).floor()
	g.size = g.custom_minimum_size
	b.add_child(g)
	var l := PK.lbl(title, PK.FS_TITLE, DK.C_BAD if danger else DK.C_TEXT)
	l.position = Vector2(184, 0)
	l.size = Vector2(PH_ITEM_W - 200.0, PH_ITEM_H)
	b.add_child(l)
	var s := PK.lbl("", PK.FS_SMALL, DK.C_DIM)
	s.position = Vector2(184, PH_SUB_TOP)
	s.visible = false
	b.add_child(s)
	b.set_meta("ph_item", {"sel": sel, "glyph": g, "label": l, "sub": s, "danger": danger})
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	b.focus_entered.connect(func() -> void: _set_item_selected(b, true))
	b.focus_exited.connect(func() -> void: _set_item_selected(b, false))
	return b


func _ph_run_panel() -> PanelContainer:
	var p := PK.panel(0.92, 32.0)
	p.name = "RunPanel"
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.offset_left = -(PK.SIDE + PH_PANEL_W)
	p.offset_right = -PK.SIDE
	p.offset_top = 64.0
	p.offset_bottom = 64.0 + 952.0
	var v := DK.v(0)
	v.add_child(PK.lbl("KOŞU", PK.FS_BODY, DK.C_DIM))
	var t: int = int(GameManager.run_elapsed())
	var rows: Array = [["Süre", "%d:%02d" % [t / 60, t % 60]],
			["Kademe", str(GameManager.castle_wave)] if MapProfilesScript.castle_mode() else ["Kademe", TierDisplayScript.to_roman(maxi(GameManager.run_max_tier, 1))],
			["Zorluk", preload("res://scripts/difficulty.gd").title(GameManager.difficulty)],
			["Seviye", str(GameManager.team_level)], ["Öldürme", _thousands(GameManager.run_kills)],
			["Altın", _thousands(int(GameManager.gold))]]
	for r: Array in rows:
		var h := DK.h(0)
		h.custom_minimum_size.y = 72
		h.add_child(PK.lbl(str(r[0]), PK.FS_BODY, DK.C_DIM))
		var val := PK.lbl(str(r[1]), PK.FS_BODY, DK.C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		val.name = "Stat" + str(r[0])
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(val)
		v.add_child(h)
	v.add_child(DK.sp(0, 20))
	v.add_child(PK.lbl("TAKIM", PK.FS_BODY, DK.C_DIM))
	v.add_child(DK.sp(0, 8))
	var team := PhTeam.new()
	team.name = "Team"
	team.custom_minimum_size = Vector2(0, 432)
	v.add_child(team)
	p.add_child(v)
	return p


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _set_item_selected(b: Button, on: bool) -> void:
	if b.has_meta("ph_item"):
		var it: Dictionary = b.get_meta("ph_item")
		(it["sel"] as Control).visible = on
		var c: Color = DK.C_ACCENT if on else (DK.C_DIM if b.disabled else (DK.C_BAD if bool(it["danger"]) else DK.C_TEXT))
		(it["glyph"] as PK.PGlyph).set_color(c)
		(it["label"] as Label).add_theme_color_override("font_color", c)
		return
	FM.set_selected(b, on)


func _set_item_texts(b: Button, title: String, sub: String) -> void:
	if b.has_meta("ph_item"):
		((b.get_meta("ph_item") as Dictionary)["label"] as Label).text = title
		return
	FM.set_texts(b, title, sub)


func _restart_sub() -> String:
	return "Herkesin onayıyla baştan" if NetworkManager.net_active(self) else "Aynı karakterle baştan"


func _menu_sub() -> String:
	if not NetworkManager.net_active(self):
		return "Koşu burada biter"
	return "Oda kapanır, herkes çıkar" if NetworkManager.is_host else "Odadan ayrılırsın"


func _menu_confirm_sub() -> String:
	if NetworkManager.net_active(self):
		if not NetworkManager.is_host:
			return "Tekrar bas: odadan ayrılırsın"
		if NetworkManager.lobby_players.size() > 1:
			return "Tekrar bas: oda herkes için kapanır"
	return "Tekrar bas: koşu kaybolur"


func _show_confirm(b: Button, sub: String) -> void:
	_set_item_texts(b, "EMİN MİSİN?", sub)
	_set_phone_sub(b, sub)


func _reset_menu_confirm() -> void:
	if not _menu_confirm:
		return
	_menu_confirm = false
	_set_item_texts(_menu_btn, "ANA MENÜ", _menu_sub())
	_set_phone_sub(_menu_btn, "")


func _reset_restart_confirm() -> void:
	if not _restart_confirm:
		return
	_restart_confirm = false
	_set_item_texts(_restart_btn, "YENİDEN BAŞLA", _restart_sub())
	_set_phone_sub(_restart_btn, "")


func _set_phone_sub(b: Button, sub: String) -> void:
	if not b.has_meta("ph_item"):
		return
	var it: Dictionary = b.get_meta("ph_item")
	var s: Label = it["sub"]
	s.text = sub
	s.visible = sub != ""
	s.size = Vector2(PH_ITEM_W - 200.0, PH_ITEM_H - PH_SUB_TOP)
	(it["label"] as Label).size.y = PH_ITEM_H if sub == "" else PH_SUB_TOP


func _surrender_texts() -> Array:
	if _surrender_confirm:
		return ["EMİN MİSİN?", "Tekrar bas: koşu burada biter", true]
	if not NetworkManager.net_active(self):
		return ["TESLİM OL", "Koşu burada biter", true]
	if NetworkManager.surrender_vote_active:
		if NetworkManager.my_surrender_vote() < 0:
			return ["EVET OYU VER", "Teslim oylaması sürüyor", true]
		return ["TESLİM OL", "Oy verdin, sonuç bekleniyor", false]
	var why: String = NetworkManager.surrender_block_reason()
	if why != "":
		return ["TESLİM OL", why, false]
	return ["TESLİM OL", "Herkes evet derse koşu biter", true]


func _refresh_surrender_item() -> void:
	if not is_instance_valid(_surrender_btn) or not _surrender_btn.visible:
		return
	var t: Array = _surrender_texts()
	var key: String = "%s|%s|%s" % t
	if key == str(_surrender_btn.get_meta("surrender_key", "")):
		return
	_surrender_btn.set_meta("surrender_key", key)
	var can: bool = bool(t[2])
	_surrender_btn.disabled = not can
	if not can and _surrender_btn.has_focus():
		_resume_btn.grab_focus()
	_set_item_texts(_surrender_btn, str(t[0]), str(t[1]))
	_set_item_selected(_surrender_btn, _surrender_btn.has_focus())


func _on_surrender() -> void:
	if GameManager.is_game_over or _surrender_btn.disabled:
		return
	var solo: bool = not NetworkManager.net_active(self) or NetworkManager.lobby_players.size() <= 1
	if solo and not _surrender_confirm:
		_surrender_confirm = true
		_refresh_surrender_item()
		return
	_surrender_confirm = false
	NetworkManager.request_surrender_vote()
	if is_instance_valid(self) and not is_queued_for_deletion() and NetworkManager.net_active(self) and not GameManager.is_game_over:
		_on_resume()


func _run_line() -> HBoxContainer:
	var h := DK.h(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: int = int(GameManager.run_elapsed())
	var parts: Array[String] = [Loc.t("KADEME %d") % GameManager.castle_wave if MapProfilesScript.castle_mode() else "KADEME " + TierDisplayScript.to_roman(maxi(GameManager.run_max_tier, 1)),
			"%d:%02d" % [t / 60, t % 60], Loc.t("SEVİYE %d") % GameManager.team_level]
	for i in parts.size():
		if i > 0:
			h.add_child(DK.glyph(FM.G_DIAMOND, FM.C_GOLD_DIM, 2))
		h.add_child(FM.lbl(parts[i], DK.FS_BODY, FM.C_TAG))
	return h


func _unlock_local_input() -> void:
	get_tree().paused = false
	if NetworkManager.net_active(self):
		var local_player: Node = get_tree().get_first_node_in_group("player")
		if local_player and local_player.has_method("set_menu_input_locked"):
			local_player.call("set_menu_input_locked", false)


func _on_resume() -> void:
	_unlock_local_input()
	queue_free()


func _process(delta: float) -> void:
	_surrender_refresh_t -= delta
	if _surrender_refresh_t <= 0.0:
		_surrender_refresh_t = 0.5
		_refresh_surrender_item()
	if not get_tree().paused:
		return
	if NetworkManager.net_active(self) and NetworkManager.restart_vote_pending:
		return
	if is_instance_valid(_settings) or GameManager.was_ui_cancel_consumed():
		return
	if Input.is_action_just_pressed("ui_cancel"):
		_on_resume()


func _input(event: InputEvent) -> void:
	if is_instance_valid(_settings) or not _main_view.visible:
		return
	var d := 0
	if InputMap.has_action("move_up") and event.is_action_pressed("move_up", true) and not event is InputEventJoypadMotion:
		d = -1
	elif InputMap.has_action("move_down") and event.is_action_pressed("move_down", true) and not event is InputEventJoypadMotion:
		d = 1
	if d == 0:
		return
	var vis: Array[Button] = []
	for b in _items:
		if b.visible and not b.disabled:
			vis.append(b)
	if vis.is_empty():
		return
	var cur: int = -1
	for i in vis.size():
		if vis[i].has_focus():
			cur = i
	vis[clampi(cur + d, 0, vis.size() - 1) if cur >= 0 else 0].grab_focus()
	get_viewport().set_input_as_handled()


func _on_restart() -> void:
	if NetworkManager.net_active(self):
		if not NetworkManager.is_host or NetworkManager.restart_vote_pending:
			return
		NetworkManager.request_restart_vote()
		get_tree().paused = true
		_restart_btn.disabled = true
		_set_item_texts(_restart_btn, "ONAY BEKLENİYOR", "Diğer oyuncuların cevabı bekleniyor")
		_set_item_selected(_restart_btn, false)
		_resume_btn.grab_focus()
		return
	if not GameManager.is_game_over and not _restart_confirm:
		_restart_confirm = true
		_show_confirm(_restart_btn, "Tekrar bas: koşu baştan başlar")
		return
	_unlock_local_input()
	GameManager.reset()
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")


func _on_menu() -> void:
	if not GameManager.is_game_over and not _menu_confirm:
		_menu_confirm = true
		_show_confirm(_menu_btn, _menu_confirm_sub())
		return
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("_on_death_overlay_menu_pressed"):
		_unlock_local_input()
		scene.call("_on_death_overlay_menu_pressed")
		return
	if scene != null and scene.has_method("mark_leaving_to_menu"):
		scene.call("mark_leaving_to_menu")
	_unlock_local_input()
	await NetworkManager.flush_balance_before_leave()
	if NetworkManager.net_active(self):
		if NetworkManager.is_host:
			NetworkManager.close_room()
		else:
			NetworkManager.disconnect_from_room(false)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_settings_pressed() -> void:
	if is_instance_valid(_settings):
		return
	_main_view.visible = false
	_settings = SettingsScreenScript.new("Duraklatma menüsüne dön", 0.8)
	_settings.closed.connect(_on_settings_closed)
	_root.add_child(_settings)


func _on_settings_closed() -> void:
	_settings = null
	_main_view.visible = true
	_settings_btn.grab_focus.call_deferred()


func get_settings_screen() -> Control:
	return _settings if is_instance_valid(_settings) else null
