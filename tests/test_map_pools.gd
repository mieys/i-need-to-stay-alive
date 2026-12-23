extends Node

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const MapProfiles := preload("res://scripts/map_profiles.gd")
const KillGold := preload("res://scripts/kill_gold.gd")
const BataklikTehlike := preload("res://scripts/bataklik_tehlike.gd")
const ISLANDS := ["dort_kose", "col_ada", "bataklik_ada", "kis_ada"]

var _made: Array[Node] = []
var _prev_map: String = ""


func _cleanup() -> void:
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	GameManager.game_time = 0.0
	NetworkManager.is_multiplayer_active = false
	if _prev_map != "":
		GameManager.selected_map = _prev_map


## bilerek boşta: Zehirli Gonca (Bataklık K5'ten kalktı, madde 1333); yeni yuvası bulununca buradan çıkar
const IDLE_BOSSES := ["gonca1"]


func _spawner(map_id: String) -> Node:
	_cleanup()
	_prev_map = GameManager.selected_map
	GameManager.selected_map = map_id
	get_tree().current_scene = self
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	_made.append(sp)
	return sp


func _all_ids(map_id: String) -> Array:
	var out: Array = []
	for list: Array in SpawnerScript.roster_for_map(map_id).values():
		for id: String in list:
			if not out.has(id):
				out.append(id)
	return out


func test_every_playable_map_has_its_own_pool() -> void:
	for id: String in MapProfiles.selectable_ids():
		assert(SpawnerScript.has_own_pool(id), "seçilebilir haritanın kendi yaratık havuzu olmalı: " + id)
	for id: String in ISLANDS:
		assert(MapProfiles.is_selectable(id), "ada seçilebilir: " + id)


func test_pools_are_complete_and_valid() -> void:
	for map_id: String in ISLANDS:
		var pool: Dictionary = SpawnerScript.roster_for_map(map_id)
		assert(pool.keys() == range(1, SpawnerScript.LAST_TIER + 1), "%s 1..10: %s" % [map_id, str(pool.keys())])
		var elites: Dictionary = SpawnerScript.elites_for_map(map_id)
		assert(elites.keys() == [2, 4, 6, 8, 10], "%s elit kademeleri" % map_id)
		var regular: Array = _all_ids(map_id)
		for id: String in regular + elites.values():
			assert(SpawnerScript.SCENES.has(id), "%s sahnesi yok: %s" % [map_id, id])
			assert(SpawnerScript.FAMILY_MULT.has(SpawnerScript.ID_FAMILY.get(id, "")), "%s aile çarpanı yok: %s" % [map_id, id])
			for stat: String in SpawnerScript.SCENE_STATS:
				assert(SpawnerScript.scene_stats(id).has(stat), "%s sahnesinde %s yazılı olmalı" % [id, stat])
		for id: String in elites.values():
			assert(not regular.has(id), "%s eliti sıradan doğmaz: %s" % [map_id, id])
		for tier in range(1, SpawnerScript.LAST_TIER + 1):
			assert(not (pool[tier] as Array).is_empty(), "%s K%d boş" % [map_id, tier])


func test_no_creature_is_shared_between_islands() -> void:
	var owner_of: Dictionary = {}
	for map_id: String in ISLANDS:
		for id: String in _all_ids(map_id) + SpawnerScript.elites_for_map(map_id).values():
			assert(not owner_of.has(id), "%s hem %s hem %s haritasında" % [id, owner_of.get(id, ""), map_id])
			owner_of[id] = map_id


func test_no_creature_sits_unused() -> void:
	var used: Dictionary = {}
	## madde 1415: öfkeli Minotor (minotaur9) adalarda değil Kale Kuşatması finalinde doğar
	used[preload("res://scripts/castle_waves.gd").FINAL_BOSS_ID] = true
	for map_id: String in ISLANDS:
		for id: String in _all_ids(map_id) + SpawnerScript.elites_for_map(map_id).values():
			used[id] = true
		for groups: Array in SpawnerScript.boss_options_for_map(map_id).values():
			for group: Array in groups:
				for id: String in group:
					used[id] = true
	for id: String in SpawnerScript.SCENES.keys():
		if SpawnerScript.SUMMON_STATS.has(id) or SpawnerScript.LIMB_IDS.has(id):
			continue
		if IDLE_BOSSES.has(id):
			continue
		assert(used.has(id), "hiçbir adada doğmuyor: " + id)


