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
func _init() -> void:
	MetaUpgradesScript.set_path_mode(false)


func _exit_tree() -> void:
	MetaUpgradesScript.set_path_mode(true)


func _begin(level: int = 0, shards: int = 0) -> void:
	_tmp = "user://test_upgrades_%d.cfg" % Time.get_ticks_usec()
	MetaProgressScript.set_path_override(_tmp)
	MetaProgressScript.set_unlock_all(false)
	var data: Dictionary = MetaProgressScript.load_all()
	var lv: int = MetaUpgradesScript.level_cap() if level < 0 else level
	## -1: bütün stat düğümlerini alan testler 80 GP'ye takılmasın (gerçek tavan _begin(40) ile denenir)
	MetaUpgradesScript.set_extra_points(1000 if level < 0 else 0)
	data["mastery_xp"] = MetaUpgradesScript.xp_for_level(lv)
	data["shards"] = shards
	MetaProgressScript.commit(data)


func _end() -> void:
	if _tmp != "" and FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MetaProgressScript.set_path_override("")
	MetaUpgradesScript.set_extra_points(0)
	MetaUpgradesScript.set_view_char(0)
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
	## Değerler/bedeller tools/ruh_agaci_duzenleyici.html ile elle ayarlanıyor (madde 960): sabit toplam kilitlenmez, kural denetlenir.
	assert(MetaUpgradesScript.tree_total() > 0, "ağaç boş: %d" % MetaUpgradesScript.tree_total())
	assert(MetaUpgradesScript.level_cap() == 40, "azami seviye 40: %d" % MetaUpgradesScript.level_cap())
	## "1,5 ağaç" = 1,5 DAL (kullanıcı 2026-12-05): azami GP ortalama dalın ~1,5 katı; dal kapısıyla iki dalın ana taşı birden sığmaz.
	var cap_points: int = MetaUpgradesScript.level_cap() * MetaUpgradesScript.POINTS_PER_LEVEL
	var gate: Dictionary = MetaUpgradesScript.ROW_GATE
	var sum_branches: int = 0
	for b: String in ["talih", "can", "kalkan", "saldiri"]:
		var rows: Dictionary = {} ## sıra -> GP (çiftten biri)
		for n: Dictionary in MetaUpgradesScript.NODES:
			var ex: String = str(n.get("ex", ""))
			if str(n["branch"]) != b or (ex != "" and ex < str(n["id"])):
				continue
			var y: int = int(float(n["y"]))
			rows[y] = int(rows.get(y, 0)) + MetaUpgradesScript.total_cost(str(n["id"]))
		var below: int = 0
		for y in range(1, 7):
			assert(below >= int(gate.get(y, 0)), "%s dalı %d. sıraya ulaşamıyor: %d < %d" % [b, y, below, int(gate.get(y, 0))])
			below += int(rows.get(y, 0))
		sum_branches += below
	var avg: float = float(sum_branches) / 4.0
	assert(cap_points >= int(avg * 1.4) and cap_points <= int(avg * 1.6), "1,5 dal: %d GP, ortalama dal %.1f" % [cap_points, avg])
	assert(cap_points < 2 * (int(gate[6]) + 10), "iki ana taş sığmamalı: %d GP" % cap_points)


## Adil fiyat kuralının temeli: statların ağaçtaki toplam etkisi eski 20 geliştirmenin azami toplamıyla aynı (madde 888).
func test_stat_totals_match_old_upgrades() -> void:
	var want: Dictionary = {"pickup": 0.8, "attack": 30.0, "atk_speed": 0.2, "regen": 12.0, "health": 105.0, "lifesteal": 0.15, "speed": 0.12,
		"shield_flat": 85.0, "shield_regen": 4.0, "heal_power": 0.2, "crit_chance": 0.1, "crit_damage": 0.3, "luck": 5.0, "discount": 0.1,
		"shield_protection": 0.1, "free_reroll": 1.0, "revive": 1.0, "cooldown": 0.12, "skill_cost": 0.2, "shield_pen": 0.1}
	## madde 960: değerler elle ayarlanıyor -> tam eşitlik yerine: her stat ağaçta VAR ve max_bonus = düğümlerin tam kademe toplamı (stat_at)
	for id: String in want.keys():
		var sum: float = 0.0
		for nid: String in MetaUpgradesScript.node_ids():
			if str(MetaUpgradesScript.node(nid).get("stat", "")) == id:
				sum += MetaUpgradesScript.stat_at(nid, MetaUpgradesScript.max_rank(nid))
		assert(MetaUpgradesScript.max_bonus(id) > 0.0 and absf(MetaUpgradesScript.max_bonus(id) - sum) < 0.0001, "%s toplamı: %s / %s" % [id, MetaUpgradesScript.max_bonus(id), sum])


