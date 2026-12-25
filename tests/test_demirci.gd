extends Node

## DEMİRCİ / BRAM (roster id 17, 2026-12-15): pasif eksik can yenilemesi, Q Kızgın Örs (kışkırt + ham hasarı biriktir + 4x patla),
## E Buldozer (araba gibi koşu + yaratık yığını + çakma, madde 1358), R Tavlanmış Çelik (+%25 azami can, %5/sn yenileme) ve evrimleri.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const DM: GDScript = preload("res://scripts/demirci_math.gd")
const BuldozerPile := preload("res://scripts/buldozer_pile.gd")
const CA: GDScript = preload("res://scripts/char_anim.gd")
const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const DEMIRCI := 17
const HP := 600000.0

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = DEMIRCI
	GameManager.selected_character = int(Characters.DEFS[DEMIRCI]["skill"])
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(3000.0, 3000.0)
	player.damage_bonus = 100.0
	player.crit_chance_bonus = -10.0
	player.item_shield_max = 1000.0
	player.item_shield_hp = 1000.0
	player.level = 20
	player.facing = "right"
	return player


func _enemy(pos: Vector2) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.max_health = HP
	e.health = HP
	_spawned.append(e)
	return e


func _lost(e: Node2D) -> float:
	return HP - float(e.health)


func _phys(n: int) -> void:
	for _i in range(n):
		await get_tree().physics_frame


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_definition_and_clips() -> void:
	var def: Dictionary = Characters.DEFS[DEMIRCI]
	assert(int(def["skill"]) == DM.Q_SKILL_ID and int(def["skill2"]) == DM.E_SKILL_ID and int(def["skill3"]) == DM.R_SKILL_ID, "yetenek kimlikleri 57/58/59")
	for key: String in ["skill_icon", "skill2_icon", "skill3_icon", "passive_icon", "frames", "portrait"]:
		assert(ResourceLoader.exists(str(def[key])), "kaynak var: %s" % str(def[key]))
	var fr: SpriteFrames = load(str(def["frames"])) as SpriteFrames
	for d: String in ["down", "left", "right", "up"]:
		for pre: String in ["idle_", "walk_", "run_", "hurt_", "death_", "downed_", "eat_", "shrug_", "strike_", "chop_", "sit_", DM.ACTION_ROAR, DM.ACTION_POWER, DM.ACTION_SLAM]:
			assert(fr.has_animation(pre + d) and fr.get_frame_count(pre + d) > 0, "klip var: %s%s" % [pre, d])
	assert(fr.get_frame_count("walk_down") == 6 and fr.get_frame_count("roar_down") == 3 and fr.get_frame_count("power_down") == 4, "kare sayıları")
	for pre: String in [DM.ACTION_ROAR, DM.ACTION_POWER, DM.ACTION_SLAM]:
		assert(CA.is_action_anim(pre + "left"), "aksiyon klibi: %s" % pre)
	assert(SkillEvolutions.slot_list(DEMIRCI, "skill").size() == 5 and SkillEvolutions.slot_list(DEMIRCI, "skill2").size() == 5 and SkillEvolutions.slot_list(DEMIRCI, "skill3").size() == 3, "evrim sayıları")
	for tag: String in ["s:demirci_ors", "s:demirci_buldozer", "s:demirci_yikim", "s:demirci_tav", "s:demirci_pasif"]:
		assert(FileAccess.get_file_as_string("res://scripts/damage_stats.gd").contains('"%s"' % tag), "hasar istatistiği etiketi: %s" % tag)


func test_passive_heals_one_and_a_half_percent_of_missing() -> void:
	var player: Node = _make_player()
	player.max_health = 1000.0
	player.health = 400.0
	assert(is_equal_approx(DM.PASSIVE_MISSING_HEAL, 0.015), "eksik canın %1,5'i")
	var want: float = 600.0 * DM.PASSIVE_MISSING_HEAL * player.heal_power_mult()
	player._dmc_tick_passive(DM.PASSIVE_TICK)
	assert(is_equal_approx(player.health, 400.0 + want), "eksik canın %%1,5'i: %s (beklenen %s)" % [player.health, 400.0 + want])
	player.health = 1000.0
	player._dmc_tick_passive(DM.PASSIVE_TICK)
	assert(player.health == 1000.0, "dolu canda yenileme yok")
	_cleanup()


