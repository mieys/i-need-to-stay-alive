extends Node

## Ana menü görevleri (scripts/menu_quests.gd + menu_quest_panel.gd). GEÇİCİ dosyada koşar, gerçek user://quests.cfg'ye DOKUNMAZ.

const Q: GDScript = preload("res://scripts/menu_quests.gd")
const Contracts: GDScript = preload("res://scripts/contracts.gd")
const PanelScript: GDScript = preload("res://scripts/menu_quest_panel.gd")
const Meta: GDScript = preload("res://scripts/meta_progress.gd")
const DAY_S := 86400
## 2026-12-21 Pazartesi 12:00
const MONDAY := 1797854400

var _tmp: String = ""


func _begin() -> void:
	_tmp = "user://test_quests_%d.cfg" % Time.get_ticks_usec()
	Q.set_path_override(_tmp)


func _end() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(_tmp + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp + suffix))
	Q.set_path_override("")


## Verilen türü içeren ilk günü bulur (setler güne göre döner).
func _day_with(kind: String, mode: String) -> Array:
	for i in Q.DAY_SETS.size():
		var now: int = MONDAY + i * DAY_S
		for d: Dictionary in Q.defs(Q.DAY, now):
			if d["kind"] == kind and d["mode"] == mode:
				return [now, d]
	return []


func _week_with(kind: String) -> Array:
	for i in Q.WEEK_SETS.size():
		var now: int = MONDAY + i * 7 * DAY_S
		for d: Dictionary in Q.defs(Q.WEEK, now):
			if d["kind"] == kind:
				return [now, d]
	return []


func _s(kills: int, time: float, extra: Dictionary = {}) -> Dictionary:
	var s: Dictionary = {"kills": kills, "time": time, "boss_kills": 0, "tier": 1, "level": 1, "char_id": 1}
	s.merge(extra, true)
	return s


func test_sets_are_well_formed() -> void:
	for sets: Array in [Q.DAY_SETS, Q.WEEK_SETS]:
		for i in sets.size():
			var row: Array = sets[i]
			assert(row.size() == 3, "her dönemde 3 görev")
			var kinds: Dictionary = {}
			for q: Array in row:
				kinds[str(q[0]) + str(q[1])] = true
				assert(int(q[2]) > 0)
			assert(kinds.size() == 3, "aynı dönemde aynı tür iki kez çıkmaz: %d" % i)
			assert(row != sets[(i + 1) % sets.size()], "art arda aynı set gelmez")
	for i in 60:
		for period: String in Q.PERIODS:
			for d: Dictionary in Q.defs(period, MONDAY + i * DAY_S):
				assert(Q.text_of(d) != "" and int(d["shards"]) > 0, "metin + ödül: " + str(d))


func test_day_and_week_boundaries() -> void:
	assert(Time.get_datetime_dict_from_unix_time(MONDAY)["weekday"] == Time.WEEKDAY_MONDAY, "sabit gerçekten pazartesi")
	var midnight: int = MONDAY - 12 * 3600
	assert(Q.period_key(Q.DAY, midnight - 1) + 1 == Q.period_key(Q.DAY, midnight), "gün gece yarısı değişir")
	assert(Q.period_key(Q.WEEK, midnight - 1) + 1 == Q.period_key(Q.WEEK, midnight), "hafta pazartesi 00:00'da değişir")
	assert(Q.period_key(Q.WEEK, midnight) == Q.period_key(Q.WEEK, midnight + 7 * DAY_S - 1), "pazar gecesine kadar aynı hafta")
	assert(Q.seconds_left(Q.DAY, MONDAY) == 12 * 3600)
	assert(Q.seconds_left(Q.WEEK, midnight) == 7 * DAY_S and Q.seconds_left(Q.WEEK, midnight - 1) == 1)