func test_mastery_levels_and_points() -> void:
	assert(MetaUpgradesScript.xp_for_level(1) == 450 and MetaUpgradesScript.xp_for_level(2) == 955)
	assert(MetaUpgradesScript.level_for_xp(0) == 0 and MetaUpgradesScript.level_for_xp(449) == 0 and MetaUpgradesScript.level_for_xp(450) == 1)
	assert(MetaUpgradesScript.level_for_xp(99999999) == MetaUpgradesScript.level_cap(), "azamide durur")
	assert(MetaUpgradesScript.xp_for_level(40) == 60900, "40. seviye toplamı: %d" % MetaUpgradesScript.xp_for_level(40))
	assert(MetaUpgradesScript.level_for_xp(MetaProgressScript.SHARDS_VICTORY * MetaProgressScript.MASTERY_PER_SHARD + 1450) == 5, "ilk zafer ~5 seviye")
	_begin(10)
	assert(MetaUpgradesScript.mastery_level() == 10 and MetaUpgradesScript.points_total() == 20 and MetaUpgradesScript.points_free() == 20)
	var lp: Array = MetaUpgradesScript.level_progress()
	assert(int(lp[0]) == 10 and int(lp[1]) == 0 and int(lp[2]) == MetaUpgradesScript.xp_to_next(10))
	_end()


func test_buy_needs_connection_points_and_respects_pairs() -> void:
	_begin(0)
	assert(MetaUpgradesScript.state("t1") == "poor" and not MetaUpgradesScript.buy("t1"), "puansız alınmaz")
	_end()
	_begin(20)
	assert(MetaUpgradesScript.state("t2a") == "lock" and not MetaUpgradesScript.buy("t2a"), "bağlı değilken alınmaz")
	assert(MetaUpgradesScript.buy("t1") and MetaUpgradesScript.points_free() == 39)
	## dal kapısı (2026-12-05): 2. sıra için 1. sıraya 3 GP
	assert(MetaUpgradesScript.state("t2a") == "gate" and not MetaUpgradesScript.buy("t2a") and MetaUpgradesScript.gate_need("t2a") == 2,
		"2. sıra kapısı: %s / %d" % [MetaUpgradesScript.state("t2a"), MetaUpgradesScript.gate_need("t2a")])
	assert(MetaUpgradesScript.buy("t1") and MetaUpgradesScript.buy("t1") and MetaUpgradesScript.can_buy("t2a"), "t1 3 GP -> açılır")
	for i in 3:
		assert(MetaUpgradesScript.buy("t2a"))
	## 3. sıra için alt sıralara 10 GP: t1 3 + t2a 4 = 7
	assert(MetaUpgradesScript.state("t3") == "gate" and not MetaUpgradesScript.buy("t3") and MetaUpgradesScript.gate_need("t3") == 3,
		"3. sıra kapısı: %s / %d" % [MetaUpgradesScript.state("t3"), MetaUpgradesScript.gate_need("t3")])
	assert(MetaUpgradesScript.buy("t2a") and MetaUpgradesScript.buy("t2a") and MetaUpgradesScript.can_buy("t3"), "t2a tam (8) -> 11 GP, açılır")
	_buy_all(["t3"])
	while MetaUpgradesScript.rank("t1") < MetaUpgradesScript.max_rank("t1"):
		assert(MetaUpgradesScript.buy("t1"))
	_buy_all(["t4a"])
	assert(MetaUpgradesScript.state("t4b") == "excl" and not MetaUpgradesScript.buy("t4b"), "çatalın eşi kapanır")
	assert(MetaUpgradesScript.state("t3") == "max" and not MetaUpgradesScript.buy("t3"), "tek alımlık ikinci kez alınmaz")
	assert(MetaUpgradesScript.has_fx("hazine_avcisi") and not MetaUpgradesScript.has_fx("bilge"))
	_end()


## Puan 440 -> 80 + kapı (2026-12-05): sığmayan / kurala uymayan eski ağaç yüklenirken sıfırlanır (bedava); uyan kalır.
func test_old_tree_that_does_not_fit_is_reset_on_load() -> void:
	_begin(5) ## 10 GP
	var data: Dictionary = MetaProgressScript.load_all()
	data["trees"] = {MetaUpgradesScript.current_char(): {"t1": 5, "t2a": 5}} ## 13 GP > 10
	MetaProgressScript.commit(data)
	MetaProgressScript.set_path_override(_tmp)
	assert(MetaUpgradesScript.owned_ranks() == 0, "bütçeyi aşan ağaç sıfırlanmalı")
	data = MetaProgressScript.load_all()
	data["trees"] = {MetaUpgradesScript.current_char(): {"t1": 1, "t2a": 1, "t3": 1}} ## 6 GP sığar ama t3 kapısı (10) tutmaz
	MetaProgressScript.commit(data)
	MetaProgressScript.set_path_override(_tmp)
	assert(MetaUpgradesScript.owned_ranks() == 0, "kapıyı çiğneyen ağaç sıfırlanmalı")
	data = MetaProgressScript.load_all()
	data["trees"] = {MetaUpgradesScript.current_char(): {"t1": 3, "t2b": 2}}
	MetaProgressScript.commit(data)
	MetaProgressScript.set_path_override(_tmp)
	assert(MetaUpgradesScript.rank("t1") == 3 and MetaUpgradesScript.rank("t2b") == 2, "kurala uyan ağaç kalır")
	_end()


