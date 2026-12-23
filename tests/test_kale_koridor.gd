extends Node


const MapProfiles: GDScript = preload("res://scripts/map_profiles.gd")
const Meta: GDScript = preload("res://scripts/kale_vadisi_meta.gd")
const Spawner: GDScript = preload("res://scripts/enemy_spawner.gd")
const Soldier: GDScript = preload("res://scripts/kale_asker.gd")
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


func _begin(legacy: bool = true) -> void:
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
	t.global_position = Meta.BIZIM_KULELER[i % Meta.BIZIM_KULELER.size()]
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
	t.take_siege_damage(AllyTower.MAX_HEALTH + AllyTower.LEVEL_SHIELD[0] - 1.0)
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
		if t.shield < t.max_shield():
			break
	assert(is_equal_approx(t.shield, t.max_shield() - 17.5) and is_equal_approx(t.health, t.max_health - 7.5), "kalkan %%70 soğurur: %f" % t.shield)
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
	assert(not m.in_lane_zone(Meta.ORMAN_BOSS_ALANLARI[0]), "in koridor değil")
	var near := FakePlayer.new()
	_add(near)
	near.global_position = lanes[0][3]
	assert(LaneMarch.aggro_target(near.global_position + Vector2(100, 0), [near], LaneMarch.AGGRO) == near)
	assert(LaneMarch.aggro_target(near.global_position + Vector2(400, 0), [near], LaneMarch.AGGRO) == null)
	var wall: Node2D = _tower(0)
	var foe_at: Vector2 = wall.global_position + Vector2(-80, 0)
	near.global_position = wall.global_position + Vector2(60, 0)
	assert(LaneMarch.aggro_target(foe_at, [near], LaneMarch.AGGRO, [wall]) == null, "kulenin arkasındaki oyuncu çekmez")
	assert(LaneMarch.aggro_target(foe_at, [near], LaneMarch.AGGRO) == near)
	near.global_position = wall.global_position + Vector2(-20, 0)
	assert(LaneMarch.aggro_target(foe_at, [near], LaneMarch.AGGRO, [wall]) == near, "kulenin önündeki oyuncu çeker")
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
	var c: Node2D = _champion(Meta.YOLLAR[0][3])
	_player(Meta.YOLLAR[0][3] + Vector2(60, 0))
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


func test_champions_start_weak_and_slow_then_grow() -> void:
	for id: String in Champion.IDS:
		var first: float = Champion.max_health_for(id, 1, 1, 2)
		assert(first * (1.0 + Champion.SHIELD_RATIO) < 700.0, "ilk kademede öldürülebilir: %f" % first)
		assert(Champion.move_speed(id, 1) < Champion.move_speed(id, 5))
		assert(is_equal_approx(Champion.move_speed(id, 30), float(Champion.STATS[id]["speed"])))


func test_house_is_sealed_until_all_four_towers_fall() -> void:
	_begin()
	var towers: Array = []
	for i in 4:
		towers.append(_tower(i))
	for i in 3:
		towers[i].take_siege_damage(AllyTower.MAX_HEALTH + AllyTower.LEVEL_SHIELD[0])
		assert(AllyTower.base_sealed(get_tree()), "bir kule ayaktayken üs kapalı")
	towers[3].take_siege_damage(AllyTower.MAX_HEALTH + AllyTower.LEVEL_SHIELD[0])
	assert(not AllyTower.base_sealed(get_tree()), "dördü de yıkıldı")
	_end()


func test_creature_from_a_cleared_lane_goes_for_the_other_towers() -> void:
	_begin()
	var other: Node2D = _tower(1)
	other.global_position = Vector2(1500, 1750)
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
	get_tree().get_nodes_in_group(AllyTower.GROUP)[0].take_siege_damage(AllyTower.LEVEL_SHIELD[0] + 500.0)
	get_tree().get_nodes_in_group(AllyTower.GROUP)[0].set_shield_value(250.0)
	var d: Dictionary = w.state()
	var hp: float = w.champion(1).health
	w.champion(1).health = 1.0
	get_tree().get_nodes_in_group(AllyTower.GROUP)[0].health = 1.0
	get_tree().get_nodes_in_group(AllyTower.GROUP)[0].shield = 0.0
	w.apply_state(d)
	assert(is_equal_approx(w.champion(1).health, hp))
	assert(is_equal_approx(get_tree().get_nodes_in_group(AllyTower.GROUP)[0].health, AllyTower.MAX_HEALTH - 500.0))
	assert(is_equal_approx(get_tree().get_nodes_in_group(AllyTower.GROUP)[0].shield, 250.0))
	_end()


