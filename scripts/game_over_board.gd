extends Control
const Loc := preload("res://scripts/localization.gd")


const DarkKit := preload("res://scripts/shop_dark_kit.gd")
const SkullIcon := preload("res://scripts/skull_icon.gd")
const TierDisplay := preload("res://scripts/tier_display.gd")
const RunSummaryUI := preload("res://scripts/run_summary_ui.gd")
const RunRecords := preload("res://scripts/run_records.gd")
const Achievements := preload("res://scripts/achievements.gd")
const ContractsScript := preload("res://scripts/contracts.gd")
const MenuQuestsScript := preload("res://scripts/menu_quests.gd")
const MetaProgress := preload("res://scripts/meta_progress.gd")
const KeyIcon := preload("res://scripts/key_icon.gd")
const DK := preload("res://scripts/menu_dark_kit.gd")
const DamageStats := preload("res://scripts/damage_stats.gd")
const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const MatchReport := preload("res://scripts/match_report.gd")
const MetaUpgrades := preload("res://scripts/meta_upgrades.gd")
const ItemsScript := preload("res://scripts/items.gd")
const PetCatalogScript := preload("res://scripts/pet_catalog.gd")
const UiAnim := preload("res://scripts/ui_anim.gd")
const WoodFont := preload("res://scripts/wood_font.gd")
const SOUL_FLAME := preload("res://scripts/hud_theme.gd").SOUL_FLAME
const FONT := preload("res://assets/fonts/m5x7.ttf")
const NUM_FONT := preload("res://assets/fonts/PixeloidSans-Bold.ttf")
const ICON_DMG := preload("res://assets/ui/stat_icons/damage.png")
const ICON_SHIELD := preload("res://assets/ui/stat_icons/shield_amount.png")
const STAT_ICON_DIR := "res://assets/ui/stat_icons/"
const LEVEL_UP_STREAM: AudioStream = preload("res://assets/audio/level_atlama.wav")
const LEVEL_UP_DB := -12.2

const W := 1600.0
const H := 620.0
const MAX_OWN_WEAPONS := 5

const PAGE_SUMMARY := 0
const PAGE_SCORE := 1
const PAGE_DAMAGE := 2
const PAGE_GEAR := 3
const PAGE_STATS := PAGE_SCORE
const PAGE_COUNT := 4

const GAP := 16.0
const HEAD := 56.0
const TILE_H := 104.0
const CHIP_H := 52.0
const MASTERY_DELAY := 0.55
const MASTERY_DUR_MIN := 1.3
const MASTERY_DUR_PER_LEVEL := 0.45
const MASTERY_DUR_MAX := 4.0
const SHARD_DUR := 0.9
const FLOAT_LIFE := 1.1
const ROAD_STEPS := MetaUpgrades.PATH_GATE_STEP
const ROAD_NODE := 48.0
const ROAD_BAR := 24.0
const ROAD_SIDE_W := 336.0
const ROW_ICON := 78.0
const FLAME_TICK := 1.0 / 12.0
const FLAME_PX := 2.25

class HT:
	const _HT := preload("res://scripts/hud_theme.gd")
	const OUTLINE := _HT.DEEP
	const PANEL := _HT.WIN_PANEL
	const STRIPE := _HT.WIN_PANEL2
	const RIM_LO := _HT.WIN_PANEL3
	const INSET := _HT.WIN_INSET
	const RIM := _HT.WIN_LINE
	const RIM_HI := _HT.WIN_LINE_HI
	const TEXT := _HT.TEXT
	const DIM := _HT.DIM
	const ACCENT := _HT.ACCENT
	const PRICE := _HT.PRICE
	const GOOD := _HT.GOOD
	const BAD := _HT.BAD
	const SOUL := _HT.SOUL
	const PIT := _HT.DOCK_INSET
	const FILL_NEW := _HT.ACCENT
	const FILL_OLD := _HT.FILL_OLD
	const ON_GOLD := _HT.ACCENT_TEXT

const DMG := Color("#e8885a")
const TANK := Color("#8cc0e6")
const SOUL_L := HT.SOUL
const DEAD_MOD := Color(0.58, 0.56, 0.54)

const HOURGLASS := [
	"OOOOOOOOOOOOO",
	"OWWWWWWWWWWWO",
	"OOOOOOOOOOOOO",
	" OHgggggggGO ",
	" OHgSSSSSgGO ",
	"  OHSSSSSGO  ",
	"   OHSSSGO   ",
	"    OHSGO    ",
	"     OSO     ",
	"    OgSgO    ",
	"   OggSggO   ",
	"  OHggSggGO  ",
	" OHgggSgggGO ",
	" OHggSSSggGO ",
	" OHSSSSSSSGO ",
	"OOOOOOOOOOOOO",
	"OWWWWWWWWWWWO",
	"OOOOOOOOOOOOO",
]
const CROWN := [
	".O...O...O.",
	"OYO.OYO.OYO",
	"OYYOYYYOYYO",
	"OYYYYYYYYYO",
	"OYYRYYYRYYO",
	"OYYYYYYYYYO",
	"OHHHHHHHHHO",
	"OOOOOOOOOOO",
]
const STAR := [
	"....O....",
	"...OYO...",
	"OOOOYOOOO",
	"OYYYYYYYO",
	".OYYYYYO.",
	"..OYYYO..",
	".OYYOYYO.",
	".OYO.OYO.",
	".OO...OO.",
]
const CHECK := [
	"  OOOOO  ",
	" OGGGGGO ",
	"OGGGGGWGO",
	"OGGGGWWGO",
	"OGWGWWGGO",
	"OGWWWGGGO",
	"OGGWGGGGO",
	" OGGGGGO ",
	"  OOOOO  ",
]
const DIAMOND := [
	"...O...",
	"..OAO..",
	".OAAAO.",
	"OAAAAAO",
	".OAAAO.",
	"..OAO..",
	"...O...",
]


var _summary: Dictionary = {}
var _results: Dictionary = {}
var _team: Array = []
var _tex_cache: Dictionary = {}
var _my_peer: int = 0
var _sel_peer: int = 0
var _chips: HBoxContainer = null
var _kit = null
var _own_weapons: Array = []
var _own_skills: Array = []
var _shard_total: int = 0

var page: int = PAGE_SUMMARY

var _m_base: float = -1.0
var _m_from: float = 0.0
var _m_to: float = 0.0
var _m_cur: float = 0.0
var _m_t: float = 0.0
var _m_dur: float = MASTERY_DUR_MIN
var _m_level_shown: int = 0
var _shard_from: float = 0.0
var _shard_to: float = 0.0
var _shard_cur: float = 0.0
var _anim_done: bool = true
var _flash: float = 0.0
var _floaters: Array = []
var _levelups_played: int = 0
var _free_final: int = 0
var _sfx: AudioStreamPlayer = null
var _tree_view: GDScript = null
var _path_screen: GDScript = null
var _picks: Dictionary = {}
var _flame: Control = null
var _flame_foot: Vector2 = Vector2.ZERO
var _flame_on: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(W, H)
	set_process(not _anim_done)
	_build_flame()
	_rebuild_chips()


func set_summary(summary: Dictionary, results: Dictionary) -> void:
	_summary = summary.duplicate()
	_results = results.duplicate(true)
	_shard_total = MetaProgress.shards()
	_refresh_own()
	_sync_progress()
	_ensure_local_report()
	queue_redraw()


func set_page(p: int) -> void:
	page = clampi(p, 0, PAGE_COUNT - 1)
	_update_chips()
	if _flame != null:
		_flame.queue_redraw()
	queue_redraw()


func _sync_progress() -> void:
	var gained: int = maxi(0, int(_results.get("mastery", 0)))
	var after: float = float(MetaProgress.mastery_xp())
	var shards: float = float(_shards())
	if _m_base < 0.0:
		_m_base = maxf(0.0, after - gained)
		_m_cur = _m_base
		_m_level_shown = MetaUpgrades.level_for_xp(int(_m_base))
		_shard_cur = 0.0
		_m_t = -MASTERY_DELAY
	elif is_equal_approx(after, _m_to) and is_equal_approx(shards, _shard_to):
		return
	else:
		_m_t = 0.0
	_m_from = _m_cur
	_shard_from = _shard_cur
	_m_to = maxf(after, _m_cur)
	_shard_to = shards
	_picks = MetaUpgrades.path_picks()
	_free_final = 0 if MetaUpgrades.path_mode else MetaUpgrades.points_free()
	var lv_gain: int = MetaUpgrades.level_for_xp(int(_m_to)) - MetaUpgrades.level_for_xp(int(_m_from))
	_m_dur = clampf(MASTERY_DUR_MIN + MASTERY_DUR_PER_LEVEL * lv_gain, MASTERY_DUR_MIN, MASTERY_DUR_MAX)
	_anim_done = false
	if not UiAnim.is_enabled():
		_finish_anim()
	set_process(true)


func _process(delta: float) -> void:
	if _anim_done and _flash <= 0.0 and _floaters.is_empty():
		set_process(false)
		return
	_flash = maxf(0.0, _flash - delta * 2.0)
	for f: Dictionary in _floaters:
		f["t"] = float(f["t"]) + delta
	_floaters = _floaters.filter(func(f: Dictionary) -> bool: return float(f["t"]) < FLOAT_LIFE)
	if not _anim_done and page == PAGE_SUMMARY and is_visible_in_tree():
		_m_t += delta
		var k: float = clampf(_m_t / _m_dur, 0.0, 1.0)
		_m_cur = lerpf(_m_from, _m_to, k * k * (3.0 - 2.0 * k))
		var ks: float = clampf(_m_t / SHARD_DUR, 0.0, 1.0)
		_shard_cur = lerpf(_shard_from, _shard_to, 1.0 - pow(1.0 - ks, 3.0))
		_check_level_up()
		if k >= 1.0 and ks >= 1.0:
			_finish_anim()
	queue_redraw()