func test_reset_is_free_and_persists() -> void:
	_begin(20)
	_buy_all(["c1", "c2b"])
	var spent: int = MetaUpgradesScript.points_spent()
	assert(spent == 6 + 10 and MetaUpgradesScript.points_free() == MetaUpgradesScript.points_total() - spent)
	MetaProgressScript.set_path_override(_tmp) ## önbelleği bırak, diskten oku
	assert(MetaUpgradesScript.rank("c2b") == 5, "kademe diskten gelmedi")
	assert(MetaUpgradesScript.reset_all() == spent, "sıfırlama bütün puanı geri verir")
	assert(MetaUpgradesScript.points_free() == MetaUpgradesScript.points_total() and MetaUpgradesScript.rank("c1") == 0 and not MetaUpgradesScript.can_reset())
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
	_buy_all(["t1", "t2a", "t2c", "t3", "t4a", "t5", "t6b"]) ## t2c: 6. sıra kapısı 35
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
	assert(lines.size() == 2 and lines[0][0] == "up" and str(lines[0][1]).contains(MetaUpgradesScript._fx_text("cam_top", "dmg", MetaUpgradesScript.PCT)) and lines[1][0] == "down", str(lines))


## Madde 955: düğümde "pers" varsa her kademe kendi değerini verir (ruh_agaci_duzenleyici.html slotları); yoksa per x kademe.
func test_stat_at_uneven_slots() -> void:
	var even3: float = MetaUpgradesScript.stat_at("c2b", 3)
	var per_c2b: float = float(MetaUpgradesScript.node("c2b")["per"])
	var even_flag: bool = MetaUpgradesScript.stat_uneven("c2b")
	MetaUpgradesScript.node_ids() ## _by_id dolsun
	MetaUpgradesScript._by_id["__slot_test"] = {"id": "__slot_test", "stat": "lifesteal", "per": 0.02, "pers": [0.02, 0.03, 0.05], "costs": [1, 1, 1]}
	var r0: float = MetaUpgradesScript.stat_at("__slot_test", 0)
	var r2: float = MetaUpgradesScript.stat_at("__slot_test", 2)
	var r3: float = MetaUpgradesScript.stat_at("__slot_test", 3)
	var uneven_flag: bool = MetaUpgradesScript.stat_uneven("__slot_test")
	MetaUpgradesScript._by_id.erase("__slot_test") ## assert'ten ÖNCE temizle (başarısız assert temizliği atlar)
	assert(is_equal_approx(even3, 3.0 * per_c2b) and not even_flag, "eşit kademeler: 3 x %f = %f" % [per_c2b, even3])
	assert(is_equal_approx(r0, 0.0) and is_equal_approx(r2, 0.05) and is_equal_approx(r3, 0.10), "ayrı kademeler: %f %f %f" % [r0, r2, r3])
	assert(uneven_flag, "pers varsa stat_uneven true")


func test_shop_discount_stacks_with_para_and_caps() -> void:
	_begin(20)
	var saved: String = GameManager.selected_spiritual
	GameManager.selected_spiritual = "can"
	assert(GameManager.apply_shop_discount(100) == 100, "geliştirme yokken indirim yok")
	assert(MetaUpgradesScript.buy("t1") and MetaUpgradesScript.buy("t1") and MetaUpgradesScript.buy("t1") and MetaUpgradesScript.buy("t2b")) ## 2. sıra kapısı 3 GP
	var one: int = int(round(MetaUpgradesScript.stat_at("t2b", 1) * 100.0))
	var full: int = int(round(MetaUpgradesScript.max_bonus("discount") * 100.0))
	assert(GameManager.apply_shop_discount(100) == 100 - one, "1 kademe %%%d: %d" % [one, GameManager.apply_shop_discount(100)])
	GameManager.selected_spiritual = "para"
	assert(GameManager.apply_shop_discount(100) == 90 - one, "Para %%10 + %%%d toplanır: %d" % [one, GameManager.apply_shop_discount(100)])
	for i in MetaUpgradesScript.max_rank("t2b") - 1:
		assert(MetaUpgradesScript.buy("t2b"))
	assert(GameManager.apply_shop_discount(100) == 90 - full, "Para %%10 + tüm kademeler %%%d: %d" % [full, GameManager.apply_shop_discount(100)])
	GameManager.selected_spiritual = saved
	_end()


