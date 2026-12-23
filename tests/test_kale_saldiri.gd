extends Node


const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Spawner: GDScript = preload("res://scripts/enemy_spawner.gd")
const Waves: GDScript = preload("res://scripts/castle_waves.gd")
const Saldiri: GDScript = preload("res://scripts/kale_saldiri.gd")
const War: GDScript = preload("res://scripts/koridor_savasi.gd")
const AllyTower: GDScript = preload("res://scripts/ally_tower.gd")
const Soldier: GDScript = preload("res://scripts/kale_asker.gd")
const LaneMarch: GDScript = preload("res://scripts/lane_march.gd")

const VERMIN := ["rat", "slime", "mantar", "kertenkele", "agac", "bitki", "pelte", "gonca", "filiz"]

var _made: Array[Node] = []
var _map_before: String = ""


class FakeSpawner extends Node:
	var tier_duration: float = 180.0
	var time: float = 0.0
	var tier: int = 3
	var players: int = 1
	var spawned: Array = []
	var warned: Array = []

	func _tier_time() -> float:
		return time

	func _resolve_spawn_tier() -> int:
		return tier

	func _player_count() -> int:
		return players

	func _scaled_enemy_cap() -> int:
		return 500

	func _regular_enemy_count() -> int:
		return spawned.size()

	func spawn_column_member(at_tier: int, pos: Vector2, lane: int) -> Node:
		spawned.append([time, at_tier, pos, lane])
		return null

	func siege_announce(kind: String, _spots: PackedVector2Array, _lane: PackedVector2Array, _warn: float) -> void:
		warned.append([time, kind])


func _begin(legacy: bool = false) -> void:
	MapProfiles.set(&"legacy_siege", legacy)
	_map_before = GameManager.selected_map
	GameManager.selected_map = MapProfiles.KALE_ID
	GameManager.game_time = 0.0
	NetworkManager.is_multiplayer_active = false
	get_tree().current_scene = self


func _add(n: Node) -> Node:
	add_child(n)
	_made.append(n)
	return n


func _spawner() -> Node:
	var sp: Node = Spawner.new()
	sp.name = "EnemySpawner"
	_add(sp)
	sp.max_concurrent_enemies = 100000
	sp.set_process(false)
	return sp


func _tower(i: int) -> Node2D:
	var t: Node2D = AllyTower.new()
	t.setup(i)
	_add(t)
	t.global_position = Meta.BIZIM_KULELER[i]
	t.set_process(false)
	return t


func _house() -> HouseSiege:
	var h := HouseSiege.new()
	_add(h)
	h.set_process(false)
	h.house_rect = Rect2(Meta.SPAWN - Vector2(80.0, 90.0), Vector2(160.0, 100.0))
	return h


func _march() -> Node:
	var m: Node = _add(LaneMarch.new())
	m.set_process(false)
	return m


func _map() -> void:
	var harita: Node = (load("res://scenes/kale_vadisi_baked.tscn") as PackedScene).instantiate()
	harita.name = "Harita"
	_add(harita)
	GameManager._terrain_layers_searched = false
	(load("res://scripts/enemy_pathing.gd") as GDScript).call("reset")


func _end() -> void:
	MapProfiles.set(&"legacy_siege", false)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for c: Node in get_children():
		c.free()
	GameManager._terrain_layers_searched = false
	(load("res://scripts/enemy_pathing.gd") as GDScript).call("reset")
	GameManager.game_time = 0.0
	GameManager.selected_map = _map_before


func test_road_waves_have_no_vermin_and_tier_ten_is_demons() -> void:
	_begin()
	for w in range(1, 101):
		var row: Dictionary = Waves.info(w)
		var ids: Array = (row["ids"] as Array) + (row.get("arka", []) as Array) + (row.get("sinsi", []) as Array) + [row["elit"]]
		for id: String in ids:
			assert(not VERMIN.has(Enemy.family_of_id(id)) and Spawner.SCENES.has(id), "dalga %d: %s" % [w, id])
	for id: String in Spawner.roster_for_map(MapProfiles.KALE_ID)[10]:
		assert(Enemy.family_of_id(id) == "demon", "10. kademe iblis lejyonu: %s" % id)
	assert(Waves.roster(5) == Waves.roster(4), "5. kademe 4'ün ordusunu sürdürür")
	assert(Waves.boss_ids(10) == ["underground1"], "boss sırası aynı")
	var expected := ["iskelet", "goblin", "gnoll", "iskelet", "iskelet", "zombie", "ork"]
	for i in expected.size():
		assert(Enemy.family_of_id(Waves.roster(i + 1)[0]) == expected[i], "kademe %d" % (i + 1))
	_end()
	_begin(true)
	assert(Waves.info(2)["ad"] == "FARE SÜRÜSÜ" and Waves.info(10) == Waves.info(9), "eski kuşatma aynı kalır")
	_end()


