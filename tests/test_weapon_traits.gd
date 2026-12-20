extends Node

## Kullanıcı isteği (2026-10-08): "bu efsunlar silahlarda kalıcı olacak tıpkı onlara göre bir özellik gibi" + "bu efsunlı özellik olarak
## kendine alan silahların geliştirmeleri blacksmithde 5 parçacık + bir miktar altın ile alınabilecek" (final: 10 parçacık + yüksek altın).
## Kapsam: EnchantDefs.TRAITS tablosu (kullanıcının seçimleri), 12 yeni tanımın şekli, her silah ekleme yolunun doğuştan efsun kaydı,
## demirci dükkanı geliştirme kuralları (weapon_shop_logic.gd), ve GERÇEK oyuncu + GERÇEK silah + GERÇEK yaratıklarla her silahın
## kendi özelliğiyle savaşması (özelliğe özgü gözlem: kanama yükü, zincir, zehir bulaşması, ek ok/bumerang sayısı, sersemleme, donma...).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const Logic: GDScript = preload("res://scripts/weapon_shop_logic.gd")
const WeaponCatalogScript: GDScript = preload("res://scripts/weapon_catalog.gd")
const WeaponTraitsScript: GDScript = preload("res://scripts/weapon_traits/weapon_traits.gd")

## Kullanıcının seçtiği silah -> efsun (artifact "Silah Efsunları", 2026-10-08).
const EXPECTED := {
	"dagger": "kanayan_kesikler", "pence": "kanli_pence", "topuz": "sismik_dalga", "uzunkilic": "wind_sword",
	"fire_staff": "ates_nefesi", "lightning_staff": "zincir_yildirim", "tabanca": "seri_parmak", "tuftuf": "sicrayan_zehir", ## madde 592 (Bulaşıcı Salgı yerine)
	"tufek": "delici_mermi", "arcane": "yankilanan_buyu", "yay": "uclu_ok", "crossbow": "balista", ## madde 553 (Zincir Cıvata yerine, kullanıcı balista görselini seçti)
	"boomerang": "seken_celik", "buz_asasi": "kirik_buz", "fisek": "kivilcim_yagmuru", ## madde 591 (Çifte Dönüş yerine, öneri onaylandı)
	"mizrak": "cirit", ## madde 305 (öneri kullanıcıya sunuldu, onaylandı)
	"gokkusagi": "goz_kamastiran", ## madde 306 (Gökkuşağı Asası, öneri onaylandı)
	"kalkan": "siper", ## madde 338 (Kalkan, öneri kişisel + sabit kalkanla onaylandı)
	"yinyang": "denge", ## madde 334 (Yin Yang Kitabı, öneri menzilsiz kalkanla onaylandı)
	"pompali": "dip_atis", ## madde 448 (Pompalı Tüfek, öneri onaylandı)
	"makineli": "kizisan_namlu", ## madde 652 (Makineli, kullanıcı tasarımı: hızlanan şarjör)
}
const NEW_IDS := ["kanayan_kesikler", "kanli_pence", "zincir_yildirim", "seri_parmak", "sicrayan_zehir", "delici_mermi", "yankilanan_buyu",
	"uclu_ok", "balista", "seken_celik", "kirik_buz", "kivilcim_yagmuru", "cirit", "siper", "denge", "dip_atis", "kizisan_namlu"]
const RUN_TIME := 4.0
const ENEMY_HP := 60000.0

var _spawned: Array[Node] = []
var _node_counts: Dictionary = {} ## scene_file_path -> sahneye eklenen düğüm sayısı (çalışma boyunca)
var _trace_nodes: int = 0
var _saved_weapons: Array = []
var _saved_gold: int = 0
var _saved_shards: int = 0


# ------------------------------------------------------------------ veri

func test_trait_table_is_exactly_the_users_picks() -> void:
	var traits: Dictionary = WeaponTraitsScript.TRAITS
	assert(traits == EXPECTED, "TRAITS tablosu kullanıcının seçimleriyle birebir aynı olmalı: %s" % str(traits))
	## 2026-10-11: özellikler silah kodunun yanında - tablo + tanımlar weapon_traits.gd, davranışlar scripts/weapon_traits/.
	for key in traits:
		var tid: String = str(traits[key])
		assert(WeaponTraitsScript.DEFS.has(tid), "%s: tanımı weapon_traits.gd'de olmalı" % tid)
		assert(ResourceLoader.exists(WeaponTraitsScript.script_path(tid)) or tid == "delici_mermi", "%s: davranışı scripts/weapon_traits/'ta olmalı" % tid)
	for key in WeaponCatalogScript.KEYS:
		var id: String = EnchantDefs.trait_of(str(key))
		assert(id != "" and not EnchantDefs.get_def(id).is_empty(), "%s: özelliği (tanımı) olmalı" % key)
	var seen: Dictionary = {}
	for key in traits:
		assert(not seen.has(traits[key]), "iki silah aynı efsunu paylaşmamalı: %s" % traits[key])
		seen[traits[key]] = true


func test_new_definitions_have_stat_pools() -> void:
	for wkey: String in EXPECTED:
		var id: String = EXPECTED[wkey]
		var d: Dictionary = EnchantDefs.get_def(id)
		assert(not d.is_empty(), "%s: tanım yok" % id)
		assert(not d.has("upgrades") and not d.has("final"), "%s: eski geliştirme ağacı kalktı" % id)
		assert(str(d["base"]["text"]) != "" and str(d["desc"]) != "", "%s: metin boş" % id)
		var pool: Array = WeaponTraitsScript.stat_pool(id)
		assert(pool.size() >= 4 and pool.size() <= 5, "%s: 4-5 stat: %d" % [id, pool.size()])
		var keys: Dictionary = {}
		for sd: Dictionary in pool:
			assert(str(sd["name"]) != "" and str(sd["text"]) != "" and not (sd["add"] as Dictionary).is_empty() and int(sd["cap"]) >= 1, "%s: stat eksik %s" % [id, sd])
			assert(not keys.has(sd["key"]), "%s: tekrar eden stat %s" % [id, sd["key"]])
			keys[sd["key"]] = true
		var rows: Array = EnchantDefs.upgrade_rows(id)
		assert(rows.size() == 5 and bool(rows[4]["final"]) and not bool(rows[0]["final"]), "%s: 4 kart + son kademe satırı" % id)
		var base: Dictionary = EnchantDefs.resolve({"id": id, "ups": [], "final": false}, wkey)
		for sd: Dictionary in pool:
			var one: Dictionary = EnchantDefs.resolve({"id": id, "ups": [0], "final": false, "picks": [{"k": sd["key"], "r": false}]}, wkey)
			for k in sd["add"]:
				var b: float = float(base.get(k, WeaponTraitsScript.STAT_DEFAULTS.get(k, 0.0)))
				assert(is_equal_approx(float(one[k]), b + float(sd["add"][k])), "%s/%s: %s %s -> %s" % [id, sd["key"], k, b, one[k]])
		var p1: Array = [{"k": pool[0]["key"], "r": false}, {"k": pool[1]["key"], "r": true}]
		var p2: Array = [p1[1], p1[0]]
		assert(EnchantDefs.resolve({"id": id, "picks": p1}, wkey) == EnchantDefs.resolve({"id": id, "picks": p2}, wkey), "%s: seçim sırası sonucu değiştirmez" % id)
		assert(ResourceLoader.exists(WeaponTraitsScript.script_path(id)) or id == "delici_mermi", "%s: davranış scripti yerinde olmalı" % id)