func test_rerolls_and_revives_on_run_reset() -> void:
	_begin(-1)
	var saved_revives: int = GameManager.max_revives
	var saved_char: int = GameManager.selected_char_id
	GameManager.selected_char_id = 3
	GameManager.reset()
	assert(GameManager.max_revives == 3 and GameManager.free_rerolls_per_card == 0 and GameManager.free_evo_rerolls_left == 1)
	_buy_all(["t1", "t2c", "t3", "b1s", "b1n"])
	GameManager.reset()
	assert(GameManager.max_revives == 4 and GameManager.revives_remaining == 4, "Dirilme Hakkı +1")
	assert(GameManager.free_rerolls_per_card == 1, "Ücretsiz Karıştırma kart başına 1")
	_buy_all(["t2a", "t4a", "t5", "t6a"]) ## t2a: 5./6. sıra kapısı
	GameManager.reset()
	assert(GameManager.free_evo_rerolls_left == 1 and MetaUpgradesScript.has_fx("yoldas_bagi"), "t5 artık Yoldaş Bağı")
	assert(GameManager.free_rerolls_per_card == 3 and is_equal_approx(GameManager.reroll_cost_mult, 2.0), "Kumarbaz +2 bedava, ücretli 2 kat")
	_buy_all(["c1", "c2a", "c2b", "c3", "c4a", "c5", "c6a"]) ## köprü dala sokmaz: 2. sıra kapısı dalın kendi 1. sırasını ister
	GameManager.reset()
	assert(GameManager.max_revives == 4 and MetaUpgradesScript.has_fx("agir_zirh"), "Ağır Zırh dirilme hakkına dokunmaz: %d" % GameManager.max_revives)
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
		"hp": base.max_health, "ls": base.lifesteal_percent, "spd": base.speed_card_percent, "sh": base.item_shield_power_flat,
		"shr": base.item_shield_regen_flat, "hsp": base.heal_shield_power, "cc": base.crit_chance_bonus, "cd": base.crit_damage_bonus,
		"luck": base.luck, "prot": base.shield_protection_bonus, "cdr": base.cooldown_reduction_percent,
		"cost": base.item_skill_shield_cost_reduction, "pen": base.shield_pen_percent, "dodge": base.dodge_chance,
		"range": base.weapon_range_bonus, "exp": base.exp_gain_percent}
	base.queue_free()
	_buy_all(ALL_STATS_PATH)
	var p: Node = _spawn_player()
	assert(is_equal_approx(p.pickup_range_percent, float(b["pickup"]) + MetaUpgradesScript.max_bonus("pickup")), "toplama: %s" % p.pickup_range_percent)
	assert(is_equal_approx(p.damage_bonus, float(b["ap"]) + MetaUpgradesScript.max_bonus("attack")), "güç: %s" % p.damage_bonus)
	assert(absf(p.fire_rate_mult - float(b["fr"]) * (1.0 - MetaUpgradesScript.max_bonus("atk_speed")) * (1.0 + MetaUpgradesScript.fx_value("agir_el", "atk_speed"))) < 0.0001, "saldırı hızı (+ Ağır El): %s" % p.fire_rate_mult)
	assert(is_equal_approx(p.heal_regen_card_bonus, float(b["regen"]) + MetaUpgradesScript.max_bonus("regen")), "can yenilenmesi: %s" % p.heal_regen_card_bonus)
	assert(is_equal_approx(p.max_health, float(b["hp"]) + MetaUpgradesScript.max_bonus("health")) and is_equal_approx(p.health, p.max_health), "can ve dolu: %s/%s" % [p.health, p.max_health])
	assert(absf(p.lifesteal_percent - (float(b["ls"]) + MetaUpgradesScript.max_bonus("lifesteal"))) < 0.0001, "can çalma: %s" % p.lifesteal_percent)
	assert(absf(p.speed_card_percent - (float(b["spd"]) + MetaUpgradesScript.max_bonus("speed"))) < 0.0001, "hareket hızı: %s" % p.speed_card_percent)
	assert(absf(p.item_shield_power_flat - (float(b["sh"]) + MetaUpgradesScript.max_bonus("shield_flat"))) < 0.0001, "kalkan miktarı: %s" % p.item_shield_power_flat)
	assert(absf(p.item_shield_regen_flat - (float(b["shr"]) + MetaUpgradesScript.max_bonus("shield_regen"))) < 0.0001, "kalkan yenilenmesi: %s" % p.item_shield_regen_flat)
	assert(absf(p.heal_shield_power - (float(b["hsp"]) + MetaUpgradesScript.max_bonus("heal_power"))) < 0.0001, "iyileştirme gücü: %s" % p.heal_shield_power)
	assert(absf(p.crit_chance_bonus - (float(b["cc"]) + MetaUpgradesScript.max_bonus("crit_chance"))) < 0.0001, "kritik oran: %s" % p.crit_chance_bonus)
	assert(absf(p.crit_damage_bonus - (float(b["cd"]) + MetaUpgradesScript.max_bonus("crit_damage"))) < 0.0001, "kritik hasar: %s" % p.crit_damage_bonus)
	assert(absf(p.luck - (float(b["luck"]) + MetaUpgradesScript.max_bonus("luck"))) < 0.0001, "şans: %s" % p.luck)
	assert(absf(p.shield_protection_bonus - (float(b["prot"]) + MetaUpgradesScript.max_bonus("shield_protection"))) < 0.0001, "kalkan soğurma: %s" % p.shield_protection_bonus)
	assert(absf(p.cooldown_reduction_percent - (float(b["cdr"]) + MetaUpgradesScript.max_bonus("cooldown"))) < 0.0001, "bekleme: %s" % p.cooldown_reduction_percent)
	assert(absf(p.item_skill_shield_cost_reduction - (float(b["cost"]) + MetaUpgradesScript.max_bonus("skill_cost"))) < 0.0001, "yetenek bedeli: %s" % p.item_skill_shield_cost_reduction)
	assert(absf(p.shield_pen_percent - (float(b["pen"]) + MetaUpgradesScript.max_bonus("shield_pen"))) < 0.0001, "kalkan delme: %s" % p.shield_pen_percent)
	assert(absf(p.dodge_chance - (float(b["dodge"]) + MetaUpgradesScript.max_bonus("dodge"))) < 0.0001, "sıvışma: %s" % p.dodge_chance)
	assert(absf(p.weapon_range_bonus - (float(b["range"]) + MetaUpgradesScript.max_bonus("range"))) < 0.0001, "menzil: %s" % p.weapon_range_bonus)
	assert(absf(p.exp_gain_percent - (float(b["exp"]) + MetaUpgradesScript.max_bonus("exp_gain"))) < 0.0001, "tecrübe: %s" % p.exp_gain_percent)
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
	_buy_all(["s1", "s2a", "s3", "s4a", "s5", "s6a"]) ## Kan Birikimi + Ağır El + Cam Top
	var p: Node = _spawn_player()
	assert(is_equal_approx(p.max_health, maxf(1.0, round((hp0 + 0.0) * (1.0 - MetaUpgradesScript.fx_value("cam_top", "hp"))))), "Cam Top koşu başı can: %s (taban %s)" % [p.max_health, hp0])
	var r: Array = p.meta_tree_hit(10.0, false)
	assert(absf(float(r[0]) - 10.0 * (1.0 + MetaUpgradesScript.fx_value("agir_el", "dmg")) * (1.0 + MetaUpgradesScript.fx_value("cam_top", "dmg"))) < 0.001 and not bool(r[1]), "Ağır El x Cam Top: %s" % str(r))
	## Kan Birikimi (madde 980): her 40 öldürmede +1 güç, en fazla +15
	var kills: int = int(MetaUpgradesScript.fx_value("kan_birikimi", "kills"))
	var ap_max: float = MetaUpgradesScript.fx_value("kan_birikimi", "max")
	var ap0: float = p.damage_bonus
	for i in kills - 1:
		p._meta_tree_on_kill()
	assert(is_equal_approx(p.damage_bonus, ap0), "Kan Birikimi: %d öldürmede henüz yok: %s" % [kills - 1, p.damage_bonus])
	p._meta_tree_on_kill()
	assert(is_equal_approx(p.damage_bonus, ap0 + MetaUpgradesScript.fx_value("kan_birikimi", "ap")), "Kan Birikimi: %d öldürme +1: %s" % [kills, p.damage_bonus])
	for i in kills * int(ap_max + 5.0):
		p._meta_tree_on_kill()
	assert(is_equal_approx(p.damage_bonus, ap0 + ap_max), "Kan Birikimi tavanı +%s: %s" % [ap_max, p.damage_bonus - ap0])
	## Kızgınlık yok: hız etkisi 0
	assert(is_equal_approx(p._meta_rage_haste(), 0.0))
	p.queue_free()
	MetaUpgradesScript.reset_all()
	_buy_all(["s1", "s2a", "s3", "s4b", "s5", "s6b"]) ## Seri El + Kızgınlık
	var q: Node = _spawn_player()
	assert(absf(q._meta_rage_haste() + MetaUpgradesScript.fx_value("kizginlik", "base")) < 0.0001, "birikimsiz Kızgınlık eksi: %s" % q._meta_rage_haste())
	q._meta_tree_on_kill()
	q._meta_tree_on_kill()
	assert(absf(q._meta_rage_haste() - 2.0 * MetaUpgradesScript.fx_value("kizginlik", "atk_speed")) < 0.0001, "2 öldürme: %s" % q._meta_rage_haste())
	q.queue_free()
	GameManager.selected_char_id = saved_id
	_end()


