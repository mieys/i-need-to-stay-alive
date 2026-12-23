extends Node

## OYUN SONU EKRANI (madde 918 + 919): Özet (ustalık sayımı + seviye atlama) / Skor Tablosu / Hasar / Donanım, ayrıntılı oyuncu
## raporu (match_report.gd) ve süzgeci. Pano: scripts/game_over_board.gd. Kayıt GEÇİCİ dosyada.

const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const MetaUpgradesScript: GDScript = preload("res://scripts/meta_upgrades.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const BoardScript: GDScript = preload("res://scripts/game_over_board.gd")
const ItemsScript: GDScript = preload("res://scripts/items.gd")
const MatchReportScript: GDScript = preload("res://scripts/match_report.gd")

const SUMMARY := {"time": 600.0, "tier": 4, "kills": 321, "layer": 0, "level": 12}

var _tmp: String = ""
var _items_backup: Array = []


## Kayda `xp` Ustalık Puanı yazar (koşudan SONRAKİ değer).
func _begin(xp: int) -> void:
	_tmp = "user://test_go_pages_%d.cfg" % Time.get_ticks_usec()
	MetaProgressScript.set_path_override(_tmp)
	var data: Dictionary = MetaProgressScript.load_all()
	data["mastery_xp"] = xp
	MetaProgressScript.commit(data)
	BalanceLogScript.reset()
	_items_backup = GameManager.owned_items.duplicate(true)


func _end() -> void:
	GameManager.owned_items = _items_backup
	BalanceLogScript.reset()
	if _tmp != "" and FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MetaProgressScript.set_path_override("")
	_tmp = ""


func _run_anim(board: Control) -> void:
	for i in 200:
		board.call("_process", 0.05)


func test_mastery_counts_up_and_levels() -> void:
	var before: int = MetaUpgradesScript.xp_for_level(2) + 300
	var after: int = MetaUpgradesScript.xp_for_level(3) + 120
	_begin(after)
	var board: Control = BoardScript.new()
	add_child(board)
	board.set_summary(SUMMARY, {"shards": 40, "mastery": after - before})
	assert(int(board.call("_lv_base")) == 2 and int(board.call("_lv_final")) == 3, "koşudan önce 2, sonra 3. seviye")
	if not bool(board.get("_anim_done")): ## animasyon açıksa önceki değerden başlar
		assert(absf(float(board.get("_m_cur")) - before) < 0.5, "sayım koşudan önceki UP'den başlamalı")
	_run_anim(board)
	assert(bool(board.get("_anim_done")), "sayım bitmeli")
	assert(absf(float(board.get("_m_cur")) - after) < 0.5 and absf(float(board.get("_shard_cur")) - 40.0) < 0.01)
	assert(int(board.get("_m_level_shown")) == 3, "seviye atlaması işlenmeli")
	## Aynı veriyle yeniden çağrı (takım RPC'leri) sayımı baştan BAŞLATMAZ.
	board.set_summary(SUMMARY, {"shards": 40, "mastery": after - before})
	assert(bool(board.get("_anim_done")), "aynı hedef = yeniden sayım yok")
	board.queue_redraw()
	await get_tree().process_frame ## _draw (özet) hatasız
	board.queue_free()
	_end()


func test_level_up_triggers_flash_and_floater() -> void:
	var before: int = MetaUpgradesScript.xp_for_level(4) - 10
	var after: int = MetaUpgradesScript.xp_for_level(4) + 10
	_begin(after)
	var board: Control = BoardScript.new()
	add_child(board)
	board.set_summary(SUMMARY, {"shards": 5, "mastery": after - before})
	var saw_flash: bool = float(board.get("_flash")) > 0.0 ## animasyon kapalıysa anında biter -> parlama hemen
	for i in 200:
		board.call("_process", 0.02)
		if float(board.get("_flash")) > 0.0 and not (board.get("_floaters") as Array).is_empty():
			saw_flash = true
	assert(saw_flash, "seviye atlarken parlama + 'Yeni sıra!' uçuşu olmalı")
	board.queue_free()
	_end()


func test_no_level_up_no_flash() -> void:
	var after: int = MetaUpgradesScript.xp_for_level(4) + 200
	_begin(after)
	var board: Control = BoardScript.new()
	add_child(board)
	board.set_summary(SUMMARY, {"shards": 3, "mastery": 100})
	_run_anim(board)
	assert(int(board.get("_m_level_shown")) == 4 and float(board.get("_flash")) == 0.0, "seviye atlanmadıysa parlama yok")
	board.queue_free()
	_end()


func test_four_pages_fixed_size_and_draw() -> void:
	_begin(MetaUpgradesScript.xp_for_level(1))
	var keys: Array = ItemsScript.DEFS.keys()
	GameManager.owned_items = [{"key": keys[0]}, {"key": keys[0]}, {"key": keys[1]}]
	BalanceLogScript.on_hit("w:yay", 500.0, false)
	BalanceLogScript.on_hit("s:talon_dash", 200.0, true)
	MatchReportScript.clear()
	var board: Control = BoardScript.new()
	add_child(board)
	board.set_summary(SUMMARY, {"shards": 12, "mastery": 50, "records": [], "achievements": []})
	## İki oyuncu: arkadaşın raporu ağdan gelmiş gibi (sanitize'dan geçer).
	var mira: Dictionary = MatchReportScript.sanitize({"char": 10, "spirit": "", "pet": "kelebek", "dealt": 900.0, "taken": 300.0,
			"kills": 40, "heal": 1200.0, "shield": 0.0, "hits": 50, "crits": 10, "downs": 1, "gold": 800,
			"weapons": [["tabanca", 600.0, 40, 8, 2]], "skills": [["q", 300.0, 1200.0, 0.0, 10.0, [["stun", 12.0]]]],
			"items": [[keys[2], 3]], "taken_by": [["goblin", 200.0], ["elit_ork", 100.0]], "stats": [["ap", "42"]]})
	board.set_team({1: {"name": "Sen", "dealt": 700.0, "taken": 90.0, "kills": 30}, 7: {"name": "Mira", "dealt": 900.0, "taken": 300.0, "kills": 40}},
			{1: 0, 7: 10}, 1, {7: mira})
	var me: Dictionary = board.call("_entry", 1)
	var rep: Dictionary = me["rep"]
	assert(not rep.is_empty(), "yerel rapor kendiliğinden kurulmalı")
	assert((rep["items"] as Array).size() == 2 and int(rep["items"][0][1]) == 2, "aynı eşya tek satırda xN")
	assert(int(rep["hits"]) == 2 and int(rep["crits"]) == 1)
	var size0: Vector2 = board.custom_minimum_size
	assert(size0 == Vector2(BoardScript.W, BoardScript.H), "pano sabit boy")
	for pg in BoardScript.PAGE_COUNT:
		board.call("set_page", pg)
		assert(board.custom_minimum_size == size0, "sekme değişince boy aynı (pencere zıplamaz)")
		board.queue_redraw()
		await get_tree().process_frame ## her sayfanın _draw'ı hatasız
	## Oyuncu seçimi: Hasar sayfasında düğmeler görünür, arkadaşa basınca onun raporu.
	board.call("set_page", BoardScript.PAGE_DAMAGE)
	var chips: Control = board.get_node("PlayerChips")
	assert(chips.visible and chips.get_child_count() == 2, "çok oyunculuda oyuncu seçme düğmeleri")
	board.call("_on_chip", 7)
	assert(int((board.call("_sel_rep") as Dictionary).get("char", -1)) == 10, "seçili oyuncunun raporu")
	board.queue_redraw()
	await get_tree().process_frame
	board.call("set_page", BoardScript.PAGE_SUMMARY)
	assert(not chips.visible, "özette seçici yok")
	assert((board.call("_highlights") as Array).size() == 4, "takım ödülleri 4 kart")
	board.queue_free()
	_end()


func test_report_sanitize_bounds_junk() -> void:
	var junk: Dictionary = {"dealt": -5.0, "kills": "çok", "weapons": [], "items": [], "stats": "x", "pet_t": [1, 2],
			"taken_by": [["a", 1.0e30]], "skills": [["zz", 1.0, 1.0, 1.0, 1.0, []], ["q", NAN, 0.0, 0.0, 500.0, "x"]]}
	for i in 100:
		(junk["weapons"] as Array).append(["k%d" % i, 1.0, 1, 0, 99])
		(junk["items"] as Array).append(["i%d" % i, 1000])
	var r: Dictionary = MatchReportScript.sanitize(junk)
	assert(float(r["dealt"]) == 0.0 and int(r["kills"]) == 0, "eksi / yanlış tür sıfırlanır")
	assert((r["weapons"] as Array).size() == MatchReportScript.MAX_WEAPONS and int(r["weapons"][0][4]) == 9)
	assert((r["items"] as Array).size() == MatchReportScript.MAX_ITEMS and int(r["items"][0][1]) == 99)
	assert(float(r["taken_by"][0][1]) == MatchReportScript.NUM_MAX)
	assert((r["skills"] as Array).size() == 1 and float(r["skills"][0][1]) == 0.0 and float(r["skills"][0][4]) == 100.0, "bilinmeyen yuva atılır, NaN 0")
	assert((r["stats"] as Array).is_empty() and (r["pet_t"] as Array).size() == 4)
	assert(MatchReportScript.sanitize("x").is_empty())


func test_reward_lines_mastery_only_for_phone() -> void:
	_begin(MetaUpgradesScript.xp_for_level(2))
	var board: Control = BoardScript.new()
	add_child(board)
	board.set_summary(SUMMARY, {"shards": 4, "mastery": 80})
	assert((board.call("_reward_lines") as Array).size() == 1, "telefon ekranı ustalığı satır olarak görür")
	assert((board.call("_reward_lines", false) as Array).is_empty(), "masaüstü özetinde ustalık kendi kuyusunda")
	board.queue_free()
	_end()


## Ustalık yolu: 4 seviyelik dilim, üst sınırda son dilimde kalır; bekleyen sıra ilk BOŞ açık sıradır.
func test_mastery_road_window_and_shown_row() -> void:
	_begin(MetaUpgradesScript.xp_for_level(9))
	var board: Control = BoardScript.new()
	add_child(board)
	var cap: int = MetaUpgradesScript.level_cap()
	assert(int(board.call("_road_start", 0)) == 0 and int(board.call("_road_start", 7)) == 4 and int(board.call("_road_start", 8)) == 8)
	assert(int(board.call("_road_start", cap)) == cap - BoardScript.ROAD_STEPS, "üst sınırda yol taşmaz")
	assert(is_equal_approx(float(board.call("_level_pos", float(MetaUpgradesScript.xp_for_level(3)))), 3.0))
	board.set("_picks", {0: "s1"})
	assert(int(board.call("_shown_row", 9)) == 1, "1. sıra seçili -> bekleyen 2. sıra")
	board.set("_picks", {0: "s1", 1: "t1"})
	assert(int(board.call("_shown_row", 9)) == 2, "hepsi seçili -> sıradaki kilitli sıra")
	board.queue_free()
	_end()


func test_mastery_draws_at_edges() -> void:
	for xp: int in [0, 40, MetaUpgradesScript.xp_for_level(MetaUpgradesScript.level_cap()) + 500]:
		_begin(xp)
		var board: Control = BoardScript.new()
		add_child(board)
		board.set_summary(SUMMARY, {"shards": 1, "mastery": mini(xp, 40)})
		_run_anim(board)
		board.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		if xp > 40:
			assert(not bool(board.get("_flame_on")), "üst sınırda alev yok")
		board.queue_free()
		_end()
