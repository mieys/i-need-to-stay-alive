extends Node

## RUH KIYMIĞI ROZETİ (hud_soul_tab.gd, 2026-12-01 kulak -> 2026-12-02 küçük rozet): kazanç parçaları (MetaProgress.run_marks / gain_parts)
## bankalanan farkla birebir aynı; rozet yalnız bu oyunun kıymığını gösterir ve kazançta sayarak artar. GEÇİCİ meta dosyası.

const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const SoulTabScript := preload("res://scripts/hud_soul_tab.gd")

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


func test_badge_shows_run_shards_and_counts_up() -> void:
	_begin()
	GameManager.run_shards_earned = 3 ## geri katılım / host devri: rozet mevcut koşu değeriyle başlar
	var tab: Control = SoulTabScript.new()
	add_child(tab)
	await get_tree().process_frame
	assert((tab.get("_tab_count") as Label).text == "3", "rozet yalnız bu oyunun kıymığını gösterir")
	GameManager.run_shards_earned = 5
	GameManager.run_shards_gained.emit(2, "time:1")
	GameManager.run_shards_earned = 13
	GameManager.run_shards_gained.emit(8, "tier:4")
	assert(int(tab.get("_pending_plus")) == 10, "aynı karedeki kazançlar tek +N")
	await get_tree().create_timer(SoulTabScript.ROLL_SEC + 0.2).timeout
	assert((tab.get("_tab_count") as Label).text == "13", "sayı bu oyunun toplamına kadar sayar: %s" % (tab.get("_tab_count") as Label).text)
	assert(not tab.has_method("set_open"), "açılır panel yok")
	tab.queue_free()
	await get_tree().process_frame
	_end()


## Kullanıcı 2026-12-04: "kazanılınca gösterge büyüyüp parıldasın". Kazançta rozet x POP_SCALE büyür + hale yanar, sonra eski boyuna döner.
func test_gain_pops_and_glows_then_settles() -> void:
	_begin()
	GameManager.run_shards_earned = 0
	var tab: Control = SoulTabScript.new()
	add_child(tab)
	await get_tree().process_frame
	var badge: Control = tab.get("_tab") as Control
	var glow: Control = tab.get("_glow") as Control
	assert(badge.scale == Vector2.ONE and glow.modulate.a == 0.0, "boşta rozet normal boy, hale sönük")
	GameManager.run_shards_earned = 4
	GameManager.run_shards_gained.emit(4, "tier:1")
	await get_tree().create_timer(SoulTabScript.POP_IN + 0.15).timeout
	assert(badge.scale.x > 1.8, "kazançta rozet büyür: %s" % badge.scale)
	assert(glow.modulate.a > 0.3, "kazançta hale yanar: %s" % glow.modulate.a)
	await get_tree().create_timer(SoulTabScript.ROLL_SEC + SoulTabScript.POP_OUT + 0.5).timeout
	assert(badge.scale.is_equal_approx(Vector2.ONE), "sonra eski boyuna döner: %s" % badge.scale)
	assert(glow.modulate.a < 0.01, "hale söner: %s" % glow.modulate.a)
	tab.queue_free()
	await get_tree().process_frame
	_end()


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