func test_road_counts_and_cap() -> void:
	_begin()
	assert(is_equal_approx(Waves.road_total(1, 1), 36.0) and 2 * Waves.road_wave_count(1, 1) == 36)
	assert(2 * Waves.road_wave_count(1, 5) == 120, "beş kişiye 120: %d" % (2 * Waves.road_wave_count(1, 5)))
	assert(Waves.road_total(2, 1) > Waves.road_total(1, 1) and is_equal_approx(Waves.road_total(30, 1), Waves.road_total(10, 1)))
	assert(Waves.road_cap(1, 1) == 100 and Waves.road_cap(5, 1) == 220 and Waves.road_cap(8, 30) == 220)
	assert(Waves.road_cap(1, 1, true) == 130 and Waves.road_cap(8, 30, true) == 250)
	var sp: Node = _spawner()
	assert(sp._scaled_enemy_cap() == Waves.road_cap(1, 1))
	assert(sp._queue_lane_wave() and sp._wave_queue.size() == 36)
	sp._drain_wave_queue(1.0)
	assert(get_tree().get_nodes_in_group("enemies").size() == 1, "dalga bir anda dökülmez")
	_end()


func test_road_health_is_thirty_percent_lower() -> void:
	_begin()
	assert(is_equal_approx(Waves.ROAD_HEALTH_MULT / Waves.LANE_HEALTH_MULT, 0.7))
	var road: float = float(Spawner.map_stats(MapProfiles.KALE_ID, "iskelet1", 1)["health_mult"])
	MapProfiles.set(&"legacy_siege", true)
	var old: float = float(Spawner.map_stats(MapProfiles.KALE_ID, "iskelet1", 1)["health_mult"])
	assert(is_equal_approx(road / old, 0.7), "%f" % (road / old))
	_end()


func test_income_share_keeps_the_rise_modest() -> void:
	_begin()
	for players: int in [1, 5]:
		for tier: int in [1, 4, 7, 10]:
			var old_wave: float = 2.0 * roundf((12.0 + 4.0 * float(tier - 1)) * 20.0 / 30.0 * (1.0 + 0.3 * float(players - 1)))
			var income: float = Waves.road_total(tier, players) * 13.0 * Waves.road_loot_share(tier, players) / (old_wave * 9.0)
			assert(income > 1.2 and income < 1.6, "kademe %d oyuncu %d: %f" % [tier, players, income])
	var sp: Node = _spawner()
	var e: Node = sp._spawn_regular_at("iskelet1", Vector2(2400, 1160), 1, 1, false)
	assert(is_equal_approx(float(e.get_meta("loot_share")), Waves.road_loot_share(1, 1)))
	_end()


func test_assault_window_is_the_last_forty_seconds() -> void:
	assert(not Waves.assault_at(139.9, 180.0) and Waves.assault_at(140.0, 180.0) and Waves.assault_at(179.9, 180.0))
	assert(not Waves.assault_at(180.0, 180.0) and Waves.assault_at(320.0, 180.0))
	assert(is_equal_approx(Saldiri.road_density(120.0, 20.0, 180.0, 5, false), 1.0))
	assert(is_equal_approx(Saldiri.road_density(140.0, 20.0, 180.0, 5, false), 3.0))
	assert(is_equal_approx(Saldiri.road_density(160.0, 20.0, 180.0, 1, false), 3.0))
	assert(is_equal_approx(Saldiri.road_density(130.0, 20.0, 180.0, 1, false), 2.0))