func test_stat_card_roll_respects_caps_and_rare_rules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var ench: Dictionary = {"id": "balista", "ups": [], "final": false, "picks": []}
	for i in range(400):
		var opts: Array = EnchantDefs.roll_stat_options(ench, 3, rng)
		assert(opts.size() == 3, "havuz açıkken 3 seçenek")
		var seen: Dictionary = {}
		for o: Dictionary in opts:
			assert(not seen.has(o["k"]), "aynı stat iki kez çıkmaz")
			seen[o["k"]] = true
			if str(o["k"]) == "bal_every":
				assert(bool(o["r"]), "yalnız-nadir stat nadir gelir")
	ench["picks"] = [{"k": "bal_ap", "r": true}, {"k": "bal_ap", "r": true}, {"k": "bal_radius", "r": true}, {"k": "bal_radius", "r": false},
		{"k": "range", "r": false}, {"k": "range", "r": true}]
	assert(EnchantDefs.stat_left(ench, "bal_ap") == 0 and EnchantDefs.stat_left(ench, "bal_radius") == 0 and EnchantDefs.stat_left(ench, "range") == 0, "tavanlar dolu")
	for i in range(100):
		var only: Array = EnchantDefs.roll_stat_options(ench, 3, rng)
		assert(only.size() == 1 and str(only[0]["k"]) == "bal_every" and bool(only[0]["r"]), "yalnız kalan stat her seferinde gelir: %s" % str(only))
	(ench["picks"] as Array).append({"k": "bal_every", "r": true})
	assert(not EnchantDefs.pool_open(ench) and EnchantDefs.roll_stat_options(ench, 3, rng).is_empty(), "havuz bitince seçenek yok")
	var near: Dictionary = {"id": "balista", "picks": [{"k": "bal_radius", "r": true}]}
	for i in range(300):
		for o: Dictionary in EnchantDefs.roll_stat_options(near, 3, rng):
			if str(o["k"]) == "bal_radius":
				assert(not bool(o["r"]), "1 birim yer kalınca nadir (2 birim) çıkmaz")
	var line: Dictionary = EnchantDefs.stat_line("balista", {"k": "bal_ap", "r": true})
	assert(bool(line["rare"]) and bool(line["double"]) and str(line["name"]) == "Demir Uç", "kart satırı: %s" % str(line))
	var every: Dictionary = EnchantDefs.stat_line("balista", {"k": "bal_every", "r": true})
	assert(bool(every["rare"]) and not bool(every["double"]), "yalnız-nadir stat iki kat sayılmaz")
	var st: Dictionary = EnchantDefs.resolve({"id": "balista", "picks": [{"k": "bal_every", "r": true}]}, "crossbow")
	assert(int(st["bal_every"]) == 3, "Sık Kuşatma her 4 -> 3")


func test_balista_numbers() -> void:
	var base: Dictionary = EnchantDefs.resolve({"id": "balista", "ups": [], "final": false}, "crossbow")
	assert(int(base["bal_every"]) == 4 and is_equal_approx(float(base["bal_ap"]), 1.5) and is_equal_approx(float(base["bal_radius"]), 70.0), "temel sayılar: %s" % str(base))
	assert(is_zero_approx(float(base["bal_stun"])) and is_zero_approx(float(base["bal_second"])), "temelde sersemlik/ikinci ok yok")
	var picks: Array = [{"k": "bal_ap", "r": false}, {"k": "bal_ap", "r": true}, {"k": "bal_radius", "r": false}, {"k": "range", "r": true}, {"k": "bal_every", "r": true}]
	var st: Dictionary = EnchantDefs.resolve({"id": "balista", "ups": [0, 1, 2, 3], "final": true, "picks": picks}, "crossbow")
	assert(is_equal_approx(float(st["bal_ap"]), 2.1) and is_equal_approx(float(st["bal_radius"]), 77.0) and is_equal_approx(float(st["range_mult"]), 1.16)
			and int(st["bal_every"]) == 3, "kartlar: %s" % str(st))
	assert(is_zero_approx(float(st["bal_stun"])) and is_zero_approx(float(st["bal_second"])), "eski final etkileri kartla gelmez")
	assert(not ResourceLoader.exists("res://scripts/weapon_traits/zincir_civata.gd"), "Zincir Cıvata kaldırıldı")


func test_new_weapon_entry_and_ensure_trait() -> void:
	for key in EXPECTED:
		var e: Dictionary = EnchantDefs.new_weapon_entry(str(key), 1, 30)
		assert(str((e["enchant"] as Dictionary)["id"]) == EXPECTED[key] and (e["enchant"]["ups"] as Array).is_empty() and not bool(e["enchant"]["final"])
				and (e["enchant"]["picks"] as Array).is_empty(),
				"%s: doğuştan kayıt" % key)
		assert(int(e["spent"]) == 30 and int(e["level"]) == 1 and str(e["key"]) == key, "girdi alanları")
	var bare: Dictionary = {"key": "tabanca", "level": 1, "spent": 0}
	assert(EnchantDefs.ensure_trait(bare) and str(bare["enchant"]["id"]) == "seri_parmak", "eksik kayıt tamamlanır")
	bare["enchant"]["ups"] = [1]
	assert(not EnchantDefs.ensure_trait(bare) and (bare["enchant"]["ups"] as Array) == [1], "var olan kayıt EZİLMEZ")
	var unknown: Dictionary = {"key": "yok_silah"}
	assert(not EnchantDefs.ensure_trait(unknown) and not unknown.has("enchant"), "özelliği olmayan anahtar sessizce geçilir")


# ------------------------------------------------------------------ demirci dükkanı geliştirme kuralları

func _begin_shop() -> void:
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	_saved_gold = GameManager.gold
	_saved_shards = GameManager.weapon_shards


func _end_shop() -> void:
	GameManager.owned_weapons = _saved_weapons
	GameManager.gold = _saved_gold
	GameManager.weapon_shards = _saved_shards