func test_the_first_island_has_a_fixed_boss_order() -> void:
	assert(SpawnerScript.boss_options_for_map("dort_kose") == {5: [["minotaur1"]], 10: [["balkabagi1"]]}, "ada: Minotaur, sonra Balkabağı")
	_cleanup()


func test_boss_slots_are_fixed_and_new_host_keeps_the_living_one() -> void:
	for entry: Array in [["col_ada", 10, "medusa1"], ["bataklik_ada", 5, "ucansetan1"]]:
		var map_id: String = entry[0]
		var tier: int = entry[1]
		var id: String = entry[2]
		assert(SpawnerScript.boss_options_for_map(map_id)[tier] == [[id]], "%s K%d tek boss" % [map_id, tier])
		var sp: Node = _spawner(map_id)
		assert(sp._active_boss_tiers()[tier] == [id], "%s K%d sabit boss" % [map_id, tier])
		var boss: Node = sp._spawn_creature(id, Vector2(300, 300), 90001)
		boss.add_to_group("boss")
		sp._adopt_living_bosses()
		assert(sp._active_boss_tiers()[tier] == [id], "yeni host sahadaki bossu sahiplenir: " + id)
	_cleanup()


func test_main_map_keeps_the_general_table() -> void:
	assert(not SpawnerScript.has_own_pool("ana"))
	assert(SpawnerScript.roster_for_map("ana") == SpawnerScript.TIER_ROSTER)
	assert(SpawnerScript.elites_for_map("ana") == SpawnerScript.ELITE_BY_TIER)
	assert(SpawnerScript.map_stats("ana", "slime1", 3).is_empty(), "genel tablo sahne değerleriyle doğar")


func test_elites_come_from_the_map_and_grow() -> void:
	for map_id: String in ISLANDS:
		var sp: Node = _spawner(map_id)
		var elites: Dictionary = SpawnerScript.elites_for_map(map_id)
		var prev: float = 0.0
		for t: int in [2, 4, 6, 8, 10]:
			assert(SpawnerScript.elite_candidates(t) == [elites[t]], "%s K%d eliti" % [map_id, t])
			assert(SpawnerScript.elite_candidates(t - 1) == [elites[t]], "%s K%d eliti" % [map_id, t - 1])
			var hp: float = float(SpawnerScript.pool_stats(elites[t], t, true)["health"])
			assert(hp > prev, "%s elit gücü artmalı: K%d" % [map_id, t])
			prev = hp
		sp._run_phase = 2
		for i in range(30):
			assert(elites.values().has(sp._pick_elite_id(10)), "sonsuz kat eliti haritanın kendi eliti")
	_cleanup()


func test_waves_spawn_only_the_map_creatures() -> void:
	for map_id: String in ISLANDS:
		var elites: Array = SpawnerScript.elites_for_map(map_id).values()
		for tier: int in [1, 4, 8]:
			var sp: Node = _spawner(map_id)
			GameManager.game_time = (float(tier) - 0.5) * float(sp.tier_duration)
			var allowed: Array = SpawnerScript.roster_for_map(map_id)[tier].duplicate()
			var back: Dictionary = MapProfiles.get_profile(map_id).get("arka_saf", {})
			if tier >= int(back.get("tier_from", 99)):
				allowed.append_array(back.get("ids", []))
			for i in range(30):
				sp._spawn_wave_member({"tier": tier, "center": Vector2(400, 400), "anchor": Vector2.ZERO, "index": 0, "size": 1})
			var spawned: Array = get_tree().get_nodes_in_group("enemies")
			assert(spawned.size() == 30, "dalga üyeleri doğmalı: %d" % spawned.size())
			for e: Node in spawned:
				var id: String = str(e.get_meta("creature_id"))
				assert((elites if e.get("is_elite") == true else allowed).has(id), "%s K%d haritaya yabancı: %s" % [map_id, tier, id])
	for map_id: String in ISLANDS:
		var sp: Node = _spawner(map_id)
		for node: Node in [sp.spawn_guard(Vector2(300, 300)), sp.spawn_besieger(Vector2(500, 300))]:
			assert(node != null, "bekçi / kuşatmacı doğmalı")
			assert(_all_ids(map_id).has(str(node.get_meta("creature_id"))), "%s bekçi / kuşatmacı haritadan: %s" % [map_id, node.get_meta("creature_id")])
	_cleanup()


