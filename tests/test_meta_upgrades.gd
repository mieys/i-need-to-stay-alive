extends Node

## RUH AĞACI (madde 888): Ruh Mağazası GELİŞTİRMELER = yetenek ağacı, Ustalık Puanı -> seviye -> gelişim puanı (scripts/meta_upgrades.gd).
## Eskiden 20 düz geliştirme (Ruh Kıymığı ile, madde 126). Hepsi GEÇİCİ kayıt dosyasında.

const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const MetaUpgradesScript: GDScript = preload("res://scripts/meta_upgrades.gd")
const SoulShopScript: GDScript = preload("res://scripts/soul_shop_screen.gd")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")

## Ücretsiz Karıştırma / Dirilme / Evrim dahil bütün stat düğümlerine giden yol (çatallarda "a", Ağır El saldırı hızını değiştirir).
const ALL_STATS_PATH := ["t1", "t2a", "t2b", "t2c", "t3", "t4a", "t5", "b1s", "b1n", "c1", "c2a", "c2b", "c2c", "c3", "c4a", "c5", "b2s",
	"k1", "k2a", "k2b", "k2c", "k3", "k4a", "k5", "b3s", "s1", "s2a", "s2b", "s2c", "s3", "s4a", "s5"]

var _tmp: String = ""


## level: başlangıç ustalık seviyesi (o seviyeye yetecek Ustalık Puanı yazılır). -1 = ağacın tamamına yetecek kadar.
func _begin(level: int = 0, shards: int = 0) -> void:
	_tmp = "user://test_upgrades_%d.cfg" % Time.get_ticks_usec()
	MetaProgressScript.set_path_override(_tmp)
	MetaProgressScript.set_unlock_all(false)
	var data: Dictionary = MetaProgressScript.load_all()
	var lv: int = MetaUpgradesScript.level_cap() if level < 0 else level
	data["mastery_xp"] = MetaUpgradesScript.xp_for_level(lv)
	data["shards"] = shards
	MetaProgressScript.commit(data)


func _end() -> void:
	if _tmp != "" and FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MetaProgressScript.set_path_override("")
	_tmp = ""


func _buy_all(ids: Array) -> void:
	for id: String in ids:
		for i in MetaUpgradesScript.max_rank(id):
			assert(MetaUpgradesScript.buy(id), "%s %d. kademe alınamadı (durum %s)" % [id, i + 1, MetaUpgradesScript.state(id)])


func test_tree_is_sane() -> void:
	var ids: Dictionary = {}
	for n: Dictionary in MetaUpgradesScript.NODES:
		var id: String = str(n["id"])
		assert(not ids.has(id), "tekrarlı düğüm: %s" % id)
		ids[id] = true
		if n.has("stat"):
			assert(not MetaUpgradesScript.def(str(n["stat"])).is_empty(), "%s: bilinmeyen stat %s" % [id, n["stat"]])
		if n.has("fx"):
			assert(MetaUpgradesScript.FX.has(str(n["fx"])), "%s: bilinmeyen etki" % id)
			for l: Array in n.get("lines", []):
				for k: Array in l[2]:
					assert((MetaUpgradesScript.FX[n["fx"]] as Dictionary).has(str(k[0])), "%s: satır anahtarı yok %s" % [id, k[0]])
		var ex: String = str(n.get("ex", ""))
		if ex != "":
			assert(str(MetaUpgradesScript.node(ex).get("ex", "")) == id, "%s eşi karşılıklı değil" % id)
			assert(MetaUpgradesScript.total_cost(ex) == MetaUpgradesScript.total_cost(id), "%s: çift bedeli eşit olmalı" % id)
		if id != "root":
			assert(str(MetaUpgradesScript.node(id).get("name", "")) != "" and str(MetaUpgradesScript.node(id).get("desc", "")) != "", "%s ad/açıklama" % id)
			for c in n["costs"]:
				assert(int(c) >= 1, "%s: kademe bedeli en az 1" % id)
	## her stat en az bir düğümde; bağlantılar geçerli ve her düğüme kökten ulaşılır
	for d: Dictionary in MetaUpgradesScript.LIST:
		assert(MetaUpgradesScript.max_bonus(str(d["id"])) > 0.0, "statın düğümü yok: %s" % d["id"])
	var seen: Dictionary = {"root": true}
	var q: Array = ["root"]
	while not q.is_empty():
		for nb: String in MetaUpgradesScript.neighbors(str(q.pop_back())):
			assert(ids.has(nb), "bilinmeyen bağlantı: %s" % nb)
			if not seen.has(nb):
				seen[nb] = true
				q.append(nb)
	assert(seen.size() == ids.size(), "kökten ulaşılamayan düğüm var: %d/%d" % [seen.size(), ids.size()])
	assert(MetaUpgradesScript.tree_total() == 276, "ağacın tamamı 276 GP: %d" % MetaUpgradesScript.tree_total())
	assert(MetaUpgradesScript.level_cap() == 92, "azami seviye 92: %d" % MetaUpgradesScript.level_cap())


