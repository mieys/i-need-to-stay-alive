extends Node

## ARASHI KEN (id 18): pasif kalkan, Q 3 basış, E takla + havada Q birleşimleri, R kasırga ve evrimleri.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const AM: GDScript = preload("res://scripts/arashi_math.gd")
const Tornado: GDScript = preload("res://scripts/arashi_tornado.gd")
const CA: GDScript = preload("res://scripts/char_anim.gd")
const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const ARASHI := 18
const HP := 600000.0

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = ARASHI
	GameManager.selected_character = int(Characters.DEFS[ARASHI]["skill"])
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


func _enemy(pos: Vector2, hp: float = HP) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.max_health = hp
	e.health = hp
	_spawned.append(e)
	return e


func _lost(e: Node2D) -> float:
	return HP - float(e.health)


func _phys(n: int) -> void:
	for _i in range(n):
		await get_tree().physics_frame


func _until_free(player: Node) -> void:
	for _i in range(240):
		await get_tree().physics_frame
		if not player._ark_busy:
			return


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_definition_and_clips() -> void:
	var def: Dictionary = Characters.DEFS[ARASHI]
	assert(int(def["skill"]) == AM.Q_SKILL_ID and int(def["skill2"]) == AM.E_SKILL_ID and int(def["skill3"]) == AM.R_SKILL_ID, "yetenek kimlikleri 60/61/62")
	for key: String in ["skill_icon", "skill2_icon", "skill3_icon", "passive_icon", "frames", "portrait"]:
		assert(ResourceLoader.exists(str(def[key])), "kaynak var: %s" % str(def[key]))
	assert(ResourceLoader.exists("res://assets/ui/portrait_bg/18.png"), "portre arka planı var")
	var fr: SpriteFrames = load(str(def["frames"])) as SpriteFrames
	for pre: String in ["idle_", "walk_", "run_", "hurt_", "death_", "downed_", "eat_", "shrug_", "strike_", "chop_", "sit_", AM.ACTION_PUNCH_RIGHT, AM.ACTION_PUNCH_LEFT,
			AM.ACTION_CLAP, AM.ACTION_FLIP, "spin_", AM.ACTION_KICK, AM.ACTION_KICK_SPIN, AM.ACTION_SLAM]:
		for d: String in ["down", "left", "right", "up"]:
			assert(fr.has_animation(pre + d) and fr.get_frame_count(pre + d) > 0, "klip var: %s%s" % [pre, d])
	for pre: String in AM.LIFTS:
		assert(CA.is_action_anim(pre + "left"), "aksiyon klibi: %s" % pre)
		assert(fr.get_frame_count(pre + "left") == (AM.LIFTS[pre] as Array).size(), "yükseklik tablosu kare sayısıyla aynı: %s" % pre)
	assert(SkillEvolutions.slot_list(ARASHI, "skill").size() == 5 and SkillEvolutions.slot_list(ARASHI, "skill2").size() == 5 and SkillEvolutions.slot_list(ARASHI, "skill3").size() == 3, "evrim sayıları")
	assert(Characters.DISPLAY_ORDER.has(ARASHI), "seçim ekranında var")


func test_q_three_presses_then_cooldown() -> void:
	var player: Node = _make_player()
	var near: Node2D = _enemy(player.global_position + Vector2(70.0, 0.0))
	var side: Node2D = _enemy(player.global_position + Vector2(-160.0, 0.0))
	near.set("anchored", true)
	await _phys(2)
	var shield0: float = player.item_shield_hp
	player._activate_skill()
	await _until_free(player)
	assert(player._ark_step == 1 and player.skill_state == "active", "1. basıştan sonra pencere açık")
	assert(player.item_shield_hp < shield0, "mana kalkanı ilk basışta harcandı")
	assert(is_equal_approx(_lost(near), 100.0 * AM.Q_FIST_AP), "yumruk %%130: %s" % _lost(near))
	player._ark_press_q()
	await _until_free(player)
	player._ark_press_q()
	await _until_free(player)
	assert(is_equal_approx(_lost(near), 100.0 * (AM.Q_FIST_AP * 2.0 + AM.Q_CLAP_AP)), "iki yumruk + tokat: %s" % _lost(near))
	assert(_lost(side) == 0.0, "arkadaki vurulmadı")
	assert(player.skill_state == "cooldown" and player._ark_step == 0, "3. basıştan sonra bekleme")
	assert(player.skill_timer < AM.Q_COOLDOWN and player.skill_timer > AM.Q_COOLDOWN - 3.0, "bekleme ilk basıştan sayılır: %s" % player.skill_timer)
	_cleanup()