func test_tower_and_soldier_damage_is_fixed() -> void:
	_begin()
	assert(is_equal_approx(Saldiri.CROWD_HEALTH, Spawner.EXTRA_PLAYER_DEFENSE_MULT + Spawner.EXTRA_PLAYER_CREATURE_DEFENSE_BONUS))
	var sp: Node = _spawner()
	var strong: Node = sp._spawn_regular_at("golem1", Vector2(2440, 1160), 9, 9, false)
	var stronger: Node = sp._spawn_regular_at("demon1", Vector2(2480, 1160), 10, 10, false)
	for lvl in [1, 2, 3]:
		assert(is_equal_approx(AllyTower.shot_damage(strong, lvl), Saldiri.LEVEL_SHOT[lvl - 1]))
		assert(is_equal_approx(AllyTower.shot_damage(stronger, lvl), Saldiri.LEVEL_SHOT[lvl - 1]))
	var weak: Node = sp._spawn_regular_at("iskelet1", Vector2(2400, 1160), 1, 1, false)
	var arrows: float = (weak.max_health + weak.item_shield_max) / AllyTower.shot_damage(weak, 1)
	assert(arrows >= 4.999 and arrows <= 6.0, "1. seviye kule 1. kademeyi 5-6 okta öldürür: %f" % arrows)
	var soldier: Node = _add(Soldier.new())
	soldier.setup(1, 0, 1, 0)
	assert(is_equal_approx(soldier.damage_to(strong), Saldiri.LEVEL_HIT[0]) and is_equal_approx(soldier.damage_to(stronger), Saldiri.LEVEL_HIT[0]))
	soldier.setup(1, 0, 9, 3)
	assert(is_equal_approx(soldier.damage_to(strong), Saldiri.LEVEL_HIT[3]), "kademeye değil asker seviyesine bağlı")
	strong.set_meta("mp_player_count", 5)
	assert(is_equal_approx(AllyTower.shot_damage(strong, 1), Saldiri.LEVEL_SHOT[0] * 3.2))
	weak.set_meta("mp_player_count", 5)
	assert(is_equal_approx(AllyTower.shot_damage(weak, 1), weak.max_health * AllyTower.SHOT_SHARE), "oyuncu çarpanı can payı tavanını büyütmez")
	weak.add_to_group("boss")
	assert(is_equal_approx(AllyTower.shot_damage(weak, 1), minf(Saldiri.LEVEL_SHOT[0] * 3.2, weak.max_health * AllyTower.SHOT_SHARE_BOSS)), "boss eskisinden çok hasar yemez")
	weak.remove_from_group("boss")
	_end()


func test_upgrades_never_let_towers_or_soldiers_melt_early_creatures() -> void:
	_begin()
	var sp: Node = _spawner()
	var soldier: Node = _add(Soldier.new())
	for tier in [1, 2, 3]:
		for id: String in Waves.roster(tier):
			var e: Node = sp._spawn_regular_at(id, Vector2(2400, 1160), tier, tier, false)
			var hp: float = e.max_health + e.item_shield_max
			for lvl in [1, 2, 3]:
				assert(hp / AllyTower.shot_damage(e, lvl) >= 4.999, "%s kademe %d kule %d" % [id, tier, lvl])
			for lvl in [0, 1, 2, 3]:
				soldier.setup(1, 0, tier, lvl)
				assert(hp / soldier.damage_to(e) >= 7.0, "%s kademe %d asker %d" % [id, tier, lvl])
			e.free()
	var late: Node = sp._spawn_regular_at(Waves.roster(4)[0], Vector2(2400, 1160), 4, 4, false)
	var slow: float = (late.max_health + late.item_shield_max) / AllyTower.shot_damage(late, 1)
	assert(slow >= 20.0, "1. seviye kule 4. kademede geride kalır: %f" % slow)
	assert((late.max_health + late.item_shield_max) / AllyTower.shot_damage(late, 2) < slow / 4.0, "yükseltme geç kademede işe yarar")
	var elite: Node = sp._spawn_regular_at(Waves.roster(1)[0], Vector2(2440, 1160), 1, 1, true)
	for lvl in [1, 2, 3]:
		assert(AllyTower.shot_damage(elite, lvl) <= elite.max_health * AllyTower.SHOT_SHARE_ELITE + 0.001, "sancaktar oklarla silinmez")
	soldier.setup(1, 0, 1, 3)
	assert(soldier.damage_to(elite) <= elite.max_health * Soldier.SHARE_ELITE + 0.001)
	_end()


func test_only_sneakers_reach_a_sealed_house() -> void:
	_begin()
	var sp: Node = _spawner()
	var house: HouseSiege = _house()
	_tower(0)
	assert(house.sealed())
	var walker: Node2D = sp._spawn_regular_at("iskelet1", house.ward_goal_point(), 1, 1, false)
	var sneak: Node2D = sp._spawn_regular_at("gnoll1", house.ward_goal_point(), 3, 3, false)
	Saldiri.assign_role(sneak, "gnoll1", true)
	walker.set_physics_process(false)
	sneak.set_physics_process(false)
	assert(not house.adopt_raider(walker), "öbürleri kule ayaktayken eve giremez")
	assert(house.adopt_raider(sneak), "sinsi girer")
	sneak.global_position = house.ward_goal_point()
	var shield: float = house.shield
	house._raid_tick = 0.0
	house._tick_raiders(HouseSiege.RAID_TICK, [])
	assert(house.shield < shield and house.raided, "ev hasar alır")
	for i in 20:
		house._raid_tick = 0.0
		house._tick_raiders(HouseSiege.RAID_TICK, [])
	assert(is_equal_approx(shield - house.shield, Saldiri.SNEAK_QUOTA), "her sinsinin payı sabit: %f" % (shield - house.shield))
	assert(sneak.is_dead and house.raider_count() == 0, "payını alan sinsi kaybolur")
	assert(is_equal_approx(house.hp, HouseSiege.MAX_HP))
	_end()


