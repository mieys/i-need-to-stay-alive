extends Control


signal closed

const HT := preload("res://scripts/hud_theme.gd")
const FM := preload("res://scripts/fire_menu_kit.gd")
const DK := preload("res://scripts/menu_dark_kit.gd")
const PK := preload("res://scripts/phone_menu_kit.gd")
const WoodFont := preload("res://scripts/wood_font.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const CreditsData := preload("res://scripts/credits_data.gd")

const COL_X := 660.0
const COL_Y := 72.0
const COL_W := 1200.0
const NAME_W := 420.0
const NAME_GAP := 36
const LIST_H := 936.0
const CONTACT_W := 480.0
const SCROLL_SPEED := 900.0
const STICK_DEAD := 0.35
const PH_CONTACT_W := 760.0
const PH_GAP := 72.0
const T_MAIL := preload("res://assets/ui/credits/mektup.png")
const T_BACK := preload("res://assets/ui/credits/ev.png")
const SECTION_ICONS := {
	"yapim": preload("res://assets/ui/credits/yapim.png"),
	"muzik": preload("res://assets/ui/credits/muzik.png"),
	"gorsel": preload("res://assets/ui/credits/gorsel.png"),
	"ses": preload("res://assets/ui/credits/ses.png"),
	"yazi": preload("res://assets/ui/credits/yazi.png"),
	"teknoloji": preload("res://assets/ui/credits/teknoloji.png"),
}

const TITLE := "EMEĞİ GEÇENLER"
const THANKS := "Bu oyunda emeği olan herkese teşekkürler."
const EDITED := "Bazı dosyalar oyuna uysun diye kesildi, yeniden boyandı ya da düzenlendi."
const ASK_TITLE := "Unuttuğumuz biri mi var?"
const ASK := "Emeğini kullandığımız ama adını yazmayı atladığımız biri varsa bize yaz, hemen ekleyelim."
const COPY := "ADRESİ KOPYALA"
const COPIED := "KOPYALANDI"
const SECTION_TITLES := {
	"yapim": "OYUNU YAPANLAR",
	"muzik": "MÜZİK",
	"gorsel": "GÖRSELLER",
	"ses": "SES EFEKTLERİ",
	"yazi": "YAZI TİPLERİ",
	"teknoloji": "TEKNOLOJİ",
}
const WHO := {
	"assetciler": "Ve tüm asset üreticileri",
}
const WHAT := {
	"gelistirici": "Oyun geliştiricisi",
	"yardimci": "Yardımcı geliştirici",
	"assetciler": "Çizimleri, müzikleri ve sesleriyle bu oyunu mümkün kıldılar. Adları aşağıda.",
	"genel": "Haritalar, evler, yaratıklar, eşya ve yetenek simgeleri",
	"karakter": "Karakter çizimleri",
	"simge": "Arayüz simgeleri",
	"ordu": "Morgana'nın iskelet ordusu",
	"evcil": "Evcil hayvanlar",
	"boss": "Boss ve yaratık çizimleri",
	"kopek": "Matthew'in köpeği",
	"patlama": "Patlama efektleri",
	"efekt": "Yetenek ve silah efektleri",
	"ates": "Alev efekti",
	"durum": "Durum simgeleri",
	"can": "Can barları",
	"ahsap": "Ahşap arayüz parçaları",
	"bebek": "Evdeki bebek",
	"harita": "Harita aktarıcısı",
}

var _phone := false
var _scroll: ScrollContainer = null
var _col: VBoxContainer = null
var _copy_btn: Button = null
var _scroll_pos: float = 0.0


func _ready() -> void:
	name = "CreditsScreen"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = DK.theme()
	_phone = MobileUIScript.enabled
	if _phone:
		_build_phone()
	else:
		_build_desktop()


func _build_desktop() -> void:
	add_child(PK.dim(0.55))
	var band := FM.StepShade.new()
	band.col = Color(HT.DEEP, 0.8)
	add_child(band)
	var logo := FM.title_block(TITLE, null)
	logo.get_child(-1).free()
	if WoodFont.CHARS.contains(tr(TITLE).left(1)) and WoodFont.CHARS.contains(tr(TITLE).right(1)):
		WoodFont.apply_label(logo.get_node("Title"), "gold")
	add_child(logo)
	logo.position = FM.TITLE_POS
	var left := DK.v(16)
	left.name = "Contact"
	left.position = Vector2(FM.TITLE_POS.x, 196)
	_fill_contact(left, CONTACT_W, DK.FS_BODY, DK.FS_BODY)
	_copy_btn = DK.btn(COPY, "primary", DK.FS_BODY, 60.0, CONTACT_W)
	left.add_child(_copy_btn)
	add_child(left)
	var back := FM.item("GERİ", "Ana menüye dön", _icon(T_BACK), false, false)
	back.name = "BackButton"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(close)
	back.mouse_entered.connect(func() -> void: FM.set_selected(back, true))
	back.mouse_exited.connect(func() -> void: FM.set_selected(back, false))
	add_child(back)
	back.position = Vector2(FM.COL_POS.x, 820)
	back.size = back.custom_minimum_size
	var hint := FM.hint([["W/S", "kaydır"], ["ENTER", "adresi kopyala"], ["ESC", "geri"]])
	add_child(hint)
	hint.position = Vector2(64, 984)
	var parts: Array = PK.scroll_list(0)
	_scroll = parts[0]
	_col = parts[1]
	add_child(_scroll)
	_scroll.position = Vector2(COL_X, COL_Y)
	_scroll.size = Vector2(COL_W + 24.0, LIST_H)
	_col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_fill_list(COL_W, DK.FS_BODY, DK.FS_BODY)
	_wire_copy()


func _build_phone() -> void:
	var root := Control.new()
	root.name = "PhoneCredits"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	PK.fit(root)
	root.add_child(PK.dim(0.8))
	PK.header(root, TITLE, "", close)
	var parts: Array = PK.scroll_list(0)
	_scroll = parts[0]
	_col = parts[1]
	root.add_child(_scroll)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_left = PK.SIDE
	_scroll.offset_top = PK.TOP + PK.BACK + 24.0
	_scroll.offset_right = -(PK.SIDE + PH_CONTACT_W + PH_GAP)
	_scroll.offset_bottom = -PK.BOTTOM
	_fill_list(PK.DESIGN_W - 2.0 * PK.SIDE - PH_CONTACT_W - PH_GAP - 24.0, PK.FS_BODY, PK.FS_SMALL)
	var panel := PK.panel(0.92, 32.0)
	panel.name = "Contact"
	root.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -(PK.SIDE + PH_CONTACT_W)
	panel.offset_right = -PK.SIDE
	panel.offset_top = PK.TOP + PK.BACK + 24.0
	var v := DK.v(20)
	_fill_contact(v, PH_CONTACT_W - 64.0, PK.FS_BODY, PK.FS_SMALL)
	_copy_btn = PK.button(COPY, "primary", PK.FS_BODY, [], PH_CONTACT_W - 64.0, 112.0)
	v.add_child(_copy_btn)
	panel.add_child(v)
	_wire_copy()


func _wire_copy() -> void:
	_copy_btn.name = "CopyMail"
	_copy_btn.focus_mode = Control.FOCUS_NONE
	_copy_btn.pressed.connect(_on_copy)


func _fill_contact(v: VBoxContainer, w: float, head_fs: int, text_fs: int) -> void:
	v.add_child(DK.wrap(THANKS, text_fs, HT.TEXT, w))
	v.add_child(DK.wrap(EDITED, text_fs, HT.DIM, w))
	v.add_child(DK.sp(0, 12))
	v.add_child(DK.wrap(ASK_TITLE, head_fs, HT.ACCENT, w))
	v.add_child(DK.wrap(ASK, text_fs, HT.TEXT, w))
	var mail := DK.h(16)
	mail.add_child(_icon(T_MAIL))
	var l := _raw(CreditsData.CONTACT_MAIL, DK.FS_BODY, HT.ACCENT, 0.0)
	l.name = "Mail"
	mail.add_child(l)
	v.add_child(mail)


func _raw(t: String, fs: int, c: Color, w: float) -> Label:
	var l := DK.wrap(t, fs, c, w) if w > 0.0 else DK.lbl(t, fs, c)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _fill_list(w: float, name_fs: int, text_fs: int) -> void:
	_col.name = "Rows"
	_col.custom_minimum_size.x = w
	for sec: Dictionary in CreditsData.SECTIONS:
		if _col.get_child_count() > 0:
			_col.add_child(DK.sp(0, 30))
		_col.add_child(_section(str(sec["id"]), name_fs))
		if sec["id"] == "yapim":
			_col.add_child(_makers(sec["rows"], w, text_fs))
			continue
		for row: Dictionary in sec["rows"]:
			_col.add_child(_row(row, w, name_fs, text_fs) if _phone else _wide_row(row, w, name_fs))
	_col.add_child(DK.sp(0, 30))
	_col.add_child(_raw(CreditsData.ENGINE, name_fs, HT.ACCENT_SOFT, w))
	_col.add_child(_raw(_license_text(), text_fs, HT.DIM, w))
	_col.add_child(DK.sp(0, 48))


func _license_text() -> String:
	var out := PackedStringArray()
	for block: String in Engine.get_license_text().strip_edges().split("\n\n"):
		out.append(block if block.begins_with("Copyright") else block.replace("\n", " "))
	return "\n\n".join(out)


func _icon(tex: Texture2D) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _section(id: String, fs: int) -> HBoxContainer:
	var h := DK.h(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_icon(SECTION_ICONS[id]))
	h.add_child(DK.lbl(str(SECTION_TITLES[id]), fs, HT.ACCENT))
	var ln := DK.hline(3.0)
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ln.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ln)
	return h