## Madde 961: "fx_per_rank" düğümünde (Dev) özel etki değerleri alınan kademe sayısıyla çarpılır; diğerlerinde çarpan 1.
func test_fx_per_rank_scales_with_rank() -> void:
	_begin(-1)
	var saved_id: int = GameManager.selected_char_id
	GameManager.selected_char_id = 1
	var base: Node = _spawn_player()
	var spd0: float = base.speed_card_percent
	base.queue_free()
	var mult0: float = MetaUpgradesScript.fx_mult("dev")
	_buy_all(["c1", "c2a", "c2c", "c3", "c4a", "c5", "c6b"]) ## yolda hız statı yok (c2c sıvışma: 6. sıra kapısı) -> hız farkı yalnız Dev'den
	var ranks: int = MetaUpgradesScript.max_rank("c6b")
	var mult: float = MetaUpgradesScript.fx_mult("dev")
	var p: Node = _spawn_player()
	var spd: float = p.speed_card_percent
	p._mt["dev"] = 3.0 ## 3 kademe alınmış gibi: değer x 3
	var v3: float = p._mt_v("dev", "hp")
	p.queue_free()
	GameManager.selected_char_id = saved_id
	_end()
	assert(is_equal_approx(mult0, 0.0), "alınmadan çarpan 0: %s" % mult0)
	assert(is_equal_approx(mult, float(ranks)), "Dev kademeli: çarpan = kademe (%d): %s" % [ranks, mult])
	assert(absf(spd - (spd0 - MetaUpgradesScript.fx_value("dev", "speed") * ranks)) < 0.0001, "Dev hız cezası x kademe: %s -> %s" % [spd0, spd])
	assert(is_equal_approx(v3, 3.0 * MetaUpgradesScript.fx_value("dev", "hp")), "3 kademe = 3 x can: %s" % v3)
	assert(is_equal_approx(MetaUpgradesScript.fx_mult("agir_el"), 0.0), "alınmamış başka etki 0")


