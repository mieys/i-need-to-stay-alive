extends Node

const Loc := preload("res://scripts/localization.gd")


func test_every_passive_is_filled_in_all_languages() -> void:
	var before: String = Loc.current()
	for lang: String in Loc.codes():
		Loc.apply(lang)
		for key: String in Items.DEFS:
			var text: String = str(Items.get_def(key).get("passive", ""))
			assert(not text.contains("{") and not text.contains("}"), "%s/%s doldurulmamış yer tutucu: %s" % [lang, key, text])
	Loc.apply(before)


func test_passive_text_follows_values() -> void:
	var def: Dictionary = {"stats": {"item_ap_percent": 0.4}, "vals": {"every": 5}}
	var map: Dictionary = Items.format_map(def)
	assert("%{item_ap_percent} {every}".format(map) == "%40 5", "bulunan: %s" % "%{item_ap_percent} {every}".format(map))


func test_passive_numbers_come_from_vals() -> void:
	assert(int(Items.val("ilidaricin_kilici", "every")) >= 1)
	assert(is_equal_approx(Items.frac("gunesin_iradesi", "hp"), Items.val("gunesin_iradesi", "hp") / 100.0))
	for key: String in Items.DEFS:
		for field: String in (Items.DEFS[key] as Dictionary).get("vals", {}):
			assert(Items.val(key, field) >= 0.0, "%s.%s" % [key, field])


func test_stats_keep_their_order_and_hidden_bonus() -> void:
	for key: String in Items.DEFS:
		if Items.passives(key) != ([key] if (Items.DEFS[key] as Dictionary).has("passive") else []):
			continue
		var source: Dictionary = Items._source_stats(key)
		var got: Dictionary = Items.get_def(key).get("stats", {})
		assert(got.size() == source.size(), "%s stat sayısı" % key)
		var shown: Array = source.keys().filter(func(s: String) -> bool: return not Items.PASSIVE_ONLY_STATS.has(s))
		assert(got.keys().slice(0, shown.size()) == shown, "%s stat sırası: %s" % [key, str(got.keys())])
		for s: String in source:
			assert(is_equal_approx(float(got[s]), float(source[s])), "%s.%s" % [key, s])


func test_moved_passive_works_on_the_new_item() -> void:
	var item := "son_felaket_pencesi"
	var owned: Array = GameManager.owned_items.duplicate()
	Items._passive_cache[item] = ["ilidaricin_kilici", "barbar_kralin_migferi"]
	Items._resolved.erase(item)
	var def: Dictionary = Items.get_def(item)
	var lines: PackedStringArray = str(def["passive"]).split("\n")
	var player: Node = preload("res://scenes/player.tscn").instantiate()
	add_child(player)
	GameManager.owned_items = [{"key": item, "spent": 0}]
	player._rebuild_item_counts()
	var ok: bool = player.has_passive("ilidaricin_kilici") and not player.has_passive(item) and player.has_item(item)
	var melee: float = float((def["stats"] as Dictionary).get("item_melee_mult_bonus", 0.0))
	player.queue_free()
	GameManager.owned_items = owned
	Items._passive_cache.erase(item)
	Items._resolved.erase(item)
	assert(lines.size() == 2, "iki pasif satırı: %s" % str(lines))
	assert(melee > 0.0, "taşınan gizli stat eklenmeli")
	assert(ok, "taşınan pasif yeni eşyada çalışmalı")


func test_removed_item_leaves_every_pool() -> void:
	var item := "kemik_kolye"
	var target := "kralin_kadehi"
	assert(Items.builds_into(item).has(target) or Items.is_removed(target))
	for key: String in Items.KEYS:
		if Items.is_removed(key):
			assert(not Items.is_available(key, 0), "%s silindi ama hâlâ havuzda" % key)
			for part: String in Items.recipe(key):
				assert(not Items.builds_into(part).has(key), "%s silindi ama tarifte görünüyor" % key)