func _makers(rows: Array, w: float, text_fs: int) -> VBoxContainer:
	var v := DK.v(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pair := DK.h(NAME_GAP)
	pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pair)
	for row: Dictionary in rows:
		if WHO.has(row["who"]):
			v.add_child(DK.sp(0, 12))
			v.add_child(_row(row, w, DK.FS_BODY, text_fs))
		else:
			pair.add_child(_row(row, NAME_W, DK.FS_TITLE, text_fs))
	return v


func _row(row: Dictionary, w: float, name_fs: int, text_fs: int) -> VBoxContainer:
	var v := DK.v(0)
	v.name = "Credit"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(DK.sp(0, 12))
	var who: String = _who(row)
	if row.has("link"):
		who += "  ·  " + str(row["link"])
	v.add_child(_raw(who, name_fs, HT.TEXT, w))
	for line: String in _detail_lines(row):
		v.add_child(_raw(line, text_fs, HT.DIM, w))
	return v


func _wide_row(row: Dictionary, w: float, fs: int) -> VBoxContainer:
	var v := DK.v(0)
	v.name = "Credit"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(DK.sp(0, 14))
	var h := DK.h(NAME_GAP)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	var name_l := _raw(_who(row), fs, HT.TEXT, NAME_W)
	name_l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(name_l)
	var d := DK.v(0)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(d)
	var dw: float = w - NAME_W - NAME_GAP
	for line: String in _detail_lines(row):
		d.add_child(_raw(line, fs, HT.DIM, dw))
	if row.has("link"):
		d.add_child(_raw(str(row["link"]), fs, HT.ACCENT_SOFT, dw))
	return v


