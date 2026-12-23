extends Node

## RUH KIYMIĞI ROZETİ (hud_soul_tab.gd, 2026-12-01 kulak -> 2026-12-02 küçük rozet): kazanç parçaları (MetaProgress.run_marks / gain_parts)
## bankalanan farkla birebir aynı; 2026-12-22'den beri rozet yok, yalnız kazançta açılan kulak var. GEÇİCİ meta dosyası.

const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const SoulTabScript := preload("res://scripts/hud_soul_tab.gd")

const CONSOLE := Rect2(20.0, 20.0, 429.0, 126.0)

var _tmp: String = ""


func _begin() -> void:
	_tmp = "user://test_soul_tab_%d.cfg" % Time.get_ticks_usec()
	MetaProgressScript.set_path_override(_tmp)
	GameManager.run_shards_earned = 0
	GameManager.run_shard_marks = {"tier": 0, "layer": 0, "min": 0}


func _end() -> void:
	if _tmp != "" and FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MetaProgressScript.set_path_override("")
	GameManager.run_shards_earned = 0


func _sum(parts: Array[Dictionary]) -> int:
	var s: int = 0
	for p in parts:
		s += int(p["amount"])
	return s


func test_gain_parts_match_banked_difference() -> void:
	_begin() ## koşucu _begin/_end'i KENDİSİ çağırmaz: gerçek user://meta.cfg'ye yazmamak için ilk satır
	var steps: Array[Dictionary] = [
		{"time": 20.0, "tier": 1}, {"time": 61.0, "tier": 1}, {"time": 95.0, "tier": 3}, {"time": 250.0, "tier": 3},
		{"time": 800.0, "tier": 10, "layer": 2},
	]
	var marks: Dictionary = {"tier": 0, "layer": 0, "min": 0}
	var banked: int = 0
	for s in steps:
		var total: int = MetaProgressScript.shards_for_run(s)
		var m: Dictionary = MetaProgressScript.run_marks(s)
		if total > banked:
			var parts: Array[Dictionary] = MetaProgressScript.gain_parts(marks, m)
			assert(_sum(parts) == total - banked, "parçalar bankalanan farka eşit (%s): %d != %d" % [str(s), _sum(parts), total - banked])
			marks = m
			banked = total
	## 95 sn'de kademe II ve III ayrı satır, her biri kendi puanıyla
	var p: Array[Dictionary] = MetaProgressScript.gain_parts({"tier": 1, "layer": 0, "min": 1}, {"tier": 3, "layer": 0, "min": 1})
	assert(p.size() == 2 and p[0]["n"] == 2 and p[0]["amount"] == 6 and p[1]["n"] == 3 and p[1]["amount"] == 7, "kademe satırları: %s" % str(p))
	assert(MetaProgressScript.run_marks({"time": 10.0, "tier": 4}) == {"tier": 0, "layer": 0, "min": 0}, "30 sn altı puan yok")
	_end()


func _make_tab() -> Control:
	var tab: Control = SoulTabScript.new()
	add_child(tab)
	tab.call("dock_to", CONSOLE)
	await get_tree().process_frame
	return tab


## Kullanıcı 2026-12-22: ruh kıymığı oyunda harcanmaz, "sadece kazanılınca ortaya çıkıp sonra kapansın" -> panelin altından inen kulak.
func test_ear_opens_only_on_gain_and_closes_again() -> void:
	_begin()
	GameManager.run_shards_earned = 3
	var tab: Control = await _make_tab()
	var ear: Control = tab.get("_ear") as Control
	assert(not ear.visible, "boşta hiçbir şey görünmez")
	GameManager.run_shards_gained.emit(2, "time:1")
	GameManager.run_shards_gained.emit(8, "tier:4")
	assert(int(tab.get("_pending_plus")) == 10, "aynı karedeki kazançlar tek +N")
	await get_tree().create_timer(SoulTabScript.SLIDE_IN + SoulTabScript.COUNT_SEC + 0.2).timeout
	assert(ear.visible and int(tab.get("_shown")) == 10, "kulak açık, sayı +10'a kadar sayar: %s" % tab.get("_shown"))
	assert(str(tab.get("_text")) == "Kademe 4", "en büyük kazancın nedeni yazar: %s" % tab.get("_text"))
	var r: Rect2 = ear.get_global_rect()
	assert(is_equal_approx(r.position.y, CONSOLE.end.y - SoulTabScript.TUCK) and r.position.x >= CONSOLE.position.x and r.end.x <= CONSOLE.end.x, "kulak panelin altında, içinde hizalı: %s" % r)
	assert(r.end.y < 300.0, "level kartlarının çıktığı yere girmez")
	GameManager.run_shards_gained.emit(2, "time:1")
	await get_tree().create_timer(SoulTabScript.COUNT_SEC + 0.2).timeout
	assert(int(tab.get("_shown")) == 12, "açıkken gelen kazanç üstüne eklenir: %s" % tab.get("_shown"))
	await get_tree().create_timer(SoulTabScript.HOLD + SoulTabScript.SLIDE_OUT + 0.3).timeout
	assert(not ear.visible, "süre dolunca kapanır")
	GameManager.run_shards_gained.emit(2, "time:1")
	await get_tree().create_timer(SoulTabScript.COUNT_SEC + 0.2).timeout
	assert(int(tab.get("_shown")) == 2, "yeni açılış baştan sayar: %s" % tab.get("_shown"))
	tab.queue_free()
	await get_tree().process_frame
	_end()


func test_every_gain_kind_has_a_reason() -> void:
	assert(SoulTabScript.reason_text("time:1", 7) == "7. dakika", "dakika kazancı oyunun dakikasını yazar")
	assert(SoulTabScript.reason_text("tier:3", 7) == "Kademe 3" and SoulTabScript.reason_text("layer:2", 7) == "Kat 2")
	assert(SoulTabScript.reason_text("contract:0", 7) == "Görev" and SoulTabScript.reason_text("quest:0", 7) == "Görev" and SoulTabScript.reason_text("achievement:0", 7) == "Başarım" and SoulTabScript.reason_text("victory:0", 7) == "Zafer")
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	for kind: String in ["contract", "quest", "victory", "achievement"]:
		assert(src.contains("\"%s\", 0)" % kind), "kazanç türü hâlâ aynı adla geliyor: %s" % kind)


func test_tick_plan_rises_and_ends_on_octave() -> void:
	var small: Array = SoulTabScript.tick_plan(2)
	var big: Array = SoulTabScript.tick_plan(22)
	assert(small.size() == SoulTabScript.TICK_MIN and big.size() == SoulTabScript.TICK_MAX, "tık sayısı kazançla artar, sınırlı")
	assert(SoulTabScript.tick_plan(7).size() == 7, "+7 -> 7 tık")
	for plan: Array in [small, big]:
		assert(int(plan[-1][0]) == 12 and float(plan[-1][1]) > float(plan[0][1]), "son tık oktav ve daha yüksek")
		for i in range(1, plan.size()):
			assert(int(plan[i][0]) > int(plan[i - 1][0]), "perde her tıkta yükselir")
	assert(SoulTabScript.TICK_STREAM != null, "kıymık sesi yüklü")