func test_q_taunts_stores_raw_damage_and_bursts() -> void:
	var player: Node = _make_player()
	player.max_health = 5000.0
	player.health = 5000.0
	player.apply_skill_evolution("demirci_q3", true)
	var near: Node2D = _enemy(player.global_position + Vector2(120.0, 0.0))
	var far: Node2D = _enemy(player.global_position + Vector2(DM.Q_BURST_RADIUS + 200.0, 0.0))
	await _phys(2)
	player._activate_skill()
	assert(player.skill_state == "active" and player._dmc_q_active, "Q açıldı")
	assert(near.get("_taunt_target") == player, "yakın yaratık kışkırtıldı")
	player.mana_shield_on = false
	var hp_before: float = player.health
	player.take_damage(200.0, null)
	var stored: float = player.demirci_q_stored()
	assert(stored > 0.0, "hasar birikti")
	assert(hp_before - player.health < stored - 0.01, "q3: alınan hasar azaldı ama biriken azaltma öncesi: alınan %s / biriken %s" % [hp_before - player.health, stored])
	player._toggle_opened_msec["skill"] = -1000000
	player._cancel_active_skill_early()
	assert(not player._dmc_q_active and player.skill_state == "cooldown", "patladı, beklemeye girdi")
	var mult: float = DM.q_burst_mult(player.level, false)
	assert(is_equal_approx(_lost(near), stored * mult), "seviyeye gore patlama: %s (beklenen %s)" % [_lost(near), stored * mult])
	assert(_lost(far) == 0.0, "alan dışı vurulmaz")
	assert(is_equal_approx(player.skill_timer, DM.Q_COOLDOWN * (1.0 - player.get_cooldown_reduction())), "16 sn bekleme")
	_cleanup()


func test_q_evolutions() -> void:
	var player: Node = _make_player()
	player.apply_skill_evolution("demirci_q4", true)
	assert(is_equal_approx(float(player._skill_timing_for(DM.Q_SKILL_ID)["cooldown"]), DM.EVO_Q4_COOLDOWN), "q4: 12 sn")
	assert(is_equal_approx(DM.q_burst_damage(100.0, 1, false), 50.0) and is_equal_approx(DM.q_burst_damage(100.0, 11, false), 190.0), "seviye basina +0,14")
	assert(is_equal_approx(DM.q_burst_damage(100.0, 60, false), 400.0), "tavan 4 kat")
	assert(is_equal_approx(DM.q_burst_damage(100.0, 60, true), 500.0) and is_equal_approx(DM.q_taunt_radius(true), DM.Q_TAUNT_RADIUS * 1.3), "q2 / q1")
	_cleanup()


func test_costs_are_paid_with_health_not_shield() -> void:
	var player: Node = _make_player()
	player.max_health = 1000.0
	player.health = 500.0
	var mana: float = player.item_shield_hp
	player._activate_skill()
	assert(player._dmc_q_active and is_equal_approx(player.health, 500.0 - 1000.0 * DM.Q_HEALTH_COST), "Q canın %%4'ü: %s" % player.health)
	player.health = 500.0
	player._activate_skill3()
	var added: float = 1000.0 * DM.R_MAX_HP_BONUS
	assert(player._dmc_r_active and is_equal_approx(player.health, 500.0 - 1000.0 * DM.R_HEALTH_COST + added), "R canın %%8'i: %s" % player.health)
	player._cancel_active_skill3_early()
	player.health = 500.0
	player._dmc_toggle_e()
	assert(player._dmc_e_active and is_equal_approx(player.health, 500.0 - 1000.0 * DM.E_HEALTH_COST), "E canın %%4'ü: %s" % player.health)
	assert(is_equal_approx(player.item_shield_hp, mana), "mana kalkanı hiç harcanmaz")
	_cleanup()


func test_low_health_blocks_casts() -> void:
	var player: Node = _make_player()
	player.max_health = 1000.0
	player.health = 5.0
	player._activate_skill()
	player._activate_skill3()
	player._dmc_toggle_e()
	assert(not player._dmc_q_active and not player._dmc_r_active and not player._dmc_e_active, "can yetmeyince açılmaz")
	assert(is_equal_approx(player.health, 5.0), "can harcanmadı: %s" % player.health)
	_cleanup()