## Adil fiyat kuralının temeli: statların ağaçtaki toplam etkisi eski 20 geliştirmenin azami toplamıyla aynı (madde 888).
func test_stat_totals_match_old_upgrades() -> void:
	var want: Dictionary = {"pickup": 0.8, "attack": 30.0, "atk_speed": 0.2, "regen": 12.0, "health": 105.0, "lifesteal": 0.15, "speed": 0.12,
		"shield_amount": 0.32, "shield_regen": 4.0, "heal_power": 0.2, "crit_chance": 0.1, "crit_damage": 0.3, "luck": 5.0, "discount": 0.1,
		"shield_protection": 0.1, "free_reroll": 1.0, "evo_reroll": 1.0, "revive": 1.0, "cooldown": 0.12, "skill_cost": 0.2, "shield_pen": 0.1}
	for id: String in want.keys():
		assert(absf(MetaUpgradesScript.max_bonus(id) - float(want[id])) < 0.0001, "%s toplamı %s olmalı: %s" % [id, want[id], MetaUpgradesScript.max_bonus(id)])


func test_mastery_levels_and_points() -> void:
	assert(MetaUpgradesScript.xp_for_level(1) == 300 and MetaUpgradesScript.xp_for_level(2) == 612)
	assert(MetaUpgradesScript.level_for_xp(0) == 0 and MetaUpgradesScript.level_for_xp(299) == 0 and MetaUpgradesScript.level_for_xp(300) == 1)
	assert(MetaUpgradesScript.level_for_xp(99999999) == MetaUpgradesScript.level_cap(), "azamide durur")
	_begin(10)
	assert(MetaUpgradesScript.mastery_level() == 10 and MetaUpgradesScript.points_total() == 30 and MetaUpgradesScript.points_free() == 30)
	var lp: Array = MetaUpgradesScript.level_progress()
	assert(int(lp[0]) == 10 and int(lp[1]) == 0 and int(lp[2]) == MetaUpgradesScript.xp_to_next(10))
	_end()


func test_buy_needs_connection_points_and_respects_pairs() -> void:
	_begin(0)
	assert(MetaUpgradesScript.state("t1") == "poor" and not MetaUpgradesScript.buy("t1"), "puansız alınmaz")
	_end()
	_begin(10)
	assert(MetaUpgradesScript.state("t2a") == "lock" and not MetaUpgradesScript.buy("t2a"), "bağlı değilken alınmaz")
	assert(MetaUpgradesScript.buy("t1") and MetaUpgradesScript.points_free() == 29)
	assert(MetaUpgradesScript.can_buy("t2a"))
	_buy_all(["t2a", "t3", "t4a"])
	assert(MetaUpgradesScript.state("t4b") == "excl" and not MetaUpgradesScript.buy("t4b"), "çatalın eşi kapanır")
	assert(MetaUpgradesScript.state("t3") == "max" and not MetaUpgradesScript.buy("t3"), "tek alımlık ikinci kez alınmaz")
	assert(MetaUpgradesScript.has_fx("hazine_avcisi") and not MetaUpgradesScript.has_fx("bilge"))
	_end()