func test_blacksmith_upgrade_rules_prices_and_final_gate() -> void:
	_begin_shop()
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("dagger", 1, 0)]
	GameManager.weapon_shards = 100
	assert(Logic.slot_trait_id(0) == "kanayan_kesikler", "satırlar silahın özelliğinden")
	assert(Logic.slot_upgrade_rows(0).size() == 5, "4 kart + son kademe")
	assert(Logic.wupgrade_shard_cost(0, 0) == 5 and Logic.wupgrade_shard_cost(0, 4) == 10 and Logic.wupgrade_shard_cost(0) == 5, "kart 5, son kademe 10 parçacık")
	GameManager.gold = 0
	assert(Logic.wupgrade_block_reason(0, 4).begins_with("Önce") and Logic.wupgrade_block_reason(0, 2).begins_with("Önce"), "kademeler sırayla alınır")
	assert(Logic.buy_wupgrade(null, 0, 0), "kart alınır")
	assert(GameManager.gold == 0 and GameManager.weapon_shards == 95, "yalnız 5 parçacık düştü: %d / %d" % [GameManager.gold, GameManager.weapon_shards])
	var ench: Dictionary = Logic.slot_enchant(0)
	assert((ench["ups"] as Array).size() == 1 and (ench["picks"] as Array).size() == 1, "kart kademe + 1 stat seçimi işler: %s" % str(ench))
	assert(Logic.wupgrade_taken(0, 0) and not Logic.wupgrade_taken(0, 1), "yalnız alınan kademe işaretli")
	assert(not Logic.buy_wupgrade(null, 0, 0), "aynı kademe ikinci kez alınamaz")
	for i in [1, 2, 3]:
		assert(Logic.buy_wupgrade(null, 0, i), "kart %d alınır" % i)
	assert(Logic.wupgrade_is_final(0) and Logic.wupgrade_block_reason(0, 4) == "", "4 kart tamam -> son kademe açılır")
	assert(Logic.buy_wupgrade(null, 0) and EnchantDefs.is_complete(Logic.slot_enchant(0)), "son kademe alınır")
	assert(GameManager.gold == 0 and GameManager.weapon_shards == 100 - 5 * 4 - 10, "toplam maliyet: %d / %d" % [GameManager.gold, GameManager.weapon_shards])
	assert(not Logic.buy_wupgrade(null, 0, 4) and not Logic.buy_wupgrade(null, 0), "son kademe bir kez")
	assert(EnchantDefs.card_count(Logic.slot_enchant(0)) == 5 and (Logic.slot_enchant(0)["picks"] as Array).size() == 5, "5 kart = 5 stat")
	var s0: int = GameManager.weapon_shards
	var spent0: int = int(GameManager.owned_weapons[0].get("shards_spent", 0))
	for i in range(6):
		assert(Logic.buy_wplus(null, 0), "güçlendirme %d alınır (sınır yok)" % i)
	assert(Logic.wplus_count(0) == 6 and EnchantDefs.plus_count(Logic.slot_enchant(0)) == 6, "6 güçlendirme kayıtta")
	assert(GameManager.gold == 0 and GameManager.weapon_shards == s0 - 18, "güçlendirme maliyeti: %d / %d" % [GameManager.gold, GameManager.weapon_shards])
	assert(int(GameManager.owned_weapons[0]["shards_spent"]) == spent0 + 18, "parçacık defteri (satış iadesi)")
	var picks: Array = Logic.slot_enchant(0)["picks"]
	assert(picks.size() == 11 or not EnchantDefs.pool_open(Logic.slot_enchant(0)), "her kart bir stat seçtirir: %d" % picks.size())
	var units: Dictionary = EnchantDefs.stat_units(Logic.slot_enchant(0))
	for sd: Dictionary in WeaponTraitsScript.stat_pool("kanayan_kesikler"):
		assert(int(units.get(sd["key"], 0)) <= int(sd["cap"]), "tavan aşılmaz: %s" % sd["key"])
	GameManager.owned_weapons.append(EnchantDefs.new_weapon_entry("tabanca", 1, 0))
	assert(Logic.wplus_block_reason(1).begins_with("Önce") and not Logic.buy_wplus(null, 1), "son kademe alınmadan güçlendirme yok")
	_end_shop()


func test_blacksmith_upgrades_need_only_shards_and_are_per_copy() -> void:
	_begin_shop()
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("tabanca", 1, 0), EnchantDefs.new_weapon_entry("tabanca", 1, 0)]
	GameManager.gold = 0
	GameManager.weapon_shards = 5
	assert(Logic.can_buy_wupgrade(0, 0), "altın gerekmez (madde 841)")
	GameManager.weapon_shards = 4
	assert(Logic.wupgrade_block_reason(0, 0).begins_with("Silah parçacığı yetersiz") and not Logic.buy_wupgrade(null, 0, 0), "4 parçacık yetmez")
	GameManager.weapon_shards = 5
	assert(Logic.buy_wupgrade(null, 0, 0) and GameManager.weapon_shards == 0, "5 parçacıkla alınır, parçacık biter")
	assert(Logic.wupgrade_taken(0, 0) and not Logic.wupgrade_taken(1, 0), "geliştirme o kopyaya özel (ikinci Tabanca etkilenmez)")
	assert(Logic.wupgrade_block_reason(7, 0) != "", "olmayan yuva reddedilir")
	_end_shop()


# ------------------------------------------------------------------ gerçek silah / gerçek yaratık

const COUNT_SCENES := ["arrow_projectile.tscn", "boomerang_projectile.tscn", "firework_projectile.tscn"]


func _on_node_added(n: Node) -> void:
	var sf: String = n.scene_file_path
	if sf != "":
		_node_counts[sf] = int(_node_counts.get(sf, 0)) + 1
	var s: Variant = n.get_script()
	if s is Script and ["res://scripts/fx_enchant_sprite.gd", "res://scripts/enchant_area.gd", "res://scripts/fx_korsan_explosion.gd"].has((s as Script).resource_path):
		_trace_nodes += 1


func test_every_weapon_fights_with_its_own_trait() -> void:
	var prev_scene: Node = get_tree().current_scene
	get_tree().current_scene = self
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	get_tree().node_added.connect(_on_node_added)
	var failures: Array = []
	for key in EXPECTED:
		var res: Dictionary = await _run_trait(str(key))
		print("TRAIT %-16s %-18s hasar=%d izler=%d %s" % [key, EXPECTED[key], int(res["damage"]), int(res["traces"]), str(res["notes"])])
		for f in res["fails"]:
			failures.append("%s/%s: %s" % [key, EXPECTED[key], f])
	get_tree().node_added.disconnect(_on_node_added)
	GameManager.owned_weapons = _saved_weapons
	if prev_scene != null and is_instance_valid(prev_scene) and prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = prev_scene
	assert(failures.is_empty(), "özellik gözlemleri tutmadı: %s" % str(failures))