func test_e_leaps_in_facing_direction() -> void:
	var player: Node = _make_player()
	var from: Vector2 = player.global_position
	var on_path: Node2D = _enemy(from + Vector2(60.0, 0.0))
	var behind: Node2D = _enemy(from + Vector2(-50.0, 0.0))
	await _phys(2)
	player._ark_try_leap()
	assert(player.skill2_state == "cooldown", "E beklemede")
	await _until_free(player)
	var moved: Vector2 = player.global_position - from
	assert(moved.x > AM.E_DISTANCE * 0.9 and absf(moved.y) < 2.0, "baktığı yöne gitti: %s" % moved)
	assert(is_equal_approx(_lost(on_path), 100.0 * AM.E_AP), "yoldaki bir kez %%80 aldı: %s" % _lost(on_path))
	assert(_lost(behind) == 0.0, "en yakın ama arkadaki yaratığa gitmez")
	_cleanup()


func test_preview_teardown_mid_skill_is_safe() -> void:
	for action: String in ["yumruk", "tokat", "takla", "ucan_tekme", "donen_tekme", "yere_carpma"]:
		for after: int in [2, 9, 16, 24]:
			var player: Node = _make_player()
			var punches: int = {"tokat": 2, "donen_tekme": 1, "yere_carpma": 2}.get(action, 0)
			for i: int in punches:
				if i == 0:
					player._activate_skill()
				else:
					player._ark_press_q()
				await _until_free(player)
			_enemy(player.global_position + Vector2(60.0, 0.0)).set("anchored", true)
			await _phys(2)
			if action == "takla":
				player._ark_try_leap()
			elif action == "yumruk":
				player._activate_skill()
			elif action == "tokat":
				player._ark_press_q()
			else:
				player._ark_try_leap()
				if action == "ucan_tekme":
					player._activate_skill()
				else:
					player._ark_press_q()
			await _phys(after)
			remove_child(player)
			await _phys(60)
			assert(not player._ark_busy, "sahneden çıkınca kilit açılır: %s +%d" % [action, after])
			add_child(player)
			_cleanup()


func test_e_q_combos_use_kick_clips_and_damage() -> void:
	var player: Node = _make_player()
	var want: Array = [AM.ACTION_KICK, AM.ACTION_KICK_SPIN, AM.ACTION_SLAM]
	var ratio: Array = [AM.KICK_AP, AM.SPIN_AP, AM.SLAM_AP]
	for i: int in 3:
		player.skill2_state = "ready"
		var far: Node2D = _enemy(player.global_position + Vector2([170.0, 110.0, 190.0][i], 0.0))
		far.set("anchored", true)
		await _phys(2)
		player._ark_try_leap()
		await _phys(3)
		if i == 0:
			player._activate_skill()
		else:
			player._ark_press_q()
		var clip: String = ""
		for _k in range(60):
			await get_tree().physics_frame
			if str(player._ark_pose).begins_with(want[i]):
				clip = player._ark_pose
				break
		assert(clip != "", "E+Q%d klibi %s, görülen %s" % [i + 1, want[i], player._ark_pose])
		await _until_free(player)
		var got: float = _lost(far)
		assert(got >= 100.0 * float(ratio[i]) - 0.1, "E+Q%d hasarı: %s" % [i + 1, got])
		far.free()
	assert(player.skill_state == "cooldown" and not player._ark_aloft, "3. vuruştan sonra bekleme")
	_cleanup()


func test_air_strikes_ready_leap_for_full_combo() -> void:
	var player: Node = _make_player()
	for i: int in 3:
		assert(player.skill2_state == "ready", "E hazır: %d %s" % [i, player.skill2_timer])
		player._ark_try_leap()
		await _phys(2)
		if i == 0:
			player._activate_skill()
		else:
			player._ark_press_q()
		await _until_free(player)
	assert(player.skill_state == "cooldown" and player.skill2_state == "ready", "3. vuruş da E'yi yeniler")
	_cleanup()


