extends Node

## HIZLI İLK KADEMELER (madde 868, ada denge planı): GameManager.fast_early_tiers açıkken K1-K4 gerçekte 110 sn sürer (kademe saati
## 150/110 kat hızlı akar), sonra 1:1; kapalıyken (testler) eski düz saat. Kademe başına dalga sayısı aynı kalsın diye dalga aralığı da kısalır.

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")


func test_clock_mapping() -> void:
	var f := func(raw: float) -> float: return SpawnerScript.tier_clock_from_raw(raw, 150.0, true)
	assert(is_equal_approx(f.call(0.0), 0.0))
	assert(is_equal_approx(f.call(110.0), 150.0), "K2 başı 110. sn")
	assert(is_equal_approx(f.call(440.0), 600.0), "K5 başı 440. sn")
	assert(is_equal_approx(f.call(500.0), 660.0), "sonra 1:1")
	assert(is_equal_approx(SpawnerScript.tier_clock_from_raw(500.0, 150.0, false), 500.0), "kapalıyken düz saat")


func test_spawner_tiers_and_wave_rate() -> void:
	var prev_flag: bool = GameManager.fast_early_tiers
	var prev_time: float = GameManager.game_time
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	GameManager.fast_early_tiers = true
	GameManager.game_time = 330.0
	var t4: int = sp._current_tier()
	var rate_early: float = sp._tier_clock_rate()
	GameManager.game_time = 440.0
	var t5: int = sp._current_tier()
	var rate_late: float = sp._tier_clock_rate()
	GameManager.game_time = 552.6 ## K5 bossu kademe saatinde 712,5'te (4 x 150 + %75)
	var boss_clock: float = sp._tier_time()
	GameManager.fast_early_tiers = false
	GameManager.game_time = 440.0
	var t_flat: int = sp._current_tier()
	GameManager.fast_early_tiers = prev_flag
	GameManager.game_time = prev_time
	sp.free()
	assert(t4 == 4 and t5 == 5, "330. sn K4, 440. sn K5: %d / %d" % [t4, t5])
	assert(is_equal_approx(rate_early, 150.0 / 110.0) and is_equal_approx(rate_late, 1.0), "dalga aralığı oranı")
	assert(boss_clock >= 712.5, "K5 bossu 552,5. sn'de: %.1f" % boss_clock)
	assert(t_flat == 3, "kapalıyken 440. sn eski gibi K3")


func test_final_boss_halves_waves() -> void:
	assert(is_equal_approx(SpawnerScript.FINAL_BOSS_WAVE_MULT, 0.5))