func test_reset_is_free_and_persists() -> void:
	_begin(20)
	_buy_all(["c1", "c2b"])
	var spent: int = MetaUpgradesScript.points_spent()
	assert(spent == 6 + 10 and MetaUpgradesScript.points_free() == 60 - spent)
	MetaProgressScript.set_path_override(_tmp) ## önbelleği bırak, diskten oku
	assert(MetaUpgradesScript.rank("c2b") == 5, "kademe diskten gelmedi")
	assert(MetaUpgradesScript.reset_all() == spent, "sıfırlama bütün puanı geri verir")
	assert(MetaUpgradesScript.points_free() == 60 and MetaUpgradesScript.rank("c1") == 0 and not MetaUpgradesScript.can_reset())
	assert(MetaUpgradesScript.reset_all() == -1)
	_end()


## Taşıma: eski düz geliştirmelere harcanan kıymık iade edilir, ustalık şimdiye kadar kazanılan kıymıktan başlar.
func test_old_upgrades_are_refunded_and_mastery_seeded() -> void:
	_tmp = "user://test_upgrades_old_%d.cfg" % Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 10)
	cfg.set_value("meta", "total_earned", 500)
	cfg.set_value("upgrades", "attack", 3)
	cfg.set_value("upgrade_spent", "attack", 120)
	cfg.save(_tmp)
	MetaProgressScript.set_path_override(_tmp)
	var data: Dictionary = MetaProgressScript.load_all()
	assert(int(data["shards"]) == 130, "harcanan iade: %d" % int(data["shards"]))
	assert((data["upgrades"] as Dictionary).is_empty() and (data["upgrade_spent"] as Dictionary).is_empty())
	assert(MetaProgressScript.mastery_xp() == 500 * MetaProgressScript.MASTERY_PER_SHARD, "ustalık kazanılandan: %d" % MetaProgressScript.mastery_xp())
	MetaProgressScript.set_path_override(_tmp)
	assert(MetaProgressScript.shards() == 130, "taşıma diske yazıldı, ikinci okumada yine iade edilmez")
	_end()


func test_run_gains_give_mastery_and_harvest_multiplies() -> void:
	_begin(0)
	assert(MetaProgressScript.grant_victory() == 150 and MetaProgressScript.mastery_xp() == 150 * MetaProgressScript.MASTERY_PER_SHARD)
	_end()
	_begin(-1)
	_buy_all(["t1", "t2a", "t3", "t4a", "t5", "t6b"])
	assert(MetaUpgradesScript.has_fx("ruh_hasadi"))
	var xp0: int = MetaProgressScript.mastery_xp()
	assert(MetaProgressScript.grant_victory() == 195, "Ruh Hasadı +%30")
	assert(MetaProgressScript.mastery_xp() - xp0 == 195 * MetaProgressScript.MASTERY_PER_SHARD)
	_end()


func test_inactive_in_plain_headless_gives_no_bonus() -> void:
	## Yol geçersiz kılması yokken başsız koşu gerçek kaydı okumaz (stat testleri kararlı kalsın).
	MetaProgressScript.set_path_override("")
	if OS.get_environment(MetaProgressScript.ENV_PATH) == "" and DisplayServer.get_name() == "headless":
		assert(not MetaUpgradesScript.active() and is_equal_approx(MetaUpgradesScript.bonus("attack"), 0.0) and not MetaUpgradesScript.has_fx("cam_top"))


func test_format_value_and_lines() -> void:
	assert(MetaUpgradesScript.format_value("pickup", 0.08) == "+%8", MetaUpgradesScript.format_value("pickup", 0.08))
	assert(MetaUpgradesScript.format_value("lifesteal", 0.015) == "+%1.5", MetaUpgradesScript.format_value("lifesteal", 0.015))
	assert(MetaUpgradesScript.format_value("attack", 6.0) == "+6")
	assert(MetaUpgradesScript.format_value("revive", 1.0) == "+1")
	var lines: Array = MetaUpgradesScript.line_texts("s6a")
	assert(lines.size() == 2 and lines[0][0] == "up" and str(lines[0][1]).contains("%30") and lines[1][0] == "down", str(lines))