func _finish_anim() -> void:
	_m_cur = _m_to
	_shard_cur = _shard_to
	_check_level_up()
	_anim_done = true


func _check_level_up() -> void:
	var lv: int = MetaUpgrades.level_for_xp(int(_m_cur))
	if lv <= _m_level_shown:
		return
	var n: int = lv - _m_level_shown
	_m_level_shown = lv
	_flash = 1.0
	if not MetaUpgrades.path_mode:
		_floaters.append({"t": 0.0, "text": Loc.t("+%d puan") % (n * MetaUpgrades.POINTS_PER_LEVEL)})
	elif lv / MetaUpgrades.PATH_GATE_STEP > (lv - n) / MetaUpgrades.PATH_GATE_STEP:
		_floaters.append({"t": 0.0, "text": Loc.t("Yeni sıra!")})
	_play_level_sfx()


func _play_level_sfx() -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if _sfx == null:
		_sfx = AudioStreamPlayer.new()
		_sfx.name = "MasterySfx"
		_sfx.process_mode = Node.PROCESS_MODE_ALWAYS
		_sfx.stream = LEVEL_UP_STREAM
		_sfx.volume_db = LEVEL_UP_DB
		add_child(_sfx)
	_sfx.pitch_scale = minf(1.0 + 0.05 * _levelups_played, 1.3)
	_levelups_played += 1
	_sfx.play()


func _lv_base() -> int:
	return MetaUpgrades.level_for_xp(int(maxf(_m_base, 0.0)))


func _lv_final() -> int:
	return MetaUpgrades.level_for_xp(int(_m_to))


func set_team(stats_by_peer: Dictionary, char_by_peer: Dictionary, my_peer: int, details: Dictionary = {}) -> void:
	_my_peer = my_peer
	var keep: Dictionary = {}
	for p: Dictionary in _team:
		if not (p["rep"] as Dictionary).is_empty():
			keep[int(p["peer"])] = p["rep"]
	_team.clear()
	for peer in stats_by_peer.keys():
		var e: Dictionary = stats_by_peer[peer]
		var rep: Dictionary = details.get(peer, keep.get(int(peer), {}))
		var cid: int = int(char_by_peer.get(peer, int(rep.get("char", -1))))
		var d: Dictionary = Characters.get_def(cid) if cid >= 0 else {}
		_team.append({"peer": int(peer), "name": str(e.get("name", "?")), "cname": str(d.get("name", "")), "cid": cid,
				"tex": _portrait(str(d.get("portrait", ""))), "dealt": float(e.get("dealt", 0.0)), "taken": float(e.get("taken", 0.0)),
				"kills": int(e.get("kills", 0)), "me": int(peer) == my_peer, "rep": rep})
	_team.sort_custom(func(a, b): return float(a["dealt"]) > float(b["dealt"]))
	if _entry(_sel_peer).is_empty():
		_sel_peer = my_peer
	_ensure_local_report()
	_rebuild_chips()
	queue_redraw()


func _ensure_local_report() -> void:
	for p: Dictionary in _team:
		if p["me"] and (p["rep"] as Dictionary).is_empty():
			var pl: Node = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
			p["rep"] = MatchReport.build_local(pl)
	_prepare_icons()


func _refresh_own() -> void:
	_own_weapons = DamageStats.weapon_rows().slice(0, MAX_OWN_WEAPONS)
	for w: Dictionary in _own_weapons:
		w["tex"] = WeaponCatalogScript.icon(str(w["key"]))
	_own_skills = DamageStats.skill_rows(GameManager.selected_char_id)
	for sk: Dictionary in _own_skills:
		sk["tex"] = _tex(str(sk.get("icon", "")))


func _portrait(path: String) -> Texture2D:
	return _tex(path)


func _tex(path: String) -> Texture2D:
	if path == "":
		return null
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex_cache[path]


func _icon(kind: String, key: String) -> Texture2D:
	var ck: String = kind + ":" + key
	if not _tex_cache.has(ck):
		var t: Texture2D = null
		match kind:
			"w":
				t = WeaponCatalogScript.icon(key)
			"i":
				t = ItemsScript.icon(key)
			"p":
				t = PetCatalogScript.icon(key)
		_tex_cache[ck] = t
	return _tex_cache[ck]


func _prepare_icons() -> void:
	for p: Dictionary in _team:
		var rep: Dictionary = p["rep"]
		for r: Array in rep.get("weapons", []):
			_icon("w", str(r[0]))
		for r: Array in rep.get("gear_w", []):
			_icon("w", str(r[0]))
		for r: Array in rep.get("items", []):
			_icon("i", str(r[0]))
		if str(rep.get("pet", "")) != "":
			_icon("p", str(rep["pet"]))
		for r: Array in rep.get("skills", []):
			_tex(str(MatchReport.slot_display(rep, str(r[0]))[1]))
		_tex(str(MatchReport.slot_display(rep, "f")[1]))
	for d: Array in MatchReport.STAT_DEFS:
		_tex(STAT_ICON_DIR + str(d[2]) + ".png")
	_tex(DarkKit.COIN_PATH)


func _entry(peer: int) -> Dictionary:
	for p: Dictionary in _team:
		if int(p["peer"]) == peer:
			return p
	return {}


func _sel() -> Dictionary:
	var e: Dictionary = _entry(_sel_peer)
	if e.is_empty():
		e = _entry(_my_peer)
	if e.is_empty() and not _team.is_empty():
		e = _team[0]
	return e


func _sel_rep() -> Dictionary:
	var e := _sel()
	return e.get("rep", {}) if not e.is_empty() else {}


func _chips_on() -> bool:
	return _team.size() > 1 and (page == PAGE_DAMAGE or page == PAGE_GEAR)


func _content_top() -> float:
	return CHIP_H + 12.0 if _chips_on() else 0.0


func _rebuild_chips() -> void:
	if not is_inside_tree():
		return
	if _chips == null:
		_chips = HBoxContainer.new()
		_chips.name = "PlayerChips"
		_chips.add_theme_constant_override("separation", 10)
		_chips.position = Vector2.ZERO
		add_child(_chips)
		_kit = DarkKit.new(DarkKit.PAL_SLATE)
	for c in _chips.get_children():
		c.queue_free()
	for p: Dictionary in _team:
		var b := Button.new()
		b.name = "Chip%d" % int(p["peer"])
		b.text = str(p["name"]) + ("  ·  " + str(p["cname"]) if str(p["cname"]) != "" else "")
		b.custom_minimum_size = Vector2(0, CHIP_H)
		b.set_meta(&"peer", int(p["peer"]))
		b.pressed.connect(_on_chip.bind(int(p["peer"])))
		_chips.add_child(b)
	var us: Node = get_node_or_null(^"/root/UISound")
	if us and us.has_method("connect_all_buttons"):
		us.call("connect_all_buttons", _chips)
	_update_chips()


func _on_chip(peer: int) -> void:
	_sel_peer = peer
	_update_chips()
	queue_redraw()


func _update_chips() -> void:
	if _chips == null:
		return
	_chips.visible = _chips_on()
	var cur: int = int(_sel().get("peer", -1))
	for b in _chips.get_children():
		if b is Button and not b.is_queued_for_deletion():
			_kit.btn_style(b, "tab_on" if int(b.get_meta(&"peer", -2)) == cur else "ghost")
			(b as Button).add_theme_font_size_override("font_size", 32)
			(b as Button).add_theme_constant_override("h_separation", 0)


func _reward_lines(with_mastery: bool = true) -> Array:
	var out: Array = []
	var mxp: int = int(_results.get("mastery", 0))
	if mxp > 0 and with_mastery:
		out.append(["star", RunSummaryUI.mastery_text(mxp), HT.GOOD])
	for key in _results.get("records", []):
		var label: String = str(RunRecords.RECORD_LABELS.get(key, key))
		var value: String = RunSummaryUI.record_value_text(str(key), _summary)
		out.append(["star", Loc.t("Yeni rekor · %s") % label + (": " + value if value != "" else ""), HT.PRICE])
	for id in _results.get("achievements", []):
		var d: Dictionary = Achievements.def_of(str(id))
		var desc: String = str(d.get("desc", "")).trim_suffix(".")
		out.append(["check", Loc.t("Başarım · %s") % d.get("name", id) + (" (%s)" % desc if desc != "" else ""), HT.GOOD])
	for id in _results.get("contracts", []):
		var cd: Dictionary = ContractsScript.def_of(str(id))
		out.append(["check", Loc.t("Görev · %s") % ContractsScript.title_of(cd) + Loc.t(" (+%d, panodan al)") % int(cd.get("shards", 0)), HT.GOOD])
	for q: Dictionary in _results.get("quests", []):
		var kalip: String = Loc.t("Günlük görev · %s") if str(q["period"]) == MenuQuestsScript.DAY else Loc.t("Haftalık görev · %s")
		out.append(["check", kalip % MenuQuestsScript.text_of(q) + Loc.t(" (+%d, panodan al)") % int(q["shards"]), HT.GOOD])
	for map_id: String in KeyIcon.IDS:
		var n: int = int(GameManager.run_keys.get(map_id, 0))
		if n > 0:
			KeyIcon.texture(map_id)
			out.append(["key:" + map_id, "+%d %s" % [n, KeyIcon.display_name(map_id)], HT.PRICE])
	return out