func _make_enemy(pos: Vector2, hp: float) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	_spawned.append(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.max_health = hp
	e.health = hp
	return e


func _run_trait(key: String) -> Dictionary:
	var id: String = str(EXPECTED[key])
	seed(hash("trait" + key)) ## şansa bağlı tetikleyiciler sabit tohumla
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	GameManager.owned_items = []
	GameManager.owned_weapons = []
	_node_counts.clear()
	_trace_nodes = 0
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.global_position = Vector2(2000.0, 2000.0)
	p.max_health = 100000.0
	p.health = 100000.0
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry(key, 1, 0)] ## kayıt YOK değil: doğuştan özellikle
	assert(p.buy_weapon_copy(key, 1), "silah verilemedi: %s" % key)
	var w: Node = p.owned_weapon_nodes[0]
	var beh: Node = w.get("enchant_behavior")
	var fails: Array = []
	if beh == null:
		return {"damage": 0.0, "traces": 0, "notes": "davranış yok", "fails": ["özellik davranışı kurulmadı"]}
	var st: Dictionary = beh.get("stats")
	if str(st.get("id", "")) != id:
		fails.append("yanlış efsun: %s" % str(st.get("id", "")))
	var script_path: String = str(beh.get_script().resource_path)
	if ResourceLoader.exists(WeaponTraitsScript.script_path(id)) and script_path != WeaponTraitsScript.script_path(id):
		fails.append("davranış scripti %s olmalı: %s" % [id, script_path])
	## Şansa bağlı ek tetikleyiciler kesin olsun (kod yolu doğrulanır, oranlar veri testinde).
	for k in ["wave_chance", "echo_chance", "seis_chance"]:
		if st.has(k):
			st[k] = 1.0
	if st.has("echo_pity"):
		st["echo_pity"] = 1
	if st.has("cirit_every"):
		st["cirit_every"] = 1 ## her saplama cirit (4 sn içinde ~3 saldırı)
	var hp_each: float = 1.0 if id == "seri_parmak" else ENEMY_HP
	var enemies: Array = []
	var line_mode: bool = key in ["crossbow", "tufek", "tabanca", "yay"]
	for i in range(8):
		var ang: float = TAU * float(i) / 8.0
		var pos: Vector2 = p.global_position + Vector2(cos(ang), sin(ang)) * (55.0 + 20.0 * float(i % 3))
		if line_mode:
			pos = p.global_position + Vector2(70.0 + 22.0 * float(i % 4), 0.0) + Vector2(0.0, 18.0 * float(i / 4))
		enemies.append(_make_enemy(pos, hp_each if id != "seri_parmak" or i < 6 else ENEMY_HP))
	var hp0: float = 0.0
	for e in enemies:
		hp0 += float(e.health)
	var max_dots: int = 0
	var any_stun: bool = false
	var any_frozen: bool = false
	var any_poison: bool = false
	var max_stacks: int = 0
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(RUN_TIME * 1000.0):
		await get_tree().physics_frame
		get_tree().paused = false
		max_dots = maxi(max_dots, (beh.get("_dots") as Dictionary).size())
		if id == "seri_parmak":
			max_stacks = maxi(max_stacks, int(beh.call("current_stacks")))
		for e in enemies:
			if is_instance_valid(e) and e.get("is_dead") != true:
				any_stun = any_stun or bool(e.get("is_stunned"))
				any_frozen = any_frozen or bool(e.get("is_frozen"))
				any_poison = any_poison or bool(e.call("is_poisoned"))
	var hp1: float = 0.0
	for e in enemies:
		if is_instance_valid(e) and e.get("is_dead") != true:
			hp1 += float(e.health)
	var damage: float = hp0 - hp1
	var attacks: int = int(beh.get("attacks"))
	var notes: String = "saldırı=%d" % attacks
	if damage <= 0.0:
		fails.append("hiç hasar yok")
	match id:
		"kanayan_kesikler", "kanli_pence":
			if max_dots <= 0:
				fails.append("kanama yükü hiç birikmedi")
		"zincir_yildirim":
			if int(beh.call("chain_bonus")) != 2 or not is_equal_approx(float(beh.call("chain_pct", 0.5)), 0.50) or not is_equal_approx(float(beh.call("chain_range_mult")), 0.75):
				fails.append("zincir: 2 atlama / %50 / menzil x0,75 olmalı (2026-11-14 denge: %35 -> %50)")
		"seri_parmak":
			notes += " yığın=%d" % max_stacks
			if max_stacks < 1:
				fails.append("öldürme saldırı hızı yığını vermedi (yığın %d)" % max_stacks)
		"sicrayan_zehir":
			## Bu düzende yaratıklar ölmez (60000 can) -> sıçrama ayrı testte (test_sicrayan_zehir_*); burada zehir + asanın kaydı.
			var tracked: int = (beh.get("_poisoned") as Dictionary).size()
			notes += " zehirli=%d" % tracked
			if not any_poison or tracked <= 0:
				fails.append("zehir ya da asanın zehir kaydı yok (zehir %s, kayıt %d)" % [str(any_poison), tracked])
		"delici_mermi":
			if int(beh.call("n", "pierce")) != 2 or not is_equal_approx(float(beh.call("f", "pierce_ramp")), 0.0):
				fails.append("delme 2 / tabanda artış YOK olmalı (2026-10-10 denge; artış Kinetik Enerji geliştirmesinde)")
		"yankilanan_buyu":
			notes += " patlama=%d" % int(_node_counts.get("res://scenes/fx_korsan_explosion.tscn", 0))
			if _trace_nodes <= 0:
				fails.append("yankı patlaması görülmedi")
		"uclu_ok":
			var arrows: int = int(_node_counts.get("res://scenes/arrow_projectile.tscn", 0))
			notes += " ok=%d" % arrows
			if attacks >= 3 and arrows < attacks + 2:
				fails.append("yelpaze okları yok: %d ok / %d saldırı" % [arrows, attacks])
		"balista":
			notes += " ok=%d" % int(beh.get("drops"))
			if attacks >= 4 and int(beh.get("drops")) < 1:
				fails.append("balista oku hiç düşmedi (%d saldırı)" % attacks)
		"seken_celik":
			notes += " sekme=%d" % int(beh.get("bounces"))
			if attacks >= 2 and int(beh.get("bounces")) < 1:
				fails.append("çakram hiç sekmedi (%d saldırı, 8 düşman 55-95 birimde)" % attacks)
		"kirik_buz":
			notes += " patlama=%d" % int(beh.get("blasts")) ## madde 914: taban donmaz, her isabette alan patlaması açar
			if attacks >= 1 and int(beh.get("blasts")) < 1:
				fails.append("kırağı patlaması hiç açılmadı (%d saldırı)" % attacks)
		"kivilcim_yagmuru":
			if _trace_nodes <= 0:
				fails.append("kıvılcım yağmuru izi yok")
		"cirit":
			notes += " cirit=%d" % int(beh.get("throws"))
			if attacks >= 1 and int(beh.get("throws")) < 1:
				fails.append("cirit hiç fırlatılmadı (%d saldırı)" % attacks)
		"siper":
			notes += " darbe=%d" % int(beh.get("bashes"))
			if attacks >= 1 and int(beh.get("bashes")) < 1:
				fails.append("kalkan darbesi Siper'e hiç ulaşmadı (%d saldırı)" % attacks)
		"dip_atis":
			notes += " salvo=%d saçma=%d" % [int(beh.get("volleys")), int(beh.get("last_count"))]
			if attacks >= 1 and (int(beh.get("volleys")) < 1 or int(beh.get("last_count")) < 6):
				fails.append("saçma salvosu atılmadı ya da 6 saçmadan az (%d saldırı)" % attacks)
		"denge":
			notes += " isabet=%d" % int(beh.get("_hits"))
			if attacks >= 1 and int(beh.get("_hits")) < 1:
				fails.append("kara küre isabeti Denge'ye hiç ulaşmadı (%d saldırı)" % attacks)
		"ates_nefesi", "sismik_dalga", "wind_sword":
			pass ## kart döneminden kalan davranışlar (test_new_enchants duman testi ayrıntılı)
	## Temizlik.
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	for c in get_children():
		if c is Node2D and c.get_script() == null:
			c.queue_free()
	await get_tree().process_frame
	return {"damage": damage, "traces": _trace_nodes, "notes": notes, "fails": fails}


# ------------------------------------------------------------------ Kırağı Patlaması (madde 914, birim)

## Buz Asası özelliğini kurar (asa 1 adet, oyuncu uzakta: kendi atışı yaratıklara değmesin).
const FROST_FREEZE := {"blast_radius": 88.0, "blast_slow": 0.45, "blast_slow_dur": 5.0, "blast_freeze_dur": 3.0, "frozen_vuln": 0.2}


func _make_buz(extra: Dictionary = {}) -> Dictionary:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	var entry: Dictionary = EnchantDefs.new_weapon_entry("buz_asasi", 1, 0)
	GameManager.owned_weapons = [entry]
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	p.global_position = Vector2(1000.0, 1000.0)
	assert(p.buy_weapon_copy("buz_asasi", 1))
	var beh: Node = p.owned_weapon_nodes[0].get("enchant_behavior")
	assert(beh != null, "Buz Asası doğuştan Kırağı Patlaması özelliğiyle gelir")
	if not extra.is_empty():
		var st: Dictionary = (beh.get("stats") as Dictionary).duplicate()
		st.merge(extra, true)
		beh.call("setup", p.owned_weapon_nodes[0], st)
	return {"player": p, "beh": beh}