func test_shop_discount_stacks_with_para_and_caps() -> void:
	_begin(20)
	var saved: String = GameManager.selected_spiritual
	GameManager.selected_spiritual = "can"
	assert(GameManager.apply_shop_discount(100) == 100, "geliştirme yokken indirim yok")
	assert(MetaUpgradesScript.buy("t1") and MetaUpgradesScript.buy("t2b"))
	assert(GameManager.apply_shop_discount(100) == 98, "1 kademe %2: %d" % GameManager.apply_shop_discount(100))
	GameManager.selected_spiritual = "para"
	assert(GameManager.apply_shop_discount(100) == 88, "Para %10 + %2 toplanır: %d" % GameManager.apply_shop_discount(100))
	for i in 4:
		assert(MetaUpgradesScript.buy("t2b"))
	assert(GameManager.apply_shop_discount(100) == 80, "Para %10 + 5 kademe %10 = %20: %d" % GameManager.apply_shop_discount(100))
	GameManager.selected_spiritual = saved
	_end()


func test_rerolls_and_revives_on_run_reset() -> void:
	_begin(-1)
	var saved_revives: int = GameManager.max_revives
	var saved_char: int = GameManager.selected_char_id
	GameManager.selected_char_id = 3 ## özel statı GameManager'a dokunmayan karakter (madde 677)
	GameManager.reset()
	assert(GameManager.max_revives == 3 and GameManager.free_rerolls_per_card == 0 and GameManager.free_evo_rerolls_left == 1)
	_buy_all(["t1", "t2c", "t3", "b1s", "b1n"])
	GameManager.reset()
	assert(GameManager.max_revives == 4 and GameManager.revives_remaining == 4, "Dirilme Hakkı +1")
	assert(GameManager.free_rerolls_per_card == 1, "Ücretsiz Karıştırma kart başına 1")
	_buy_all(["t4a", "t5", "t6a"])
	GameManager.reset()
	assert(GameManager.free_evo_rerolls_left == 2, "Evrim Karıştırma hakkı 2'ye çıkarır")
	assert(GameManager.free_rerolls_per_card == 3 and is_equal_approx(GameManager.reroll_cost_mult, 2.0), "Kumarbaz +2 bedava, ücretli 2 kat")
	_buy_all(["c2a", "c3", "c4a", "c5", "c6a"])
	GameManager.reset()
	assert(GameManager.max_revives == 3, "Ölümsüz İrade -1 dirilme: %d" % GameManager.max_revives)
	MetaUpgradesScript.reset_all()
	GameManager.selected_char_id = saved_char
	GameManager.reset()
	GameManager.max_revives = saved_revives
	_end()


class FakeLevelPlayer extends Node2D:
	var level: int = 12
	var luck: float = 0.0
	var max_health: float = 520.0

	func get_upgrade_count(_id: String) -> int:
		return 0


## Ücretsiz Karıştırma KART BAŞINA: her level atlama ekranında ilk karıştırma bedava, ikincisi altınla; yeni kartta hak yenilenir.
func test_free_reroll_is_once_per_level_up_card() -> void:
	var saved_free: int = GameManager.free_rerolls_per_card
	var saved_gold: int = GameManager.gold
	var fake := FakeLevelPlayer.new()
	fake.add_to_group("player")
	add_child(fake)
	GameManager.free_rerolls_per_card = 1
	GameManager.gold = 1000
	var scene: PackedScene = load("res://scenes/level_up_screen.tscn") as PackedScene
	var first: CanvasLayer = scene.instantiate()
	add_child(first)
	assert(first._free_rerolls_left() == 1, "yeni kartta 1 bedava hak")
	first._on_reroll_pressed()
	assert(GameManager.gold == 1000 and first._free_rerolls_left() == 0, "ilk karıştırma bedava ve hak bitti")
	first._on_reroll_pressed()
	assert(GameManager.gold < 1000 and first._free_rerolls_left() == 0, "aynı kartta ikinci karıştırma altın harcar")
	var second: CanvasLayer = scene.instantiate()
	add_child(second)
	assert(second._free_rerolls_left() == 1, "bir sonraki level atlama kartında hak yeniden 1")
	var gold_before: int = GameManager.gold
	second._on_reroll_pressed()
	assert(GameManager.gold == gold_before, "yeni kartta ilk karıştırma yine bedava")
	first.free()
	second.free()
	fake.free()
	GameManager.free_rerolls_per_card = saved_free
	GameManager.gold = saved_gold


