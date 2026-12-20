extends Node


const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Spawner: GDScript = preload("res://scripts/enemy_spawner.gd")
const Waves: GDScript = preload("res://scripts/castle_waves.gd")
const War: GDScript = preload("res://scripts/koridor_savasi.gd")
const Champion: GDScript = preload("res://scripts/kale_sampiyon.gd")
const AllyTower: GDScript = preload("res://scripts/ally_tower.gd")
const BaseTower: GDScript = preload("res://scripts/base_tower.gd")
const LaneMarch: GDScript = preload("res://scripts/lane_march.gd")
const RunePads: GDScript = preload("res://scripts/rune_pads.gd")

var _made: Array[Node] = []
var _map_before: String = ""


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = false
	var velocity: Vector2 = Vector2.ZERO
	var health: float = 100.0
	var max_health: float = 100.0
	var hits: Array = []

	func take_special_damage(amount: float, _source: Node2D, kind: String) -> void:
		hits.append([amount, kind])


func _begin() -> void:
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
	return sp


func _player(pos: Vector2) -> FakePlayer:
	var p := FakePlayer.new()
	p.add_to_group("player")
	_add(p)
	p.global_position = pos
	return p


func _tower(i: int) -> Node2D:
	var t: Node2D = AllyTower.new()
	t.setup(i)
	_add(t)
	t.global_position = Meta.BIZIM_KULELER[i]
	return t


func _war() -> Node:
	var w: Node = War.new()
	_add(w)
	w.set_physics_process(false)
	return w


func _champion(pos: Vector2, id: String = "kardes_kilic1", tier: int = 1) -> Node2D:
	var c: Node2D = Champion.new()
	c.champion_id = id
	_add(c)
	c.global_position = pos
	c.setup_champion(0, tier, 1, true)
	c.set_physics_process(false)
	return c


func _end() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for c: Node in get_children():
		c.free()
	for n: Node in get_tree().get_nodes_in_group("gold_drops"):
		n.free()
	GameManager.game_time = 0.0
	GameManager.castle_wave = 1
	GameManager.castle_wave_ends_at = -1.0
	GameManager.selected_map = _map_before


func test_lane_wave_sizes() -> void:
	assert(Waves.LANE_WAVE_SECONDS == 30.0 and Waves.WAVE_SECONDS == 180.0)
	assert(Waves.lane_wave_count(1) == 6 and Waves.lane_wave_count(2) == 8 and Waves.lane_wave_count(5) == 14)
	for w in range(1, 40):
		for id: String in Waves.boss_ids(w):
			assert(not id.begins_with("kardes_"), "kardeşler artık boss değil")


func test_wave_fills_both_lanes_every_thirty_seconds() -> void:
	_begin()
	var sp: Node = _spawner()
	_player(Meta.SPAWN)
	sp._process_lane_waves(0.0)
	var lanes: int = MapProfiles.creature_lanes().size()
	assert(lanes == 2)
	for i in range(60):
		sp._drain_wave_queue(1.0 / 30.0)
	var per := [0, 0]
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		per[int(e.get_meta("lane"))] += 1
	assert(per == [6, 6], "koridor başına 6: %s" % str(per))
	assert(is_equal_approx(sp._spawn_timer, 30.0))
	sp._process_lane_waves(29.0)
	assert(sp._wave_queue.is_empty(), "30 sn dolmadan yeni dalga yok")
	sp._process_lane_waves(1.5)
	assert(sp._spawn_timer > 29.0)
	_end()


func test_ally_tower_falls_and_frees_the_path() -> void:
	_begin()
	var t: Node2D = _tower(0)
	assert(t.is_in_group("move_blockers"))
	t.take_siege_damage(AllyTower.MAX_HEALTH - 1.0)
	assert(not t.is_dead)
	t.take_siege_damage(10.0)
	assert(t.is_dead and not t.is_in_group("move_blockers"))
	_end()


func test_creature_strikes_tower_on_its_lane() -> void:
	_begin()
	var sp: Node = _spawner()
	var t: Node2D = _tower(0)
	var e: Node2D = sp._spawn_regular_at("slime1", t.global_position + Vector2(40, 0), 1, 1, false)
	assert(e.strike_structure(t, 25.0))
	for i in range(120):
		await get_tree().physics_frame
		if t.health < t.max_health:
			break
	assert(is_equal_approx(t.health, t.max_health - 25.0), "vuruş kuleye işler: %f" % t.health)
	_end()


func test_lane_zone_excludes_the_forest() -> void:
	_begin()
	var m: Node = LaneMarch.new()
	_add(m)
	m.set_process(false)
	var lanes: Array = MapProfiles.creature_lanes()
	for lane: Array in lanes:
		var path := PackedVector2Array()
		for p: Vector2 in lane:
			path.append(p)
		m.routes.append(path)
	assert(m.in_lane_zone(lanes[0][3]), "koridor")
	assert(m.in_lane_zone(Meta.BIZIM_KULELER[0]), "kule dibi")
	assert(not m.in_lane_zone(Vector2(2128, 1340)), "orta orman")
	var near := FakePlayer.new()
	_add(near)
	near.global_position = lanes[0][3]
	assert(LaneMarch.aggro_target(near.global_position + Vector2(100, 0), [near], LaneMarch.AGGRO) == near)
	assert(LaneMarch.aggro_target(near.global_position + Vector2(400, 0), [near], LaneMarch.AGGRO) == null)
	_end()