func _end_buz(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()
	GameManager.owned_weapons = _saved_weapons


## Taban: patlama alandaki HERKESİ yavaşlatır ve 1 sn dondurur (hedefin yanındakiler dahil), uzaktakini etkilemez; üst üste patlama süreyi yenilemez.
func test_kirik_buz_blast_slows_and_freezes_everyone_in_radius_at_base() -> void:
	var prev_scene: Node = get_tree().current_scene
	get_tree().current_scene = self
	var k: Dictionary = _make_buz()
	var beh: Node = k["beh"]
	var hit_e: Node2D = _make_enemy(Vector2(3060.0, 3000.0), ENEMY_HP)
	var near: Node2D = _make_enemy(Vector2(3100.0, 3000.0), ENEMY_HP)
	var far: Node2D = _make_enemy(Vector2(3400.0, 3000.0), ENEMY_HP)
	await get_tree().physics_frame
	for i in range(8): ## kilit: kaç patlama olursa olsun süre yenilenmez
		beh.call("_blast", hit_e.global_position)
	assert(is_equal_approx(float(hit_e.get("_slow_percent")), 0.3) and is_equal_approx(float(near.get("_slow_percent")), 0.3), "alandaki herkes %30 yavaşlar")
	assert(is_equal_approx(float(far.get("_slow_percent")), 0.0), "alanın dışındaki etkilenmez")
	assert(bool(hit_e.get("is_frozen")) and bool(near.get("is_frozen")), "taban alandakileri dondurur")
	assert(is_equal_approx(float(hit_e.get("_freeze_timer")), 1.0), "taban donması 1 sn, üst üste patlama yenilemez")
	assert(not bool(far.get("is_frozen")), "alanın dışındaki donmaz")
	assert(is_equal_approx(float(hit_e.health), ENEMY_HP), "patlamanın kendisi hasar vermez")
	assert(int(beh.get("blasts")) == 8)
	_end_buz([k["player"], hit_e, near, far])
	if prev_scene != null and is_instance_valid(prev_scene) and prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = prev_scene


## Dondurma geliştirmesi alınınca HER patlama (sayaçsız) alandaki HERKESİ dondurur; taban yavaşlatır.
func test_kirik_buz_final_freezes_everyone_in_area_on_every_blast() -> void:
	var prev_scene: Node = get_tree().current_scene
	get_tree().current_scene = self
	var k: Dictionary = _make_buz(FROST_FREEZE)
	var beh: Node = k["beh"]
	assert(is_equal_approx(float(beh.call("f", "blast_radius")), 88.0) and is_equal_approx(float(beh.call("f", "blast_freeze_dur")), 3.0), "donma kodu: 88 birim, 3 sn donma")
	var a: Node2D = _make_enemy(Vector2(3060.0, 3000.0), ENEMY_HP)
	var b: Node2D = _make_enemy(Vector2(3130.0, 3000.0), ENEMY_HP) ## 70 birim: yalnız final alanı (88) yakalar
	var far: Node2D = _make_enemy(Vector2(3400.0, 3000.0), ENEMY_HP)
	await get_tree().physics_frame
	beh.call("_blast", a.global_position)
	assert(bool(a.get("is_frozen")) and bool(b.get("is_frozen")), "ilk patlama hemen alandaki herkesi dondurur (sayaç yok)")
	assert(not bool(far.get("is_frozen")), "uzaktaki donmaz")
	assert(is_equal_approx(float(a.call("_damage_taken_mult")), 1.2) and is_equal_approx(float(b.call("_damage_taken_mult")), 1.2), "Derin Kırağı: donmuş düşman herkesten %20 fazla hasar alır")
	assert(is_equal_approx(float(far.call("_damage_taken_mult")), 1.0), "alanın dışındaki düşmana zayıflık yok")
	_end_buz([k["player"], a, b, far])
	if prev_scene != null and is_instance_valid(prev_scene) and prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = prev_scene


func test_kirik_buz_cannot_refreeze_same_enemy_back_to_back() -> void:
	var prev_scene: Node = get_tree().current_scene
	get_tree().current_scene = self
	var k: Dictionary = _make_buz(FROST_FREEZE)
	var beh: Node = k["beh"]
	var a: Node2D = _make_enemy(Vector2(3060.0, 3000.0), ENEMY_HP)
	await get_tree().physics_frame
	assert(is_equal_approx(float(beh.call("f", "freeze_lockout")), 3.0))
	beh.call("_blast", a.global_position)
	assert(bool(a.get("is_frozen")) and is_equal_approx(float(a.get("_freeze_timer")), 3.0), "ilk patlama 3 sn dondurur")
	a.set("_freeze_timer", 1.0)
	beh.call("_blast", a.global_position)
	assert(is_equal_approx(float(a.get("_freeze_timer")), 1.0), "donukken yeni patlama süreyi yenilemez")
	a.call("_end_freeze_now")
	a.set("_vuln_until_msec", 0)
	beh.call("_blast", a.global_position)
	assert(not bool(a.get("is_frozen")), "çözülen düşman kilit süresince yeniden donmaz")
	assert(is_equal_approx(float(a.call("_damage_taken_mult")), 1.0), "donmayan düşmana donma zayıflığı da gelmez")
	assert(is_equal_approx(float(a.get("_slow_percent")), 0.45), "yavaşlatma kilitten etkilenmez")
	a.set("_refreeze_ready_msec", 0)
	beh.call("_blast", a.global_position)
	assert(bool(a.get("is_frozen")), "kilit bitince yeniden donar")
	a.call("_end_freeze_now")
	a.call("apply_element", "freeze", {"dur": 2.0})
	assert(bool(a.get("is_frozen")), "kilit yalnız Buz Asası donmasını bağlar")
	_end_buz([k["player"], a])
	if prev_scene != null and is_instance_valid(prev_scene) and prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = prev_scene


## Sayılar + sayfalar: taban 52 / %30 / 1,5 sn dondurmaz; geliştirmeler 70, %45 / 2 sn, her 4. -> 3.; final 88 + her 2.; her yarıçap kendi sayfası.
func test_kirik_buz_numbers_and_sheets() -> void:
	var base: Dictionary = EnchantDefs.resolve({"id": "kirik_buz", "ups": [], "final": false}, "buz_asasi")
	assert(is_equal_approx(float(base["blast_radius"]), 52.0) and is_equal_approx(float(base["blast_slow"]), 0.3) and is_equal_approx(float(base["blast_slow_dur"]), 3.0), "temel: 52 birim, %30, 3 sn")
	assert(is_equal_approx(float(base["blast_freeze_dur"]), 1.0) and not base.has("blast_freeze_every"), "temel 1 sn dondurur, sayaç anahtarı yok")
	assert(is_equal_approx(float(base["frozen_vuln"]), 0.0), "temel donma zayıflığı vermez")
	for old in ["slow_pct", "freeze_after", "shatter_ap"]:
		assert(not base.has(old), "eski tek hedef / parçalanma anahtarı kalktı: %s" % old)
	var picked: Dictionary = EnchantDefs.resolve({"id": "kirik_buz", "ups": [0, 1, 2], "final": false,
		"picks": [{"k": "blast_radius", "r": true}, {"k": "blast_slow", "r": false}, {"k": "blast_freeze_dur", "r": false}, {"k": "frozen_vuln", "r": false}]}, "buz_asasi")
	assert(is_equal_approx(float(picked["blast_radius"]), 64.0) and is_equal_approx(float(picked["blast_slow"]), 0.35) and is_equal_approx(float(picked["blast_freeze_dur"]), 1.4), "kartlar: %s" % str(picked))
	assert(is_equal_approx(float(picked["frozen_vuln"]), 0.07), "Kırılgan Buz: donmuş düşman %7 fazla hasar alır")
	var KB: GDScript = load("res://scripts/weapon_traits/kirik_buz.gd")
	assert(KB.sheet_name(52.0, false) == "buz_patlama_52" and KB.sheet_name(70.0, true) == "buz_donma_70" and KB.sheet_name(88.0, false) == "buz_patlama_88", "sayfa adı yarıçapa göre")
	assert(KB.sheet_name(60.0, false) == "buz_patlama_70", "ara yarıçap bir üst sayfaya yuvarlanır")
	for r in [52, 70, 88]:
		for kind in ["buz_patlama", "buz_donma"]:
			var fr: SpriteFrames = load("res://assets/fx/enchant/%s_%d_frames.tres" % [kind, r])
			assert(fr != null and fr.has_animation(&"play") and not fr.get_animation_loop(&"play"), "%s_%d tek seferlik sayfa" % [kind, r])


## Madde 592 (2026-11-11, kullanıcı: "çoğu yaratık çabucak ölüyor zaten" -> Sıçrayan Zehir seçildi): sayılar + tanım.
func test_sicrayan_zehir_numbers() -> void:
	var base: Dictionary = EnchantDefs.resolve({"id": "sicrayan_zehir", "ups": [], "final": false}, "tuftuf")
	assert(is_equal_approx(float(base["leap_ap"]), 1.0) and is_equal_approx(float(base["leap_range"]), 160.0), "temel: %100 SG / 160 birim")
	assert(int(base["leap_hops"]) == 4 and int(base["leap_count"]) == 1, "temel: zincir 4, ölümde 1 damla")
	assert(is_equal_approx(float(base["poison_dur"]), 6.0) and not base.has("plague_radius"), "zehir 6 sn (2026-11-14: 4 -> 6), eski bulaşma anahtarı yok")
	var full: Dictionary = EnchantDefs.resolve({"id": "sicrayan_zehir", "picks": [{"k": "leap_ap", "r": true}, {"k": "leap_hops", "r": false},
		{"k": "leap_range", "r": false}, {"k": "poison_dur", "r": false}]}, "tuftuf")
	assert(is_equal_approx(float(full["leap_ap"]), 1.3) and int(full["leap_hops"]) == 5 and is_equal_approx(float(full["leap_range"]), 180.0), "kartlar: %s" % str(full))
	assert(is_equal_approx(float(full["poison_dur"]), 7.0) and int(full["leap_count"]) == 1, "Uzun Etki +1 sn, eski final (2 damla) yok")
	assert(not ResourceLoader.exists("res://scripts/weapon_traits/bulasici_salgi.gd"), "Bulaşıcı Salgı kaldırıldı")


## Zehirlenen düşman ölünce cesetten en yakın düşmana damla sıçrar (LEAP_TIME sonra hasar + zehir), zincir kısalarak sürer;
## zehirsiz ölüm sıçratmaz, kalan sıçrama 0 iken sıçramaz, hedef seçimi önce asanın zehirlemediği düşman.
func test_sicrayan_zehir_leaps_from_poisoned_corpse_and_chains() -> void:
	var prev_scene: Node = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("tuftuf", 1, 0)]
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	p.global_position = Vector2(1000.0, 1000.0) ## asa menzili 180: yaratıklara ateş etmesin (hasarlar yalnız damladan)
	assert(p.buy_weapon_copy("tuftuf", 1))
	var beh: Node = p.owned_weapon_nodes[0].get("enchant_behavior")
	assert(beh != null and str(beh.get_script().resource_path).ends_with("sicrayan_zehir.gd"), "Zehir Asası doğuştan Sıçrayan Zehir'le gelir")
	var victim: Node2D = _make_enemy(Vector2(4060.0, 4000.0), ENEMY_HP)
	var near: Node2D = _make_enemy(Vector2(4120.0, 4000.0), ENEMY_HP)
	var third: Node2D = _make_enemy(Vector2(4200.0, 4000.0), ENEMY_HP)
	var far: Node2D = _make_enemy(Vector2(4600.0, 4000.0), ENEMY_HP)
	var plain: Node2D = _make_enemy(Vector2(4600.0, 4300.0), ENEMY_HP)
	await get_tree().physics_frame
	var ap: float = float(beh.call("ap"))
	var leap_time: float = float(beh.get_script().get_script_constant_map()["LEAP_TIME"])
	## Zehirsiz ölüm: sıçrama yok.
	plain.call("die")
	assert(int(beh.get("leaps")) == 0, "zehirsiz düşmanın ölümü damla sıçratmamalı")
	## Zehirle + öldür -> yakındakine damla.
	beh.call("apply_poison_to", victim)
	assert(int((beh.get("_poisoned") as Dictionary)[victim.get_instance_id()]["hops"]) == 4, "asanın atışı tam zincir (4)")
	victim.call("die")
	assert(int(beh.get("leaps")) == 1, "zehirli ölüm tek damla sıçratmalı (leaps %d)" % int(beh.get("leaps")))
	var drip: Node = get_node_or_null("PoisonDripFx")
	assert(drip != null and int(drip.call("leap_count")) == 1, "damla görseli uçuyor")
	assert(is_equal_approx(float(near.health), ENEMY_HP), "damla varmadan hasar yok")
	await get_tree().create_timer(leap_time + 0.12).timeout
	assert(float(near.health) <= ENEMY_HP - ap * 1.0 * 0.99, "varışta %%100 SG: %.1f" % float(near.health))
	assert(bool(near.call("is_poisoned")), "damla hedefi zehirler")
	assert(int((beh.get("_poisoned") as Dictionary)[near.get_instance_id()]["hops"]) == 3, "zincir 1 kısalır")
	assert(is_equal_approx(float(third.health), ENEMY_HP) and is_equal_approx(float(far.health), ENEMY_HP), "başkasına dokunulmaz")
	assert(int(drip.call("leap_count")) == 0, "varan damla görselden düşer (taç sıçraması kalır)")
	## Zincir: yakındaki ölünce üçüncüye sıçrar (uzaktaki menzil dışı).
	near.call("die")
	await get_tree().create_timer(leap_time + 0.12).timeout
	assert(int(beh.get("leaps")) == 2 and float(third.health) < ENEMY_HP, "zincir ikinci kez sıçramalı")
	assert(int((beh.get("_poisoned") as Dictionary)[third.get_instance_id()]["hops"]) == 2, "zincir yine kısalır")
	assert(is_equal_approx(float(far.health), ENEMY_HP), "160 birim dışı sıçramaz")
	## Kalan sıçrama 0: hiç gönderilmez.
	beh.call("_leap_from", third.global_position, third, 0)
	assert(int(beh.get("leaps")) == 2, "kalan sıçrama 0 iken damla yok")
	## Hedef seçimi: yakın ama asanın zehirlediği yerine uzaktaki zehirsiz düşman.
	var a: Node2D = _make_enemy(Vector2(4000.0, 4600.0), ENEMY_HP)
	var b: Node2D = _make_enemy(Vector2(4080.0, 4600.0), ENEMY_HP)
	await get_tree().physics_frame
	beh.call("apply_poison_to", a)
	var picked: Node = beh.call("leap_target", Vector2(4000.0, 4570.0), null)
	assert(picked == b, "önce asanın zehirlemediği düşman seçilmeli")
	for nd in [p, victim, near, third, far, plain, a, b]:
		if is_instance_valid(nd):
			nd.free()
	GameManager.owned_weapons = _saved_weapons
	if prev_scene != null and is_instance_valid(prev_scene) and prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = prev_scene