func _shards() -> int:
	return int(_results.get("shards", 0))


func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), c)


func _frame(rc: Rect2, fill: Color, border: Color, bw: float = 3.0) -> void:
	var x := rc.position.x
	var y := rc.position.y
	var w := rc.size.x
	var h := rc.size.y
	if fill.a > 0.0:
		_r(x + bw, y + bw, w - 2.0 * bw, h - 2.0 * bw, fill)
	_r(x + bw, y, w - 2.0 * bw, bw, border)
	_r(x + bw, y + h - bw, w - 2.0 * bw, bw, border)
	_r(x, y + bw, bw, h - 2.0 * bw, border)
	_r(x + w - bw, y + bw, bw, h - 2.0 * bw, border)


static var _well_sb: StyleBox = null


func _well(rc: Rect2) -> void:
	if _well_sb == null:
		_well_sb = DarkKit.new(DarkKit.PAL_SLATE).sb(HT.INSET, HT.RIM, 3, 6)
	draw_style_box(_well_sb, rc)


func _sprite(rows: Array, pos: Vector2, s: float, cols: Dictionary) -> void:
	for j in rows.size():
		var row: String = rows[j]
		for i in row.length():
			var ch: String = row[i]
			if cols.has(ch):
				_r(pos.x + i * s, pos.y + j * s, s, s, cols[ch])


static func draw_skull(ci: CanvasItem, pos: Vector2, s: float, fill: int = 2, red: bool = false) -> void:
	SkullIcon.draw_fit(ci, pos + Vector2(4.5, 4.5) * s, 9.0 * s, fill, red)


static func draw_crown(ci: CanvasItem, pos: Vector2, s: float) -> void:
	var cols := {"O": HT.OUTLINE, "Y": HT.PRICE, "H": Color("#c48a3a"), "R": Color("#d9574a")}
	for j in CROWN.size():
		var row: String = CROWN[j]
		for i in row.length():
			if cols.has(row[i]):
				ci.draw_rect(Rect2(pos.x + i * s, pos.y + j * s, s, s), cols[row[i]])


func _skull(pos: Vector2, s: float, fill: int = 2, red: bool = false) -> void:
	draw_skull(self, pos, s, fill, red)


func _tier_grid(c: Vector2, s: float) -> void:
	var tier: int = int(_summary.get("tier", 1))
	var fills: Array = Array(TierDisplay.skull_fills(tier))
	var cw := 9.0 * s
	var g := 3.0
	var x0 := c.x - (3.0 * cw + 2.0 * g) * 0.5
	var y0 := c.y - (2.0 * cw + g) * 0.5
	for k in fills.size():
		@warning_ignore("integer_division")
		_skull(Vector2(x0 + (k % 3) * (cw + g), y0 + (k / 3) * (cw + g)), s, int(fills[k]), tier >= TierDisplay.FINAL_TIER)


func _glyph_size(key: String, s: float) -> Vector2:
	if key.begins_with("key:"):
		return Vector2(KeyIcon.ART, KeyIcon.ART)
	match key:
		"hg":
			return Vector2(13, 18) * s
		"skull", "star", "check":
			return Vector2(9, 9) * s
		"crown":
			return Vector2(11, 8) * s
		"soul":
			return Vector2.ONE * DK.ShardIcon.side_for(11.0 * s)
		"dmg", "shield":
			return Vector2(24, 24) * s
	return Vector2.ZERO


func _glyph(key: String, c: Vector2, s: float) -> void:
	var sz := _glyph_size(key, s)
	var p := Vector2(roundf(c.x - sz.x * 0.5), roundf(c.y - sz.y * 0.5))
	if key.begins_with("key:"):
		KeyIcon.paint(self, p, sz.y, key.substr(4))
		return
	match key:
		"hg":
			_sprite(HOURGLASS, p, s, {"O": HT.OUTLINE, "W": HT.RIM_HI, "H": Color(1, 1, 1, 0.5),
					"G": Color(0.75, 0.85, 0.9, 0.3), "g": Color(0.55, 0.7, 0.8, 0.14), "S": Color("#e8b860")})
		"skull":
			_skull(p, s)
		"star":
			_sprite(STAR, p, s, {"O": HT.OUTLINE, "Y": HT.PRICE})
		"check":
			_sprite(CHECK, p, s, {"O": HT.OUTLINE, "G": Color("#5f9a3c"), "W": Color("#f3f0d8")})
		"crown":
			draw_crown(self, p, s)
		"soul":
			DK.ShardIcon.paint(self, p, sz.y)
		"dmg":
			draw_texture_rect(ICON_DMG, Rect2(p, sz), false)
		"shield":
			draw_texture_rect(ICON_SHIELD, Rect2(p, sz), false)