func test_shop_upgrades_tab_builds_and_buys() -> void:
	_begin(5)
	var screen: Node = SoulShopScript.new()
	add_child(screen)
	screen._on_tab_pressed("upgrades")
	assert(screen._list.has_method("buttons") and (screen._list.buttons() as Array).size() == MetaUpgradesScript.NODES.size(),
		"ağaç düğümleri: %s" % str(screen._list))
	screen._on_upgrade_pressed("t1")
	assert(MetaUpgradesScript.rank("t1") == 1 and MetaUpgradesScript.points_free() == MetaUpgradesScript.points_total() - 1)
	## Sıfırlama iki adımlı: ilk basış sadece onay ister.
	screen._on_reset_pressed()
	assert(MetaUpgradesScript.rank("t1") == 1 and screen._confirm_id == "reset")
	screen._on_reset_pressed()
	assert(MetaUpgradesScript.rank("t1") == 0 and MetaUpgradesScript.points_free() == MetaUpgradesScript.points_total())
	screen.queue_free()
	_end()


## Sağ tıkla geri alma (kullanıcı 2026-12-05): kademe kademe, bedava; dalın ortası sökülmez, üstteki düğümün dal kapısı
## altından çekilen puanla kapanmaz; çiftin eşi yeniden açılır.
func test_refund_one_rank_keeps_tree_connected() -> void:
	_begin(20)
	var total: int = MetaUpgradesScript.points_free()
	_buy_all(["t1", "t2a", "t3", "t4a"])
	assert(not MetaUpgradesScript.can_refund("root") and not MetaUpgradesScript.can_refund("t2b"), "kök / sahip olunmayan geri alınmaz")
	## t4a kapısı 16: t1 5 + t2a 8 + t3 4 = 17
	assert(not MetaUpgradesScript.refund("t2a"), "t2a bir kademe düşerse 5 + 6 + 4 = 15 < 16")
	assert(MetaUpgradesScript.refund("t1") and MetaUpgradesScript.rank("t1") == 4, "4 + 8 + 4 = 16 yeter")
	assert(not MetaUpgradesScript.refund("t1"), "bir kademe daha: 15 < 16")
	assert(MetaUpgradesScript.state("t4b") == "excl")
	assert(MetaUpgradesScript.refund("t4a") and MetaUpgradesScript.state("t4b") == "can", "çiftin eşi yeniden açılır")
	var free0: int = MetaUpgradesScript.points_free()
	assert(MetaUpgradesScript.refund("t2a") and MetaUpgradesScript.rank("t2a") == MetaUpgradesScript.max_rank("t2a") - 1, "bir kademe düşer")
	assert(MetaUpgradesScript.points_free() > free0, "puan geri gelir")
	assert(not MetaUpgradesScript.can_refund("t2a"), "bir kademe daha: t3 kapısı 4 + 4 = 8 < 10")
	assert(MetaUpgradesScript.refund("t3"))
	while MetaUpgradesScript.rank("t2a") > 0:
		assert(MetaUpgradesScript.refund("t2a"))
	while MetaUpgradesScript.rank("t1") > 0:
		assert(MetaUpgradesScript.refund("t1"))
	assert(MetaUpgradesScript.owned_ranks() == 0 and MetaUpgradesScript.points_free() == total, "hepsi geri: %d" % MetaUpgradesScript.points_free())
	MetaProgressScript.set_path_override(_tmp) ## diskte de boş
	assert(MetaUpgradesScript.owned_ranks() == 0)
	_end()