func test_total_adds_delta_and_pays_once() -> void:
	_begin()
	var f: Array = _day_with(Q.KILLS, Q.TOTAL)
	var now: int = f[0]
	var d: Dictionary = f[1]
	var part: int = int(d["target"]) - 50
	var r1: Dictionary = Q.note_run(_s(part, 60.0), {}, false, now)
	assert(Q.progress_of(Q.load_all(now), d) == part)
	var r2: Dictionary = Q.note_run(_s(part + 10, 70.0), r1["applied"], true, now)
	assert(Q.progress_of(Q.load_all(now), d) == part + 10, "zafer + bitiş aynı koşuyu iki kez saymaz")
	assert((r2["done"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] == d["id"]).is_empty())
	var r3: Dictionary = Q.note_run(_s(60, 60.0), {}, true, now)
	assert((r3["done"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == d["id"]), "hedef dolunca biter")
	assert(int(r3["shards"]) >= int(d["shards"]))
	var r4: Dictionary = Q.note_run(_s(5000, 60.0), {}, true, now)
	assert(not (r4["done"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == d["id"]), "bir kez öder")
	_end()


func test_new_day_resets_and_clock_back_does_not_repay() -> void:
	_begin()
	var f: Array = _day_with(Q.KILLS, Q.TOTAL)
	var now: int = f[0]
	var d: Dictionary = f[1]
	Q.note_run(_s(int(d["target"]), 60.0), {}, true, now)
	var same_later: int = now + Q.DAY_SETS.size() * DAY_S
	var d2: Dictionary = {}
	for x: Dictionary in Q.defs(Q.DAY, same_later):
		if x["kind"] == Q.KILLS and x["mode"] == Q.TOTAL:
			d2 = x
	assert(not Q.is_done(Q.load_all(same_later), d2) and Q.progress_of(Q.load_all(same_later), d2) == 0, "yeni gün sıfırdan")
	Q.note_run(_s(10, 60.0), {}, true, same_later)
	assert(Q.is_done(Q.load_all(now), d), "saat geri alınınca ödenen görev ödenmiş kalır")
	var again: Dictionary = Q.note_run(_s(9000, 60.0), {}, true, now)
	assert(not (again["done"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == d["id"]), "ikinci kez ödemez")
	_end()


func test_run_mode_keeps_best_single_run() -> void:
	_begin()
	var f: Array = _day_with(Q.KILLS, Q.RUN)
	var now: int = f[0]
	var d: Dictionary = f[1]
	Q.note_run(_s(200, 60.0), {}, true, now)
	Q.note_run(_s(150, 60.0), {}, true, now)
	assert(Q.progress_of(Q.load_all(now), d) == 200, "tek koşu: en iyisi, toplam değil")
	_end()


func test_runs_need_three_minutes_and_count_once() -> void:
	_begin()
	var f: Array = _day_with(Q.RUNS, Q.TOTAL)
	var now: int = f[0]
	var d: Dictionary = f[1]
	Q.note_run(_s(1, 100.0), {}, true, now)
	assert(Q.progress_of(Q.load_all(now), d) == 0, "kısa koşu sayılmaz")
	var r: Dictionary = Q.note_run(_s(1, 200.0), {}, false, now)
	assert(Q.progress_of(Q.load_all(now), d) == 0, "koşu bitmeden sayılmaz")
	r = Q.note_run(_s(1, 210.0), r["applied"], true, now)
	Q.note_run(_s(1, 210.0), r["applied"], true, now)
	assert(Q.progress_of(Q.load_all(now), d) == 1, "bir koşu bir kez")
	_end()


func test_distinct_characters() -> void:
	_begin()
	var f: Array = _week_with(Q.CHARS)
	var now: int = f[0]
	var d: Dictionary = f[1]
	for c: int in [19, 19, 2]:
		Q.note_run(_s(1, 200.0, {"char_id": c}), {}, true, now)
	assert(Q.progress_of(Q.load_all(now), d) == 2, "aynı karakter bir kez sayılır")
	_end()


func test_panel_tabs_show_rows() -> void:
	_begin()
	var ctmp: String = "user://test_quests_c_%d.cfg" % Time.get_ticks_usec()
	Contracts.set_path_override(ctmp)
	for big: bool in [false, true]:
		var p: Control = PanelScript.new(big)
		add_child(p)
		p.size.x = 700.0 if big else 460.0
		await get_tree().process_frame
		await get_tree().process_frame
		var list: Node = p.find_child("List", true, false)
		var counts: Array[int] = []
		var fits: bool = true
		for i in 3:
			(p.find_child("Tab%d" % i, true, false) as Button).pressed.emit()
			counts.append(list.get_child_count())
			await get_tree().process_frame
			await get_tree().process_frame
			if i < 2:
				fits = fits and (list as Control).size.y <= (list.get_parent() as Control).size.y
		var corner: String = (p.find_child("Corner", true, false) as Label).text
		var limit: float = 1080.0 - 136.0 - 320.0 if big else 1080.0 - 56.0 - 168.0 - 24.0
		var h: float = p.size.y
		p.queue_free()
		await get_tree().process_frame
		assert(counts[0] == 3 and counts[1] == 3 and counts[2] >= 7, "sekme satırları: %s" % str(counts))
		assert(fits, "üç kâğıt kaydırmadan sığar")
		assert(corner.begins_with("0 / "), "harita sekmesi sayacı: " + corner)
		assert(h <= limit, "panel alttaki karta taşmaz: %f" % h)
	Contracts.set_path_override("")
	_end()


func test_reward_waits_until_claimed() -> void:
	_begin()
	var f: Array = _day_with(Q.KILLS, Q.TOTAL)
	var now: int = f[0]
	var d: Dictionary = f[1]
	var id: String = str(d["id"])
	Q.note_run(_s(int(d["target"]), 60.0), {}, true, now)
	var data: Dictionary = Q.load_all(now)
	assert(Q.is_done(data, d) and Q.is_ready(data, d), "biter ama ödülü bekler")
	var later: int = now + 3 * DAY_S
	var old: Array[Dictionary] = Q.ready_defs(Q.load_all(later), Q.DAY)
	assert(old.size() == 1 and str(old[0]["id"]) == id and Q.text_of(old[0]) == Q.text_of(d), "gün değişince ödül kaybolmaz: " + str(old))
	assert(Q.claim(id, later) == int(d["shards"]), "ödül alınır")
	assert(Q.claim(id, later) == 0, "ikinci kez alınmaz")
	data = Q.load_all(now)
	assert(Q.is_done(data, d) and not Q.is_ready(data, d) and Q.ready_defs(data, Q.DAY).is_empty(), "alındıktan sonra bitmiş kalır")
	assert(Q.claim("yok", now) == 0 and Q.def_from_id("dayx_9").is_empty(), "bozuk kimlik")
	_end()


func test_panel_claim_button_pays_once() -> void:
	_begin()
	var ctmp: String = "user://test_quests_c_%d.cfg" % Time.get_ticks_usec()
	Contracts.set_path_override(ctmp)
	var mtmp: String = "user://test_quests_m_%d.cfg" % Time.get_ticks_usec()
	Meta.set_path_override(mtmp)
	var now: int = Q.local_now()
	var ids: Array[String] = []
	for d: Dictionary in Q.defs(Q.DAY, now):
		ids.append(str(d["id"]))
	Q._save({"progress": {}, "ready": {ids[0]: 15, "day100_1": 20}, "paid": {}})
	Contracts._save({"progress": {}, "ready": {"dk_kills": 30}, "done": {}})
	var before: int = Meta.shards()
	var p: Control = PanelScript.new()
	add_child(p)
	await get_tree().process_frame
	var got: Array[int] = []
	p.connect("claimed", func(n: int) -> void: got.append(n))
	var list: Node = p.find_child("List", true, false)
	var rows: int = list.get_child_count()
	await get_tree().process_frame
	var row_fits: Callable = func(q: Control, l: Node) -> bool: return l.get_children().all(func(r: Control) -> bool: return r.size.y <= float(q.call("_row_h")))
	var fits: bool = row_fits.call(p, list)
	var wide: Control = PanelScript.new(true)
	add_child(wide)
	for i in 3:
		await get_tree().process_frame
	var wide_fits: bool = row_fits.call(wide, wide.find_child("List", true, false))
	wide.queue_free()
	var marks: Array = [0, 1, 2].map(func(i: int) -> bool: return p.find_child("Tab%d" % i, true, false).get_meta("ready"))
	for i in 2:
		(list.find_child("Claim", true, false) as Button).pressed.emit()
		await get_tree().process_frame
	var left: Node = list.find_child("Claim", true, false)
	var day_mark: bool = p.find_child("Tab0", true, false).get_meta("ready")
	(p.find_child("Tab2", true, false) as Button).pressed.emit()
	(list.find_child("Claim", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var after: int = Meta.shards()
	p.queue_free()
	await get_tree().process_frame
	for path: String in [ctmp, mtmp]:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	Contracts.set_path_override("")
	Meta.set_path_override("")
	assert(fits and wide_fits, "ödülü hazır satır kendi payını aşmaz")
	assert(rows == 4, "eski günden kalan ödül de listede: %d" % rows)
	assert(marks == [true, false, true], "sekme işaretleri: " + str(marks))
	assert(left == null and not day_mark, "alınan düğme kaybolur")
	assert(got.size() == 3 and after - before == got[0] + got[1] + got[2] and after - before >= 65, "kıymık yatar: %s %d" % [got, after - before])
	_end()


func test_menu_has_panel_and_hides_it_behind_screens() -> void:
	_begin()
	var mm: Control = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	add_child(mm)
	await get_tree().process_frame
	await get_tree().process_frame
	var p: Control = mm.get_node_or_null("QuestPanel")
	var has: bool = p != null
	var r: Rect2 = p.get_global_rect() if has else Rect2()
	var card: Rect2 = (mm.get_node("TreeCard") as Control).get_global_rect()
	mm.call("_set_menu_parts_visible", false)
	var hidden: bool = has and not p.visible
	mm.queue_free()
	await get_tree().process_frame
	assert(has and hidden, "panel var, ekran açılınca gizlenir")
	assert(absf(r.end.x - card.end.x) < 1.0 and r.position.y < 80.0 and r.end.y < card.position.y, "sağ üstte, ağaç kartıyla hizalı: %s %s" % [r, card])
	_end()
