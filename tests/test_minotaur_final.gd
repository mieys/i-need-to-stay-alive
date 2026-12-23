extends Node

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const MathScript: GDScript = preload("res://scripts/minotaur_math.gd")
const ChargeScript: GDScript = preload("res://scripts/minotaur_charge.gd")
const WarScript: GDScript = preload("res://scripts/koridor_savasi.gd")
const CastleWavesScript: GDScript = preload("res://scripts/castle_waves.gd")
const MapProfilesScript: GDScript = preload("res://scripts/map_profiles.gd")
const GibScript: GDScript = preload("res://scripts/creature_gib_fx.gd")


class StubEnemy extends Node2D:
	var ability_move_lock: float = 0.0
	var contact_damage: float = 100.0
	var vfx: Array = []

	func _has_line_of_sight(_t: Node2D) -> bool:
		return true

	func _update_facing(_d: Vector2) -> void:
		pass

	func on_ability_vfx(kind: String, data: Dictionary) -> void:
		vfx.append([kind, data])


func _final_charge() -> Array:
	var e := StubEnemy.new()
	e.set_meta("creature_id", CastleWavesScript.FINAL_BOSS_ID)
	add_child(e)
	var mc: RefCounted = ChargeScript.new()
	mc.setup(e)
	mc.process(0.016, null, 0.0)
	return [e, mc]


func test_final_id_keeps_minotaur_family() -> void:
	assert(Enemy.family_of_id(CastleWavesScript.FINAL_BOSS_ID) == "minotaur", "ailesi minotaur kalmalı (yetenek, ses, boss çubuğu adı)")
	assert(SpawnerScript.ID_FAMILY[CastleWavesScript.FINAL_BOSS_ID] == "minotaur")
	assert(SpawnerScript.SCENES.has(CastleWavesScript.FINAL_BOSS_ID))
	assert(GibScript.ALIAS[CastleWavesScript.FINAL_BOSS_ID] == "minotaur1", "parçalanma atlası minotaur1'inkini kullanır")


func test_final_stats_ignore_wave_scaling() -> void:
	var fixed: Dictionary = SpawnerScript.boss_fixed_stats(CastleWavesScript.FINAL_BOSS_ID, 5)
	assert(fixed == SpawnerScript.FIXED_BOSS_STATS[CastleWavesScript.FINAL_BOSS_ID], "dalga çarpanı karışmaz")
	assert(SpawnerScript.boss_slot_damage_mult(CastleWavesScript.FINAL_BOSS_ID, 99) == 1.0)
	var normal: Dictionary = SpawnerScript.FIXED_BOSS_STATS["minotaur1"]
	assert(float(fixed["health"]) > float(normal["health"]) * 100.0 and float(fixed["damage"]) > float(normal["damage"]) * 3.0)


func test_final_mode_choice() -> void:
	assert(MathScript.pick_mode_final(100.0, 0.9, 0.0) == MathScript.MODE_SLAM, "yakındaki + şans = ezme")
	assert(MathScript.pick_mode_final(100.0, 0.9, 0.9) == MathScript.MODE_HORN)
	assert(MathScript.pick_mode_final(500.0, 0.1, 0.0) == MathScript.MODE_STAMPEDE, "uzak: ezme yok, koşu")
	assert(MathScript.pick_mode_final(500.0, 0.9, 0.0) == MathScript.MODE_HORN)
	assert(MathScript.lane_width(MathScript.MODE_HORN, true) > MathScript.lane_width(MathScript.MODE_HORN, false))
	assert(MathScript.horn_speed(1.0, true) > MathScript.horn_speed(1.0, false))
	assert(MathScript.slam_hit(Vector2(MathScript.SLAM_RADIUS, 0.0), Vector2.ZERO))
	assert(not MathScript.slam_hit(Vector2(MathScript.SLAM_RADIUS + 60.0, 0.0), Vector2.ZERO))


func test_final_is_detected_and_attacks_faster() -> void:
	var made: Array = _final_charge()
	var mc: RefCounted = made[1]
	assert(mc._final and mc._cd <= MathScript.FINAL_FIRST_CD, "ilk hücum 1 sn'ye kadar gelir")
	for i in 20:
		assert(mc._cd_roll() <= MathScript.CD_MAX * MathScript.FINAL_CD_MULT + 0.001)
	made[0].free()
	var plain := StubEnemy.new()
	plain.set_meta("creature_id", "minotaur1")
	add_child(plain)
	var pc: RefCounted = ChargeScript.new()
	pc.setup(plain)
	pc.process(0.016, null, 0.0)
	assert(not pc._final)
	plain.free()