func test_champion_power_respawn_and_gold_grow_with_tier() -> void:
	assert(Champion.respawn_seconds(2) - Champion.respawn_seconds(1) == 10.0)
	assert(Champion.respawn_seconds(6) - Champion.respawn_seconds(5) == 10.0)
	for t in range(2, 30):
		for id: String in Champion.IDS:
			assert(Champion.max_health_for(id, t, 1, 2) > Champion.max_health_for(id, t - 1, 1, 2))
			assert(Champion.hit_damage(id, t) > Champion.hit_damage(id, t - 1))
		assert(Champion.gold_for(t) > Champion.gold_for(t - 1))


func test_champions_are_rivals_not_bosses() -> void:
	_begin()
	var w: Node = _war()
	var player: FakePlayer = _player(Meta.SPAWN)
	w.step(War.FIRST_SPAWN + 0.1)
	var alive: Array = get_tree().get_nodes_in_group(Champion.GROUP)
	assert(alive.size() == 3, "üç kardeş de sahada")
	var lanes := {}
	for c: Node in alive:
		assert(c.is_boss == false and not c.is_in_group("boss") and c.is_in_group("enemies"))
		assert(c.max_health > 0.0 and c.max_shield > 0.0)
		c.set_physics_process(false)
		lanes[c.lane] = int(lanes.get(c.lane, 0)) + 1
	assert(lanes.size() == 2, "iki koridora dağılır: %s" % str(lanes))
	var a: Node = w.champion(0)
	var b: Node = w.champion(1)
	var before: float = b.health
	a.take_damage_host(500.0)
	assert(a.health < a.max_health and b.health == before, "canlar bağımsız")
	a.take_damage_host(1e9)
	a.take_damage_host(1e9)
	assert(w.champion(0) == null and w.champion(1) != null, "biri ölünce diğerleri kalır")
	assert(is_equal_approx(float(w.slots[0]["left"]), Champion.respawn_seconds(1)))
	await get_tree().process_frame
	w.step(Champion.respawn_seconds(1) + 0.1)
	assert(w.champion(0) != null, "süre dolunca döner")
	assert(player != null)
	_end()


func test_champion_retreats_and_heals_at_base() -> void:
	_begin()
	var c: Node2D = _champion(Meta.YOLLAR[0][6])
	_player(Meta.YOLLAR[0][6] + Vector2(60, 0))
	c.think()
	assert(c.state == "fight" and c.engaged)
	c.health = c.max_health * 0.2
	c.think()
	assert(c.state == "retreat" and not c.engaged)
	assert(c._goal.distance_to(Champion.home_point()) < c.global_position.distance_to(Champion.home_point()), "eve doğru")
	var before: float = c.health
	c.global_position = Champion.home_point()
	c._recover(2.0)
	assert(c.health >= before + c.max_health * Champion.BASE_HEAL * 1.9, "üste hızlı iyileşir")
	c.health = c.max_health
	c.think()
	assert(c.state != "retreat")
	_end()


func test_champion_does_not_dive_an_untanked_tower() -> void:
	_begin()
	var sp: Node = _spawner()
	var t: Node2D = _tower(2)
	var c: Node2D = _champion(t.global_position + Vector2(330, 0))
	var p: FakePlayer = _player(t.global_position + Vector2(120, 0))
	assert(not c.may_attack(p), "kule altındaki sağlıklı oyuncuya dalmaz")
	p.health = 10.0
	assert(not c.may_attack(p), "tanksız kuleye canı az oyuncu için de girmez")
	p.health = 100.0
	for i in Champion.TANKS:
		sp._spawn_regular_at("slime1", t.global_position + Vector2(20.0 + 10.0 * i, 40), 1, 1, false)
	await get_tree().physics_frame
	assert(not c.may_attack(p), "kule tutulsa da canı çok oyuncuya dalmaz")
	p.health = 10.0
	assert(c.may_attack(p), "kule tutuluyor ve canı az: girer")
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not e.is_in_group("mission_copies"):
			e.free()
	await get_tree().physics_frame
	c.global_position = t.global_position + Vector2(100, 0)
	p.global_position = t.global_position + Vector2(2000, 0)
	c.think()
	assert(c._goal.distance_to(t.global_position) > AllyTower.RANGE, "menzilden çıkar")
	_end()