func test_shop_right_click_refunds_and_tip_hints() -> void:
	_begin(5)
	var screen: Node = SoulShopScript.new()
	add_child(screen)
	screen._on_tab_pressed("upgrades")
	for i in 3: ## 2. sıra kapısı 3 GP
		screen._on_upgrade_pressed("t1")
	screen._on_upgrade_pressed("t2a")
	assert(MetaUpgradesScript.rank("t1") == 3 and MetaUpgradesScript.rank("t2a") == 1)
	var view: Control = screen._list
	view.button("t1").mouse_entered.emit()
	var joined: String = " | ".join(PackedStringArray(view.tip_panel().find_children("*", "Label", true, false).map(func(l): return (l as Label).text)))
	assert(joined.contains("önce ona bağlı düğümleri geri al"), "dal ortası ipucu: %s" % joined)
	view.button("t1").mouse_exited.emit()
	view.button("t2a").mouse_entered.emit()
	joined = " | ".join(PackedStringArray(view.tip_panel().find_children("*", "Label", true, false).map(func(l): return (l as Label).text)))
	assert(joined.contains("Sağ tık: geri al"), "uç düğüm ipucu: %s" % joined)
	view.button("t2a").mouse_exited.emit()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_RIGHT
	ev.pressed = true
	view.button("t2a").gui_input.emit(ev)
	assert(MetaUpgradesScript.rank("t2a") == 0 and screen._sel_upg == "t2a", "sağ tık geri alır + seçer")
	for i in 3: ## her sağ tık bir kademe; liste her seferinde yeniden kurulur
		(screen._list as Control).call("button", "t1").gui_input.emit(ev)
	assert(MetaUpgradesScript.rank("t1") == 0 and MetaUpgradesScript.points_free() == MetaUpgradesScript.points_total(), "kalan da geri alınır")
	screen.queue_free()
	_end()


## Düğüm ipucu (kullanıcı 2026-12-03): motorun gecikmeli bej kutusu yerine fare girer girmez açılan HUD levhası (ad + açıklama).
func test_tree_node_tip_opens_instantly() -> void:
	_begin(5)
	var screen: Node = SoulShopScript.new()
	add_child(screen)
	screen._on_tab_pressed("upgrades")
	var view: Control = screen._list
	var b: Button = view.button("k4b")
	assert(b != null and b.tooltip_text == "", "motor ipucu kapalı olmalı")
	b.mouse_entered.emit()
	var tip: Control = view.tip_panel()
	assert(tip != null and tip.top_level, "fare girince levha AYNI karede açılmalı")
	var texts: Array = []
	for l in tip.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	assert(texts.has(MetaUpgradesScript.node("k4b")["name"]) and texts.has(MetaUpgradesScript.node("k4b")["desc"]), "ad + açıklama: %s" % str(texts))
	## ne kadar verdiği yazmalı (kullanıcı: "öldürdükçe kalkanın ne kadar dolacağı da yazsın") + "ya da" eşi
	var joined: String = " | ".join(PackedStringArray(texts))
	assert(joined.contains("Her öldürme kalkanına +") and joined.contains("Sabırlı Kalkan"), "değer + eş satırı: %s" % joined)
	var stat_lines: Array = view.tip_lines("k2a")
	assert(stat_lines.size() == 2 and str(stat_lines[0][1]).begins_with("Her geliştirme: +") and str(stat_lines[1][1]).contains("(5 geliştirme)"),
		"stat satırları: %s" % str(stat_lines))
	b.mouse_exited.emit()
	assert(view.tip_panel() == null, "fare çıkınca kapanmalı")
	screen.queue_free()
	_end()


## Karakter başına ağaç (madde 1108): her karakter kendi ağacında aynı ustalık puanını ayrı harcar; oyunda koşunun karakterinin ağacı işler.
func test_each_character_has_its_own_tree() -> void:
	_begin(20)
	MetaUpgradesScript.set_view_char(1)
	_buy_all(["c1"])
	var full: int = MetaUpgradesScript.points_total()
	assert(MetaUpgradesScript.rank("c1") == 6 and MetaUpgradesScript.points_free() < full)
	MetaUpgradesScript.set_view_char(3)
	assert(MetaUpgradesScript.rank("c1") == 0 and MetaUpgradesScript.points_free() == full, "öteki karakterin ağacı boş, puanı tam olmalı")
	assert(MetaUpgradesScript.bonus("health") == 0.0)
	_buy_all(["s1"])
	MetaProgressScript.set_path_override(_tmp)
	MetaUpgradesScript.set_view_char(1)
	var hp1: float = MetaUpgradesScript.bonus("health")
	assert(MetaUpgradesScript.rank("c1") == 6 and MetaUpgradesScript.rank("s1") == 0 and hp1 > 0.0, "diskten karakter 1'in ağacı")
	MetaUpgradesScript.set_view_char(3)
	assert(MetaUpgradesScript.rank("s1") == 5 and MetaUpgradesScript.rank("c1") == 0, "diskten karakter 3'ün ağacı")
	assert(MetaUpgradesScript.reset_all() > 0 and MetaUpgradesScript.owned_ranks() == 0)
	MetaUpgradesScript.set_view_char(1)
	assert(MetaUpgradesScript.rank("c1") == 6, "sıfırlama yalnız o karakterin ağacını boşaltır")
	MetaUpgradesScript.set_view_char(0)
	var gm: Node = get_node_or_null("/root/GameManager")
	var prev_char: int = int(gm.get("selected_char_id"))
	gm.call("set_run_character", 3)
	var hp3: float = MetaUpgradesScript.bonus("health")
	gm.call("set_run_character", 1)
	var hp_run1: float = MetaUpgradesScript.bonus("health")
	gm.call("set_run_character", prev_char)
	_end()
	assert(hp3 == 0.0 and hp_run1 == hp1, "koşuda oynanan karakterin ağacı işlemeli (%s / %s)" % [hp3, hp_run1])