func _tw(s: String, size: int) -> float:
	return FONT.get_string_size(atr(s), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _txt(s: String, pos: Vector2, size: int, c: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	s = atr(s)
	var u: float = minf(size / 8.0, 3.0)
	var base := Vector2(roundf(pos.x), roundf(pos.y + FONT.get_ascent(size)))
	draw_string(FONT, base + Vector2(u, u), s, align, width, size, Color(HT.OUTLINE, 0.9))
	draw_string(FONT, base, s, align, width, size, c)


func _mid_y(y: float, size: int) -> float:
	return y + FONT.get_ascent(size) - size * 0.42


func _bar(rc: Rect2, frac: float, fill: Color) -> void:
	_frame(rc, HT.INSET, HT.OUTLINE, 3.0)
	var inner := rc.grow(-3.0)
	var w := roundf(inner.size.x * clampf(frac, 0.0, 1.0))
	_r(inner.position.x, inner.position.y, w, inner.size.y, fill)
	_r(inner.position.x, inner.position.y, w, 3.0, fill.lightened(0.35))


func _divider(xa: float, xb: float, y: float) -> void:
	_r(xa, y, xb - xa, 3, Color(HT.OUTLINE, 0.8))
	_r(xa, y + 3, xb - xa, 3, Color(HT.RIM_HI, 0.3))
	_sprite(DIAMOND, Vector2(roundf((xa + xb) * 0.5) - 10, y - 8), 3.0, {"O": HT.OUTLINE, "A": HT.ACCENT})


static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func _num(s: String, pos: Vector2, size: int, c: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var u: float = 2.0 if size <= 18 else 3.0
	var base := Vector2(roundf(pos.x), roundf(pos.y + NUM_FONT.get_ascent(size)))
	draw_string(NUM_FONT, base + Vector2(u, u), s, align, width, size, Color(HT.OUTLINE, 0.9))
	draw_string(NUM_FONT, base, s, align, width, size, c)


func _ntw(s: String, size: int) -> float:
	return NUM_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _fit(s: String, size: int, maxw: float) -> String:
	s = atr(s)
	if _tw(s, size) <= maxw:
		return s
	while s.length() > 1 and _tw(s + "..", size) > maxw:
		s = s.substr(0, s.length() - 1)
	return s.strip_edges() + ".."


func _panel(rc: Rect2, title: String, note: String = "") -> void:
	_well(rc)
	_txt(title, Vector2(rc.position.x + 20, rc.position.y + 12), 32, HT.DIM)
	if note != "":
		_txt(note, Vector2(rc.end.x - 420, rc.position.y + 12), 32, HT.DIM, HORIZONTAL_ALIGNMENT_RIGHT, 400)


func _icon_box(rc: Rect2, tex: Texture2D, border: Color = HT.RIM, fill: Color = HT.STRIPE) -> void:
	_frame(rc, fill, border, 3.0)
	if tex == null:
		return
	var ts := tex.get_size()
	var room: float = rc.size.x - 12.0
	var sc: float = maxf(1.0, floorf(room / maxf(ts.x, ts.y)))
	if maxf(ts.x, ts.y) * sc > room:
		sc = room / maxf(ts.x, ts.y)
	var ds := ts * sc
	draw_texture_rect(tex, Rect2((rc.get_center() - ds * 0.5).round(), ds), false)


func _tier_col(t: int) -> Color:
	return DarkKit.ENCH_COL[clampi(t, 0, DarkKit.ENCH_COL.size() - 1)] if t >= 2 else HT.RIM


func _rep_num(rep: Dictionary, key: String) -> String:
	return fmt(int(round(float(rep[key])))) if rep.has(key) else "-"


func _minutes() -> float:
	return maxf(float(_summary.get("time", 0.0)) / 60.0, 1.0 / 60.0)


func _draw() -> void:
	match page:
		PAGE_SCORE:
			_draw_score()
		PAGE_DAMAGE:
			_draw_damage()
		PAGE_GEAR:
			_draw_gear()
		_:
			_draw_summary()


func _draw_summary() -> void:
	_draw_tiles(Rect2(0, 0, W, TILE_H))
	_draw_mastery(Rect2(0, TILE_H + GAP, W, 200))
	var by: float = TILE_H + GAP + 200 + GAP
	var bh: float = H - by
	_draw_shard_well(Rect2(0, by, 360, bh))
	_draw_highlights(Rect2(360 + GAP, by, 760, bh))
	_draw_rewards(Rect2(360 + 760 + 2 * GAP, by, W - 360 - 760 - 2 * GAP, bh))


func _tiles() -> Array:
	var kills: int = int(_summary.get("kills", 0))
	var dealt: float = 0.0
	for p in _team:
		dealt += float(p["dealt"])
	if _team.size() > 1:
		kills = 0
		for p in _team:
			kills += int(p["kills"])
	var out: Array = [["hg", "SÜRE", RunSummaryUI.format_time(float(_summary.get("time", 0.0)))],
			["tier", "KADEME", str(int(_summary["wave"]))] if int(_summary.get("wave", 0)) > 0 \
			else ["tier", "KADEME", TierDisplay.to_roman(int(_summary.get("tier", 1)))]]
	if int(_summary.get("layer", 0)) > 0 and int(_summary.get("wave", 0)) <= 0:
		out.append(["star", "SONSUZ KAT", str(int(_summary["layer"]))])
	out.append(["star", "SEVİYE", str(int(_summary.get("level", 1)))])
	out.append(["skull", "ÖLDÜRME", fmt(kills)])
	out.append(["dmg", "TAKIM HASARI" if _team.size() > 1 else "VERİLEN HASAR", DamageStats.fmt(dealt)])
	return out


func _draw_tiles(area: Rect2) -> void:
	var tl := _tiles()
	var tw_ := floorf((area.size.x - (tl.size() - 1) * GAP) / tl.size())
	for i in tl.size():
		var t: Array = tl[i]
		var rc := Rect2(area.position.x + i * (tw_ + GAP), area.position.y, tw_, area.size.y)
		_well(rc)
		var ic := Vector2(rc.position.x + 52, rc.get_center().y)
		match t[0]:
			"hg":
				_glyph("hg", ic, 3.0)
			"tier":
				_tier_grid(ic, 2.0)
			"dmg":
				_glyph("dmg", ic, 2.0)
			_:
				_glyph(t[0], ic, 5.0)
		_txt(t[1], Vector2(rc.position.x + 100, rc.position.y + 10), 32, HT.DIM)
		_txt(t[2], Vector2(rc.position.x + 100, rc.position.y + 44), 48, HT.ACCENT if t[0] == "tier" else HT.TEXT)


func _road_start(lv: int) -> int:
	return mini(lv - lv % ROAD_STEPS, maxi(0, MetaUpgrades.level_cap() - ROAD_STEPS))


func _level_pos(xp: float) -> float:
	var lv: int = MetaUpgrades.level_for_xp(int(xp))
	if lv >= MetaUpgrades.level_cap():
		return float(lv)
	var lo: int = MetaUpgrades.xp_for_level(lv)
	return lv + clampf((xp - lo) / maxf(float(MetaUpgrades.xp_for_level(lv + 1) - lo), 1.0), 0.0, 1.0)


func _draw_mastery(rc: Rect2) -> void:
	_well(rc)
	var x := rc.position.x
	var y := rc.position.y
	if _flash > 0.0:
		_frame(rc.grow(-3.0), Color(HT.ACCENT, 0.06 * _flash), Color(HT.ACCENT, _flash), 3.0)
	var cap: int = MetaUpgrades.level_cap()
	var lv: int = MetaUpgrades.level_for_xp(int(_m_cur))
	var at_cap: bool = lv >= cap
	_tree_script().call("draw_face", self, GameManager.selected_char_id, Rect2(x + 33, y + 46, 108, 108), HT.ACCENT)
	var tx := x + 177.0
	var sx := rc.end.x - ROAD_SIDE_W
	var gold: Font = WoodFont.font("gold")
	var head: String = Loc.t("Ustalık %d") % lv
	draw_string(gold, Vector2(tx, y + 60), head, HORIZONTAL_ALIGNMENT_LEFT, -1, WoodFont.SIZE)
	var head_w: float = gold.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, WoodFont.SIZE).x
	var gained: int = int(round(_m_cur - maxf(_m_base, 0.0)))
	_txt(Loc.t("+%s Ustalık Puanı") % fmt(gained), Vector2(tx + head_w + 27, y + 31), 32, HT.GOOD if gained > 0 else HT.DIM)
	var lv_up: int = lv - _lv_base()
	if lv_up > 0:
		var up_s := Loc.t("SEVİYE ATLADIN!") if lv_up == 1 else Loc.t("+%d SEVİYE!") % lv_up
		_txt(up_s, Vector2(sx - 527, y + 31), 32, HT.PRICE.lerp(Color.WHITE, _flash * 0.6), HORIZONTAL_ALIGNMENT_RIGHT, 500)
	_draw_road(Rect2(tx, y + 93, sx - 27.0 - tx, ROAD_NODE), lv)
	var note: String = Loc.t("AZAMİ SEVİYE")
	if not at_cap:
		var lo: int = MetaUpgrades.xp_for_level(lv)
		note = Loc.t("%s / %s Ustalık Puanı") % [fmt(int(_m_cur) - lo), fmt(MetaUpgrades.xp_for_level(lv + 1) - lo)]
	_txt(note, Vector2(tx, y + 153), 32, HT.PRICE if at_cap else HT.DIM)
	_r(sx - 3, y + 18, 3, rc.size.y - 36, Color(HT.OUTLINE, 0.8))
	_r(sx, y + 18, 3, rc.size.y - 36, Color(HT.RIM_HI, 0.25))
	var side := Rect2(sx + 15, y, ROAD_SIDE_W - 33, rc.size.y)
	if MetaUpgrades.path_mode:
		_draw_next_row(side, lv)
	else:
		_draw_free_points(side, lv)
	for f: Dictionary in _floaters:
		var ft: float = float(f["t"]) / FLOAT_LIFE
		_txt(str(f["text"]), Vector2(side.position.x, roundf(y + 54 - 40.0 * ft)), 32, Color(HT.GOOD, 1.0 - ft * ft),
				HORIZONTAL_ALIGNMENT_CENTER, side.size.x)


func _draw_road(rc: Rect2, lv: int) -> void:
	var start: int = _road_start(lv)
	var seg: float = floorf((rc.size.x - ROAD_NODE * (ROAD_STEPS + 1)) / (ROAD_STEPS * 3.0)) * 3.0
	var pitch: float = seg + ROAD_NODE
	var cur: float = _level_pos(_m_cur)
	var base: float = _level_pos(maxf(_m_base, 0.0))
	var by: float = rc.position.y + (ROAD_NODE - ROAD_BAR) * 0.5
	for i in ROAD_STEPS:
		var bx: float = rc.position.x + ROAD_NODE + i * pitch
		_r(bx - 3, by, seg + 6, ROAD_BAR, HT.RIM)
		_r(bx - 3, by + 3, seg + 6, ROAD_BAR - 6, HT.OUTLINE)
		_r(bx, by + 6, seg, ROAD_BAR - 9, HT.STRIPE)
		var w: float = roundf(seg * clampf(cur - start - i, 0.0, 1.0) / 3.0) * 3.0
		var old: float = roundf(seg * clampf(base - start - i, 0.0, 1.0) / 3.0) * 3.0
		_road_fill(Rect2(bx, by + 3, w, ROAD_BAR - 6), HT.FILL_NEW)
		_road_fill(Rect2(bx, by + 3, minf(old, w), ROAD_BAR - 6), HT.FILL_OLD)
	for i in ROAD_STEPS + 1:
		var at: int = start + i
		var node := Rect2(rc.position.x + i * pitch, rc.position.y, ROAD_NODE, ROAD_NODE)
		var on: bool = lv >= at
		var fresh: bool = on and at > _lv_base()
		_frame(node, HT.OUTLINE, HT.OUTLINE, 3.0)
		var face: Color = HT.FILL_NEW if fresh else (HT.FILL_OLD if on else HT.STRIPE)
		if at == lv and _flash > 0.0:
			face = face.lerp(Color.WHITE, _flash * 0.7)
		_frame(node.grow(-3.0), face, face.lightened(0.3) if on else HT.RIM_HI, 3.0)
		var s := str(at)
		var ink: Color = HT.TEXT if on and not fresh else (HT.ON_GOLD if on else HT.DIM)
		draw_string(NUM_FONT, Vector2(roundf(node.get_center().x - _ntw(s, 18) * 0.5), node.position.y + 29), s,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
	var k: float = clampf(cur - start, 0.0, float(ROAD_STEPS))
	var whole: int = mini(int(k), ROAD_STEPS - 1)
	_flame_foot = Vector2(rc.position.x + ROAD_NODE + whole * pitch + roundf(seg * (k - whole) / 3.0) * 3.0, by + 6.0)
	_flame_on = k > float(whole) and k < float(ROAD_STEPS)


func _road_fill(rc: Rect2, col: Color) -> void:
	if rc.size.x <= 0.0:
		return
	_r(rc.position.x, rc.position.y, rc.size.x, rc.size.y, col)
	_r(rc.position.x, rc.position.y, rc.size.x, 3, col.lightened(0.35))
	_r(rc.position.x, rc.end.y - 3, rc.size.x, 3, col.darkened(0.25))


func _open_rows(lv: int) -> int:
	return mini(MetaUpgrades.PATH_ROWS.size(), lv / MetaUpgrades.PATH_GATE_STEP)


func _shown_row(lv: int) -> int:
	var open_n: int = _open_rows(lv)
	for i in open_n:
		if not _picks.has(i):
			return i
	return open_n


func _draw_next_row(rc: Rect2, lv: int) -> void:
	var rows: int = MetaUpgrades.PATH_ROWS.size()
	var open_n: int = _open_rows(lv)
	var row: int = _shown_row(lv)
	var ready: bool = row < open_n
	var fresh: bool = open_n > _open_rows(_lv_base())
	_txt("Yeni sıra!" if ready and fresh else "Ruh Yolu", Vector2(rc.position.x, rc.position.y + 14), 32, HT.ACCENT if ready else HT.DIM,
			HORIZONTAL_ALIGNMENT_CENTER, rc.size.x)
	if row >= rows:
		row = rows - 1
	var nodes: Array = MetaUpgrades.PATH_ROWS[row]["nodes"]
	var x0: float = roundf(rc.get_center().x - (nodes.size() * ROW_ICON + (nodes.size() - 1) * 12.0) * 0.5)
	for i in nodes.size():
		var box := Rect2(x0 + i * (ROW_ICON + 12.0), rc.position.y + 60, ROW_ICON, ROW_ICON)
		_frame(box, HT.RIM_LO if ready else HT.PIT, HT.ACCENT if ready else HT.RIM, 3.0)
		var tex: Texture2D = _node_icon(str(nodes[i]))
		if tex != null:
			draw_texture_rect(tex, Rect2(box.position + Vector2(15, 15), Vector2(48, 48)), false, Color(1, 1, 1, 1.0 if ready else 0.45))
	var note: String = Loc.t("Yolun sonu")
	if ready:
		note = Loc.t("%d sıra seçimini bekliyor") % (open_n - _picks_open(open_n))
	elif open_n < rows:
		note = Loc.t("Yeni sıraya %d seviye") % (MetaUpgrades.path_row_level(open_n) - lv)
	_txt(_fit(note, 32, rc.size.x), Vector2(rc.position.x, rc.position.y + 153), 32, HT.GOOD if ready else HT.DIM,
			HORIZONTAL_ALIGNMENT_CENTER, rc.size.x)


func _picks_open(open_n: int) -> int:
	var n: int = 0
	for i in open_n:
		if _picks.has(i):
			n += 1
	return n


func _tree_script() -> GDScript:
	if _tree_view == null:
		_tree_view = load("res://scripts/ruh_tree_view.gd") as GDScript
	return _tree_view


func _node_icon(id: String) -> Texture2D:
	return _tree_script().call("icon_texture", str(MetaUpgrades.node(id).get("icon", ""))) as Texture2D


func _draw_free_points(rc: Rect2, lv: int) -> void:
	var free: int = maxi(0, _free_final - (_lv_final() - lv) * MetaUpgrades.POINTS_PER_LEVEL)
	_txt("GELİŞİM PUANI", rc.position + Vector2(0, 14), 32, HT.DIM, HORIZONTAL_ALIGNMENT_CENTER, rc.size.x)
	_txt(str(free), rc.position + Vector2(0, 74), 48, HT.GOOD if free > 0 else HT.TEXT, HORIZONTAL_ALIGNMENT_CENTER, rc.size.x)
	_txt("Ruh Ağacı'nda harca" if free > 0 else "Ruh Ağacı", rc.position + Vector2(0, 150), 32, HT.DIM, HORIZONTAL_ALIGNMENT_CENTER, rc.size.x)


func _build_flame() -> void:
	_flame = Control.new()
	_flame.name = "MasteryFlame"
	_flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flame.draw.connect(_draw_flame)
	add_child(_flame)
	var timer := Timer.new()
	timer.name = "FlameTimer"
	timer.wait_time = FLAME_TICK
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if page == PAGE_SUMMARY and is_visible_in_tree():
			_flame.queue_redraw())
	_flame.add_child(timer)


func _draw_flame() -> void:
	if page != PAGE_SUMMARY or not _flame_on:
		return
	_flame.draw_set_transform(Vector2.ZERO, 0.0, Vector2(FLAME_PX, FLAME_PX))
	if _path_screen == null:
		_path_screen = load("res://scripts/ruh_yolu_screen.gd") as GDScript
	_path_screen.call("draw_flame", _flame, _flame_foot / FLAME_PX, SOUL_FLAME, Time.get_ticks_msec() / 1000.0)
	_flame.draw_set_transform(Vector2.ZERO)


func _draw_shard_well(rc: Rect2) -> void:
	_panel(rc, "RUH KIYMIĞI")
	var cy := rc.position.y + HEAD + (rc.size.y - HEAD) * 0.5 - 8.0
	_glyph("soul", Vector2(rc.position.x + 76, cy), 6.0)
	_txt("+%d" % int(round(_shard_cur)), Vector2(rc.position.x + 148, cy - 50), 48, SOUL_L)
	_txt(Loc.t("Toplam: %s") % fmt(_shard_total), Vector2(rc.position.x + 148, cy + 6), 32, HT.DIM)


func _metric(p: Dictionary, kind: String) -> float:
	var rep: Dictionary = p.get("rep", {})
	match kind:
		"support":
			return float(rep.get("heal", 0.0)) + float(rep.get("shield", 0.0)) + float(rep.get("prevented", 0.0))
		"gold":
			return float(rep.get("gold", 0.0))
	return float(p.get(kind, 0.0))


func _best_by(kind: String) -> Dictionary:
	var b: Dictionary = _team[0]
	for p: Dictionary in _team:
		if _metric(p, kind) > _metric(b, kind):
			b = p
	return b


func _highlights() -> Array:
	var out: Array = []
	if _team.size() > 1:
		var pd: Dictionary = _best_by("dealt")
		out.append(["EN ÇOK HASAR", pd["tex"], "", pd["name"], DamageStats.fmt(_metric(pd, "dealt")), DMG])
		var pk: Dictionary = _best_by("kills")
		out.append(["EN ÇOK ÖLDÜRME", pk["tex"], "", pk["name"], fmt(int(_metric(pk, "kills"))), HT.TEXT])
		var pt: Dictionary = _best_by("taken")
		out.append(["EN ÇOK TANK", pt["tex"], "", pt["name"], DamageStats.fmt(_metric(pt, "taken")), TANK])
		var ps: Dictionary = _best_by("support")
		if _metric(ps, "support") > 0.0:
			out.append(["EN ÇOK DESTEK", ps["tex"], "", ps["name"], DamageStats.fmt(_metric(ps, "support")), HT.GOOD])
		else:
			var pg: Dictionary = _best_by("gold")
			out.append(["EN ÇOK ALTIN", pg["tex"], "", pg["name"], fmt(int(_metric(pg, "gold"))), HT.PRICE])
		return out
	var rep: Dictionary = _sel_rep()
	var ws: Array = rep.get("weapons", [])
	if not ws.is_empty():
		out.append(["EN GÜÇLÜ SİLAHIN", _icon("w", str(ws[0][0])), "", DamageStats.weapon_name(str(ws[0][0])),
				Loc.t("%s hasar") % DamageStats.fmt(float(ws[0][1])), DMG])
	var bs: Array = []
	var bsv: float = 0.0
	for r: Array in rep.get("skills", []):
		var v: float = float(r[1]) + float(r[2]) + float(r[3])
		if str(r[0]) != "diger" and v > bsv:
			bsv = v
			bs = r
	if not bs.is_empty():
		var sd: Array = MatchReport.slot_display(rep, str(bs[0]))
		var val: String = Loc.t("%s hasar") % DamageStats.fmt(float(bs[1])) if float(bs[1]) >= float(bs[2]) + float(bs[3]) \
				else Loc.t("%s can/kalkan") % DamageStats.fmt(float(bs[2]) + float(bs[3]))
		out.append(["EN GÜÇLÜ YETENEĞİN", _tex(str(sd[1])), "", str(sd[0]), val, DMG if float(bs[1]) >= float(bs[2]) + float(bs[3]) else HT.GOOD])
	var tb: Array = rep.get("taken_by", [])
	if not tb.is_empty():
		out.append(["EN ÇOK VURAN", null, "skull", _family_name(str(tb[0][0])), Loc.t("%s hasar") % DamageStats.fmt(float(tb[0][1])), TANK])
	if int(rep.get("hits", 0)) > 0:
		out.append(["KRİTİK ORANI", null, "dmg", Loc.t("%s isabet") % fmt(int(rep["hits"])),
				"%%%d" % int(round(100.0 * float(rep.get("crits", 0)) / float(rep["hits"]))), HT.PRICE])
	return out


func _draw_highlights(rc: Rect2) -> void:
	_panel(rc, "ÖNE ÇIKANLAR" if _team.size() > 1 else "BU OYUNDA")
	var hl := _highlights()
	if hl.is_empty():
		_txt("Henüz veri yok", Vector2(rc.position.x, rc.get_center().y), 32, HT.DIM, HORIZONTAL_ALIGNMENT_CENTER, rc.size.x)
		return
	var cw := floorf((rc.size.x - 40.0 - 12.0) * 0.5)
	var ch := floorf((rc.size.y - HEAD - 16.0 - 12.0) * 0.5)
	for i in mini(hl.size(), 4):
		var h: Array = hl[i]
		@warning_ignore("integer_division")
		var c := Rect2(rc.position.x + 20 + (i % 2) * (cw + 12), rc.position.y + HEAD + (i / 2) * (ch + 12), cw, ch)
		_frame(c, HT.STRIPE, HT.RIM, 3.0)
		var ib := Rect2(c.position.x + 12, c.position.y + roundf((ch - 72) * 0.5), 72, 72)
		if h[1] != null:
			_icon_box(ib, h[1], HT.ACCENT, HT.INSET)
		else:
			_frame(ib, HT.INSET, HT.ACCENT, 3.0)
			if h[2] == "dmg":
				_glyph("dmg", ib.get_center(), 2.0)
			else:
				_glyph(str(h[2]), ib.get_center(), 5.0)
		var tx := ib.end.x + 16
		var tw_ := c.end.x - tx - 12
		_txt(_fit(str(h[0]), 32, tw_), Vector2(tx, c.position.y + 4), 32, HT.DIM)
		_txt(_fit(str(h[3]), 32, tw_), Vector2(tx, c.position.y + 34), 32, HT.TEXT)
		_txt(_fit(str(h[4]), 32, tw_), Vector2(tx, c.position.y + 64), 32, h[5])


func _draw_rewards(rw: Rect2) -> void:
	_panel(rw, "KAZANIMLAR")
	var lines := _reward_lines(false)
	if lines.is_empty():
		_txt("Yeni rekor ya da başarım yok", Vector2(rw.position.x, rw.position.y + HEAD + 20), 32, HT.DIM,
				HORIZONTAL_ALIGNMENT_CENTER, rw.size.x)
		return
	var lx := rw.position.x + 20
	var ly := rw.position.y + HEAD + 4
	for ln: Array in lines:
		if ly + 36 > rw.end.y - 8:
			break
		_glyph(ln[0], Vector2(lx + 14, _mid_y(ly, 32)), 3.0)
		_txt(_fit(str(ln[1]), 32, rw.size.x - 80), Vector2(lx + 44, ly), 32, ln[2])
		ly += 40.0


const SCORE_COLS := [
	["name", "OYUNCU", 16.0, 284.0], ["kills", "ÖLDÜRME", 308.0, 112.0], ["dealt", "VERDİĞİ HASAR", 428.0, 204.0],
	["dpm", "HASAR/DK", 648.0, 128.0], ["taken", "ALDIĞI HASAR", 784.0, 188.0], ["heal", "İYİLEŞTİRME", 988.0, 144.0],
	["shield", "KALKAN", 1140.0, 120.0], ["crit", "KRİTİK", 1268.0, 100.0], ["downs", "DÜŞME", 1376.0, 92.0], ["gold", "ALTIN", 1476.0, 120.0],
]


func _score_val(p: Dictionary, key: String) -> String:
	var rep: Dictionary = p.get("rep", {})
	match key:
		"kills":
			return fmt(int(p["kills"]))
		"dealt":
			return DamageStats.fmt(float(p["dealt"]))
		"dpm":
			return DamageStats.fmt(float(p["dealt"]) / _minutes())
		"taken":
			return DamageStats.fmt(float(p["taken"]))
		"heal", "shield", "gold", "downs":
			return _rep_num(rep, key) if not rep.is_empty() else "-"
		"crit":
			if rep.is_empty() or int(rep.get("hits", 0)) <= 0:
				return "-"
			return "%%%d" % int(round(100.0 * float(rep.get("crits", 0)) / float(rep["hits"])))
	return ""


func _draw_score() -> void:
	var n: int = maxi(_team.size(), 1)
	var mp: bool = _team.size() > 1
	var detail_h: float = (332.0 if n == 1 else 236.0) if n <= 3 else 0.0
	var total_h: float = 60.0 if mp else 0.0
	var rh: float = clampf(floorf((H - 48.0 - total_h - detail_h - (GAP if detail_h > 0.0 else 0.0)) / n) - 6.0, 60.0, 84.0)
	for c: Array in SCORE_COLS:
		_txt(c[1], Vector2(c[2], 4), 32, HT.DIM)
	_r(0, 42, W, 3, Color(HT.OUTLINE, 0.8))
	var ry := 52.0
	if _team.is_empty():
		_txt("Takım istatistikleri bekleniyor...", Vector2(0, ry + 20), 32, HT.DIM, HORIZONTAL_ALIGNMENT_CENTER, W)
		return
	var md := 1.0
	var mt := 1.0
	for p in _team:
		md = maxf(md, float(p["dealt"]))
		mt = maxf(mt, float(p["taken"]))
	for k in _team.size():
		var p: Dictionary = _team[k]
		if p["me"]:
			_r(0, ry, W, rh, HT.STRIPE)
			_r(0, ry, 6, rh, HT.ACCENT)
		elif k % 2 == 1:
			_r(0, ry, W, rh, Color(HT.STRIPE, 0.45))
		var slot: float = rh - 12.0
		var pb := Rect2(16, ry + 6, slot, slot)
		_icon_box(pb, p["tex"], HT.ACCENT if p["me"] else HT.OUTLINE, HT.INSET)
		var nx := pb.end.x + 14
		_txt(_fit(str(p["name"]), 32, 300 - nx - 8), Vector2(nx, ry + roundf(rh * 0.5) - 34), 32, HT.ACCENT if p["me"] else HT.TEXT)
		_txt(_fit(str(p["cname"]), 32, 300 - nx - 8), Vector2(nx, ry + roundf(rh * 0.5) - 2), 32, HT.DIM)
		if k == 0 and mp:
			_glyph("crown", Vector2(pb.end.x - 4, ry + 8), 2.0)
		for c: Array in SCORE_COLS.slice(1):
			var key: String = c[0]
			var s := _score_val(p, key)
			var col: Color = HT.TEXT
			match key:
				"dealt", "dpm":
					col = DMG
				"taken", "shield":
					col = TANK
				"heal":
					col = HT.GOOD
				"gold":
					col = HT.PRICE
			if s == "-":
				col = HT.DIM
			var vy := ry + roundf(rh * 0.5) - (20.0 if key in ["dealt", "taken"] else 12.0)
			_num(s, Vector2(float(c[2]), vy), 18, col)
			if key == "dealt":
				_bar(Rect2(float(c[2]), vy + 28, float(c[3]) - 20, 12), float(p["dealt"]) / md, DMG)
			elif key == "taken":
				_bar(Rect2(float(c[2]), vy + 28, float(c[3]) - 20, 12), float(p["taken"]) / mt, TANK)
		ry += rh + 6.0
	if mp:
		_r(0, ry, W, 3, Color(HT.OUTLINE, 0.8))
		_txt("TAKIM", Vector2(30, ry + 14), 32, HT.ACCENT)
		var tot: Dictionary = {"kills": 0.0, "dealt": 0.0, "taken": 0.0, "heal": 0.0, "shield": 0.0, "downs": 0.0, "gold": 0.0}
		for p: Dictionary in _team:
			for key in ["kills", "dealt", "taken"]:
				tot[key] += float(p[key])
			for key in ["heal", "shield", "downs", "gold"]:
				tot[key] += float((p["rep"] as Dictionary).get(key, 0.0))
		for c: Array in SCORE_COLS.slice(1):
			var key2: String = c[0]
			var s2 := "-"
			if key2 == "dpm":
				s2 = DamageStats.fmt(float(tot["dealt"]) / _minutes())
			elif tot.has(key2):
				s2 = DamageStats.fmt(float(tot[key2]))
			_num(s2, Vector2(float(c[2]), ry + 18), 18, HT.ACCENT if s2 != "-" else HT.DIM)
		ry += total_h
	if detail_h > 0.0:
		_draw_detail_cards(Rect2(0, H - detail_h, W, detail_h), _sel())


func _draw_detail_cards(rc: Rect2, p: Dictionary) -> void:
	var rep: Dictionary = p.get("rep", {})
	_panel(rc, Loc.t("AYRINTI · %s") % str(p.get("name", "")))
	var hits: int = int(rep.get("hits", 0))
	var pt: Array = rep.get("pet_t", [0.0, 0.0, 0.0, 0.0])
	var cards: Array = [
		["İSABET", fmt(hits), HT.TEXT],
		["KRİTİK İSABET", fmt(int(rep.get("crits", 0))), HT.PRICE],
		["ÖLDÜRME / DK", "%.1f" % (float(p.get("kills", 0)) / _minutes()), HT.TEXT],
		["KONTROL UYGULANAN", fmt(int(rep.get("cc", 0))), TANK],
		["ENGELLENEN HASAR", DamageStats.fmt(float(rep.get("prevented", 0.0))), TANK],
		["EVCİL HASARI", DamageStats.fmt(float(pt[0])), DMG],
		["ÖLDÜRME ALTINI", fmt(int(rep.get("gold", 0))), HT.PRICE],
		["ARKADAŞA DESTEK", fmt(int(rep.get("support", 0))), HT.GOOD],
	]
	var item_n := 0
	for r: Array in rep.get("items", []):
		item_n += int(r[1])
	cards.append_array([
		["ORT. İSABET HASARI", DamageStats.fmt(float(rep.get("dealt", 0.0)) / float(maxi(hits, 1))), DMG],
		["KRİTİK ORANI", Loc.pct("%%%d" % roundi(100.0 * float(rep.get("crits", 0)) / float(maxi(hits, 1)))), HT.PRICE],
		["EVCİLİN ENGELLEDİĞİ", DamageStats.fmt(float(pt[3])), TANK],
		["ALINAN EŞYA", fmt(item_n), HT.TEXT],
	])
	var rows: int = 3 if rc.size.y >= 320.0 else 2
	var cw := floorf((rc.size.x - 40.0 - 3 * 12.0) / 4.0)
	var ch := floorf((rc.size.y - HEAD - 16.0 - 12.0 * (rows - 1)) / rows)
	for i in rows * 4:
		var cd: Array = cards[i]
		@warning_ignore("integer_division")
		var c := Rect2(rc.position.x + 20 + (i % 4) * (cw + 12), rc.position.y + HEAD + (i / 4) * (ch + 12), cw, ch)
		_frame(c, HT.STRIPE, HT.RIM, 3.0)
		_txt(cd[0], Vector2(c.position.x + 16, c.position.y + 4), 32, HT.DIM)
		_num(str(cd[1]) if not rep.is_empty() else "-", Vector2(c.position.x + 16, c.position.y + 38), 27, cd[2] if not rep.is_empty() else HT.DIM)


func _draw_damage() -> void:
	var ct := _content_top()
	var rep: Dictionary = _sel_rep()
	var hh: float = H - ct
	_draw_weapon_damage(Rect2(0, ct, 560, hh), rep)
	_draw_skill_damage(Rect2(560 + GAP, ct, 560, hh), rep)
	_draw_taken(Rect2(1120 + 2 * GAP, ct, W - 1120 - 2 * GAP, hh), rep)


func _no_report(rc: Rect2) -> void:
	_txt("Bu oyuncunun raporu gelmedi", Vector2(rc.position.x, rc.position.y + HEAD + 24), 32, HT.DIM, HORIZONTAL_ALIGNMENT_CENTER, rc.size.x)


func _draw_weapon_damage(rc: Rect2, rep: Dictionary) -> void:
	var rows: Array = rep.get("weapons", [])
	var total: float = maxf(float(rep.get("dealt", 0.0)), 1.0)
	_panel(rc, "SİLAH HASARI")
	if rep.is_empty():
		_no_report(rc)
		return
	if rows.is_empty():
		_txt("Silahla hasar yok", Vector2(rc.position.x + 20, rc.position.y + HEAD + 8), 32, HT.DIM)
		return
	var top: float = maxf(float(rows[0][1]), 1.0)
	var rh := 74.0
	var ry := rc.position.y + HEAD
	var right := rc.end.x - 20.0
	for r: Array in rows:
		if ry + rh > rc.end.y - 6:
			break
		var tier: int = int(r[4])
		_icon_box(Rect2(rc.position.x + 16, ry + 5, 64, 64), _icon("w", str(r[0])), _tier_col(tier), HT.STRIPE)
		var tx := rc.position.x + 96
		var nm: String = DamageStats.weapon_name(str(r[0]))
		var vs := DamageStats.fmt(float(r[1]))
		var name_w: float = right - tx - _ntw(vs, 18) - 24
		var nm_fit := _fit(nm, 32, name_w - 60)
		_txt(nm_fit, Vector2(tx, ry + 2), 32, HT.TEXT)
		if tier > 0:
			_txt(DarkKit.ROMAN[clampi(tier, 1, 5) - 1], Vector2(tx + _tw(nm_fit, 32) + 10, ry + 2), 32, _tier_col(tier) if tier >= 2 else HT.DIM)
		_num(vs, Vector2(right - 200, ry + 8), 18, DMG, HORIZONTAL_ALIGNMENT_RIGHT, 200)
		var info := Loc.t("%%%d · %s isabet · %%%d krit") % [int(round(100.0 * float(r[1]) / total)), fmt(int(r[2])),
				int(round(100.0 * float(r[3]) / maxf(float(r[2]), 1.0)))]
		_bar(Rect2(tx, ry + 44, 150, 14), float(r[1]) / top, DMG)
		_txt(_fit(info, 32, right - tx - 164), Vector2(tx + 164, ry + 34), 32, HT.DIM)
		ry += rh


func _draw_skill_damage(rc: Rect2, rep: Dictionary) -> void:
	_panel(rc, "YETENEKLER")
	if rep.is_empty():
		_no_report(rc)
		return
	var rows: Array = rep.get("skills", [])
	if rows.is_empty():
		_txt("Yeteneklerin bir etkisi olmadı", Vector2(rc.position.x + 20, rc.position.y + HEAD + 8), 32, HT.DIM)
		return
	var total: float = maxf(float(rep.get("dealt", 0.0)), 1.0)
	var top := 1.0
	for r: Array in rows:
		top = maxf(top, float(r[1]))
	var rh := 84.0
	var ry := rc.position.y + HEAD
	var right := rc.end.x - 20.0
	var keys := {"q": "Q", "e": "E", "r": "R", "p": "P", "f": "F", "diger": "+"}
	for r: Array in rows:
		if ry + rh > rc.end.y - 6:
			break
		var slot: String = str(r[0])
		var sd: Array = MatchReport.slot_display(rep, slot)
		var ib := Rect2(rc.position.x + 16, ry + 6, 64, 64)
		var stex: Texture2D = _tex(str(sd[1]))
		_icon_box(ib, stex, HT.ACCENT, HT.STRIPE)
		if stex == null:
			_txt(keys[slot], Vector2(ib.position.x, ib.position.y + 12), 32, HT.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, ib.size.x)
		var tx := rc.position.x + 96
		var dmg: float = float(r[1])
		var vs := DamageStats.fmt(dmg) if dmg > 0.0 else ""
		var kt: String = keys[slot]
		_txt(kt, Vector2(tx, ry + 2), 32, HT.ACCENT)
		var nx := tx + _tw(kt, 32) + 12
		_txt(_fit(str(sd[0]).replace(" (Set 1/2)", ""), 32, right - nx - _ntw(vs, 18) - 24), Vector2(nx, ry + 2), 32, HT.TEXT)
		if vs != "":
			_num(vs, Vector2(right - 200, ry + 8), 18, DMG, HORIZONTAL_ALIGNMENT_RIGHT, 200)
		var bits: Array = []
		if dmg > 0.0:
			bits.append(["%%%d" % int(round(100.0 * dmg / total)), HT.DIM])
		if float(r[2]) > 0.0:
			bits.append([Loc.t("+%s can") % DamageStats.fmt(float(r[2])), HT.GOOD])
		if float(r[3]) > 0.0:
			bits.append([Loc.t("+%s kalkan") % DamageStats.fmt(float(r[3])), TANK])
		for u: Array in r[5]:
			bits.append(["%s %s" % [atr(str(DamageStats.UTIL_LABELS.get(str(u[0]), str(u[0])))), DamageStats.fmt(float(u[1]))], HT.DIM])
		var bx := tx
		if dmg > 0.0:
			_bar(Rect2(tx, ry + 50, 120, 14), dmg / top, DMG)
			bx += 134
		for b: Array in bits:
			var s: String = _fit(str(b[0]), 32, right - bx)
			if s == ".." or bx >= right - 40:
				break
			_txt(s, Vector2(bx, ry + 40), 32, b[1])
			bx += _tw(s, 32) + 18
		ry += rh


func _family_name(fam: String) -> String:
	if fam == "?" or fam == "":
		return Loc.t("Bilinmeyen")
	var elite: bool = fam.begins_with("elit_")
	var nm: String = (load("res://scripts/boss_bar_art.gd") as GDScript).call("display_name", fam.trim_prefix("elit_"))
	return (Loc.t("ELİT %s") % nm) if elite else nm


func _draw_taken(rc: Rect2, rep: Dictionary) -> void:
	_panel(rc, "ALDIĞI HASAR")
	if rep.is_empty():
		_no_report(rc)
		return
	var rows: Array = rep.get("taken_by", [])
	var foot := 3 * 40.0 + 28.0
	var ry := rc.position.y + HEAD
	var right := rc.end.x - 20.0
	if rows.is_empty():
		_txt("Hasar almadı", Vector2(rc.position.x + 20, ry + 8), 32, HT.DIM)
	else:
		var top: float = maxf(float(rows[0][1]), 1.0)
		var rh := 62.0
		for r: Array in rows:
			if ry + rh > rc.end.y - foot:
				break
			var vs := DamageStats.fmt(float(r[1]))
			_txt(_fit(_family_name(str(r[0])), 32, right - rc.position.x - 40 - _ntw(vs, 18)), Vector2(rc.position.x + 20, ry), 32, HT.TEXT)
			_num(vs, Vector2(right - 160, ry + 6), 18, TANK, HORIZONTAL_ALIGNMENT_RIGHT, 160)
			_bar(Rect2(rc.position.x + 20, ry + 36, right - rc.position.x - 20, 12), float(r[1]) / top, TANK)
			ry += rh
	var fy := rc.end.y - foot
	_r(rc.position.x + 20, fy, rc.size.x - 40, 3, Color(HT.OUTLINE, 0.8))
	var foot_rows: Array = [["Toplam alınan", DamageStats.fmt(float(rep.get("taken", 0.0))), TANK],
			["Engellenen", DamageStats.fmt(float(rep.get("prevented", 0.0))), TANK], ["Yere düşme", fmt(int(rep.get("downs", 0))), HT.BAD]]
	for i in foot_rows.size():
		var fr: Array = foot_rows[i]
		_txt(fr[0], Vector2(rc.position.x + 20, fy + 12 + i * 40), 32, HT.DIM)
		_num(fr[1], Vector2(right - 200, fy + 18 + i * 40), 18, fr[2], HORIZONTAL_ALIGNMENT_RIGHT, 200)


func _draw_gear() -> void:
	var ct := _content_top()
	var rep: Dictionary = _sel_rep()
	var hh: float = H - ct
	_draw_gear_weapons(Rect2(0, ct, 500, hh), rep)
	_draw_gear_items(Rect2(500 + GAP, ct, 540, hh), rep)
	_draw_gear_stats(Rect2(1040 + 2 * GAP, ct, W - 1040 - 2 * GAP, hh), rep)


func _draw_gear_weapons(rc: Rect2, rep: Dictionary) -> void:
	var gw: Array = rep.get("gear_w", [])
	_panel(rc, "SİLAHLAR", "%d" % gw.size() if not rep.is_empty() else "")
	if rep.is_empty():
		_no_report(rc)
		return
	var pet_h := 176.0
	var ry := rc.position.y + HEAD
	var rh := 64.0
	var room: float = rc.end.y - pet_h - 12 - ry
	var fits: int = int(room / rh)
	for i in gw.size():
		var r: Array = gw[i]
		if i >= fits:
			_txt(Loc.t("+%d silah daha") % (gw.size() - i), Vector2(rc.position.x + 20, ry), 32, HT.DIM)
			break
		var t: int = int(r[1])
		_icon_box(Rect2(rc.position.x + 16, ry + 2, 58, 58), _icon("w", str(r[0])), _tier_col(t), HT.STRIPE)
		var nm := _fit(DamageStats.weapon_name(str(r[0])), 32, rc.size.x - 180)
		_txt(nm, Vector2(rc.position.x + 90, ry + 14), 32, HT.TEXT)
		if t > 0:
			_txt(DarkKit.ROMAN[clampi(t, 1, 5) - 1], Vector2(rc.end.x - 80, ry + 14), 32, _tier_col(t) if t >= 2 else HT.DIM,
					HORIZONTAL_ALIGNMENT_RIGHT, 60)
		ry += rh
	if gw.is_empty():
		_txt("Silah yok", Vector2(rc.position.x + 20, ry + 4), 32, HT.DIM)
	var py := rc.end.y - pet_h
	_r(rc.position.x + 20, py, rc.size.x - 40, 3, Color(HT.OUTLINE, 0.8))
	var tx := rc.position.x + 100
	var tw: float = rc.end.x - 20 - tx
	var pk: String = str(rep.get("pet", ""))
	var pt: Array = rep.get("pet_t", [0.0, 0.0, 0.0, 0.0])
	var y1 := py + 14
	_icon_box(Rect2(rc.position.x + 20, y1, 68, 68), _icon("p", pk) if pk != "" else null, HT.ACCENT, HT.INSET)
	var tag_w: float = _tw(Loc.t("EVCİL"), 32)
	_txt("EVCİL", Vector2(rc.end.x - 20 - tag_w, y1), 32, HT.DIM)
	_txt(_fit(PetCatalogScript.display_name(pk) if pk != "" else Loc.t("Evcil yok"), 32, tw - tag_w - 12), Vector2(tx, y1), 32,
			HT.ACCENT if pk != "" else HT.DIM)
	var pl: Array = []
	if float(pt[0]) > 0.0:
		pl.append([Loc.t("%s hasar") % DamageStats.fmt(float(pt[0])), DMG])
	if float(pt[3]) > 0.0:
		pl.append([Loc.t("%s engelledi") % DamageStats.fmt(float(pt[3])), TANK])
	if float(pt[1]) + float(pt[2]) > 0.0:
		pl.append([Loc.t("%s can/kalkan") % DamageStats.fmt(float(pt[1]) + float(pt[2])), HT.GOOD])
	var bx := tx
	for b: Array in pl:
		var bs: String = str(b[0])
		if bx + _tw(bs, 32) > rc.end.x - 20:
			break
		_txt(bs, Vector2(bx, y1 + 34), 32, b[1])
		bx += _tw(bs, 32) + 18
	var y2 := py + 96
	var sd: Array = MatchReport.slot_display(rep, "f")
	var has_sp: bool = str(rep.get("spirit", "")) != ""
	_icon_box(Rect2(rc.position.x + 20, y2, 68, 68), _tex(str(sd[1])) if has_sp else null, HT.ACCENT, HT.INSET)
	var tag2_w: float = _tw(Loc.t("RUHANİ"), 32)
	_txt("RUHANİ", Vector2(rc.end.x - 20 - tag2_w, y2), 32, HT.DIM)
	_txt(_fit(str(sd[0]), 32, tw - tag2_w - 12), Vector2(tx, y2), 32, HT.TEXT if has_sp else HT.DIM)
	for r: Array in rep.get("skills", []):
		if str(r[0]) == "f":
			var bits: String = ""
			if float(r[1]) > 0.0:
				bits = Loc.t("%s hasar") % DamageStats.fmt(float(r[1]))
			elif float(r[2]) + float(r[3]) > 0.0:
				bits = Loc.t("%s can/kalkan") % DamageStats.fmt(float(r[2]) + float(r[3]))
			elif not (r[5] as Array).is_empty():
				bits = "%s %s" % [atr(str(DamageStats.UTIL_LABELS.get(str(r[5][0][0]), ""))), DamageStats.fmt(float(r[5][0][1]))]
			_txt(_fit(bits, 32, tw), Vector2(tx, y2 + 34), 32, HT.DIM)


func _draw_gear_items(rc: Rect2, rep: Dictionary) -> void:
	var il: Array = rep.get("items", [])
	var count := 0
	for r: Array in il:
		count += int(r[1])
	_panel(rc, "EŞYALAR", "%d" % count if not rep.is_empty() else "")
	if rep.is_empty():
		_no_report(rc)
		return
	if il.is_empty():
		_txt("Bu oyunda eşya yok", Vector2(rc.position.x + 20, rc.position.y + HEAD + 8), 32, HT.DIM)
		return
	var rh := 58.0
	var per_col: int = int((rc.end.y - 8 - rc.position.y - HEAD) / rh)
	var two: bool = il.size() > per_col
	var colw := floorf((rc.size.x - 40.0 - 12.0) * 0.5) if two else rc.size.x - 40.0
	var cap: int = per_col * (2 if two else 1)
	for i in il.size():
		@warning_ignore("integer_division")
		var cx := rc.position.x + 20 + (i / per_col) * (colw + 12)
		var cy := rc.position.y + HEAD + (i % per_col) * rh
		if i >= cap - 1 and il.size() > cap:
			_txt(Loc.t("+%d eşya daha") % (il.size() - i), Vector2(cx, cy + 12), 32, HT.DIM)
			break
		var r: Array = il[i]
		_icon_box(Rect2(cx, cy + 2, 54, 54), _icon("i", str(r[0])), HT.RIM, HT.STRIPE)
		var nsuf: String = (" x%d" % int(r[1])) if int(r[1]) > 1 else ""
		var nm := _fit(ItemsScript.item_name(str(r[0])), 32, colw - 66 - _tw(nsuf, 32))
		_txt(nm, Vector2(cx + 66, cy + 12), 32, HT.TEXT)
		if nsuf != "":
			_txt(nsuf, Vector2(cx + 66 + _tw(nm, 32), cy + 12), 32, HT.ACCENT)


func _draw_gear_stats(rc: Rect2, rep: Dictionary) -> void:
	_panel(rc, "SON STATLAR")
	var st: Array = rep.get("stats", [])
	if rep.is_empty():
		_no_report(rc)
		return
	if st.is_empty():
		_txt("Stat bilgisi yok", Vector2(rc.position.x, rc.position.y + HEAD + 24), 32, HT.DIM, HORIZONTAL_ALIGNMENT_CENTER, rc.size.x)
		return
	var vals: Dictionary = {}
	for r: Array in st:
		vals[str(r[0])] = str(r[1])
	var colw := floorf((rc.size.x - 40.0 - 12.0) * 0.5)
	var n: int = MatchReport.STAT_DEFS.size()
	@warning_ignore("integer_division")
	var rows: int = (n + 1) / 2
	var rh := floorf(minf(62.0, (rc.end.y - 8 - rc.position.y - HEAD) / rows))
	for i in n:
		var d: Array = MatchReport.STAT_DEFS[i]
		@warning_ignore("integer_division")
		var cx := rc.position.x + 20 + (i % 2) * (colw + 12)
		@warning_ignore("integer_division")
		var cy := rc.position.y + HEAD + (i / 2) * rh
		var ic: Texture2D = _tex(STAT_ICON_DIR + str(d[2]) + ".png")
		if ic:
			draw_texture_rect(ic, Rect2(cx, cy + 6, 32, 32), false)
		_txt(_fit(str(d[1]), 32, colw - 44), Vector2(cx + 42, cy - 2), 32, HT.DIM)
		_num(str(vals.get(str(d[0]), "-")), Vector2(cx + 42, cy + 28), 18, HT.TEXT)


class Medallion extends Control:
	const RAD := 56.0
	var lift := 52.0
	var glyph := "skull"

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 0)

	func _disk(c: Vector2, rad: float, cell: float, col: Color) -> void:
		var n := int(ceil(rad / cell)) + 1
		for j in range(-n, n):
			for i in range(-n, n):
				var cx := (i + 0.5) * cell
				var cy := (j + 0.5) * cell
				if cx * cx + cy * cy <= rad * rad:
					draw_rect(Rect2(roundf(c.x + i * cell), roundf(c.y + j * cell), cell, cell), col)

	func _draw() -> void:
		var c := Vector2(roundf(size.x * 0.5), -lift)
		_disk(c, RAD, 4, HT.OUTLINE)
		_disk(c, RAD - 4, 4, HT.RIM_HI)
		_disk(c, RAD - 10, 4, HT.RIM)
		_disk(c, RAD - 12, 4, HT.OUTLINE)
		_disk(c, RAD - 16, 4, HT.INSET)
		var board: GDScript = load("res://scripts/game_over_board.gd")
		if glyph == "crown":
			board.draw_crown(self, c - Vector2(33, 27), 6.0)
		else:
			board.draw_skull(self, c - Vector2(27, 27), 6.0)


const VIGNETTE := """shader_type canvas_item;
void fragment() {
	float d = length((UV - 0.5) * vec2(1.6, 1.0));
	COLOR = vec4(0.02, 0.025, 0.04, mix(0.28, 0.62, smoothstep(0.1, 0.8, d)));
}
"""


static func vignette_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = VIGNETTE
	var m := ShaderMaterial.new()
	m.shader = sh
	return m