func test_e_then_q_during_punch_becomes_kick() -> void:
	var player: Node = _make_player()
	player._activate_skill()
	await _phys(2)
	player._ark_try_leap()
	player._ark_press_q()
	var seen: bool = false
	for _k in range(90):
		await get_tree().physics_frame
		assert(not str(player._ark_pose).begins_with(AM.ACTION_PUNCH_LEFT), "takladan sonra yer yumruğu çıkmaz")
		if str(player._ark_pose).begins_with(AM.ACTION_KICK_SPIN):
			seen = true
			break
	assert(seen and player._ark_step == 2, "E sonrası Q tekme olur")
	await _until_free(player)
	_cleanup()


func test_q_then_e_during_punch_keeps_order() -> void:
	var player: Node = _make_player()
	player._activate_skill()
	await _phys(2)
	player._ark_press_q()
	player._ark_try_leap()
	var order: Array = []
	for _k in range(120):
		await get_tree().physics_frame
		var pose: String = str(player._ark_pose).get_slice("_", 0)
		if pose != "" and (order.is_empty() or order.back() != pose):
			order.append(pose)
	assert(order == ["punchr", "punchl", "flip"], "önce yumruk sonra takla: %s" % [order])
	_cleanup()


func test_early_e_is_remembered() -> void:
	var player: Node = _make_player()
	player.skill2_state = "cooldown"
	player.skill2_timer = 1.2
	player._ark_try_leap()
	assert(player._ark_e_buffer == 0.0, "çok erken basış unutulur")
	player.skill2_timer = 0.4
	player._ark_try_leap()
	player._activate_skill()
	var seen: bool = false
	for _k in range(90):
		await get_tree().physics_frame
		if str(player._ark_pose).begins_with(AM.ACTION_KICK):
			seen = true
			break
	assert(seen, "hafızadaki E atılır ve Q tekme olur")
	await _until_free(player)
	_cleanup()


func test_ground_q_resets_leap() -> void:
	var player: Node = _make_player()
	assert(is_equal_approx(float(player._skill2_timing_for(AM.E_SKILL_ID)["cooldown"]), 3.0), "E 3 sn")
	for i: int in 3:
		player._ark_try_leap()
		await _until_free(player)
		assert(player.skill2_state == "cooldown", "takla sonrası E beklemede: %d" % i)
		await _phys(20)
		if i == 0:
			player._activate_skill()
		else:
			player._ark_press_q()
		assert(player.skill2_state == "ready" and player.skill2_timer == 0.0, "yerde Q E'yi yeniler: %d" % i)
		await _until_free(player)
	_cleanup()


func test_r_hits_boss_harder_and_from_farther() -> void:
	var player: Node = _make_player()
	var boss: Node2D = _enemy(player.global_position)
	boss.set("is_boss", true)
	boss.add_to_group("boss")
	var body_r: float = float(boss.get("_body_radius"))
	var reach: float = AM.R_RADIUS + AM.R_BOSS_REACH + body_r
	boss.global_position = player.global_position + Vector2(reach - 5.0, 0.0)
	var normal: Node2D = _enemy(player.global_position + Vector2(-(AM.R_RADIUS + 25.0), 0.0))
	await _phys(2)
	player._activate_skill3()
	await _phys(30)
	assert(is_equal_approx(_lost(boss), 100.0 * AM.R_BOSS_TICK_AP), "uzaktaki boss %%200 aldı: %s" % _lost(boss))
	assert(_lost(normal) == 0.0 and not Tornado.of(player).call("is_holding", boss), "normal yaratık menzili aynı, boss havalanmaz")
	boss.global_position = player.global_position + Vector2(reach + 60.0, 0.0)
	await _phys(10)
	boss.global_position = player.global_position + Vector2(reach - 5.0, 0.0)
	await _phys(10)
	assert(is_equal_approx(_lost(boss), 100.0 * AM.R_BOSS_TICK_AP), "menzile gir-çık ek vuruş vermez: %s" % _lost(boss))
	_cleanup()


func test_passive_restores_shield() -> void:
	var player: Node = _make_player()
	player.item_shield_hp = 100.0
	player._ark_passive_cast()
	assert(player.item_shield_hp >= 100.0 + 1000.0 * AM.PASSIVE_CAST_SHIELD - 0.01, "kullanış başına %%2: %s" % player.item_shield_hp)
	var e: Node2D = _enemy(player.global_position + Vector2(60.0, 0.0))
	await _phys(1)
	player._ark_shield_owed = 0.0
	player._ark_hit(e, 1.0, &"s:arashi_yumruk")
	assert(is_equal_approx(player._ark_shield_owed, 1.0), "hasarın %%1'i: %s" % player._ark_shield_owed)
	_cleanup()