func _foes() -> Array:
	var list: Array = BaseTower.spawn_for_map(get_tree(), true)
	for t: Node in list:
		_made.append(t)
		t.set_physics_process(false)
		t.refresh_lock()
	return list


func test_enemy_tower_shield_and_bar() -> void:
	_begin(false)
	for c: Node in get_tree().get_nodes_in_group("castle_core") + get_tree().get_nodes_in_group("base_towers"):
		c.free()
	var foes: Array = _foes()
	var t: Node = foes[0]
	t.hit_cap_share = 0.0
	assert(is_equal_approx(t.max_shield, t.max_health * 0.25) and t.shield == t.max_shield and t._overhead_bar is Control, "kalkan dolu, ev barı")
	assert(not foes[1]._overhead_bar.visible, "kilitli kulenin barı gizli")
	var hit: float = (t.max_shield - 100.0) / BaseTower.SHIELD_SHARE
	t.take_damage_host(hit)
	var mid: float = t.max_health - (hit - (t.max_shield - 100.0))
	assert(is_equal_approx(t.shield, 100.0) and is_equal_approx(t.health, mid), "kalkan %70 soğurur, %30 cana")
	var w: Node = _war()
	var d: Dictionary = w.state()
	t.take_damage_host(300.0)
	assert(t.shield == 0.0 and is_equal_approx(t.health, mid - 200.0), "artan cana geçer")
	t._regen_shield(BaseTower.SHIELD_WAIT - 0.1)
	assert(t.shield == 0.0)
	t._regen_shield(1.0)
	assert(is_equal_approx(t.shield, t.max_shield * 0.02), "8 sn sonra dolar")
	w.apply_state(d)
	assert(is_equal_approx(t.shield, 100.0) and is_equal_approx(t.health, mid), "kalkan durumla taşınır")
	_end()


func test_single_road_towers_fall_in_order() -> void:
	_begin(false)
	for c: Node in get_tree().get_nodes_in_group("castle_core") + get_tree().get_nodes_in_group("base_towers"):
		c.free()
	assert(MapProfiles.call("single_road"))
	var core: Node = _add_core()
	var foes: Array = _foes()
	core.refresh_lock()
	assert(foes.size() == 3 and not foes[0].locked and foes[1].locked and foes[2].locked and core.locked, "yalnız 1. kule açık")
	foes[1].take_damage(5000.0)
	foes[1].take_damage_host(5000.0)
	core.take_damage_host(5000.0)
	assert(foes[1].health == foes[1].max_health and core.health == core.max_health, "sıra gelmeden hasar almaz")
	assert(not foes[1].is_in_group("enemies") and foes[0].is_in_group("enemies"), "kilitli kule hedef seçilmez")
	for i in 3:
		assert(foes[i].max_health > (foes[i - 1].max_health if i > 0 else 0.0), "sonraki kule daha sağlam")
	var w: Node = _war()
	assert(w.slots.is_empty(), "kardeşler yok")
	_spawner().set_process(false)
	w.step(0.1)
	assert(w.calm == 0.0)
	var ally: Node2D = _tower(0)
	ally.take_siege_damage(1.0e6)
	for f: Node in foes + [core]:
		f.hit_cap_share = 0.0
	foes[0].take_damage_host(1.0e9)
	w.step(0.1)
	assert(w.calm > War.CALM_SECONDS - 0.2, "kule düşünce mola")
	assert(not ally.is_dead and ally.health == ally.max_health, "bizim kuleler onarılır")
	foes[1].refresh_lock()
	core.refresh_lock()
	assert(not foes[1].locked and foes[1].is_in_group("enemies") and foes[2].locked and core.locked, "sıra 2. kulede")
	var d: Dictionary = w.state()
	assert((d["foes"] as Array).size() == 2 and float(d["calm"]) > 20.0)
	foes[1].take_damage_host(1.0e9)
	foes[2].refresh_lock()
	foes[2].take_damage_host(1.0e9)
	core.refresh_lock()
	assert(not core.locked, "kuleler bitince kale açılır")
	assert(AllyTower.base_sealed(get_tree()), "kulemiz ayaktayken ev kapalı")
	ally.take_siege_damage(1.0e6)
	assert(not AllyTower.base_sealed(get_tree()), "kulelerimiz düşünce ev açılır")
	_end()


