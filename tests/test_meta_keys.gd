extends Node

## HARİTA ANAHTARLARI (madde 605, plan docs/harita_icerik/PLAN.md Aşama 4): kayıt (keys bölümü), anahtarlı satın alma, K5/K10 bossu ödülü,
## debug / sonsuz koruması, görseller, Ruh Mağazası ANAHTARLAR bölümü. Hepsi GEÇİCİ dosyada (path_override) - gerçek user://meta.cfg'ye DOKUNMAZ.

const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const KeyIcon := preload("res://scripts/key_icon.gd")
const KeyIconBox := preload("res://scripts/key_icon_box.gd")
const SoulShopScript: GDScript = preload("res://scripts/soul_shop_screen.gd")
const MapProfiles := preload("res://scripts/map_profiles.gd")
const BossScene: PackedScene = preload("res://scenes/creatures/enemy_minotaur1.tscn")

var _tmp: String = ""
var _prev_map: String = ""


func _begin() -> void:
	_tmp = "user://test_keys_%d.cfg" % Time.get_ticks_usec()
	MetaProgressScript.set_path_override(_tmp)
	MetaProgressScript.set_unlock_all(false)
	_prev_map = str(GameManager.selected_map)
	GameManager.selected_map = "ana"
	_reset_run()


func _end() -> void:
	_reset_run()
	GameManager.selected_map = _prev_map
	if _tmp != "" and FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MetaProgressScript.set_path_override("")
	_tmp = ""


## Koşu durumu (GameManager.reset() çok şeye dokunur; yalnız anahtar alanları).
func _reset_run() -> void:
	GameManager.run_keys.clear()
	GameManager.run_debug_used = false
	GameManager.debug_mode_unlocked = false
	GameManager.run_debug_used = false


func _give_shards(n: int) -> void:
	var d: Dictionary = MetaProgressScript.load_all()
	d["shards"] = n
	MetaProgressScript.commit(d)


## --------------------------------------------------------------- kayıt
func test_old_save_without_keys_section_loads_with_zero_keys() -> void:
	_begin()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 321)
	cfg.set_value("meta", "starter_granted", true)
	cfg.set_value("unlocked", "char", [3])
	cfg.save(_tmp)
	MetaProgressScript.set_path_override(_tmp) ## önbelleği boşalt
	assert(MetaProgressScript.shards() == 321 and MetaProgressScript.is_unlocked("char", 3), "eski kayıt aynen açılır")
	for id: String in MetaProgressScript.KEY_MAPS:
		assert(MetaProgressScript.keys(id) == 0, "bölümü olmayan eski kayıtta %s anahtarı 0" % id)
	_end()


func test_keys_are_saved_loaded_and_survive_other_saves() -> void:
	_begin()
	assert(MetaProgressScript.grant_keys("bataklik", 2) == 2 and MetaProgressScript.keys("bataklik") == 2)
	MetaProgressScript.grant_keys("bataklik", 1)
	MetaProgressScript.grant_keys("col", 1)
	MetaProgressScript.set_path_override(_tmp) ## önbelleği boşalt: gerçekten DOSYADAN okunsun
	assert(MetaProgressScript.keys("bataklik") == 3 and MetaProgressScript.keys("col") == 1, "dosyadan okundu")
	## TUZAK: başka bir kayıt (kıymık / satın alma) anahtarları silmemeli (_save yalnız bildiği bölümleri yazar)
	MetaProgressScript.grant_victory()
	_give_shards(500)
	assert(MetaProgressScript.buy("char", 3), "anahtarsız içerik kıymıkla alınır")
	MetaProgressScript.set_path_override(_tmp)
	assert(MetaProgressScript.keys("bataklik") == 3 and MetaProgressScript.keys("col") == 1, "başka kayıt anahtarları silmedi")
	_end()


func test_grant_keys_ignores_unknown_maps_and_non_positive_counts_and_caps() -> void:
	_begin()
	assert(MetaProgressScript.grant_keys("yok_boyle_harita", 3) == 0 and MetaProgressScript.keys("yok_boyle_harita") == 0, "bilinmeyen tür yazılmaz")
	assert(MetaProgressScript.grant_keys("ana", 0) == 0 and MetaProgressScript.grant_keys("ana", -4) == 0, "0 / negatif adet yok sayılır")
	MetaProgressScript.grant_keys("ana", MetaProgressScript.KEY_CAP + 50)
	assert(MetaProgressScript.keys("ana") == MetaProgressScript.KEY_CAP, "üst sınır")
	_end()