func test_sneakers_walk_past_towers_and_soldiers() -> void:
	_begin()
	var sp: Node = _spawner()
	_house()
	var t: Node2D = _tower(1)
	var m: Node = _march()
	m.routes = [PackedVector2Array([Vector2(2400, 1100), Vector2(1248, 1110)])] as Array[PackedVector2Array]
	m.route = m.routes[0]
	var soldier: Node2D = _add(Soldier.new())
	soldier.setup(1, 0, 1, 0)
	soldier.global_position = t.global_position + Vector2(90, -70)
	var sneak: Node2D = sp._spawn_regular_at("gnoll1", t.global_position + Vector2(100, -70), 3, 3, false)
	Saldiri.assign_role(sneak, "gnoll1", true)
	var walker: Node2D = sp._spawn_regular_at("iskelet1", t.global_position + Vector2(100, -70), 1, 1, false)
	for e: Node2D in [sneak, walker]:
		e.set_physics_process(false)
		e._ew_try_register()
		e.set_meta("lane", 0)
	await get_tree().process_frame
	for e: Node2D in [sneak, walker]:
		m.enlist(e)
	assert(is_equal_approx(m.march_mult(sneak) * sneak.speed, Saldiri.SNEAK_SPEED))
	m.tick()
	var sid: int = sneak.get_instance_id()
	assert(m.marchers.has(sid) and not (m.marchers[sid] as Dictionary).has("siege"), "sinsi durmaz")
	assert(m.chasing.has(walker.get_instance_id()), "sıradan yaratık askere saldırır")
	_end()


func test_casters_stand_off_and_never_strike_towers() -> void:
	_begin()
	var sp: Node = _spawner()
	_house()
	var t: Node2D = _tower(1)
	var m: Node = _march()
	m.routes = [PackedVector2Array([Vector2(2400, 1100), Vector2(1248, 1110)])] as Array[PackedVector2Array]
	m.route = m.routes[0]
	var lich: Node2D = sp._spawn_regular_at("lich1", t.global_position + Vector2(40, -30), 4, 4, false)
	Saldiri.assign_role(lich, "lich1", false)
	assert(Saldiri.role_of(lich) == Saldiri.CASTER)
	lich.set_physics_process(false)
	lich._ew_try_register()
	lich.set_meta("lane", 0)
	await get_tree().process_frame
	m.enlist(lich)
	m.tick()
	var row: Dictionary = m.marchers[lich.get_instance_id()]
	assert((row["goal"] as Vector2).distance_to(t.global_position) > Saldiri.CASTER_STAND - 1.0)
	assert(int(m._strikers.get(t, 0)) == 0)
	_end()


func test_bearer_speeds_up_neighbours_until_it_dies() -> void:
	_begin()
	var sp: Node = _spawner()
	var mgr: Node = _add(Saldiri.new())
	var boss: Node2D = sp._spawn_regular_at("iskelet2", Vector2(2400, 1160), 1, 1, true)
	var near: Node2D = sp._spawn_regular_at("iskelet1", Vector2(2440, 1160), 1, 1, false)
	var far: Node2D = sp._spawn_regular_at("iskelet1", Vector2(2800, 1160), 1, 1, false)
	assert(boss.is_in_group(Saldiri.BEARER_GROUP) and boss.get_node_or_null("Sancak") != null, "sancak görünür")
	mgr._tick_aura(1.0)
	assert(is_equal_approx(near.aura_speed_mult, Saldiri.AURA_SPEED) and is_equal_approx(near.outgoing_damage_mult(), Saldiri.AURA_DAMAGE))
	assert(is_equal_approx(far.aura_speed_mult, 1.0))
	boss.is_dead = true
	mgr._tick_aura(1.0)
	assert(is_equal_approx(near.aura_speed_mult, 1.0) and is_equal_approx(near.outgoing_damage_mult(), 1.0))
	_end()