func test_final_horn_chains_three_charges() -> void:
	var made: Array = _final_charge()
	var mc: RefCounted = made[1]
	mc.mode = MathScript.MODE_HORN
	var seen: Array = []
	for i in 3:
		mc._end_charge(false)
		seen.append(mc._combo_next)
	assert(seen == [true, true, false], "boynuz, boynuz, boynuz: %s" % str(seen))
	mc.mode = MathScript.MODE_HORN
	mc._end_charge(false)
	mc._end_charge(true)
	assert(not mc._combo_next and mc._combo_left == 0, "duvara çarpınca zincir kesilir")
	made[0].free()


func test_final_slam_hits_nobody_alone_and_ends_in_recover() -> void:
	var made: Array = _final_charge()
	var mc: RefCounted = made[1]
	mc.mode = MathScript.MODE_SLAM
	mc.phase = ChargeScript.Phase.WINDUP
	mc._t = MathScript.SLAM_WINDUP
	mc.process(0.016, null, 0.0)
	assert(mc.phase == ChargeScript.Phase.RECOVER, "ezmeden sonra toparlanır")
	var kinds: Array = made[0].vfx.map(func(v: Array) -> String: return v[0])
	assert(kinds.count("minotaur_impact") >= 1, "şok dalgası efekti")
	made[0].free()


func test_goal_text_counts_down_then_asks_for_the_kill() -> void:
	assert(WarScript.final_goal_text(0.0, false) == "30:00", "orta üstte yalnız süre")
	assert(WarScript.final_goal_text(1799.5, false) == "0:01")
	assert(WarScript.final_goal_text(1800.0, false) == "", "süre bitti: yazı yok")
	assert(WarScript.final_goal_text(100.0, true) == "", "boss canlıyken yazı yok")
	assert(CastleWavesScript.FINAL_SECONDS == 1800.0)


func test_siege_starts_when_someone_leaves_the_house() -> void:
	var before: String = GameManager.selected_map
	MapProfilesScript.set(&"legacy_siege", false)
	GameManager.selected_map = MapProfilesScript.KALE_ID
	var intro: Node = (load("res://scripts/house_intro.gd") as GDScript).new()
	add_child(intro)
	intro.set_process(false)
	intro.begin()
	for i in 60:
		intro._process(1.0)
	var waiting: bool = GameManager.invasion_pending
	intro.note_player_left()
	var started: bool = not GameManager.invasion_pending and intro.phase == intro.Phase.DONE
	intro.free()
	GameManager.invasion_pending = false
	GameManager.selected_map = before
	assert(waiting, "evdeyken kuşatma ne kadar beklenirse beklensin başlamaz")
	assert(started, "evden çıkınca aynı anda başlar")


func test_castle_core_no_longer_wins_in_final_mode() -> void:
	var before: String = GameManager.selected_map
	MapProfilesScript.set(&"legacy_siege", false)
	GameManager.selected_map = MapProfilesScript.KALE_ID
	assert(MapProfilesScript.final_boss_mode(), "tek yol kale haritası")
	var spawner: Node = SpawnerScript.new()
	add_child(spawner)
	spawner.castle_destroyed()
	var phase: int = spawner.get_run_phase()
	spawner.free()
	GameManager.selected_map = before
	assert(phase != SpawnerScript.RunPhase.VICTORY, "çekirdek ölümü zafer sayılmaz")


func test_boss_bar_puts_the_final_minotaur_first() -> void:
	var bar: GDScript = load("res://scripts/boss_bar_top.gd")
	var items: Array = [{"id": 1, "dist": 50.0}, {"id": 2, "dist": 900.0, "priority": true}, {"id": 3, "dist": 10.0}]
	assert(int(bar.order_bosses(items, 1)[0]) == 2, "final boss uzak da olsa çubukta ilk")
	assert(int(bar.order_bosses(items.slice(0, 1) + items.slice(2), -1)[0]) == 3, "bayrak yoksa eski yakınlık sırası")