func test_r_lifts_and_drops() -> void:
	var player: Node = _make_player()
	var e: Node2D = _enemy(player.global_position + Vector2(60.0, 0.0))
	await _phys(2)
	var speed0: float = player.get_effective_move_speed()
	player._activate_skill3()
	assert(player.skill3_state == "active" and player._ark_r_active, "R açık")
	assert(player.get_effective_move_speed() > speed0 * 1.25, "%%30 hız")
	assert(player.arashi_net_state() == AM.NET_R_ON, "ağ durumu")
	await _phys(80)
	var t: Node = Tornado.of(player)
	assert(t.call("is_holding", e) and e.get("is_stunned") == true, "yaratık hortumda")
	assert(_lost(e) >= 100.0 * AM.R_TICK_AP - 0.1, "taşırken hasar: %s" % _lost(e))
	player._cancel_active_skill3_early()
	var before: float = _lost(e)
	assert(not player._ark_r_active, "R kapandı")
	await _phys(int(AM.R_FALL_TIME * 60.0) + 12)
	assert(t.call("count") == 0, "yere indi")
	assert(_lost(e) >= before + 100.0 * AM.R_LAND_AP - 0.1, "düşme hasarı: %s" % (_lost(e) - before))
	_cleanup()


func test_evolution_numbers() -> void:
	var player: Node = _make_player()
	for id: String in ["arashi_q1", "arashi_q2", "arashi_q3", "arashi_q4", "arashi_qf", "arashi_e1", "arashi_e2", "arashi_e4", "arashi_r1", "arashi_r2", "arashi_rf"]:
		player.apply_skill_evolution(id, true)
	assert(is_equal_approx(float(player._skill_timing_for(AM.Q_SKILL_ID)["cooldown"]), 9.0), "q3: 9 sn")
	assert(is_equal_approx(float(player._skill2_timing_for(AM.E_SKILL_ID)["cooldown"]), 2.1), "e2: 2,1 sn")
	assert(is_equal_approx(float(player._skill3_timing_for(AM.R_SKILL_ID)["duration"]), 11.0), "r1: 11 sn")
	assert(is_equal_approx(AM.fist_half_width(true), AM.Q_FIST_HALF_WIDTH * 1.4) and is_equal_approx(AM.tornado_radius(true), AM.R_RADIUS * 1.3), "q1 / r2 genişlik")
	assert(AM.in_fist(Vector2(60.0, 48.0), Vector2.ZERO, Vector2.RIGHT, 0.0, true) and not AM.in_fist(Vector2(60.0, 48.0), Vector2.ZERO, Vector2.RIGHT, 0.0), "q1 yana daha geniş")
	var e: Node2D = _enemy(player.global_position + Vector2(160.0, 0.0))
	await _phys(2)
	player._ark_clap_burst(player.global_position)
	assert(is_equal_approx(_lost(e), 100.0 * AM.Q_CLAP_AP * 1.25), "q4 alanı + q2 hasarı: %s" % _lost(e))
	assert(e.get("is_stunned") == true, "qf sersemletir")
	player._activate_skill3()
	assert(player.arashi_net_state() == (AM.NET_R_ON | AM.NET_R_WIDE | AM.NET_R_PULL), "ağ durumu evrimlerle")
	_cleanup()


func test_e3_dodges_only_while_airborne() -> void:
	var player: Node = _make_player()
	player.mana_shield_on = false
	player.max_health = 5000.0
	player.health = 5000.0
	player._ark_aloft = true
	player.take_damage(50.0, null)
	assert(player.health < 5000.0, "evrimsiz hasar alır")
	player.apply_skill_evolution("arashi_e3", true)
	player.health = 5000.0
	player._last_damage_taken_at_msec = -100000
	player.take_damage(50.0, null)
	assert(player.health == 5000.0 and player.is_untouchable_now(), "havada hasar almaz")
	player._ark_aloft = false
	player._last_damage_taken_at_msec = -100000
	player.take_damage(50.0, null)
	assert(player.health < 5000.0, "yerde hasar alır")
	_cleanup()


