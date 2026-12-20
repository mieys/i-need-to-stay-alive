extends Control

signal chosen(map_id: String)
signal cancelled
signal pick_changed(map_id: String)
signal voted(map_id: String)

const MapProfiles := preload("res://scripts/map_profiles.gd")
const MetaProgress := preload("res://scripts/meta_progress.gd")
const DarkKit := preload("res://scripts/shop_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Signpost := preload("res://scripts/pixel_signpost.gd")
const WoodFont := preload("res://scripts/wood_font.gd")
const MenuDK := preload("res://scripts/menu_dark_kit.gd")
const Skull := preload("res://scripts/skull_icon.gd")
const Difficulty := preload("res://scripts/difficulty.gd")
const DifficultySkulls := preload("res://scripts/difficulty_skulls.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const PortraitFace := preload("res://scripts/portrait_face.gd")
const Loc := preload("res://scripts/localization.gd")
const NUM_FONT: Font = preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const ART_DIR := "res://assets/ui/dunya_haritasi/"
const MAP_TEX: Texture2D = preload("res://assets/ui/dunya_haritasi/d_kara.png")
const WATER_SHADER: Shader = preload("res://shaders/dunya_su.gdshader")
const WATER_DIST_TEX: Texture2D = preload("res://assets/ui/dunya_haritasi/d_su_mesafe.png")
const WATER_FLOW_TEX: Texture2D = preload("res://assets/ui/dunya_haritasi/d_su_akis.png")
const KEY_TEX: Texture2D = preload("res://assets/ui/dunya_haritasi/d_anahtar.png")
const PX := 3.0
const ART_SIZE := Vector2(640, 360)
const SEA := Color("#1e3a4a")
const MARKERS := {"dort_kose": Vector2i(78, 246), "col_ada": Vector2i(180, 87), "bataklik_ada": Vector2i(386, 182), "kis_ada": Vector2i(530, 74)}
const BADGE := 48.0
const CARD_W := 560.0
const CARD_GAP := 18.0
const EDGE := 24.0
const GO_SIZE := Vector2(300, 57)
const STEP_W := 250.0
const STRIP_H := 118.0
const REVEAL_DELAY := 0.6
const REVEAL_TIME := 1.6

const FACE_BOX := 26.0
const VOTE_FACES_MAX := 6

var voting: bool = false
var can_cancel: bool = true
var initial_map: String = ""
var open_ids: Array = []

var _k = null
var _ph: bool = false
var _remote: bool = false
var _sel: String = ""
var _votes: Dictionary = {}
var _me: int = 0
var _total: int = 0
var _winner: String = ""
var _tie: bool = false
var _last_sec: int = -1
var _rows: Dictionary = {}
var _clouds: Dictionary = {}
var _reveal: Array = []
var _map_root: Control = null
var _card: PanelContainer = null
var _title_box: PanelContainer = null
var _strip: PanelContainer = null
var _name_l: Label = null
var _status_l: Label = null
var _go_btn: Button = null
var _vote_head_l: Label = null
var _vote_sub_l: Label = null
var _diff_skulls: Control = null
var _diff_name_l: Label = null
var _diff_hint_l: Label = null
var _diff_less: Button = null
var _diff_more: Button = null
static var _picked: Dictionary = {}


func _ready() -> void:
	add_to_group("world_map_screen")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ph = MobileUIScript.enabled
	_k = DarkKit.new(DarkKit.PAL_NIGHT)
	theme = _k.theme()
	_resolve_open()
	_build()
	var first: String = initial_map if _selectable(initial_map) else str(GameManager.selected_map)
	if not _selectable(first):
		first = MapProfiles.next_open_id(open_ids)
	if not _reveal.is_empty():
		first = str(_reveal.back())
	_select(first, false)
	_refresh_vote_texts()
	_start_reveal()
	if _go_btn:
		_go_btn.grab_focus.call_deferred()


func _resolve_open() -> void:
	_remote = NetworkManager.is_multiplayer_active and not NetworkManager.is_host and not NetworkManager.world_map_open_ids.is_empty()
	if open_ids.is_empty():
		open_ids = NetworkManager.world_map_open_ids.duplicate() if _remote else MapProfiles.open_ids()
	var keep: Array = []
	for id: String in map_ids():
		if open_ids.has(id):
			keep.append(id)
	if keep.is_empty():
		keep.append(map_ids()[0] if not map_ids().is_empty() else MapProfiles.fallback_id())
	open_ids = keep


static func map_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in MapProfiles.selectable_ids():
		if MARKERS.has(id):
			out.append(id)
	return out


func _selectable(id: String) -> bool:
	return id != "" and open_ids.has(id)


func _state(id: String) -> String:
	if not open_ids.has(id):
		return "kilit"
	if not _remote and MetaProgress.map_cleared(id):
		return "bitti"
	return "acik"


func get_pick() -> String:
	return _sel


func set_votes(votes: Dictionary, me: int, total: int) -> void:
	_votes = votes.duplicate()
	_me = me
	_total = total
	_refresh_rows()
	_refresh_vote_texts()


func set_time_left(sec: float) -> void:
	var s: int = ceili(maxf(sec, 0.0))
	if s == _last_sec:
		return
	_last_sec = s
	_refresh_vote_texts()


func show_winner(id: String, tie: bool) -> void:
	if not _selectable(id):
		return
	_winner = id
	_tie = tie
	_select(id, false)
	_refresh_vote_texts()


func get_winner() -> String:
	return _winner


func _process(_delta: float) -> void:
	if voting and _winner == "":
		set_time_left(NetworkManager.world_map_vote_time_left)


func _fs(n: int) -> int:
	return n + 16 if _ph else n


func _up(s: String) -> String:
	var t: String = tr(s)
	if TranslationServer.get_locale().begins_with("tr"):
		t = t.replace("i", "İ")
	return t.to_upper()


func _map_name(id: String) -> String:
	return _up(str(MapProfiles.get_profile(id).get("ad", id)))


func _order_no(id: String) -> int:
	return map_ids().find(id) + 1


func _art(p: Vector2) -> Vector2:
	return p * PX


func _shadowed(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", HT.DEEP)
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	return l


func _tex_rect(tex: Texture2D, pos: Vector2, nm: String = "") -> TextureRect:
	var t := TextureRect.new()
	if nm != "":
		t.name = nm
	t.texture = tex
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = Vector2(tex.get_size()) * PX
	t.position = pos
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _num_label(n: int, col: Color) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = str(n)
	l.add_theme_font_override("font", NUM_FONT)
	l.add_theme_font_size_override("font_size", 27)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cc.add_child(l)
	return cc


func _build() -> void:
	var vs: Vector2 = get_viewport_rect().size
	var bg := ColorRect.new()
	bg.color = SEA
	bg.size = vs
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_map_root = Control.new()
	_map_root.name = "Map"
	_map_root.size = ART_SIZE * PX
	_map_root.position = ((vs - _map_root.size) * 0.5).round()
	_map_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_map_root)
	var sea := ColorRect.new()
	sea.name = "Water"
	sea.material = _water_material()
	sea.size = ART_SIZE
	sea.scale = Vector2(PX, PX)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_root.add_child(sea)
	_map_root.add_child(_tex_rect(MAP_TEX, Vector2.ZERO, "Land"))
	var ids: Array[String] = map_ids()
	for id: String in ids:
		var cpath: String = ART_DIR + "d_bulut_%s.png" % id
		if not ResourceLoader.exists(cpath):
			continue
		var locked: bool = not open_ids.has(id)
		var fresh: bool = not locked and not _remote and not MetaProgress.map_open_all() and not MetaProgress.map_revealed(id)
		if not locked and not fresh:
			continue
		var cl: TextureRect = _tex_rect(load(cpath) as Texture2D, Vector2.ZERO, "Cloud_" + id)
		_map_root.add_child(cl)
		_clouds[id] = cl
		if fresh:
			_reveal.append(id)
	for id: String in ids:
		_build_marker(id)
	_build_title(vs)
	_build_strip(vs)
	_build_card()
	_build_bottom_buttons(vs)


func _water_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("su_mesafe", WATER_DIST_TEX)
	mat.set_shader_parameter("su_akis", WATER_FLOW_TEX)
	mat.set_shader_parameter("doku_origin", Vector2.ZERO)
	mat.set_shader_parameter("doku_size", ART_SIZE)
	mat.set_shader_parameter("sanat_boyut", ART_SIZE)
	mat.set_shader_parameter("hucre", Vector2(20, 11))
	mat.set_shader_parameter("yogunluk", 0.16)
	mat.set_shader_parameter("omur_hiz", 0.16)
	mat.set_shader_parameter("akis_hiz", 1.5)
	mat.set_shader_parameter("dalga_en", 2.0)
	mat.set_shader_parameter("dalga_en_aralik", 2.0)
	mat.set_shader_parameter("sirt_guc", 0.42)
	return mat


func _build_marker(id: String) -> void:
	var st: String = _state(id)
	var m: Vector2 = _art(Vector2(MARKERS[id]))
	var box: Vector2 = Vector2(BADGE, BADGE)
	var b := Button.new()
	b.name = "Row_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.size = box
	b.custom_minimum_size = box
	b.position = (m - box * 0.5).round()
	b.disabled = st == "kilit"
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if st != "kilit" else Control.CURSOR_ARROW
	_style_badge(b, st, false)
	b.add_child(_num_label(_order_no(id), _badge_text(st)))
	if voting:
		b.pressed.connect(_vote_for.bind(id, false))
	else:
		b.pressed.connect(_select.bind(id, true, true))
		b.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).double_click \
					and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_select(id, true)
				_confirm())
	_map_root.add_child(b)
	var name_l: Label = null
	var faces: HBoxContainer = null
	if st == "kilit":
		_map_root.add_child(_tex_rect(KEY_TEX, b.position + Vector2(box.x - 18.0, -24.0), "Key_" + id))
	else:
		name_l = _shadowed(_k.lbl(_map_name(id), _fs(32), HT.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		name_l.name = "Name_" + id
		name_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_l.size = Vector2(360, 36)
		name_l.position = m + Vector2(-180, box.y * 0.5 + 4.0)
		_map_root.add_child(name_l)
		if voting:
			faces = _k.h(2)
			faces.name = "Votes_" + id
			faces.mouse_filter = Control.MOUSE_FILTER_IGNORE
			faces.alignment = BoxContainer.ALIGNMENT_CENTER
			faces.size = Vector2(360, FACE_BOX)
			faces.position = name_l.position + Vector2(0, 40)
			_map_root.add_child(faces)
	_rows[id] = [b, name_l, faces]


func _wood(l: Label, variant: String) -> void:
	if not _ph:
		WoodFont.apply_label(l, variant)


func _build_title(vs: Vector2) -> void:
	_title_box = _k.box(_k.c("panel"), _k.c("line"), 14.0, 3, 6)
	_title_box.name = "Title"
	var l: Label = _k.lbl("HARİTAYA OY VER" if voting else "HARİTALAR", _fs(48), HT.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size.x = 480.0
	_wood(l, "gold")
	_title_box.add_child(l)
	add_child(_title_box)
	_title_box.reset_size()
	_title_box.position = Vector2(roundf((vs.x - _title_box.size.x) * 0.5), EDGE)


func _build_strip(vs: Vector2) -> void:
	var ids: Array[String] = map_ids()
	_strip = _k.box(_k.c("panel"), _k.c("line"), 12.0, 3, 6)
	_strip.name = "Progress"
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(area)
	var box: Vector2 = Vector2(BADGE, BADGE)
	for i in ids.size() - 1:
		var line := ColorRect.new()
		line.color = HT.ACCENT if open_ids.has(ids[i + 1]) else HT.RIM
		line.position = Vector2(STEP_W * (i + 0.5) + box.x * 0.5 + 6.0, box.y * 0.5 - 3.0)
		line.size = Vector2(STEP_W - box.x - 12.0, 6.0)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		area.add_child(line)
	var row: HBoxContainer = _k.h(0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(row)
	for i in ids.size():
		var st: String = _state(ids[i])
		var step: VBoxContainer = _k.v(4)
		step.custom_minimum_size.x = STEP_W
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var med := Panel.new()
		med.name = "Step_" + ids[i]
		med.add_theme_stylebox_override("panel", _badge_box(st, false))
		med.custom_minimum_size = box
		med.mouse_filter = Control.MOUSE_FILTER_IGNORE
		med.add_child(_num_label(i + 1, _badge_text(st)))
		cc.add_child(med)
		step.add_child(cc)
		var lt: String = _map_name(ids[i]) if st != "kilit" else "???"
		var l: Label = _k.lbl(lt, _fs(32), HT.TEXT if st != "kilit" else HT.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		l.name = "StepName_" + ids[i]
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.size_flags_horizontal = Control.SIZE_FILL
		step.add_child(l)
		row.add_child(step)
	add_child(_strip)
	area.custom_minimum_size = row.get_combined_minimum_size()
	_strip.reset_size()
	_strip.position = Vector2(roundf((vs.x - _strip.size.x) * 0.5), vs.y - EDGE - _strip.size.y)


func _build_card() -> void:
	_card = _k.box(_k.c("panel"), _k.c("line"), 18.0, 3, 6)
	_card.name = "Detail"
	_card.custom_minimum_size.x = CARD_W
	var v: VBoxContainer = _k.v(6)
	_card.add_child(v)
	_name_l = _k.lbl("", _fs(48), HT.ACCENT)
	_name_l.name = "MapName"
	_name_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_wood(_name_l, "gold")
	v.add_child(_name_l)
	_status_l = _k.lbl("", _fs(32), HT.GOOD)
	_status_l.name = "MapStatus"
	v.add_child(_status_l)
	var r1: HBoxContainer = _k.h(12)
	var sk := TextureRect.new()
	sk.texture = Skull.tex(false, false, true)
	sk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sk.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	sk.custom_minimum_size = Vector2(30, 32)
	r1.add_child(sk)
	r1.add_child(_k.lbl("BOSS: KADEME 5 VE 10", _fs(32), HT.DIM))
	v.add_child(r1)
	v.add_child(_k.lbl("10 kademe, son boss ölünce zafer", _fs(32), HT.DIM))
	v.add_child(_k.sp(0, 6))
	if not _remote:
		v.add_child(_build_difficulty_row())
		v.add_child(_k.sp(0, 6))
	if voting:
		var hv: HBoxContainer = _k.h(16)
		_vote_head_l = _k.lbl("", _fs(48), HT.ACCENT)
		_vote_head_l.name = "VoteHead"
		_vote_sub_l = _k.lbl("", _fs(32), HT.DIM)
		_vote_sub_l.name = "VoteSub"
		hv.add_child(_vote_head_l)
		hv.add_child(_k.sp(0, 0, true))
		hv.add_child(_vote_sub_l)
		v.add_child(hv)
	else:
		_go_btn = _go_button()
		_go_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(_go_btn)
	add_child(_card)


func _build_difficulty_row() -> Control:
	var box: VBoxContainer = _k.v(4)
	box.name = "Difficulty"
	var head: Label = _k.lbl("ZORLUK", _fs(32), HT.DIM)
	box.add_child(head)
	var row: HBoxContainer = _k.h(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var less: Button = _k.btn("<", "ghost", _fs(32), 48.0, 48.0)
	less.name = "DifficultyLess"
	less.focus_mode = Control.FOCUS_NONE
	less.pressed.connect(_step_difficulty.bind(-1))
	_diff_less = less
	row.add_child(less)
	_diff_skulls = DifficultySkulls.new()
	_diff_skulls.name = "DifficultySkulls"
	row.add_child(_diff_skulls)
	var more: Button = _k.btn(">", "ghost", _fs(32), 48.0, 48.0)
	more.name = "DifficultyMore"
	more.focus_mode = Control.FOCUS_NONE
	more.pressed.connect(_step_difficulty.bind(1))
	_diff_more = more
	row.add_child(more)
	box.add_child(row)
	_diff_name_l = _k.lbl("", _fs(48), HT.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_diff_name_l.name = "DifficultyName"
	_diff_name_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_wood(_diff_name_l, "gold")
	box.add_child(_diff_name_l)
	_diff_hint_l = _k.lbl("", _fs(32), HT.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_diff_hint_l.name = "DifficultyHint"
	_diff_hint_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_diff_hint_l)
	_refresh_difficulty()
	return box


func _open_difficulty() -> int:
	return MetaProgress.highest_open_difficulty(_sel)


func _apply_map_difficulty(id: String) -> void:
	var want: int = int(_picked.get(id, Difficulty.DEFAULT))
	GameManager.difficulty = mini(want, MetaProgress.highest_open_difficulty(id))
	_refresh_difficulty()


func _step_difficulty(step: int) -> void:
	GameManager.difficulty = mini(GameManager.difficulty + step, _open_difficulty())
	_picked[_sel] = GameManager.difficulty
	_refresh_difficulty()


func _refresh_difficulty() -> void:
	if _diff_skulls == null or _diff_name_l == null:
		return
	var open_max: int = _open_difficulty()
	if GameManager.difficulty > open_max:
		GameManager.difficulty = open_max
	var level: int = GameManager.difficulty
	_diff_skulls.call("set_level", level, 3)
	if _diff_less != null:
		_diff_less.disabled = level <= 0
	if _diff_more != null:
		_diff_more.disabled = level >= open_max
	if _diff_hint_l != null:
		_diff_hint_l.visible = open_max < Difficulty.COUNT - 1 and level >= open_max
		_diff_hint_l.text = Loc.t("Sıradaki: %s - %s'i bitirince açılır") % [Difficulty.title(open_max + 1), Difficulty.title(open_max)]
	_diff_name_l.text = Difficulty.title(level)
	_diff_name_l.add_theme_color_override("font_color", HT.BAD if Difficulty.is_hell(level) else HT.ACCENT)
	if _card != null:
		_place_card()


func _build_bottom_buttons(vs: Vector2) -> void:
	var bh: float = 57.0 + (16.0 if _ph else 0.0)
	if can_cancel:
		var back: Button = _k.btn("GERİ", "ghost", _fs(32), bh, 200.0) if _ph else _plank_button("GERİ", 240.0)
		back.name = "Back"
		back.pressed.connect(func() -> void: cancelled.emit())
		add_child(back)
		back.reset_size()
		back.position = Vector2(EDGE, vs.y - EDGE - back.size.y)
	if castle_mode_button_visible():
		var kb: Button = _k.btn("KALE KUŞATMASI", "ghost", _fs(32), bh, 0.0) if _ph else _plank_button("KALE KUŞATMASI", 0.0, WoodFont.CH)
		kb.name = "CastleMode"
		kb.focus_mode = Control.FOCUS_NONE
		kb.tooltip_text = str(MapProfiles.get_profile(MapProfiles.KALE_ID).get("aciklama", ""))
		kb.pressed.connect(_choose_castle_mode)
		add_child(kb)
		kb.reset_size()
		kb.position = (_castle_anchor() - kb.size * 0.5).round()
		_build_castle_difficulty(vs, kb)
	if test_map_button_visible():
		var tb: Button = _k.btn("TEST HARİTASI (DEBUG)", "ghost", _fs(32), bh, 0.0) if _ph else _plank_button("TEST HARİTASI (DEBUG)", 0.0, WoodFont.CH)
		tb.name = "TestMap"
		tb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(_choose_test_map)
		add_child(tb)
		tb.reset_size()
		tb.position = Vector2(vs.x - EDGE - tb.size.x, vs.y - EDGE - tb.size.y)


var _castle_skulls: Control = null
var _castle_name_l: Label = null
var _castle_less: Button = null
var _castle_more: Button = null


func _castle_open_difficulty() -> int:
	return MetaProgress.highest_open_difficulty(MapProfiles.KALE_ID)


func _castle_level() -> int:
	return mini(int(_picked.get(MapProfiles.KALE_ID, Difficulty.DEFAULT)), _castle_open_difficulty())


const CASTLE_ART_POS := Vector2(358, 45)


func _castle_anchor() -> Vector2:
	return _map_root.position + _art(CASTLE_ART_POS)


func _build_castle_difficulty(vs: Vector2, kb: Button) -> void:
	var box: VBoxContainer = _k.v(4)
	box.name = "CastleDifficulty"
	var row: HBoxContainer = _k.h(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_castle_less = _k.btn("<", "ghost", _fs(32), 48.0, 48.0)
	_castle_less.name = "CastleDifficultyLess"
	_castle_less.focus_mode = Control.FOCUS_NONE
	_castle_less.pressed.connect(_step_castle_difficulty.bind(-1))
	row.add_child(_castle_less)
	_castle_skulls = DifficultySkulls.new()
	_castle_skulls.name = "CastleDifficultySkulls"
	row.add_child(_castle_skulls)
	_castle_more = _k.btn(">", "ghost", _fs(32), 48.0, 48.0)
	_castle_more.name = "CastleDifficultyMore"
	_castle_more.focus_mode = Control.FOCUS_NONE
	_castle_more.pressed.connect(_step_castle_difficulty.bind(1))
	row.add_child(_castle_more)
	box.add_child(row)
	_castle_name_l = _k.lbl("", _fs(32), HT.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_castle_name_l.name = "CastleDifficultyName"
	_castle_name_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_castle_name_l)
	add_child(box)
	_refresh_castle_difficulty()
	box.reset_size()
	box.position = Vector2(kb.position.x + (kb.size.x - box.size.x) * 0.5, kb.position.y + kb.size.y + 8.0).round()


func _step_castle_difficulty(step: int) -> void:
	_picked[MapProfiles.KALE_ID] = clampi(_castle_level() + step, 0, _castle_open_difficulty())
	_refresh_castle_difficulty()


func _refresh_castle_difficulty() -> void:
	if _castle_skulls == null or _castle_name_l == null:
		return
	var level: int = _castle_level()
	_castle_skulls.call("set_level", level, 3)
	_castle_less.disabled = level <= 0
	_castle_more.disabled = level >= _castle_open_difficulty()
	_castle_name_l.text = Difficulty.title(level)
	_castle_name_l.add_theme_color_override("font_color", HT.BAD if Difficulty.is_hell(level) else HT.ACCENT)


func _plank_button(t: String, w: float, fs: int = WoodFont.SIZE) -> Button:
	var b: Button = MenuDK.btn(t, "primary", fs, 72.0, w)
	WoodFont.apply_button(b, "cream", fs)
	return b


func _go_button() -> Button:
	if not _ph:
		var wb: Button = _plank_button("YOLA ÇIK", GO_SIZE.x)
		wb.name = "Go"
		wb.pressed.connect(_confirm)
		return wb
	var w: int = int(GO_SIZE.x) / Signpost.PX
	var h: int = int(GO_SIZE.y) / Signpost.PX
	var b := Button.new()
	b.name = "Go"
	b.custom_minimum_size = GO_SIZE
	b.add_theme_stylebox_override("normal", Signpost.box(w, h, HT.PLANK, HT.OUTLINE))
	b.add_theme_stylebox_override("hover", Signpost.box(w, h, HT.PLANK_HI, HT.OUTLINE))
	for st: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, Signpost.box(w, h, HT.PLANK_LO, HT.OUTLINE))
	b.add_theme_stylebox_override("focus", Signpost.box(w, h, HT.PLANK, HT.ACCENT, true))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.offset_right = -float(Signpost.tip_px(h))
	cc.offset_bottom = -float(Signpost.PX)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(_k.lbl("YOLA ÇIK", 40, HT.TEXT))
	b.add_child(cc)
	b.pressed.connect(_confirm)
	return b


func _place_card() -> void:
	if _card == null or _sel == "" or not MARKERS.has(_sel):
		return
	var vs: Vector2 = get_viewport_rect().size
	_card.reset_size()
	var cs: Vector2 = _card.get_combined_minimum_size()
	var m: Vector2 = _map_root.position + _art(Vector2(MARKERS[_sel]))
	var reach: float = BADGE * 0.5 + CARD_GAP
	var x: float = m.x + reach
	if x + cs.x > vs.x - EDGE:
		x = m.x - reach - cs.x
	var top: float = _title_box.position.y + _title_box.size.y + 12.0
	var bottom: float = _strip.position.y - 12.0 - cs.y
	var y: float = clampf(m.y - cs.y * 0.4, top, maxf(top, bottom))
	_card.position = Vector2(roundf(clampf(x, EDGE, vs.x - EDGE - cs.x)), roundf(y))


func _confirm() -> void:
	if voting or not _selectable(_sel):
		return
	GameManager.difficulty = mini(GameManager.difficulty, _open_difficulty())
	chosen.emit(_sel)


func test_map_button_visible() -> bool:
	return MapProfiles.test_map_allowed() and (not voting or NetworkManager.is_host)


func castle_mode_button_visible() -> bool:
	return not voting or NetworkManager.is_host


func _choose_castle_mode() -> void:
	if not castle_mode_button_visible() or _winner != "":
		return
	GameManager.difficulty = _castle_level()
	chosen.emit(MapProfiles.KALE_ID)


func _choose_test_map() -> void:
	if not test_map_button_visible() or _winner != "":
		return
	chosen.emit(MapProfiles.TEST_ID)


func _select(id: String, user: bool, sound: bool = false) -> void:
	if not _selectable(id):
		return
	var changed: bool = id != _sel
	_sel = id
	if not _remote and (changed or _diff_skulls == null):
		_apply_map_difficulty(id)
	_refresh_rows()
	_name_l.text = "%d. %s" % [_order_no(id), _map_name(id)]
	_status_l.text = "TAMAMLANDI"
	_status_l.visible = _state(id) == "bitti"
	_place_card()
	if changed and user:
		if sound:
			UISound.play_click()
		if not voting:
			pick_changed.emit(id)


func _vote_for(id: String, sound: bool) -> void:
	if not voting or _winner != "" or not _selectable(id):
		return
	_select(id, false)
	if sound:
		UISound.play_click()
	voted.emit(id)


func _badge_box(st: String, sel: bool) -> StyleBox:
	var fill: Color = {"bitti": HT.GOOD, "acik": HT.ACCENT, "kilit": _k.c("panel3")}[st]
	return _k.sb(fill, HT.TEXT if sel else HT.OUTLINE, 6 if sel else 3, 6)


func _badge_text(st: String) -> Color:
	return HT.DIM if st == "kilit" else HT.ACCENT_TEXT


func _style_badge(b: Button, st: String, sel: bool) -> void:
	var box: StyleBox = _badge_box(st, sel)
	for sn: String in ["normal", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(sn, box)
	b.add_theme_stylebox_override("hover", _badge_box(st, true) if st != "kilit" else box)


func _refresh_rows() -> void:
	for rid: String in _rows:
		var b: Button = _rows[rid][0]
		_style_badge(b, _state(rid), rid == _sel)
		b.modulate = Color(1, 1, 1, 0.5) if _winner != "" and rid != _winner else Color.WHITE
		var nl: Label = _rows[rid][1]
		if nl:
			nl.visible = rid != _sel
	if voting:
		_refresh_faces()


func _refresh_faces() -> void:
	var by_map: Dictionary = {}
	var pids: Array = _votes.keys()
	pids.sort()
	for pid in pids:
		var mid: String = str(_votes[pid])
		if not by_map.has(mid):
			by_map[mid] = []
		(by_map[mid] as Array).append(int(pid))
	for rid: String in _rows:
		var box: HBoxContainer = _rows[rid][2]
		if box == null:
			continue
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
		var list: Array = by_map.get(rid, [])
		for i in mini(list.size(), VOTE_FACES_MAX):
			var cid: int = int(NetworkManager.lobby_players.get(list[i], {}).get("char_id", 1))
			box.add_child(PortraitFace.face_icon(cid, FACE_BOX))


func _refresh_vote_texts() -> void:
	if not voting or _vote_head_l == null:
		return
	if _winner != "":
		var n: int = 0
		for pid in _votes.keys():
			if str(_votes[pid]) == _winner:
				n += 1
		_vote_head_l.text = tr("KAZANAN")
		if _tie:
			_vote_sub_l.text = tr("Beraberlik: rastgele seçildi")
		else:
			_vote_sub_l.text = (Loc.t("%d oy") % n) if n > 0 else ""
		return
	_vote_head_l.text = Loc.t("%d sn") % maxi(_last_sec, 0)
	_vote_sub_l.text = Loc.t("%d / %d oy") % [_votes.size(), maxi(_total, _votes.size())]


func _start_reveal() -> void:
	if _reveal.is_empty():
		return
	var tw: Tween = create_tween()
	tw.tween_interval(REVEAL_DELAY)
	tw.set_parallel(true)
	for id: String in _reveal:
		var cl: TextureRect = _clouds[id]
		tw.tween_property(cl, "modulate:a", 0.0, REVEAL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(cl, "position:y", cl.position.y - 4.0 * PX, REVEAL_TIME)
		MetaProgress.mark_map_revealed(id)
	tw.chain().tween_callback(func() -> void:
		for id: String in _reveal:
			if is_instance_valid(_clouds.get(id)):
				(_clouds[id] as TextureRect).visible = false)


func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or ev.is_echo():
		return
	if ev.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if can_cancel:
			cancelled.emit()
		return
	if voting and _winner != "":
		return
	if _diff_skulls != null and (ev.is_action_pressed("ui_page_up") or ev.is_action_pressed("ui_page_down")):
		get_viewport().set_input_as_handled()
		_step_difficulty(1 if ev.is_action_pressed("ui_page_down") else -1)
		return
	var step: int = 0
	if ev.is_action_pressed("ui_up") or ev.is_action_pressed("ui_left"):
		step = -1
	elif ev.is_action_pressed("ui_down") or ev.is_action_pressed("ui_right"):
		step = 1
	if step != 0:
		get_viewport().set_input_as_handled()
		var i: int = clampi(open_ids.find(_sel) + step, 0, open_ids.size() - 1)
		_select(str(open_ids[i]), true, true)
	elif ev.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if voting:
			_vote_for(_sel, true)
		else:
			_confirm()
