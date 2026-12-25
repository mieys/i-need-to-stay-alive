extends Node

const S := preload("res://scripts/spiritual_skills.gd")
const EnemyTime := preload("res://scripts/enemy_time.gd")
const BridgeScript: GDScript = preload("res://scripts/enemy_world/enemy_world_bridge.gd")
const ProjectileScene := preload("res://scenes/enemy_projectile.tscn")
const DT := 1.0 / 60.0

var _spawned: Array[Node] = []


func _cleanup() -> void:
	EnemyTime.stop()
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _enemy(id: String, at: Vector2) -> Node2D:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % id) as PackedScene).instantiate()
	e.set_meta("creature_id", id)
	add_child(e)
	e.global_position = at
	_spawned.append(e)
	return e


func _clock() -> Node:
	return EnemyTime._node(get_tree())


func test_numbers() -> void:
	assert(S.ZAMAN_DURATION == 8.0 and is_equal_approx(S.ZAMAN_SLOW, 0.80) and S.ZAMAN_COOLDOWN == 90.0 and S.ZAMAN_SKILL_RATE == 2.0, "8 sn, %80, 90 sn, 2 kat")
	assert(S.is_active_skill(S.ZAMAN) and S.base_cooldown(S.ZAMAN) == 90.0 and ResourceLoader.exists(S.get_def(S.ZAMAN)["icon"]), "tanım")


func test_scale_lasts_exactly_the_duration_and_refreshes_without_stacking() -> void:
	EnemyTime.begin(get_tree(), 6.0, 0.2)
	assert(is_equal_approx(EnemyTime.dt(1.0), 0.2) and is_equal_approx(EnemyTime.real(0.2), 1.0), "5 kat yavaş")
	assert(is_equal_approx(EnemyTime.span(10.0), 5.2), "10 sn'lik kışkırtma 6 sn yavaş + 4 sn normal")
	_clock().advance(4.0)
	EnemyTime.begin(get_tree(), 6.0, 0.2)
	assert(is_equal_approx(EnemyTime.scale, 0.2) and is_equal_approx(EnemyTime.time_left(), 6.0), "ikinci basış yeniler, katlamaz")
	_clock().advance(5.9)
	assert(is_equal_approx(EnemyTime.scale, 0.2), "5.9 sn'de sürer")
	_clock().advance(0.2)
	assert(is_equal_approx(EnemyTime.scale, 1.0), "6 sn'de biter")
	_cleanup()


func test_wait_started_before_or_during_the_slow_stretches() -> void:
	var done: Array = []
	EnemyTime.wait(get_tree(), 1.0).timeout.connect(func() -> void: done.append(1))
	EnemyTime.begin(get_tree(), 6.0, 0.2)
	_clock().advance(4.0)
	assert(done.is_empty(), "4 sn'de yaratık saati 0.8 sn işler")
	_clock().advance(1.1)
	assert(done.size() == 1, "5 sn'de dolar")
	_cleanup()


func test_bridge_clock_movement_and_attack_timers_run_at_a_fifth() -> void:
	var target := CharacterBody2D.new()
	target.add_to_group("player")
	add_child(target)
	_spawned.append(target)
	target.global_position = Vector2(4000.0, 0.0)
	var e: Node2D = _enemy("goblin1", Vector2.ZERO)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var b: Node = BridgeScript._instance
	assert(b != null and e._ew_slot >= 0, "yaratık C++ dünyasında olmalı")
	b.set_physics_process(false)
	var run := func(frames: int) -> Array:
		var p0: Vector2 = e._ew_world.get_position(e._ew_slot)
		var c0: float = b._clock
		for i in frames:
			b._physics_process(DT)
		return [p0.distance_to(e._ew_world.get_position(e._ew_slot)), b._clock - c0]
	run.call(60)
	var normal: Array = run.call(120)
	EnemyTime.begin(get_tree(), 6.0, 0.2)
	var slow: Array = run.call(120)
	b.set_physics_process(true)
	assert(normal[0] > 5.0, "normalde yürür: %s" % str(normal))
	assert(absf(slow[0] / normal[0] - 0.2) < 0.03, "yürüyüş beşte bir: %s / %s" % [slow, normal])
	assert(absf(slow[1] / normal[1] - 0.2) < 0.001, "saldırı / bekleme saati beşte bir")
	_cleanup()