func test_structures_cannot_be_burst_down() -> void:
	_begin(false)
	for c: Node in get_tree().get_nodes_in_group("castle_core") + get_tree().get_nodes_in_group("base_towers"):
		c.free()
	var foes: Array = _foes()
	var t: Node = foes[0]
	var total: float = t.max_health + t.max_shield
	var cap: float = total * t.STRUCTURE_HIT_SHARE
	t.take_damage_host(1.0e9)
	t.take_damage_host(1.0e9)
	assert(is_equal_approx(t.health + t.shield, total - cap), "tek seferde en çok %%1.5: %f" % (total - t.health - t.shield))
	for i in 10:
		t._refill_hit_room(0.1)
		t.take_damage_host(1.0e9)
	assert(is_equal_approx(t.health + t.shield, total - cap * 2.0), "saniyede en çok %1.5")
	assert(1.0 / t.STRUCTURE_HIT_SHARE > 60.0, "her yapı en az bir dakika dayanır")
	_end()


func _add_core() -> Node:
	return _keep((load("res://scripts/castle_core.gd") as GDScript).spawn_for_map(get_tree(), true))


func _keep(n: Node) -> Node:
	_made.append(n)
	return n


func test_calm_stops_waves_and_state_drops_fallen_towers() -> void:
	_begin(false)
	for c: Node in get_tree().get_nodes_in_group("base_towers"):
		c.free()
	var sp: Node = _spawner()
	_player(Meta.SPAWN)
	var foes: Array = _foes()
	var w: Node = _war()
	w.calm = 10.0
	sp._process_lane_waves(40.0)
	assert(sp._wave_queue.is_empty(), "molada dalga yok")
	w.calm = 0.0
	sp._process_lane_waves(0.0)
	assert(sp._wave_queue.size() == 2 * Waves.road_wave_count(1), "mola bitince dalga hemen gelir")
	assert(Waves.ROAD_WAVE_SECONDS == 20.0 and is_equal_approx(sp._spawn_timer, Waves.ROAD_WAVE_SECONDS), "tek yolda 20 sn'de bir dalga")
	assert(2 * Waves.road_wave_count(1) == 36 and 2 * Waves.road_wave_count(1, 5) == 120)
	assert(Waves.road_wave_count(1, 4) == 49, "her ek oyuncu +%58 yaratık")
	var d: Dictionary = w.state()
	d["foes"] = [[1, 0.5, 1.0], [2, 1.0, 1.0]]
	w.apply_state(d)
	assert(foes[0].is_dead and is_equal_approx(foes[1].health, foes[1].max_health * 0.5), "devralan host kaldığı yerden sürer")
	_end()


func test_waves_spawn_together_the_same_distance_from_the_meeting_point() -> void:
	_begin(false)
	var Ordu: GDScript = load("res://scripts/kale_ordu.gd")
	var army: Node = _add(Ordu.new())
	army.set_physics_process(false)
	army.lanes = Ordu.march_routes(MapProfiles.creature_lanes())
	var route: PackedVector2Array = army.lanes[0]
	var meet: Vector2 = Ordu.meet_point(route)
	assert(is_equal_approx(meet.x, (Meta.BIZIM_KULELER[1].x + Meta.KULELER[0].x) * 0.5), "iki ön kulenin ortası")
	var length: float = 0.0
	for k in range(1, route.size()):
		length += route[k - 1].distance_to(route[k])
	var ours: float = LaneMarch.progress(route, meet)
	var base: Rect2 = MapProfiles.creature_base_rect()
	var theirs: float = Vector2(base.position.x, base.get_center().y).distance_to(route[route.size() - 1]) + length - ours
	assert(absf(ours - theirs) < 2.0, "iki taraf eşit yol yürür: %f %f" % [ours, theirs])
	var core := Node.new()
	core.add_to_group("castle_core")
	_add(core)
	var sp: Node = _spawner()
	assert(sp._queue_lane_wave() and not sp._wave_queue.is_empty())
	assert(army.units.size() == 3, "asker mangası yaratık dalgasıyla aynı anda doğar")
	for u: Node2D in army.units.values():
		assert(u.global_position.distance_to(route[0]) < 40.0, "yol başında doğar")
	sp._queue_lane_wave()
	assert(army.units.size() == 6, "her dalgada yeni manga")
	var march: Node = _add(LaneMarch.new())
	march.set_process(false)
	var Saldiri: GDScript = load("res://scripts/kale_saldiri.gd")
	for id: String in ["iskelet1", "zombie1"]:
		var e: Node2D = sp._spawn_regular_at(id, meet + Vector2(400, 0), 1, 1, false)
		e.set_meta("lane", 0)
		assert(is_equal_approx(march.march_mult(e) * e.speed, Saldiri.march_speed(e)), "%s ailesinin hızında yürür" % id)
		assert(absf(Saldiri.march_speed(e) - Soldier.SPEED) <= 12.0, "%s askerlerle ortada buluşacak hızda" % id)
	_end()