func _drive(player: Node, input: Vector2, sec: float) -> void:
	var dt: float = 1.0 / 60.0
	for _i in int(sec * 60.0):
		if not player._dmc_e_active:
			return
		player._dmc_bull_drive(input, dt)
		player.global_position += player.velocity * dt
		var pile: Node2D = BuldozerPile.of(player)
		pile.angle = float(player._dmc_bull["a"])
		pile.vel = player.velocity
		pile._physics_process(dt)


func _pile_tick(player: Node, sec: float) -> void:
	for _i in int(sec * 60.0):
		BuldozerPile.of(player)._physics_process(1.0 / 60.0)


func _bull_player() -> Node:
	var player: Node = _make_player()
	player.set_physics_process(false)
	player.set_process(false)
	var pile: Node2D = BuldozerPile.of(player)
	pile.set_physics_process(false)
	return player


func test_steering_is_gradual_like_a_car() -> void:
	var st: Dictionary = {"a": 0.0, "w": 0.0, "v": Vector2(DM.BULL_SPEED, 0.0)}
	DM.bull_steer(st, Vector2.LEFT, 0, 1.0, 1.0 / 60.0)
	assert(absf(float(st["a"])) < 0.05 and (st["v"] as Vector2).x > DM.BULL_SPEED * 0.75, "tek karede dönmez: %s" % str(st))
	var t: float = 0.0
	while absf(angle_difference(float(st["a"]), PI)) > 0.1 and t < 3.0:
		DM.bull_steer(st, Vector2.LEFT, 0, 1.0, 1.0 / 60.0)
		t += 1.0 / 60.0
	assert(t > 0.7 and t < 1.6, "geri dönüş yaklaşık 1 sn: %s" % t)
	assert(DM.bull_turn_rate(16) < DM.bull_turn_rate(0) and DM.bull_speed(16) < DM.bull_speed(0), "yük ağırlaştıkça daha hantal")


func test_bulldozer_piles_up_flings_and_slams() -> void:
	var player: Node = _bull_player()
	var es: Array[Node2D] = []
	for i in 6:
		es.append(_enemy(player.global_position + Vector2(70.0 + float(i % 3) * 18.0, -12.0 + float(i / 3) * 24.0)))
	await _phys(2)
	player._dmc_toggle_e()
	assert(player._dmc_e_active and player.skill2_state == "active" and is_equal_approx(player.skill2_timer, DM.E_DURATION), "koşu 3,5 sn")
	_drive(player, Vector2.RIGHT, 0.9)
	var pile: Node2D = BuldozerPile.of(player)
	assert(pile.count() >= 4, "yaratıklar önde yığıldı: %d" % pile.count())
	for e: Node2D in es:
		if pile.is_carrying(e):
			assert(e.global_position.x > player.global_position.x and e.is_stunned, "taşınan yaratık önde ve tutuk")
	assert(_lost(es[0]) > 0.0, "ilk temas hasarı")
	var before: int = pile.count()
	_drive(player, Vector2.DOWN, 0.35)
	assert(pile.count() < before, "sert dönüşte yığından savrulan var: %d -> %d" % [before, pile.count()])
	_pile_tick(player, 0.1)
	var carried: Node2D = null
	for e: Node2D in es:
		if pile.is_carrying(e):
			carried = e
	assert(carried != null, "dönüşte hepsi gitmedi")
	var lost: float = _lost(carried)
	var w: float = float(pile.weight())
	player._dmc_toggle_e()
	assert(not player._dmc_e_active and player.skill2_state == "cooldown" and int(player.get_demirci_net_state()[1]) == 2, "tekrar basınca çakar")
	assert(is_equal_approx(_lost(carried), lost), "çakma vuruş karesini bekler")
	_pile_tick(player, DM.BULL_SLAM_DELAY + 0.05)
	var want: float = DM.bull_damage(&"slam", player.damage_bonus, player.max_health, player.item_shield_max, w, false, false)
	assert(is_equal_approx(_lost(carried) - lost, want), "çakma hasarı: %s (beklenen %s)" % [_lost(carried) - lost, want])
	assert(pile.count() == 0, "yığın dağıldı")
	_pile_tick(player, 1.5)
	assert(pile.airborne() == 0 and carried.is_stunned, "havadakiler indi, sersem")
	assert(carried.frame_sprite.rotation == 0.0, "çizim eski duruşunda")
	_cleanup()


