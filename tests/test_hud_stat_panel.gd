extends Node

## Stat listesi (hud_stat_panel.gd STATS): 2026-12-22'den beri HUD'da panel / düğme yok; liste ve biçim yardımcıları Envanter'de kullanılıyor.

const StatPanel := preload("res://scripts/hud_stat_panel.gd")


func test_sixteen_stats_with_icons_and_tips() -> void:
	assert(StatPanel.STATS.size() == 16, "16 stat olmalı (2 sayfa x 8)")
	var ids: Dictionary = {}
	for s in StatPanel.STATS:
		ids[s[0]] = true
		var tex: Texture2D = load(StatPanel.ICON_DIR + str(s[0]) + ".png") as Texture2D
		assert(tex != null, "Simge yok: %s" % s[0])
		assert(tex.get_size() == Vector2(48, 48), "Simge 48x48 olmalı (24 px çizilir): %s" % s[0])
	assert(ids.size() == 16, "Aynı stat iki kez")
	## Kullanıcı: can/kalkan MİKTARI ve toplama mesafesi olmasın.
	for banned in ["max_health", "shield_max", "pickup_range"]:
		assert(not ids.has(banned), "Panelde olmaması gereken stat: %s" % banned)


func test_values_never_overflow() -> void:
	var budget: float = StatPanel.value_w()
	for t in ["%600", "%250", "9999", "999.9", "x9.99", "%175", "12345", "%12345", "1234.5", "99999999", "x123.45"]:
		var f: String = StatPanel.fit(t)
		var w: float = StatPanel.font().get_string_size(f, HORIZONTAL_ALIGNMENT_LEFT, -1, StatPanel.FONT_PX).x
		assert(w <= budget, "'%s' -> '%s' %d px > %d px" % [t, f, int(w), int(budget)])
	assert(StatPanel.fit("12345") == "12k", "12345 kısaltması 12k olmalı, %s" % StatPanel.fit("12345"))
	assert(StatPanel.fit("%45") == "%45", "Sığan değer değişmemeli")
	## Hücre: simge + yazı payı sütun genişliğini aşmaz.
	assert(StatPanel.PAD + StatPanel.ICON + StatPanel.GAP + budget + StatPanel.PAD <= StatPanel.col_w() + 0.01)


## Madde 369: Can Çalma ipucundaki iyileşme miktarı GameManager.LIFESTEAL_HEAL'den okunur (eskiden metin "2 can" diyordu, gerçek değer 1'di).
func test_lifesteal_tip_reads_the_real_heal_amount() -> void:
	var StatsPanel := preload("res://scripts/stats_panel.gd")
	var row: Array = []
	for r in StatsPanel.EXTRA_ROWS:
		if r[0] == "lifesteal":
			row = r
	assert(not row.is_empty(), "lifesteal satırı olmalı")
	var tip: String = StatsPanel.row_tip(row)
	assert(not tip.contains("{HEAL}"), "yer tutucu doldurulmalı: %s" % tip)
	var heal: float = GameManager.LIFESTEAL_HEAL
	var want: String = str(int(heal)) if is_equal_approx(heal, round(heal)) else ("%.1f" % heal).replace(".", ",")
	assert(tip.contains("%s can" % want), "ipucu gerçek iyileşmeyi (%s can) yazmalı: %s" % [want, tip])