func _run_front(players: int) -> Dictionary:
	_map()
	_house()
	_march()
	var sp := FakeSpawner.new()
	sp.players = players
	sp.time = 1.0
	_add(sp)
	var mgr: Node = _add(Saldiri.new())
	mgr.host_tick(0.1, sp)
	mgr.plan_column(0, 0)
	var t: float = 1.0
	while t < 179.0:
		t += 0.25
		sp.time = t
		mgr.host_tick(0.25, sp)
	return {"sp": sp, "mgr": mgr, "first": float(sp.spawned[0][0]) if not sp.spawned.is_empty() else -1.0}


func test_second_front_comes_before_the_dense_road_for_solo_and_together_for_three() -> void:
	_begin()
	var solo: Dictionary = _run_front(1)
	var sp: Node = solo["sp"]
	assert(sp.warned.size() == 1 and sp.warned[0][1] == "orman_bati", "yön bildiren uyarı")
	assert(float(sp.warned[0][0]) < float(solo["first"]), "önce uyarı")
	assert(sp.spawned.size() == roundi(Waves.road_total(3, 1)), "%d" % sp.spawned.size())
	assert(float(solo["first"]) >= 130.0 and float(sp.spawned.back()[0]) <= 142.0, "tek oyuncuda kol yoğun yoldan önce doğar: %f" % float(sp.spawned.back()[0]))
	assert(is_equal_approx(Saldiri.road_density(140.0, 20.0, 180.0, 1, true), 1.0) and is_equal_approx(Saldiri.road_density(160.0, 20.0, 180.0, 1, true), 3.0))
	_end()
	_begin()
	var three: Dictionary = _run_front(3)
	assert(float(three["first"]) >= 144.0, "%f" % float(three["first"]))
	assert(is_equal_approx(Saldiri.road_density(140.0, 20.0, 180.0, 3, true), 3.0), "üç kişide iki cephe aynı anda")
	assert(Saldiri.sequential(2) and not Saldiri.sequential(3))
	_end()


func test_second_front_paths_avoid_the_lair_and_join_the_road() -> void:
	_begin()
	_map()
	_house()
	_march()
	var sp := FakeSpawner.new()
	_add(sp)
	var mgr: Node = _add(Saldiri.new())
	for i in Saldiri.COLUMN_ENTRIES.size():
		mgr.plan_column(0, i)
		var path: PackedVector2Array = mgr.column_path(sp)
		assert(not path.is_empty() and Saldiri.clear_of_lair(path), "giriş %d" % i)
		assert(path[path.size() - 1].x < 1200.0 and Saldiri.clear_of_lair(PackedVector2Array([Saldiri.COLUMN_ENTRIES[i]["at"], path[0]])))
		for p: Vector2 in path:
			assert(not Waves.on_forest_island(p))
	_end()


func test_team_adaptation_moves_slowly_and_clamps() -> void:
	var was := {"down": 0, "towers": 10000.0, "house": 700.0, "front": 1776.0}
	assert(Saldiri.adapt_step(1.0, was, was, true) > 1.0 and Saldiri.adapt_step(1.0, was, was, true) <= 1.0 + Saldiri.ADAPT_UP)
	assert(is_equal_approx(Saldiri.adapt_step(1.0, was, was, false), 1.0))
	var lost: Dictionary = was.duplicate()
	lost["down"] = 1
	assert(Saldiri.adapt_step(1.0, was, lost, true) < 1.0)
	var hit: Dictionary = was.duplicate()
	hit["house"] = 600.0
	assert(Saldiri.adapt_step(1.0, was, hit, true) < 1.0)
	var v: float = 1.0
	for i in 40:
		v = Saldiri.adapt_step(v, was, was, true)
	assert(is_equal_approx(v, Saldiri.ADAPT_MAX))
	for i in 40:
		v = Saldiri.adapt_step(v, was, lost, false)
	assert(is_equal_approx(v, Saldiri.ADAPT_MIN))
	assert(is_equal_approx(Saldiri.count_mult(1.6, 1.0), 1.6) and is_equal_approx(Saldiri.count_mult(1.6, 1.25), 1.65 / 1.25))


func test_state_carries_assault_and_adaptation() -> void:
	_begin()
	var w: Node = _add(War.new())
	w.set_physics_process(false)
	var mgr: Node = w._assault_mgr
	assert(mgr != null)
	mgr.adapt = 1.35
	mgr.assault = true
	var d: Dictionary = w.state()
	mgr.adapt = 1.0
	mgr.assault = false
	w.apply_state(d)
	assert(is_equal_approx(mgr.adapt, 1.35) and mgr.assault)
	_end()