func test_bulldozer_wall_slam_and_final_evolution() -> void:
	var player: Node = _bull_player()
	player.max_health = 1000.0
	player.health = 500.0
	var e: Node2D = _enemy(player.global_position + Vector2(45.0, 0.0))
	await _phys(2)
	player._dmc_toggle_e()
	_drive(player, Vector2.RIGHT, 0.5)
	assert(BuldozerPile.of(player).is_carrying(e), "yığında")
	player._dmc_bull_moved(player.global_position, 1.0 / 60.0)
	assert(not player._dmc_e_active and player._dmc_bull_phase == 3, "duvara kafadan çarpınca biter ve çakar")
	assert(DM.bull_damage(&"slam", 100.0, 1000.0, 0.0, 0.0, true, false) == 1.5 * DM.bull_damage(&"slam", 100.0, 1000.0, 0.0, 0.0, false, false), "duvar 1,5 kat")
	player.apply_skill_evolution("demirci_ef", true)
	var h: float = player.health
	_pile_tick(player, DM.BULL_SLAM_DELAY + 0.05)
	assert(player.health > h, "Yıkım Topu: taşınan yaratık başına can")
	_cleanup()


func test_bulldozer_capacity_and_evolutions() -> void:
	var player: Node = _bull_player()
	for i in 34:
		_enemy(player.global_position + Vector2(40.0 + float(i / 5) * 14.0, -24.0 + float(i % 5) * 12.0))
	await _phys(2)
	player._dmc_toggle_e()
	_drive(player, Vector2.RIGHT, 0.5)
	var pile: Node2D = BuldozerPile.of(player)
	assert(pile.weight() <= DM.BULL_CAPACITY and pile.weight() >= DM.BULL_CAPACITY - 4, "kapasite: %d" % pile.weight())
	player._dmc_end_e()
	assert(pile.count() == 0 and player._dmc_bull_phase == 0, "iptal: yığın çakmadan bırakılır")
	for id: String in ["demirci_e1", "demirci_e2", "demirci_e3", "demirci_e4"]:
		player.apply_skill_evolution(id, true)
	assert(DM.bull_capacity(player.has_evo("demirci_e1")) == 26, "e1: 26")
	var t: Dictionary = player._skill2_timing_for(DM.E_SKILL_ID)
	assert(is_equal_approx(float(t["duration"]), 5.0) and is_equal_approx(float(t["cooldown"]), 5.5), "e2 / e4: %s" % str(t))
	assert(is_equal_approx(DM.bull_damage(&"fling", 100.0, 1000.0, 0.0, 0.0, false, true), 2.0 * DM.bull_damage(&"fling", 100.0, 1000.0, 0.0, 0.0, false, false)), "e3: 2 kat")
	_cleanup()


func test_bulldozer_crowd_keeps_airborne_count_bounded() -> void:
	var player: Node = _bull_player()
	var pile: Node2D = BuldozerPile.of(player)
	var es: Array[Node2D] = []
	for i in BuldozerPile.AIR_MAX + 8:
		es.append(_enemy(player.global_position + Vector2(40.0 + float(i / 5) * 14.0, -24.0 + float(i % 5) * 12.0)))
	await _phys(2)
	for e: Node2D in es:
		pile._launch(e, Vector2.ZERO, 100.0, 1.0, 0)
	assert(pile.airborne() == BuldozerPile.AIR_MAX, "havadaki sayısı sınırlı: %d" % pile.airborne())
	assert(es[es.size() - 1].is_stunned, "sınırı aşan uçmaz ama sersemler")
	_pile_tick(player, 1.5)
	assert(pile.airborne() == 0 and es[0].is_stunned, "havadakiler indi")
	pile._launch(es[0], Vector2.ZERO, 100.0, 1.0, 0)
	assert(pile.airborne() == 1, "inen yeniden fırlatılabilir")
	_cleanup()