## 2026-10-17 (kullanıcı: "pençe çok güçsüz ve az can basıyor" -> "kanama %20 sg olsun kanama birikmesin"): Kanlı Pençe yeni hedefe İLK vuruşta da
## can basar (%6; eskiden can kontrolü kanamadan önceydi -> 0), alan payında %33; kanama gücünün %20'si/sn, tek yük (birikmez).
func test_kanli_pence_heals_on_first_hit_and_bleed_does_not_stack() -> void:
	var prev_scene: Node = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("pence", 1, 0)]
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	p.global_position = Vector2(3000.0, 3000.0)
	assert(p.buy_weapon_copy("pence", 1))
	var beh: Node = p.owned_weapon_nodes[0].get("enchant_behavior")
	assert(beh != null and str(beh.get_script().resource_path).ends_with("kanli_pence.gd"), "Pençe doğuştan Kanlı Pençe ile gelir")
	var e: Node2D = _make_enemy(Vector2(3060.0, 3000.0), ENEMY_HP)
	var other: Node2D = _make_enemy(Vector2(3100.0, 3000.0), ENEMY_HP)
	await get_tree().physics_frame
	var mult: float = float(p.call("heal_power_mult"))
	p.max_health = 5000.0
	p.health = 1000.0
	beh.call("on_hit", e, 100.0, true, null)
	assert(absf(float(p.health) - 1000.0 - 1.0 * mult) < 0.01, "yeni hedefe ilk vuruşta %%1 can (2026-10-19): %.2f" % (float(p.health) - 1000.0))
	beh.call("on_hit", e, 100.0, true, null)
	assert(int(beh.call("dot_stacks", e)) == 1, "kanama birikmez (tek yük)")
	var rec: Dictionary = (beh.get("_dots") as Dictionary)[e.get_instance_id()]
	assert(is_equal_approx(float(rec["dps"]), float(beh.call("ap")) * 0.30), "kanama gücünün %%30'u/sn: %.2f" % float(rec["dps"]))
	var h0: float = float(p.health)
	beh.call("on_hit", other, 100.0, false, null)
	assert(absf(float(p.health) - h0) < 0.01, "alan payı vuruşunda Kanlı Pençe can emmesi yok (2026-10-19)")
	for n in [p, e, other]:
		if is_instance_valid(n):
			n.free()
	GameManager.owned_weapons = _saved_weapons
	if prev_scene != null and is_instance_valid(prev_scene) and prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = prev_scene