func test_player_burn_keeps_real_time_while_creature_is_slowed() -> void:
	var left: Array = []
	for slow in [false, true]:
		var e: Node2D = _enemy("goblin1", Vector2(300.0, 0.0))
		await get_tree().physics_frame
		await get_tree().physics_frame
		var b: Node = BridgeScript._instance
		b.set_physics_process(false)
		e.max_health = 100000.0
		e.health = 100000.0
		e._ew_wake()
		e.burn_time_left = 3.0
		if slow:
			EnemyTime.begin(get_tree(), 6.0, 0.2)
		for i in 60:
			b._physics_process(DT)
		left.append(e.burn_time_left)
		b.set_physics_process(true)
		_cleanup()
	assert(absf(left[0] - 2.0) < 0.05 and absf(left[1] - left[0]) < 0.05, "yanık gerçek zamanda işler: %s" % str(left))


func test_enemy_projectile_flies_at_a_fifth() -> void:
	var moved: Array = []
	for slow in [false, true]:
		var p: Node2D = ProjectileScene.instantiate()
		p.direction = Vector2.RIGHT
		add_child(p)
		_spawned.append(p)
		p.set_physics_process(false)
		p.global_position = Vector2(-3000.0, -3000.0)
		if slow:
			EnemyTime.begin(get_tree(), 6.0, 0.2)
		var x0: float = p.global_position.x
		for i in 10:
			p._physics_process(DT)
		moved.append(p.global_position.x - x0)
		_cleanup()
	assert(moved[0] > 5.0 and absf(moved[1] / moved[0] - 0.2) < 0.01, "mermi beşte bir: %s" % str(moved))


func test_animated_creature_sprites_slow_and_recover() -> void:
	var s := AnimatedSprite2D.new()
	s.speed_scale = 1.5
	add_child(s)
	_spawned.append(s)
	EnemyTime.slow_anim(s)
	EnemyTime.begin(get_tree(), 6.0, 0.2)
	assert(is_equal_approx(s.speed_scale, 0.3), "animasyon yavaşlar")
	var born := AnimatedSprite2D.new()
	add_child(born)
	_spawned.append(born)
	EnemyTime.slow_anim(born)
	assert(is_equal_approx(born.speed_scale, 0.2), "o sırada doğan da yavaş")
	EnemyTime.stop()
	assert(is_equal_approx(s.speed_scale, 1.5) and is_equal_approx(born.speed_scale, 1.0), "eski hız")
	_cleanup()


func test_every_creature_hazard_uses_creature_time() -> void:
	for f in ["banshee_wave", "bitki_spit", "boss_spell", "cosmic_beam", "creature_boulder", "creature_charge", "creature_nova", "creature_shot", "creature_slam", "creature_spores",
			"creature_sprout", "creature_warcry", "demon_fireball", "enemy_acid_pool", "enemy_bone", "enemy_charge_lane", "enemy_fireball", "enemy_laser", "enemy_thorns", "gonca_drain", "gonca_ring",
			"gonca_seed", "kardes_zone", "medusa_gaze", "pumpkin_blast", "siege_lane", "siege_mark", "wendigo_rock", "wendigo_vine", "worm_acid", "worm_limb", "enemy_projectile", "mission_copy_bolt"]:
		var src: String = FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
		assert(src.contains("delta = EnemyTime.dt(delta)"), "%s yaratık saatini kullanmalı" % f)
		assert(not src.contains("create_timer("), "%s gerçek zamanlı sayaç kullanmamalı" % f)


func test_spirit_cast_starts_slow_effect_and_cooldown() -> void:
	var player: Node = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	var before: String = str(GameManager.selected_spiritual)
	GameManager.selected_spiritual = S.ZAMAN
	add_child(player)
	_spawned.append(player)
	player._try_spirit_skill()
	assert(is_equal_approx(EnemyTime.scale, 0.2) and player.spirit_state == "active", "basınca yaratıklar yavaşlar")
	var fx: Array = get_tree().get_nodes_in_group(&"fx_spirit_zaman")
	assert(fx.size() == 1 and fx[0].get_parent() == player, "saat karakterin altında, bir tane")
	player._process_spirit(7.9)
	assert(player.spirit_state == "active", "7.9 sn'de sürer")
	player._process_spirit(0.2)
	assert(player.spirit_state == "cooldown" and absf(player.spirit_timer - 90.0) < 0.3, "90 sn bekleme")
	fx[0]._tick(9.0)
	assert(fx[0].is_queued_for_deletion(), "efekt süre sonunda silinir")
	GameManager.selected_spiritual = before
	_cleanup()