func test_bulldozer_turns_into_a_wall_slam_on_bosses_and_time_up_slams() -> void:
	var player: Node = _bull_player()
	var boss: Node2D = _enemy(player.global_position + Vector2(60.0, 0.0))
	boss.is_boss = true
	await _phys(2)
	player._dmc_toggle_e()
	var at: Vector2 = boss.global_position
	_drive(player, Vector2.RIGHT, 1.0)
	assert(not player._dmc_e_active and player._dmc_bull_phase == 3 and boss.global_position.distance_to(at) < 4.0, "boss taşınmaz, duvar gibi durdurur")
	player.skill2_state = "ready"
	player._dmc_toggle_e()
	player._process_skill2(DM.E_DURATION + 0.01)
	assert(not player._dmc_e_active and player.skill2_state == "cooldown" and player._dmc_bull_phase == 2, "süre dolunca çakar")
	assert(is_equal_approx(player.skill2_timer, DM.E_COOLDOWN), "8 sn bekleme: %s" % player.skill2_timer)
	_cleanup()


func test_bulldozer_soil_effect() -> void:
	var map_before: String = GameManager.selected_map
	for pair: Array in [["dort_kose", &"toprak"], ["col_ada", &"kum"], ["bataklik_ada", &"camur"], ["kis_ada", &"kar"]]:
		GameManager.selected_map = pair[0]
		assert(BuldozerPile.soil_of_map() == pair[1], "zemin: %s -> %s" % [pair[0], BuldozerPile.soil_of_map()])
	GameManager.selected_map = map_before
	for soil: StringName in BuldozerPile.SOILS:
		assert(BuldozerPile._lump(soil, 0).get_width() > 0, "kesek dokusu: %s" % soil)
		assert(ResourceLoader.exists("res://assets/fx/enchant/%s_frames.tres" % BuldozerPile.SOILS[soil]["boom"]), "patlama sayfası: %s" % soil)
	var player: Node = _bull_player()
	await _phys(2)
	player._dmc_toggle_e()
	var pile: Node2D = BuldozerPile.of(player)
	for _i in 40:
		_drive(player, Vector2.RIGHT, 0.02)
		pile._process(1.0 / 60.0)
	assert(pile._trail.size() >= 5 and is_equal_approx(pile._fade, 1.0), "iz + toprak yığını: %d" % pile._trail.size())
	player._dmc_toggle_e()
	_pile_tick(player, DM.BULL_SLAM_DELAY + 0.05)
	assert(pile._flung.size() == BuldozerPile.LUMP_COUNT, "çakmada kesekler saçılır")
	for _i in 150:
		pile._process(1.0 / 60.0)
	assert(pile._flung.is_empty() and pile._trail.is_empty() and pile._fade == 0.0, "efekt temizlenir")
	_cleanup()


func test_r_max_health_regen_and_cc_immunity() -> void:
	var player: Node = _make_player()
	player.max_health = 1000.0
	player.health = 500.0
	player.apply_skill_evolution("demirci_r2", true)
	player.apply_skill_evolution("demirci_rf", true)
	player._dmc_toggle_e()
	player._activate_skill3()
	assert(player.skill3_state == "active" and player._dmc_r_active, "R açıldı")
	assert(is_equal_approx(player.max_health, 1250.0), "azami can %%25: %s" % player.max_health)
	assert(player.health > 750.0, "rf: anında can + eklenen azami can: %s" % player.health)
	player.apply_stun(2.0)
	assert(not player.is_stunned, "r2: sersemletme işlemez")
	player.apply_move_slow(0.5, 2.0)
	assert(is_equal_approx(player._move_slow_mult(), 1.0), "r2: yavaşlatma işlemez")
	assert(is_equal_approx(player._dmc_move_mult(), 1.0 + DM.EVO_R2_MOVE_BONUS), "r2: +%%20 hız")
	var h: float = player.health
	player._dmc_tick_r(DM.R_TICK)
	assert(player.health > h, "her saniye yenileme")
	player._cancel_active_skill3_early()
	assert(not player._dmc_r_active and is_equal_approx(player.max_health, 1000.0) and player.health <= 1000.0, "bitince azami can geri: %s" % player.max_health)
	assert(is_equal_approx(player.skill3_timer, DM.R_COOLDOWN * (1.0 - player.get_cooldown_reduction()) * player.get_pet_ult_cd_mult()), "110 sn bekleme")
	_cleanup()