## 2026-10-19 (kullanıcı: "pençe hala çok can çalıyor" -> "sınırları kaldırıp oranları düşür"): can emme %3 -> %1, saniyelik sınır YOK (art arda
## vuruşlar hep can basar). Kanama tikleri genel can çalma zarı atmaz (kanayan her yaratık 0,5 sn'de bir zar atıyordu). Final: azami canın %0,5'i, sınırsız
## ama kurban başına tek ödül (kp_kill olayı + kanama tikinin ölü kurbanı bulması aynı ölümdür).
func test_kanli_pence_leech_has_no_cap_and_bleed_ticks_roll_no_lifesteal() -> void:
	var prev_scene: Node = get_tree().current_scene
	get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = 1
	GameManager.selected_character = int(Characters.DEFS[1]["skill"])
	_saved_weapons = GameManager.owned_weapons.duplicate(true)
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("pence", 1, 0)]
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	p.global_position = Vector2(3000.0, 3000.0)
	assert(p.buy_weapon_copy("pence", 1))
	var beh: Node = p.owned_weapon_nodes[0].get("enchant_behavior")
	var e: Node2D = _make_enemy(Vector2(3060.0, 3000.0), ENEMY_HP)
	await get_tree().physics_frame
	var mult: float = float(p.call("heal_power_mult"))
	p.max_health = 1000.0
	p.health = 100.0
	beh.call("on_hit", e, 100000.0, true, null) ## %1 = 1000 can: sınır yok, azami canı (1000) aşmayana dek tamamı basılır
	var gained: float = float(p.health) - 100.0
	assert(gained > 15.0 * mult * 10.0, "saniyelik sınır yok: %.2f" % gained)
	p.health = 100.0
	beh.call("on_hit", e, 2000.0, true, null)
	beh.call("on_hit", e, 2000.0, true, null)
	assert(absf(float(p.health) - 100.0 - 2.0 * 20.0 * mult) < 0.01, "art arda iki vuruş da %%1 can basar: %.2f" % (float(p.health) - 100.0))
	## Final: azami canın %0,5'i. Aynı ölüm olay + tik yolundan gelse de tek ödül; işaretsiz ölü kurban ayrı ödül; art arda ölümler sınırsız.
	var stats: Dictionary = beh.get("stats")
	stats["kp_kill_heal"] = 0.005
	stats["kp_kill_haste"] = 0.0
	p.health = 100.0
	beh.call("dot_add", e, 50.0, 3.0, 1)
	beh.call("damage_extra", 100.0, e) ## kanayan kurban işaretlenir (kp_kill olayı beklenir)
	beh.call("on_event", "kp_kill", {})
	assert(absf(float(p.health) - 100.0 - 5.0 * mult) < 0.01, "olayla final ödülü azami canın %%0,5'i: %.2f" % (float(p.health) - 100.0))
	beh.call("on_dot_victim_died", {"node": e, "left": [1.0], "pos": e.global_position})
	assert(absf(float(p.health) - 100.0 - 5.0 * mult) < 0.01, "aynı ölümün tik yolu ikinci ödül vermez: %.2f" % (float(p.health) - 100.0))
	beh.call("on_dot_victim_died", {"node": e, "left": [1.0], "pos": e.global_position})
	assert(absf(float(p.health) - 100.0 - 10.0 * mult) < 0.01, "başka (işaretsiz) kanayan kurban ayrıca ödül verir, sınır yok: %.2f" % (float(p.health) - 100.0))
	stats["kp_kill_heal"] = 0.0
	## Kanama tiki: genel can çalma (isabet başına zar) atılmaz; aynı çağrı hit() ile yapılınca zar atılır (yüzde 500 = kesin).
	p.lifesteal_percent = 5.0
	p.health = 100.0
	beh.call("hit", e, 1.0)
	assert(float(p.health) > 100.0, "kontrol: normal isabet can çalma zarı atar (alan %33 x %500 = kesin)")
	p.health = 100.0
	beh.call("dot_add", e, 50.0, 3.0, 1)
	var rec: Dictionary = (beh.get("_dots") as Dictionary)[e.get_instance_id()]
	rec["next"] = 0
	var e_hp: float = float(e.health)
	beh.call("_tick_dots")
	assert(float(e.health) < e_hp, "kanama tiki hasar verir")
	assert(absf(float(p.health) - 100.0) < 0.01, "kanama tiki genel can çalma zarı atmaz: %.2f" % (float(p.health) - 100.0))
	assert(p.lifesteal_blocked == false, "bayrak tik sonrası kapanır")
	for n in [p, e]:
		if is_instance_valid(n):
			n.free()
	GameManager.owned_weapons = _saved_weapons
	if prev_scene != null and is_instance_valid(prev_scene) and prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = prev_scene