func _spawn_player() -> Node:
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	p.set_process(false)
	p.set_physics_process(false)
	return p


func test_player_gets_every_stat_bonus() -> void:
	_begin(-1)
	var saved_id: int = GameManager.selected_char_id
	GameManager.selected_char_id = 1
	var base: Node = _spawn_player()
	var b: Dictionary = {
		"pickup": base.pickup_range_percent, "ap": base.damage_bonus, "fr": base.fire_rate_mult, "regen": base.heal_regen_card_bonus,
		"hp": base.max_health, "ls": base.lifesteal_percent, "spd": base.speed_card_percent, "sh": base.shield_max_percent,
		"shr": base.item_shield_regen_flat, "hsp": base.heal_shield_power, "cc": base.crit_chance_bonus, "cd": base.crit_damage_bonus,
		"luck": base.luck, "prot": base.shield_protection_bonus, "cdr": base.cooldown_reduction_percent,
		"cost": base.item_skill_shield_cost_reduction, "pen": base.shield_pen_percent, "dodge": base.dodge_chance,
		"range": base.weapon_range_bonus, "exp": base.exp_gain_percent}
	base.queue_free()
	_buy_all(ALL_STATS_PATH)
	var p: Node = _spawn_player()
	assert(is_equal_approx(p.pickup_range_percent, float(b["pickup"]) + 0.8), "toplama: %s" % p.pickup_range_percent)
	assert(is_equal_approx(p.damage_bonus, float(b["ap"]) + 30.0), "saldırı gücü +30: %s" % p.damage_bonus)
	assert(absf(p.fire_rate_mult - float(b["fr"]) * 0.8 * 1.08) < 0.0001, "saldırı hızı (+ Ağır El): %s" % p.fire_rate_mult)
	assert(is_equal_approx(p.heal_regen_card_bonus, float(b["regen"]) + 12.0), "can yenilenmesi: %s" % p.heal_regen_card_bonus)
	assert(is_equal_approx(p.max_health, float(b["hp"]) + 105.0) and is_equal_approx(p.health, p.max_health), "can +105 ve dolu: %s/%s" % [p.health, p.max_health])
	assert(absf(p.lifesteal_percent - (float(b["ls"]) + 0.15)) < 0.0001, "can çalma: %s" % p.lifesteal_percent)
	assert(absf(p.speed_card_percent - (float(b["spd"]) + 0.12)) < 0.0001, "hareket hızı: %s" % p.speed_card_percent)
	assert(absf(p.shield_max_percent - (float(b["sh"]) + 0.32)) < 0.0001, "kalkan miktarı: %s" % p.shield_max_percent)
	assert(absf(p.item_shield_regen_flat - (float(b["shr"]) + 4.0)) < 0.0001, "kalkan yenilenmesi: %s" % p.item_shield_regen_flat)
	assert(absf(p.heal_shield_power - (float(b["hsp"]) + 0.2)) < 0.0001, "iyileştirme gücü: %s" % p.heal_shield_power)
	assert(absf(p.crit_chance_bonus - (float(b["cc"]) + 0.1)) < 0.0001, "kritik oran: %s" % p.crit_chance_bonus)
	assert(absf(p.crit_damage_bonus - (float(b["cd"]) + 0.3)) < 0.0001, "kritik hasar: %s" % p.crit_damage_bonus)
	assert(absf(p.luck - (float(b["luck"]) + 5.0)) < 0.0001, "şans: %s" % p.luck)
	assert(absf(p.shield_protection_bonus - (float(b["prot"]) + 0.1)) < 0.0001, "kalkan soğurma: %s" % p.shield_protection_bonus)
	assert(absf(p.cooldown_reduction_percent - (float(b["cdr"]) + 0.12)) < 0.0001, "bekleme: %s" % p.cooldown_reduction_percent)
	assert(absf(p.item_skill_shield_cost_reduction - (float(b["cost"]) + 0.2)) < 0.0001, "yetenek bedeli: %s" % p.item_skill_shield_cost_reduction)
	assert(absf(p.shield_pen_percent - (float(b["pen"]) + 0.1)) < 0.0001, "kalkan delme: %s" % p.shield_pen_percent)
	assert(absf(p.dodge_chance - (float(b["dodge"]) + 0.06)) < 0.0001, "sıvışma: %s" % p.dodge_chance)
	assert(absf(p.weapon_range_bonus - (float(b["range"]) + 0.16)) < 0.0001, "menzil: %s" % p.weapon_range_bonus)
	assert(absf(p.exp_gain_percent - (float(b["exp"]) + 0.16)) < 0.0001, "tecrübe: %s" % p.exp_gain_percent)
	p.queue_free()
	GameManager.selected_char_id = saved_id
	_end()