func test_remote_puppet_gets_fx_state() -> void:
	var rp: Node = RemotePlayerScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.set_physics_process(false)
	rp.setup(77, DEMIRCI, "bram")
	rp._apply_demirci_net_state([0, 1, 1, 0.0])
	var st: Array = rp.demirci_fx_state()
	assert(not bool(st[0]) and bool(st[1]) and bool(st[2]) and is_equal_approx(float(st[3]), 0.0), "kukla durumu ağdan: %s" % str(st))
	var e: Node2D = _enemy(rp.global_position + Vector2(40.0, 0.0))
	await _phys(2)
	var pile: Node2D = BuldozerPile.of(rp)
	pile.set_physics_process(false)
	rp._apply_demirci_net_state([0, 0, 1, 0.0, 0.0])
	rp._apply_demirci_net_state([0, 1, 1, 0.0, 0.0])
	assert(pile.running, "kuklada da yığın koşuyor")
	for i in 20:
		rp.global_position += Vector2(3.0, 0.0)
		rp._dmc_bull_tick(1.0 / 60.0)
		pile._physics_process(1.0 / 60.0)
	assert(pile.is_carrying(e) and e.global_position.x > rp.global_position.x, "kukla yaratığı taşır")
	assert(_lost(e) == 0.0, "hasarı yalnız sahibi verir")
	rp._apply_demirci_net_state([0, 2, 1, 0.0, 0.0])
	for i in 60:
		pile._physics_process(1.0 / 60.0)
	assert(not pile.running and pile.count() == 0 and _lost(e) == 0.0, "kuklada çakma biter, hasar yok")
	assert(rp.get_node_or_null("DemirciFxGround") != null and rp.get_node_or_null("DemirciFxOver") != null, "kuklada efekt sürücüsü")
	_cleanup()


func test_local_fx_driver_attached() -> void:
	var player: Node = _make_player()
	player._process_demirci(0.016)
	assert(player.get_node_or_null("DemirciFxGround") != null, "yerel efekt sürücüsü")
	player._dmc_toggle_e()
	assert(bool(player.demirci_fx_state()[1]) and int(player.get_demirci_net_state()[1]) == 1, "E durumu ağ paketinde")
	var ground: Node = player.get_node("DemirciFxGround")
	assert(player.get_node_or_null("DemirciFxEmber") == null, "eski ateş aurası Bram'da yok")
	player._dmc_end_e()
	ground._process(0.1)
	player._dmc_r_active = true
	ground._process(0.1)
	var glow: AnimatedSprite2D = player.anim.get_node_or_null("DemirciFxGlow")
	assert(glow != null and glow.visible and glow.modulate.g > glow.modulate.r, "R: yeşil parıltı kopyası")
	player._dmc_r_active = false
	for i in 30:
		ground._process(0.05)
	assert(not glow.visible, "R bitince parıltı söner")
	var burst: Node2D = (load("res://scenes/fx_demirci_burst.tscn") as PackedScene).instantiate()
	burst.call("setup", DM.Q_BURST_RADIUS)
	add_child(burst)
	burst._process(0.5)
	assert(is_instance_valid(burst) and not burst.is_queued_for_deletion(), "piksel patlama sürüyor")
	burst._process(0.5)
	assert(burst.is_queued_for_deletion(), "piksel patlama kendini siler")
	_cleanup()


func _abs_z(n: Node) -> int:
	var z: int = 0
	var cur: Node = n
	while cur is CanvasItem:
		z += (cur as CanvasItem).z_index
		cur = cur.get_parent()
	return z


func test_body_glow_layers_stay_above_map_floor() -> void:
	var player: Node2D = _make_player()
	player._process_demirci(0.016)
	for nm: String in ["DemirciFxGround", "DemirciFxGroundAdd"]:
		var g: Node2D = player.get_node(nm) as Node2D
		assert(_abs_z(g) == _abs_z(player) and g.show_behind_parent, "gövde arkası katman zeminin altına düşmez: %s" % nm)
	_cleanup()