## --------------------------------------------------------------- anahtarlı satın alma
func test_key_cost_table_is_consistent() -> void:
	assert(KeyIcon.IDS == MetaProgressScript.KEY_MAPS, "görsel listesi = kayıt listesi")
	var seen: Dictionary = {}
	for kind: String in MetaProgressScript.KEY_COSTS.keys():
		for key in (MetaProgressScript.KEY_COSTS[kind] as Dictionary).keys():
			assert((MetaProgressScript.COSTS[kind] as Dictionary).has(key), "%s:%s anahtar istiyor ama kıymık fiyatı yok" % [kind, str(key)])
			var kc: Dictionary = MetaProgressScript.key_cost(kind, key)
			assert(MetaProgressScript.KEY_MAPS.has(str(kc["map"])) and int(kc["count"]) >= 1, "geçerli anahtar türü + adet: %s:%s" % [kind, str(key)])
			seen[str(kc["map"])] = int(seen.get(str(kc["map"]), 0)) + 1
	for id: String in MetaProgressScript.KEY_MAPS:
		assert(int(seen.get(id, 0)) >= 1, "her anahtarın açtığı bir karakter var: %s" % id)
		assert(MetaProgressScript.MAP_KEYS.values().has(id), "anahtarı veren harita yok: " + id)
		assert(KeyIcon.map_name(id) != id, "ekranda kimlik değil ad görünür: " + id)


func test_matthew_assasin_elara_korsan_melek_pets_and_weapons_need_no_key() -> void:
	for id in [3, 5, 8, 9, 10]:
		assert(MetaProgressScript.key_cost("char", id).is_empty(), "karakter %d yalnız kıymıkla" % id)
	for pk: String in ["peri", "slime", "hayalet", "kelebek"]:
		assert(MetaProgressScript.key_cost("pet", pk).is_empty(), "evcil anahtar istemez (yumurta): " + pk)
	assert(MetaProgressScript.key_cost("weapon", "buz_asasi").is_empty() and MetaProgressScript.key_cost("spirit", "taktik").is_empty())
	assert(MetaProgressScript.key_cost("char", 1).is_empty(), "başlangıç öğesi anahtar istemez")


func test_key_item_needs_shards_and_keys_and_pays_both() -> void:
	_begin()
	_give_shards(450) ## Cadı (15) = 450 kıymık + 3 Bataklık Anahtarı
	assert(MetaProgressScript.key_cost("char", 15) == {"map": "bataklik", "count": 3})
	assert(not MetaProgressScript.can_buy("char", 15) and not MetaProgressScript.buy("char", 15), "kıymık yeter, anahtar yok: alınamaz")
	assert(MetaProgressScript.shards() == 450 and not MetaProgressScript.is_unlocked("char", 15), "reddedilen alımda kıymık yanmaz")
	MetaProgressScript.grant_keys("bataklik", 2)
	assert(not MetaProgressScript.buy("char", 15), "2 / 3 anahtar yetmez")
	MetaProgressScript.grant_keys("ana", 5) ## YANLIŞ tür anahtar yerine geçmez
	assert(not MetaProgressScript.buy("char", 15), "başka haritanın anahtarı sayılmaz")
	MetaProgressScript.grant_keys("bataklik", 1)
	_give_shards(449)
	assert(not MetaProgressScript.can_buy("char", 15), "anahtar yeter, kıymık 1 eksik: alınamaz")
	_give_shards(450)
	assert(MetaProgressScript.can_buy("char", 15) and MetaProgressScript.buy("char", 15), "ikisi de yeterli: alınır")
	assert(MetaProgressScript.shards() == 0 and MetaProgressScript.keys("bataklik") == 0, "kıymık VE anahtar birlikte düştü")
	assert(MetaProgressScript.keys("ana") == 5, "diğer anahtarlara dokunulmadı")
	assert(MetaProgressScript.is_unlocked("char", 15) and not MetaProgressScript.buy("char", 15), "açık olan tekrar alınmaz")
	MetaProgressScript.set_path_override(_tmp)
	assert(MetaProgressScript.is_unlocked("char", 15) and MetaProgressScript.keys("bataklik") == 0, "kayıttan da doğru")
	_end()


func test_pets_are_not_bought_directly_only_from_egg() -> void:
	_begin()
	_give_shards(500)
	assert(not MetaProgressScript.can_buy("pet", "peri") and not MetaProgressScript.buy("pet", "peri"), "evcil doğrudan alınmaz")
	assert(MetaProgressScript.shards() == 500 and not MetaProgressScript.is_unlocked("pet", "peri"))
	_end()


func test_already_unlocked_items_stay_open_without_keys() -> void:
	_begin()
	var d: Dictionary = MetaProgressScript.load_all()
	((d["unlocked"] as Dictionary)["char"] as Array).append(12)
	((d["unlocked"] as Dictionary)["pet"] as Array).append("slime")
	MetaProgressScript.commit(d)
	assert(MetaProgressScript.is_unlocked("char", 12) and MetaProgressScript.is_unlocked("pet", "slime"), "eskiden açılmış olan açık kalır")
	assert(MetaProgressScript.keys("ana") == 0 and MetaProgressScript.keys("col") == 0)
	_end()