# ------------------------------------------------------------------ demirci ekranı: EFSUNLAR sekmesi

const ScreenScript: GDScript = preload("res://scripts/weapon_shop_screen.gd")
const MobileUIPath := "res://scripts/mobile_ui.gd"


class FakePlayer extends Node2D:
	func get_max_owned_weapons() -> int:
		return 5

	func buy_weapon_copy(_key: String, _level: int) -> bool:
		return true


func _frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func test_screen_enchants_tab_lists_rows_and_buys_per_copy() -> void:
	_begin_shop()
	(load(MobileUIPath) as GDScript).set(&"enabled", false)
	GameManager.owned_weapons = [EnchantDefs.new_weapon_entry("dagger", 1, 0), EnchantDefs.new_weapon_entry("tabanca", 1, 0)]
	GameManager.gold = 3000
	GameManager.weapon_shards = 50
	var p := FakePlayer.new()
	add_child(p)
	var screen: CanvasLayer = ScreenScript.new()
	add_child(screen)
	screen.setup(p)
	await _frames(6)
	screen._show_tab(screen.Tab.ENCHANTS)
	await _frames(2)
	assert(screen._rows.size() == 6, "4 geliştirme + final + güçlendirme plakası: %d" % screen._rows.size())
	assert(str(screen._rows[0]["entry"]["type"]) == "wupgrade" and str(screen._rows[0]["entry"]["key"]) == "dagger", "ilk silah (Bıçak) satırları")
	assert(str(screen._rows[0]["price"].text) == "5", "geliştirme: 5 parçacık")
	assert(str(screen._rows[4]["price"].text) == "10", "final: 10 parçacık")
	assert(not screen._entry_can_buy(screen._rows[4]["entry"]), "final 4 geliştirme bitmeden kapalı")
	assert(str(screen._rows[5]["entry"]["type"]) == "wplus" and str(screen._rows[5]["price"].text) == "3", "güçlendirme: 3 parçacık")
	assert(not screen._entry_can_buy(screen._rows[5]["entry"]), "güçlendirme final alınmadan kapalı")
	screen._select(screen._rows[4]["entry"])
	assert(str(screen._details_block.text).begins_with("Önce"), "final ayrıntısında sebep: %s" % screen._details_block.text)
	assert("Kanayan Kesikler" in screen._details_trait.text and screen._details_desc.text != "", "vitrinde efsunun adı + temel metni: %s / %s" % [screen._details_trait.text, screen._details_desc.text])
	screen._on_buy_pressed(screen._rows[0]["entry"])
	assert((GameManager.owned_weapons[0]["enchant"]["ups"] as Array) == [0], "AL geliştirmeyi o kopyanın kaydına işler")
	assert(GameManager.gold == 3000 and GameManager.weapon_shards == 45, "yalnız 5 parçacık düştü")
	assert(str(screen._rows[0]["price"].text) == "ALINDI" and not screen._entry_can_buy(screen._rows[0]["entry"]), "alınan plaka ALINDI + kapalı")
	assert(str(screen._rows[1]["price"].text) == "5", "sonraki geliştirme 5: %s" % screen._rows[1]["price"].text)
	## Final sonrası güçlendirme (madde 297): sınırsız, satır seçili kalır, ad sayıyla güncellenir.
	GameManager.owned_weapons[0]["enchant"]["ups"] = [0, 1, 2, 3]
	GameManager.owned_weapons[0]["enchant"]["final"] = true
	screen._show_tab(screen.Tab.ENCHANTS)
	await _frames(2)
	var plus_entry: Dictionary = screen._rows[5]["entry"]
	screen._select(plus_entry)
	assert(screen._entry_can_buy(plus_entry), "final sonrası güçlendirme açık: %s" % screen._details_block.text)
	screen._on_buy_pressed(plus_entry)
	screen._on_buy_pressed(plus_entry)
	assert(int(GameManager.owned_weapons[0]["enchant"]["plus"]) == 2, "iki güçlendirme kayıtta")
	assert(GameManager.gold == 3000 and GameManager.weapon_shards == 45 - 6, "6 parçacık, altın aynı: %d / %d" % [GameManager.gold, GameManager.weapon_shards])
	assert(screen._selected == plus_entry and screen._entry_can_buy(plus_entry), "seçim güçlendirmede kalır, hâlâ alınabilir")
	assert(str(screen._rows[5]["name"].text) == "Güçlendirme +3" and str(screen._rows[5]["price"].text) == "3", "sıradaki: +3, 3 parçacık: %s / %s" % [screen._rows[5]["name"].text, screen._rows[5]["price"].text])
	assert(screen._list_sub.text == "TAMAM · güçlendirme +2", "liste alt yazısı: %s" % screen._list_sub.text)
	assert(screen._tier_row.get_child_count() > 0, "ayrıntıda stat artışı satırı")
	## İkinci silaha geç: onun satırları sıfırdan (kopya başına).
	screen._trait_slot = 1
	screen._show_tab(screen.Tab.ENCHANTS)
	await _frames(2)
	assert(screen._rows.size() == 6 and str(screen._rows[0]["entry"]["key"]) == "tabanca" and int(screen._rows[0]["entry"]["slot"]) == 1, "Tabanca'nın satırları")
	assert(str(screen._rows[0]["price"].text) == "5", "ikinci kopya sıfırdan başlar")
	assert(screen._status_label.text == "Silah yuvası 2/5", "durum: %s" % screen._status_label.text)
	screen._on_close_pressed()
	p.free()
	_end_shop()


## 2026-10-10 Ateş Asası buff (kullanıcı: "ateş asası aşırı güçsüz"): asanın TEK hasar kaynağı Destiny püskürtmesi - saniyede %108 güç, menzil 140, yanma %14/sn.
func test_fire_staff_spray_buff_numbers_and_catalog_text_agree() -> void:
	var base: Dictionary = (EnchantDefs.get_def("ates_nefesi") as Dictionary)["base"]["set"]
	var per_sec: float = float(base["spray_ap"]) / float(base["spray_tick"])
	assert(absf(per_sec - 1.08) < 0.001, "püskürtme tabanı 0,27 / 0,25 sn = 1,08: %.3f" % per_sec)
	## 2026-10-20: tik aralığı `_effective_fire_wait` ile ölçeklenir (ates_nefesi.gd _interval), o da WEAPON_ATTACK_SPEED_MULT'a (0,7) bölünür -> gerçek saniyelik oran 1,08 x 0,7 = %76.
	assert(absf(per_sec * GameManager.WEAPON_ATTACK_SPEED_MULT - 0.756) < 0.001, "gerçek püskürtme saniyede %%76")
	## 2026-11-13 (madde 639): menzil = flamethrower alevinin boyu (177 sanat px x 0,903 = 160).
	var flame_len: float = float(preload("res://scripts/weapon_traits/flamethrower_shape.gd").LENGTH) * 0.903
	assert(float(base["spray_range"]) == 160.0 and absf(flame_len - 160.0) < 1.0 and float(base["elem_ap"]) == 0.14, "menzil 160 (alev boyu %.1f), yanma %%14" % flame_len)
	var text: String = str(WeaponCatalogScript.DESCRIPTIONS["fire_staff"])
	assert(text.contains("%76") and text.contains("160"), "katalog metni sayılarla aynı (%76 = 1,08 x 0,7; 2026-10-20'de %108 bayattı): " + text)