func test_player_tree_effects() -> void:
	_begin(-1)
	var saved_id: int = GameManager.selected_char_id
	GameManager.selected_char_id = 1
	var base: Node = _spawn_player()
	var hp0: float = base.max_health
	base.queue_free()
	_buy_all(["s1", "s2a", "s3", "s4a", "s5", "s6a"]) ## İlk Kan + Ağır El + Cam Top
	var p: Node = _spawn_player()
	assert(is_equal_approx(p.max_health, maxf(1.0, round((hp0 + 0.0) * 0.75))), "Cam Top koşu başı can -%%25: %s (taban %s)" % [p.max_health, hp0])
	var r: Array = p.meta_tree_hit(10.0, false, false)
	assert(absf(float(r[0]) - 10.0 * 1.18 * 1.30) < 0.001 and not bool(r[1]), "Ağır El x Cam Top: %s" % str(r))
	var rc: Array = p.meta_tree_hit(10.0, false, true)
	assert(bool(rc[1]) and float(rc[0]) > float(r[0]), "İlk Kan: canı tam hedefe kritik: %s" % str(rc))
	## Ölümsüz İrade yok: die() normal; Kızgınlık yok: hız etkisi 0
	assert(is_equal_approx(p._meta_rage_haste(), 0.0))
	p.queue_free()
	MetaUpgradesScript.reset_all()
	_buy_all(["s1", "s2a", "s3", "s4b", "s5", "s6b"]) ## Seri El + Kızgınlık
	var q: Node = _spawn_player()
	assert(absf(q._meta_rage_haste() + 0.05) < 0.0001, "birikimsiz Kızgınlık -%5")
	q._meta_tree_on_kill()
	q._meta_tree_on_kill()
	assert(absf(q._meta_rage_haste() - 0.10) < 0.0001, "2 öldürme +%%10: %s" % q._meta_rage_haste())
	q.queue_free()
	GameManager.selected_char_id = saved_id
	_end()


func test_shop_upgrades_tab_builds_and_buys() -> void:
	_begin(5)
	var screen: Node = SoulShopScript.new()
	add_child(screen)
	screen._on_tab_pressed("upgrades")
	assert(screen._list.has_method("buttons") and (screen._list.buttons() as Array).size() == MetaUpgradesScript.NODES.size(),
		"ağaç düğümleri: %s" % str(screen._list))
	screen._on_upgrade_pressed("t1")
	assert(MetaUpgradesScript.rank("t1") == 1 and MetaUpgradesScript.points_free() == 14)
	## Sıfırlama iki adımlı: ilk basış sadece onay ister.
	screen._on_reset_pressed()
	assert(MetaUpgradesScript.rank("t1") == 1 and screen._confirm_id == "reset")
	screen._on_reset_pressed()
	assert(MetaUpgradesScript.rank("t1") == 0 and MetaUpgradesScript.points_free() == 15)
	screen.queue_free()
	_end()