func test_ef_resets_leap_on_kill() -> void:
	var player: Node = _make_player()
	player.apply_skill_evolution("arashi_ef", true)
	var weak: Node2D = _enemy(player.global_position + Vector2(-400.0, 0.0), 5.0)
	await _phys(2)
	assert(is_instance_valid(weak), "zayıf yaratık var")
	player._activate_skill()
	await _until_free(player)
	player._ark_press_q()
	await _until_free(player)
	weak.health = 5.0
	weak.global_position = player.global_position + Vector2(175.0, 0.0)
	player.skill2_state = "ready"
	player._ark_try_leap()
	await _phys(3)
	player._ark_press_q()
	await _until_free(player)
	await _phys(2)
	assert(player.skill2_state == "ready", "öldürünce E hazır: %s %s" % [player.skill2_state, player.skill2_timer])
	_cleanup()


func test_rf_pulls_from_outside() -> void:
	var player: Node = _make_player()
	player.apply_skill_evolution("arashi_rf", true)
	var e: Node2D = _enemy(player.global_position + Vector2(220.0, 0.0))
	await _phys(2)
	player._activate_skill3()
	await _phys(45)
	var gap: float = e.global_position.distance_to(player.global_position)
	assert(gap < 190.0, "içeri çekildi: %s" % gap)
	_cleanup()


func test_r_seals_q_and_e_but_not_spirit() -> void:
	var player: Node = _make_player()
	player.level = 50
	await _phys(2)
	assert(player._skill_slot_unlocked_or_warn("skill") and player._skill_slot_unlocked_or_warn("skill2"), "ulti yokken açık")
	player._activate_skill3()
	assert(not player._skill_slot_unlocked_or_warn("skill") and not player._skill_slot_unlocked_or_warn("skill2"), "ulti sürerken Q ve E kapalı")
	assert(not player.is_skill_slot_sealed("spirit") and player.ward_allows("spirit") and not player.is_skill_slot_sealed("skill3"), "ruhani yetenek serbest")
	player._cancel_active_skill3_early()
	assert(player._skill_slot_unlocked_or_warn("skill") and player._skill_slot_unlocked_or_warn("skill2"), "ulti bitince geri açılır")
	_cleanup()


func test_r_drops_pending_presses() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player._ark_try_leap()
	await _phys(3)
	player._activate_skill()
	assert(player.skill_state == "active" and player._ark_step == 0 and player._ark_air_q, "havada basılan Q sırada")
	player._activate_skill3()
	await _until_free(player)
	await _phys(5)
	assert(player._ark_step == 0 and player.skill_state == "ready", "sıradaki tekme ulti içinde çıkmaz, Q beklemeye girmez: %s" % player.skill_state)
	player._cancel_active_skill3_early()
	player._activate_skill()
	await _until_free(player)
	assert(player._ark_step == 1, "ilk yumruk")
	player.skill3_state = "ready"
	player._activate_skill3()
	assert(player._ark_step == 0 and player.skill_state == "cooldown" and player.skill_timer < AM.Q_COOLDOWN, "yarım kombo kapanır, bekleme işler: %s" % player.skill_timer)
	_cleanup()


func test_r_spin_keeps_turning_when_facing_changes() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player._activate_skill3()
	player.facing = "down"
	assert(player._play_arashi_pose(), "dönüş klibi oynuyor")
	var anim: AnimatedSprite2D = player.anim
	assert(String(anim.animation) == AM.SPIN_CLIP and anim.sprite_frames.get_frame_count(AM.SPIN_CLIP) == 12, "12 açılı dönüş: %s" % anim.animation)
	assert(AM.lift_art(anim) == 0.0, "dönüş karakteri hortumun önüne çıkarmaz")
	for d: String in ["right", "up", "left", "down"]:
		anim.frame = 7
		player.facing = d
		player._play_arashi_pose()
		assert(String(anim.animation) == AM.SPIN_CLIP and anim.frame == 7, "yön değişince baştan başlamaz: %s %d" % [d, anim.frame])
	_cleanup()


func test_remote_player_shows_tornado_and_lift() -> void:
	_make_player()
	var rp: Node = RemotePlayerScene.instantiate()
	rp.set("char_id", ARASHI)
	add_child(rp)
	_spawned.append(rp)
	await _phys(2)
	rp.call("_apply_arashi_net_state", AM.NET_R_ON | AM.NET_R_WIDE)
	var t: Node = Tornado.of(rp)
	assert(t.get("running") == true and t.get("remote") == true and t.get("wide") == true and t.get("pull") == false, "uzak hortum açıldı")
	rp.call("_apply_arashi_net_state", 0)
	assert(t.get("running") == false, "uzak hortum kapandı")
	_cleanup()