## Eski kayıt (tek [tree] bölümü) yüklenince alımlar bütün karakterlere kopyalanır, [tree] bölümü kalkar.
func test_legacy_tree_copied_to_every_character() -> void:
	_begin(20)
	var data: Dictionary = MetaProgressScript.load_all()
	var xp: int = int(data["mastery_xp"])
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 0)
	cfg.set_value("meta", "total_earned", 100000)
	cfg.set_value("meta", "mastery_xp", xp)
	cfg.set_value("tree", "t1", 3)
	cfg.set_value("tree", "t2b", 2)
	MetaProgressScript.SecureCfgScript.save_cfg(cfg, _tmp, "meta", false)
	MetaProgressScript.set_path_override(_tmp)
	var bad: Array = []
	for cid in Characters.DEFS.keys():
		MetaUpgradesScript.set_view_char(int(cid))
		if MetaUpgradesScript.rank("t1") != 3 or MetaUpgradesScript.rank("t2b") != 2:
			bad.append(cid)
	var after: ConfigFile = MetaProgressScript.SecureCfgScript.load_cfg(_tmp, "meta", false)["cfg"]
	var legacy_left: bool = after.has_section("tree")
	_end()
	assert(bad.is_empty(), "eski ağaç kopyalanmadı: %s" % str(bad))
	assert(not legacy_left, "eski [tree] bölümü kaydedilince silinmeli")


## Kök düğüm karakter seçici: sahip olunan karakterler listelenir, seçince ağaç o karaktere geçer; kök çizgileri dalın altından başlar, köke ayrı noktalardan girer.
func test_root_is_character_picker_and_links_fan_out() -> void:
	_begin(20)
	MetaProgressScript.set_unlock_all(true)
	MetaUpgradesScript.set_view_char(1)
	_buy_all(["c1"])
	var view: Control = (load("res://scripts/ruh_tree_view.gd") as GDScript).new()
	view.size = Vector2(1400, 800)
	add_child(view)
	view.call("_layout")
	var root_b: Button = view.call("button", "root")
	root_b.pressed.emit()
	var picker: Control = view.call("picker")
	var cells: int = picker.find_children("*", "Button", true, false).size() if picker != null else 0
	var owned: int = (MetaUpgradesScript.owned_chars() as Array).size()
	var got: Array = []
	view.connect("char_changed", func(c: int) -> void: got.append(c))
	view.call("pick_char", 3)
	var now_char: int = MetaUpgradesScript.current_char()
	var c1_rank: int = MetaUpgradesScript.rank("c1")
	var c1_btn_ok: bool = view.call("button", "c1") != null
	var ends: Array = []
	var starts_ok: bool = true
	var rc: Vector2 = view.call("_pos", 8.0, float(MetaUpgradesScript.node("root")["y"]))
	for p: String in ["t", "c", "k", "s"]:
		var n: Dictionary = MetaUpgradesScript.node(p + "1")
		var nc: Vector2 = view.call("_pos", float(n["x"]), float(n["y"]))
		var pts: PackedVector2Array = view.call("root_link_points", rc, nc, 30.0, 16.0, 1.0)
		starts_ok = starts_ok and pts[0].y >= nc.y + 46.0
		ends.append(pts[pts.size() - 1])
	view.queue_free()
	MetaProgressScript.set_unlock_all(false)
	_end()
	assert(picker != null and cells == owned and owned > 1, "kök seçiciyi açmalı (%d / %d)" % [cells, owned])
	assert(got == [3] and now_char == 3 and c1_rank == 0 and c1_btn_ok, "seçim ağacı 3. karaktere geçirmeli")
	assert(starts_ok, "kök çizgisi dal düğümünün işaretlerinin altından başlamalı")
	for i in ends.size():
		for j in range(i + 1, ends.size()):
			assert((ends[i] as Vector2).distance_to(ends[j]) >= 12.0, "kök çizgileri köke ayrı noktalardan girmeli: %s" % str(ends))
	assert(rc.y - view.call("_pos", 8.0, 1.0).y >= 85.0 * 1.5, "kök ilk sıranın belirgin altında olmalı")