func test_debug_open_ignores_keys_for_unlock() -> void:
	_begin()
	MetaProgressScript.set_debug_open(true)
	assert(MetaProgressScript.is_unlocked("char", 11) and MetaProgressScript.is_unlocked("pet", "hayalet"), "debug: her şey açık")
	MetaProgressScript.set_debug_open(false)
	assert(not MetaProgressScript.is_unlocked("char", 11))
	_end()


func test_lock_text_names_the_key_only_when_one_is_needed() -> void:
	var plain: String = MetaProgressScript.lock_text("char", 3)
	assert(plain.contains("250") and not plain.contains("Anahtar"), "anahtarsız: eski metin: " + plain)
	var keyed: String = MetaProgressScript.lock_text("char", 15)
	assert(keyed.contains("450") and keyed.contains("3 Bataklık Anahtarı"), "anahtarlı: " + keyed)
	assert(MetaProgressScript.lock_text("pet", "hayalet").contains("Yumurta"), "evcil: " + MetaProgressScript.lock_text("pet", "hayalet"))


func test_locked_items_carry_key_fields() -> void:
	var with_key: int = 0
	for it: Dictionary in MetaProgressScript.locked_items():
		assert(it.has("key_map") and it.has("key_count"), "her satır anahtar alanı taşır")
		if str(it["key_map"]) != "":
			with_key += 1
			assert(int(it["key_count"]) >= 1)
	assert(with_key == 5, "5 karakter anahtar istiyor: %d" % with_key)


## --------------------------------------------------------------- görseller
func test_every_key_has_a_32px_texture_and_name() -> void:
	for id: String in KeyIcon.IDS:
		var t: Texture2D = KeyIcon.texture(id)
		assert(t != null, "%s anahtarının dokusu yüklenmedi (assets/ui/anahtar/%s.png)" % [id, id])
		assert(t.get_size() == Vector2(32, 32), "%s: 32x32 olmalı" % id)
		assert(KeyIcon.display_name(id).ends_with("Anahtarı"), "ad: " + KeyIcon.display_name(id))
		assert(KeyIcon.map_name(id) != "", "harita adı")
	assert(KeyIcon.texture("yok") == null and KeyIcon.side_for(24.0) == 32.0 and KeyIcon.side_for(70.0) == 64.0, "tam katlar")
	var box: Control = KeyIconBox.new(44.0, "ana")
	assert(box.custom_minimum_size == Vector2(32, 32), "kutu tam kat")
	box.free()


## --------------------------------------------------------------- koşu ödülü
func test_every_playable_map_gives_its_own_key_on_victory() -> void:
	_begin()
	for map_id: String in MapProfiles.UNLOCK_ORDER:
		assert(MetaProgressScript.MAP_KEYS.has(map_id), "haritanın anahtarı yok: " + map_id)
		var key: String = str(MetaProgressScript.MAP_KEYS[map_id])
		var before: int = MetaProgressScript.keys(key)
		GameManager.award_victory_keys(map_id)
		assert(MetaProgressScript.keys(key) == before + GameManager.KEYS_PER_VICTORY, "%s -> %s" % [map_id, key])
		assert(KeyIcon.map_name(key) == str(MapProfiles.get_profile(map_id)["ad"]), "anahtar ekranında doğru harita adı")
	_end()


func test_debug_run_gives_no_keys_even_if_debug_is_closed_again() -> void:
	_begin()
	GameManager.debug_mode_unlocked = true
	GameManager.award_victory_keys("dort_kose")
	assert(MetaProgressScript.keys("ana") == 0, "debug açıkken anahtar yok")
	GameManager.debug_mode_unlocked = false
	GameManager.run_debug_used = true
	GameManager.award_victory_keys("dort_kose")
	assert(MetaProgressScript.keys("ana") == 0, "koşuda bir kez açıldıysa anahtar yok")
	_end()


func test_unknown_map_gives_no_key() -> void:
	_begin()
	GameManager.award_victory_keys("yok")
	assert(GameManager.run_keys.is_empty())
	_end()


func test_keys_granted_signal_fires_for_the_notice() -> void:
	_begin()
	var got: Array = []
	var cb := func(map_id: String, n: int) -> void: got.append([map_id, n])
	GameManager.keys_granted.connect(cb)
	GameManager.award_victory_keys("col_ada")
	GameManager.keys_granted.disconnect(cb)
	assert(got == [["col", 3]], "bildirim sinyali: " + str(got))
	_end()