func _who(row: Dictionary) -> String:
	var who: String = str(row["who"])
	return tr(str(WHO[who])) if WHO.has(who) else who


func _detail_lines(row: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if row.has("works"):
		out.append(", ".join(PackedStringArray(row["works"])))
	if row.has("what"):
		out.append(tr(str(WHAT[row["what"]])))
	if row.has("license"):
		out.append(str(row["license"]))
	return out


func _on_copy() -> void:
	DisplayServer.clipboard_set(CreditsData.CONTACT_MAIL)
	UISound.play_click()
	if _phone:
		PK.set_text(_copy_btn, COPIED)
	else:
		_copy_btn.text = COPIED


func _process(delta: float) -> void:
	if _scroll == null or not is_visible_in_tree():
		return
	var dir: float = 0.0
	for pair: Array in [["ui_down", 1.0], ["move_down", 1.0], ["ui_up", -1.0], ["move_up", -1.0]]:
		if InputMap.has_action(pair[0]) and Input.is_action_pressed(pair[0]) and Input.get_action_strength(pair[0]) > STICK_DEAD:
			dir = pair[1]
	if dir == 0.0:
		_scroll_pos = float(_scroll.scroll_vertical)
		return
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	_scroll_pos = clampf(_scroll_pos + dir * SCROLL_SPEED * delta, 0.0, maxf(bar.max_value - bar.page, 0.0))
	_scroll.scroll_vertical = int(_scroll_pos)


func _act(event: InputEvent, names: Array) -> bool:
	for n: String in names:
		if InputMap.has_action(n) and event.is_action_pressed(n):
			return true
	return false


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _act(event, ["ui_cancel", "pause_game"]):
		get_viewport().set_input_as_handled()
		close()
	elif _act(event, ["ui_accept"]):
		get_viewport().set_input_as_handled()
		_on_copy()


func close() -> void:
	GameManager.mark_ui_cancel_consumed()
	UISound.play_click()
	closed.emit()
	queue_free()