func test_soldiers_walk_the_middle_and_never_stall() -> void:
	_begin(false)
	var Ordu: GDScript = load("res://scripts/kale_ordu.gd")
	var army: Node = _add(Ordu.new())
	army.set_physics_process(false)
	army.lanes = Ordu.march_routes(MapProfiles.creature_lanes())
	assert(army.lanes.size() == 2 and army.lanes[0] == army.lanes[1], "iki manga da orta hattan yürür")
	var towers: Array = [_tower(0), _tower(1)]
	army.hire_squad()
	var units: Array = army.units.values()
	for u: Node2D in units:
		u.global_position = Vector2(1250.0 + 12.0 * float(u.soldier_id), 1150.0)
	for i in 8:
		for u: Node2D in units:
			u.tick(0.1)
	var idle: int = 0
	var closest: float = INF
	var off_middle: float = 0.0
	for i in 220:
		for u: Node2D in units:
			u.tick(0.1)
			var at: Vector2 = u.global_position
			if at.x < 2150.0 and u.state != Soldier.State.WALK:
				idle += 1
			for t: Node2D in towers:
				closest = minf(closest, at.distance_to(t.global_position))
			if at.x > 1960.0 and at.x < 2150.0:
				off_middle = maxf(off_middle, absf(at.y - 1162.0))
	assert(units.all(func(u: Node2D) -> bool: return u.global_position.x > 2150.0), "oyuncu yokken de kuleye ilerler")
	assert(idle == 0, "yolda duraksamaz: %d" % idle)
	assert(closest >= 34.0, "kulenin içine girmez: %.1f" % closest)
	assert(off_middle <= 26.0, "yolun ortasından yürür: %.1f" % off_middle)
	_end()


func test_ally_tower_archers_take_turns_and_hit_one_creature() -> void:
	_begin(false)
	var sp: Node = _spawner()
	var t: Node2D = _tower(0)
	assert(t._archers.size() == 2, "kulede iki okçu")
	var e: Node2D = sp._spawn_regular_at("slime1", t.global_position + Vector2(80, 20), 1, 1, false)
	var other: Node2D = sp._spawn_regular_at("slime1", t.global_position + Vector2(92, 24), 1, 1, false)
	e.set_physics_process(false)
	other.set_physics_process(false)
	var hp: float = e.health
	var other_hp: float = other.health
	assert(t.pick_foe() == e)
	t.play_shot(e.global_position, e)
	assert(t._shots.is_empty() and t._turn == 1, "önce yay gerilir, sıra öbür okçuya geçer")
	assert(t._archers[0].flip_h and t._archers[0].row == 0, "sağdaki yaratığa döner")
	for i in 60:
		t._release(0.05)
		t._land_shots(0.05)
	var Saldiri: GDScript = load("res://scripts/kale_saldiri.gd")
	assert(is_equal_approx(hp - e.health, minf(Saldiri.LEVEL_SHOT[0], e.max_health * AllyTower.SHOT_SHARE)), "ok vurur: %f" % (hp - e.health))
	assert(other.health == other_hp, "yanındaki etkilenmez")
	t.play_shot(t.global_position + Vector2(10, 200), e)
	assert(t._archers[1].row == 1, "aşağı nişan")
	t.take_siege_damage(1.0e6)
	assert(t._draws.is_empty() and not t._archers[0].visible, "kule yıkılınca okçular gider")
	_end()