func test_a_boss_death_alone_gives_no_key() -> void:
	_begin()
	GameManager.selected_map = "dort_kose"
	var b: Node = BossScene.instantiate()
	add_child(b)
	await get_tree().process_frame
	b.apply_boss_stats(1000.0, 10.0, 1.0, 5)
	b.die()
	assert(MetaProgressScript.keys("ana") == 0, "anahtar yalnız harita bitince")
	if is_instance_valid(b):
		b.queue_free()
	_end()


## --------------------------------------------------------------- Ruh Mağazası
func test_soul_shop_has_a_keys_section_and_shows_key_prices() -> void:
	_begin()
	_give_shards(1000)
	MetaProgressScript.grant_keys("bataklik", 1) ## Cadı için 3 gerek: 1 / 3
	var shop: CanvasLayer = SoulShopScript.new()
	add_child(shop)
	await get_tree().process_frame
	assert("keys" in SoulShopScript.SECTIONS, "ANAHTARLAR bölümü sol listede")
	var items: Array = shop.call("_items")
	var witch: Dictionary = {}
	var pet: Dictionary = {}
	var plain: Dictionary = {}
	for it: Dictionary in items:
		if it["kind"] == "char" and int(it["key"]) == 15:
			witch = it
		if it["kind"] == "pet" and str(it["key"]) == "hayalet":
			pet = it
		if it["kind"] == "char" and int(it["key"]) == 3:
			plain = it
	assert(str(witch["key_map"]) == "bataklik" and int(witch["key_count"]) == 3 and int(witch["key_have"]) == 1, "Cadı satırı anahtar alanları")
	assert(not witch["can"] and not witch["open"], "1000 kıymık var ama anahtar eksik: alınamaz grubunda")
	assert(str(plain["key_map"]) == "" and plain["can"], "anahtarsız karakter yalnız kıymıkla alınabilir")
	assert(not pet["can"], "Hayalet doğrudan alınamaz (yumurtadan çıkar)")
	## fiyat satırında anahtar simgesi + x3 var, anahtarsızda yok
	var price: Control = shop.call("_price", witch)
	assert(price.find_children("*", "Control", true, false).any(func(c: Node) -> bool: return c is KeyIconBox), "fiyatta anahtar simgesi")
	var price_plain: Control = shop.call("_price", plain)
	assert(not price_plain.find_children("*", "Control", true, false).any(func(c: Node) -> bool: return c is KeyIconBox), "anahtarsız fiyatta simge yok")
	price.free()
	price_plain.free()
	## ANAHTARLAR sayfası kurulur, 5 satır + ayrıntı
	shop.call("_on_tab_pressed", "keys")
	await get_tree().process_frame
	var rows: int = 0
	for b: Node in shop.find_children("*", "Button", true, false):
		if b.has_meta("sid") and str(b.get_meta("sid")).begins_with("row:key:"):
			rows += 1
	assert(rows == 4, "4 anahtar satırı: %d" % rows)
	shop.call("_select_key", "bataklik")
	await get_tree().process_frame
	assert(shop.call("_key_selected") == "bataklik" and shop.call("_keys_total") == 1)
	var unlocks: Array = shop.call("_key_unlocks", "bataklik")
	assert(unlocks.size() == 1 and int(unlocks[0]["count"]) == 3, "Bataklık: yalnız Cadı (3); evciller yumurtadan")
	shop.queue_free()
	_end()


func test_soul_shop_buys_a_keyed_item_only_with_keys() -> void:
	_begin()
	_give_shards(450)
	var shop: CanvasLayer = SoulShopScript.new()
	add_child(shop)
	await get_tree().process_frame
	shop.call("_on_buy_pressed", "char", 15) ## 1. basış: ONAYLA? (anahtar yok -> düğme zaten pasif, doğrudan çağrı yine reddedilir)
	shop.call("_on_buy_pressed", "char", 15)
	assert(not MetaProgressScript.is_unlocked("char", 15) and MetaProgressScript.shards() == 450, "anahtarsız alım olmadı, kıymık yanmadı")
	MetaProgressScript.grant_keys("bataklik", 3)
	shop.call("_on_buy_pressed", "char", 15)
	shop.call("_on_buy_pressed", "char", 15)
	assert(MetaProgressScript.is_unlocked("char", 15) and MetaProgressScript.shards() == 0 and MetaProgressScript.keys("bataklik") == 0, "anahtarla alındı")
	shop.queue_free()
	_end()


func test_game_over_and_victory_lines_show_the_run_keys() -> void:
	_begin()
	GameManager.award_victory_keys("dort_kose")
	var board: Control = preload("res://scripts/game_over_board.gd").new()
	add_child(board)
	var lines: Array = board.call("_reward_lines")
	var found: bool = false
	for ln: Array in lines:
		if str(ln[0]) == "key:ana" and str(ln[1]) == "+3 Orman Anahtarı":
			found = true
	assert(found, "oyun bitti kazanımlar satırı: " + str(lines))
	board.queue_free()
	_end()