func test_teammate_cast_tints_the_screen_far_less() -> void:
	var host := Node2D.new()
	add_child(host)
	_spawned.append(host)
	var Fx: GDScript = load("res://scripts/fx_spirit_zaman.gd")
	var newest := func() -> Node: return get_tree().get_nodes_in_group(&"fx_spirit_zaman").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())[0]
	var params := func(fx: Node) -> Array:
		fx._tick(2.0)
		var m: ShaderMaterial = fx._world
		return [m.get_shader_parameter("grade"), m.get_shader_parameter("tick")]
	Fx.apply_to(host, false)
	var team: Array = params.call(newest.call())
	assert(is_equal_approx(team[0], 0.2) and team[1] == 0.0, "takım arkadaşında hafif ton, nabız yok: %s" % str(team))
	newest.call().free()
	Fx.apply_to(host, true)
	var own: Array = params.call(newest.call())
	assert(is_equal_approx(own[0], 0.55) and own[1] > 0.0, "kendi basışında daha güçlü: %s" % str(own))
	Fx.apply_to(host, false)
	assert(is_equal_approx(params.call(newest.call())[0], 0.55), "kendi büyün sürerken arkadaşınki tonu düşürmez")
	newest.call().free()
	_cleanup()


func test_own_skill_cooldowns_fill_twice_as_fast_only_while_active() -> void:
	var player: Node = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	var before: String = str(GameManager.selected_spiritual)
	var before_char: int = GameManager.selected_char_id
	GameManager.selected_spiritual = S.ZAMAN
	add_child(player)
	_spawned.append(player)
	var fill := func() -> Array:
		player.skill_state = "cooldown"
		player.skill_timer = 20.0
		player.skill2_state = "active"
		player.skill2_timer = 20.0
		player.skill3_state = "cooldown"
		player.skill3_timer = 20.0
		player._process_skill(player._cd_delta(player.skill_state, 1.0))
		player._process_skill2(player._cd_delta(player.skill2_state, 1.0))
		player._process_skill3(player._cd_delta(player.skill3_state, 1.0))
		return [20.0 - player.skill_timer, 20.0 - player.skill2_timer, 20.0 - player.skill3_timer]
	assert(fill.call() == [1.0, 1.0, 1.0], "büyü yokken normal")
	player._try_spirit_skill()
	assert(fill.call() == [2.0, 1.0, 2.0], "beklemeler 2 kat, süren yetenek kısalmaz")
	GameManager.selected_char_id = 5
	player.assasin_dash2_charges = 0
	player._assasin_dash2_recharge_timer = 9.0
	player._assasin_decoy_cd = 9.0
	player._process_assasin_dash2_charges(1.0)
	assert(is_equal_approx(player._assasin_dash2_recharge_timer, 7.0) and is_equal_approx(player._assasin_decoy_cd, 8.0), "yüklü yetenek de 2 kat, pasif değil")
	GameManager.selected_char_id = 4
	player._buyucu_variation_cooldowns[0] = 9.0
	player._tick_buyucu_cooldowns(1.0)
	assert(is_equal_approx(player._buyucu_variation_cooldowns[0], 7.0), "büyücü beklemeleri de 2 kat")
	GameManager.selected_char_id = before_char
	player._process_spirit(8.1)
	assert(player.spirit_state == "cooldown" and fill.call() == [1.0, 1.0, 1.0], "büyü bitince normale döner")
	player.spirit_state = "active"
	GameManager.selected_spiritual = S.HUCUM
	assert(fill.call() == [1.0, 1.0, 1.0], "başka ruhani hızlandırmaz")
	player.spirit_state = "ready"
	GameManager.selected_spiritual = before
	_cleanup()