func _pipeline(sp: Node, id: String, tier: int) -> Node:
	return sp._spawn_regular_at(id, Vector2(200, 200), tier, tier, false)


func _averages(map_id: String, tier: int) -> Dictionary:
	var sp: Node = _spawner(map_id)
	GameManager.game_time = (float(tier) - 0.5) * float(sp.tier_duration)
	var ids: Array = SpawnerScript.roster_for_map(map_id)[tier]
	var out: Dictionary = {"hp": 0.0, "dmg": 0.0, "speed": 0.0, "xp": 0.0, "gold": 0.0}
	for id: String in ids:
		var e: Node = _pipeline(sp, id, tier)
		out["hp"] += float(e.max_health)
		out["dmg"] += float(e.contact_damage)
		out["speed"] += float(e.speed)
		out["xp"] += float(e.xp_value)
		out["gold"] += float(KillGold.amount_for(e.gold_min, e.gold_max, e.gold_chance))
	for k: String in out:
		out[k] = float(out[k]) / float(ids.size())
	_cleanup()
	return out


func test_each_tier_is_as_hard_and_as_rewarding_as_the_tuned_table() -> void:
	for tier in range(1, SpawnerScript.LAST_TIER + 1):
		var ref: Dictionary = _averages("ana", tier)
		for map_id: String in ISLANDS:
			var got: Dictionary = _averages(map_id, tier)
			for k: String in ["hp", "dmg", "xp"]:
				assert(absf(float(got[k]) / float(ref[k]) - 1.0) < 0.02, "%s K%d %s: %.2f, beklenen %.2f" % [map_id, tier, k, got[k], ref[k]])
			assert(absf(float(got["speed"]) / float(ref["speed"]) - 1.0) < 0.05, "%s K%d hız: %.2f, beklenen %.2f" % [map_id, tier, got["speed"], ref["speed"]])
			assert(absf(float(got["gold"]) - float(ref["gold"])) <= maxf(0.5, 0.15 * float(ref["gold"])), "%s K%d altın: %.2f, beklenen %.2f" % [map_id, tier, got["gold"], ref["gold"]])


func test_client_builds_the_same_creature_as_the_host() -> void:
	for map_id: String in ISLANDS:
		for tier: int in [1, 5, 10, 13]:
			var sp: Node = _spawner(map_id)
			GameManager.game_time = 600.0
			for id: String in SpawnerScript.roster_for_map(map_id)[mini(tier, 10)]:
				var host: Node = sp._spawn_regular_at(id, Vector2(200, 200), mini(tier, 10), tier, false)
				var net_id: int = 70000 + _made.size()
				sp._rpc_client_spawn_creature(id, Vector2(260, 200), tier, false, net_id, false, false)
				var client: Node = NetworkManager.find_enemy_by_net_id(net_id)
				assert(client != null, "istemci yolu doğurmalı: " + id)
				for prop: String in ["max_health", "contact_damage", "speed", "xp_value"]:
					assert(is_equal_approx(float(host.get(prop)), float(client.get(prop))), "%s K%d %s %s: host %s istemci %s" % [map_id, tier, id, prop, host.get(prop), client.get(prop)])
				host.free()
				client.free()
	_cleanup()


func test_swamp_water_ambush_always_has_candidates() -> void:
	for tier in range(1, SpawnerScript.LAST_TIER + 1):
		var ok: Array = (SpawnerScript.roster_for_map("bataklik_ada")[tier] as Array).filter(func(i: String) -> bool: return BataklikTehlike.pusu_id_ok(i))
		assert(not ok.is_empty(), "K%d su pusuları için aday" % tier)