func test_enemy_tower_prefers_soldiers_until_player_attacks_champion() -> void:
	_begin()
	var t: Node2D = BaseTower.new()
	_add(t)
	t.global_position = Meta.KULELER[0]
	t.setup(BaseTower.MISSION_ID, 0, 1000.0, 0.0, true)
	t.set_physics_process(false)
	var p: FakePlayer = _player(t.global_position + Vector2(-80, 0))
	var soldier := FakePlayer.new()
	soldier.add_to_group("ally_soldiers")
	_add(soldier)
	soldier.global_position = t.global_position + Vector2(-200, 0)
	assert(t.pick_target() == soldier, "önce asker")
	var c: Node2D = _champion(t.global_position + Vector2(-100, 40))
	c.take_damage(10.0)
	assert(int(p.get_meta(BaseTower.AGGRESSOR_META, 0)) > Time.get_ticks_msec())
	assert(t.pick_target() == p, "kule altında şampiyona saldıran oyuncu")
	p.remove_meta(BaseTower.AGGRESSOR_META)
	p.global_position = t.global_position + Vector2(-BaseTower.RANGE - 10.0, 0)
	soldier.is_dead = true
	assert(t.pick_target() == null, "menzil kule dibinden ölçülür")
	_end()


func test_champions_start_weak_and_slow_then_grow() -> void:
	for id: String in Champion.IDS:
		var first: float = Champion.max_health_for(id, 1, 1, 2)
		assert(first * (1.0 + Champion.SHIELD_RATIO) < 700.0, "ilk kademede öldürülebilir: %f" % first)
		assert(Champion.move_speed(id, 1) < Champion.move_speed(id, 5))
		assert(is_equal_approx(Champion.move_speed(id, 30), float(Champion.STATS[id]["speed"])))


func test_house_is_sealed_until_all_four_towers_fall() -> void:
	_begin()
	var towers: Array = []
	for i in Meta.BIZIM_KULELER.size():
		towers.append(_tower(i))
	assert(towers.size() == 4)
	for i in 3:
		towers[i].take_siege_damage(AllyTower.MAX_HEALTH)
		assert(AllyTower.base_sealed(get_tree()), "bir kule ayaktayken üs kapalı")
	towers[3].take_siege_damage(AllyTower.MAX_HEALTH)
	assert(not AllyTower.base_sealed(get_tree()), "dördü de yıkıldı")
	_end()


func test_creature_from_a_cleared_lane_goes_for_the_other_towers() -> void:
	_begin()
	var other: Node2D = _tower(1)
	var path := PackedVector2Array()
	for p: Vector2 in MapProfiles.creature_lanes()[0]:
		path.append(p)
	var house_at: Vector2 = path[path.size() - 1]
	assert(LaneMarch.leftover_tower(path, house_at, [other], house_at) == other, "eve varan öbür koridorun kulesine gider")
	assert(LaneMarch.leftover_tower(path, path[0], [other], house_at) == null, "koridorunu yürürken sapmaz")
	assert(LaneMarch.leftover_tower(path, house_at, [_tower(0), other], house_at) == null, "kendi koridorunda kule varken sapmaz")
	_end()


func test_creature_past_a_living_tower_is_sent_back() -> void:
	_begin()
	var t: Node2D = _tower(0)
	var path := PackedVector2Array()
	for p: Vector2 in MapProfiles.creature_lanes()[0]:
		path.append(p)
	assert(LaneMarch.passed_tower(path, path[path.size() - 1], [t]) == t, "kuleyi geçen geri döner")
	assert(LaneMarch.passed_tower(path, path[0], [t]) == null, "kaleden gelen daha geçmedi")
	_end()


func test_rune_can_be_taken_by_either_side() -> void:
	var prog: float = 0.0
	for i in 110:
		prog = RunePads.contest_step(prog, false, true, 0.1)
	assert(prog <= -1.0, "şampiyon tek başına doldurur")
	assert(RunePads.contest_step(-0.5, true, true, 1.0) == -0.5, "çekişmede durur")
	assert(RunePads.contest_step(-0.5, true, false, 1.0) > -0.5, "oyuncu boşaltır")
	assert(RunePads.contest_step(0.5, true, false, 1.0) > 0.5)


func test_state_round_trip() -> void:
	_begin()
	var w: Node = _war()
	_tower(0)
	w.step(War.FIRST_SPAWN + 0.1)
	for c: Node in get_tree().get_nodes_in_group(Champion.GROUP):
		c.set_physics_process(false)
	w.champion(1).take_damage_host(300.0)
	get_tree().get_nodes_in_group(AllyTower.GROUP)[0].take_siege_damage(500.0)
	var d: Dictionary = w.state()
	var hp: float = w.champion(1).health
	w.champion(1).health = 1.0
	get_tree().get_nodes_in_group(AllyTower.GROUP)[0].health = 1.0
	w.apply_state(d)
	assert(is_equal_approx(w.champion(1).health, hp))
	assert(is_equal_approx(get_tree().get_nodes_in_group(AllyTower.GROUP)[0].health, AllyTower.MAX_HEALTH - 500.0))
	_end()
