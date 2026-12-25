extends Node

const M := preload("res://scripts/mincika_math.gd")
const Rig := preload("res://scripts/mincika_rig.gd")
const Hop := preload("res://scripts/launch_hop.gd")
const Snd := preload("res://scripts/mincika_sound.gd")
const WeaponCatalog := preload("res://scripts/weapon_catalog.gd")
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const WeaponTraits := preload("res://scripts/weapon_traits/weapon_traits.gd")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PuppetScene: PackedScene = preload("res://scenes/remote_player.tscn")
const WALLS_FREE := Vector2(4000.0, 4000.0)


func _foe(pos: Vector2) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.set("max_health", 600000.0)
	e.set("health", 600000.0)
	return e


func _cleanup(prev: Node) -> void:
	for c in get_children():
		c.free()
	get_tree().current_scene = prev


func _frames(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await get_tree().process_frame


func test_wired_everywhere() -> void:
	assert(WeaponCatalog.KEYS.has("mincika") and WeaponCatalog.MELEE_KEYS.has("mincika"))
	assert(WeaponCatalog.display_name("mincika") == "Mıncıka" and WeaponCatalog.icon("mincika").resource_path.ends_with("mincika/mincika.png"))
	assert(WeaponCatalog.base_ap_pct("mincika") == 95)
	assert(WeaponTraits.trait_of("mincika") == "ayaklari_yerden")
	assert(WeaponTierArt.key_from_scene("res://scenes/weapon_mincika.tscn") == "mincika")
	var w: Node2D = (load("res://scenes/weapon_mincika.tscn") as PackedScene).instantiate()
	add_child(w)
	assert(w.get("_is_mincika") == true and w.get("melee") == true)
	assert(is_equal_approx(float(w.get("card_damage_bonus_ratio")), 0.95) and is_equal_approx(float(w.call("damage_stat_mult")), 1.0))
	assert(is_equal_approx(float(w.get("attack_range")), M.RANGE))
	assert(w.get_node_or_null("HitSound") == null and w.get_node_or_null("AttackSound") == null)
	w.free()


func test_plans() -> void:
	var o := Vector2(100.0, 100.0)
	for ang in 8:
		var d := Vector2.from_angle(TAU * float(ang) / 8.0)
		var aim: Vector2 = o + Vector2(0.0, -8.0) + d * 85.0
		for k in 3:
			for dragon in [false, true]:
				var p: Dictionary = M.make_plan(k, 1.0, o, aim, d, 1.0, dragon)
				var last: float = 0.0
				for key: Array in p["keys"]:
					assert(float(key[0]) > last, "anahtar zamanları artmalı")
					last = float(key[0])
				assert(is_equal_approx(last, M.busy_of(k, dragon)), "süre %s / %s" % [last, M.busy_of(k, dragon)])
				var share: float = 0.0
				for h: Dictionary in p["hits"]:
					share += float(h["share"])
					assert(M.touches(h, aim), "hedef %d. vuruşta menzilde (yön %d)" % [k, ang])
					assert(M.hit_delay(h, aim) >= 0.0 and float(h["t"]) + M.hit_delay(h, aim) <= last)
				assert(is_equal_approx(share, 2.0 if dragon and k == 2 else 1.0), "toplam pay %s" % share)
	assert(M.busy_duration(1.0) < 0.8 / 0.7 * 0.85 and M.busy_duration(1.0, 2, true) < 0.8 / 0.7 * 0.85, "taban hızda hızlanmadan sığar")
	var small: float = float(M.make_plan(2, 1.0, o, o + Vector2(40.0, 0.0), Vector2.RIGHT)["reach"])
	assert(float(M.make_plan(2, 1.0, o, o + Vector2(40.0, 0.0), Vector2.RIGHT, 1.25)["reach"]) > small * 1.2, "Uzun Zincir zinciri uzatır")
	assert(float(M.make_plan(2, 1.0, o, o + Vector2(40.0, 0.0), Vector2.RIGHT, 1.0, true)["reach"]) > small * 1.2, "Ejder zinciri uzatır")


func test_launch_lifts_pushes_and_returns() -> void:
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = self
	var e: Node2D = _foe(WALLS_FREE)
	var boss: Node2D = _foe(WALLS_FREE + Vector2(300.0, 0.0))
	boss.set("is_boss", true)
	await get_tree().physics_frame
	var sp: Node2D = e.get("frame_sprite") if e.get("frame_sprite") != null else e.get("anim_sprite")
	var base: Vector2 = sp.get("offset")
	var x0: float = e.global_position.x
	var bx: float = boss.global_position.x
	e.call("apply_launch", Vector2.RIGHT, 22.0, 10.0)
	boss.call("apply_launch", Vector2.RIGHT, 22.0, 10.0)
	assert(Hop.airborne(e) and not Hop.airborne(boss), "boss havalanmaz")
	var top: float = 0.0
	var t0: int = Time.get_ticks_msec()
	while Hop.airborne(e) and Time.get_ticks_msec() - t0 < 2000:
		await get_tree().process_frame
		top = maxf(top, (base.y - (sp.get("offset") as Vector2).y) * absf(sp.global_scale.y))
		if Hop.airborne(e) and Time.get_ticks_msec() - t0 > 80:
			assert(e.get("is_frozen") == true, "havadayken yürüyemez")
	assert(top > 7.0 and top < 11.0, "hafif yükselir: %s" % top)
	assert((sp.get("offset") as Vector2).is_equal_approx(base), "yere iner")
	var moved: float = e.global_position.x - x0
	assert(moved > 15.0 and moved < 24.0, "hafif geri gider: %s" % moved)
	assert(absf(boss.global_position.x - bx) < 1.0, "boss itilmez")
	await _frames(0.3)
	assert(e.get("is_frozen") != true, "inince yürür")
	_cleanup(prev)


func _player_with(ups: Array, final: bool) -> Array:
	GameManager.owned_weapons = [{"key": "mincika", "level": 1}]
	var p: Node2D = PlayerScene.instantiate()
	add_child(p)
	p.global_position = WALLS_FREE
	p.set_physics_process(false)
	for w in (p.get("owned_weapon_nodes") as Array).duplicate():
		w.free()
	(p.get("owned_weapon_nodes") as Array).clear()
	p.set("damage_bonus", 100.0)
	assert(p.call("buy_weapon_copy", "mincika", 1), "silah verilemedi")
	var w: Node2D = (p.get("owned_weapon_nodes") as Array)[0]
	w.call("set_enchant", {"id": "ayaklari_yerden", "ups": ups, "final": final})
	(w.get("fire_timer") as Timer).stop()
	w.set("crit_chance", 0.0)
	return [p, w]


func test_real_combo_hits_crowd_and_upgrades_work() -> void:
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = self
	var saved: Array = GameManager.owned_weapons.duplicate(true)
	for final in [false, true]:
		var pw: Array = _player_with([0, 1, 2, 3] if final else [], final)
		var w: Node2D = pw[1]
		var foes: Array = []
		for i in 6:
			foes.append(_foe(WALLS_FREE + Vector2.from_angle(TAU * float(i) / 6.0) * 52.0))
		var near_out: Node2D = _foe(WALLS_FREE + Vector2(142.0 if final else 100.0, 0.0))
		await get_tree().physics_frame
		await get_tree().process_frame
		var rig: Node2D = Rig.of(w.get("icon_sprite"))
		assert(rig != null, "dönen parça bağlı")
		var dmg: float = float(w.get("damage"))
		w.set("_mincika_combo", 2)
		w.set("_mincika_last_msec", Time.get_ticks_msec())
		w.call("_fire_at", foes[0])
		assert(bool(rig.call("attacking")), "vuruş hareketi başlar")
		await _frames(1.5)
		for e: Node2D in foes:
			var lost: float = 600000.0 - float(e.get("health"))
			assert(lost >= dmg * (1.9 if final else 0.95), "3. vuruş çevredeki herkese: %s / %s" % [lost, dmg])
			if not final:
				assert(lost < dmg * 1.3, "bir kez vurur: %s" % lost)
			assert(e.global_position.distance_to(WALLS_FREE) > 60.0, "hepsi geri gitti: %s" % e.global_position.distance_to(WALLS_FREE))
		if final:
			assert(int((w.get("enchant_behavior") as Node).get("landed_total")) > 0, "yere iniş hasarı")
		else:
			assert(is_equal_approx(float(near_out.get("health")), 600000.0), "menzil dışı zarar görmez")
		assert(not bool(rig.call("attacking")), "bitince boşta dönmeye döner")
		for c in get_children():
			c.free()
	GameManager.owned_weapons = saved
	_cleanup(prev)


func test_domino_and_slow() -> void:
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = self
	var saved: Array = GameManager.owned_weapons.duplicate(true)
	var pw: Array = _player_with([2, 3], false)
	var w: Node2D = pw[1]
	var a: Node2D = _foe(WALLS_FREE + Vector2(60.0, 0.0))
	var b: Node2D = _foe(WALLS_FREE + Vector2(74.0, 0.0))
	await get_tree().physics_frame
	var beh: Node = w.get("enchant_behavior")
	var plan: Dictionary = M.make_plan(2, 1.0, WALLS_FREE, a.global_position, Vector2.RIGHT)
	a.call("apply_launch", Vector2.RIGHT, 22.0, 10.0)
	beh.call("on_launch", a, plan)
	await _frames(0.6)
	assert(int(beh.get("bumped_total")) == 1, "çarpma bir kez sayılır")
	assert(float(a.get("health")) < 600000.0 and float(b.get("health")) < 600000.0, "ikisi de hasar alır")
	assert(is_equal_approx(float(a.get("_slow_percent")), 0.4), "inince yavaşlar: %s" % a.get("_slow_percent"))
	GameManager.owned_weapons = saved
	_cleanup(prev)


func test_idle_spins_even_without_enemies() -> void:
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = self
	var saved: Array = GameManager.owned_weapons.duplicate(true)
	var pw: Array = _player_with([], false)
	var w: Node2D = pw[1]
	await _frames(1.0)
	var rig: Node2D = Rig.of(w.get("icon_sprite"))
	assert(rig.visible and w.modulate.a > 0.9, "düşman yokken sırta gitmez")
	var t0: Vector2 = rig.call("tail_position")
	var far: float = 0.0
	for i in 40:
		await get_tree().process_frame
		far = maxf(far, (rig.call("tail_position") as Vector2).distance_to(t0))
	assert(far > 15.0, "boşta döner: %s" % far)
	var icon: Node2D = w.get("icon_sprite")
	assert(icon.global_position.distance_to(rig.call("hand_position")) < 0.6, "sap elin yerinde")
	GameManager.owned_weapons = saved
	_cleanup(prev)


func test_puppet_plays_the_same_swing() -> void:
	var prev: Node = get_tree().current_scene
	get_tree().current_scene = self
	var rp: Node2D = PuppetScene.instantiate()
	add_child(rp)
	rp.call("setup", 77, 5, "Dost")
	rp.global_position = WALLS_FREE
	rp.set("_target_position", WALLS_FREE)
	rp.call("update_weapon_visuals", ["dagger", "mincika"])
	await get_tree().process_frame
	await get_tree().process_frame
	var icon: Node2D = (rp.get("_weapon_icons") as Array)[1]
	var rig: Node2D = Rig.of(icon)
	assert(rig != null)
	var heard: Array = []
	var snd: Node = rig.get("snd")
	assert(snd != null and snd.get("remote") == true)
	snd.set("on_play", func(kind: String, _r: float, _l: float, _p: float) -> void: heard.append(kind))
	var aim: Vector2 = WALLS_FREE + Vector2(70.0, -8.0)
	rp.call("_animate_weapon_fire_full", {"slot_index": 1, "direction_x": 1.0, "direction_y": 0.0, "target_pos_x": aim.x, "target_pos_y": aim.y,
		"mk": 0, "mk_size": 1.0, "mk_speed": 1.0, "mk_dragon": false, "chain_hold": 0.0})
	assert(bool(rig.call("attacking")))
	var near: float = INF
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
		near = minf(near, icon.global_position.distance_to(aim))
		if not bool(rig.call("attacking")):
			break
	assert(heard.count("swing") == 2 and not heard.has("idle"))
	assert(near < 6.0, "kuklada silah hedefe gider: %s" % near)
	rp.call("update_weapon_visuals", ["dagger"])
	await get_tree().process_frame
	await get_tree().process_frame
	for c in rp.get_children():
		assert(not str(c.name).begins_with("Mincika"), "silah değişince artık kalmaz")
	_cleanup(prev)


func test_sound_beats_follow_the_motion() -> void:
	for row: Array in [[0, false, "swing", 2], [1, false, "sweep", 1], [2, false, "ring", 1], [2, true, "ring", 2]]:
		var plan: Dictionary = M.make_plan(row[0], 1.0, Vector2.ZERO, Vector2(70.0, -8.0), Vector2.RIGHT, 1.0, row[1])
		var th0: float = float(plan["keys"][0][3])
		var beats: Array = Snd.make_beats(plan["keys"], [0.0, Vector2.ZERO, 0.0, th0 - 3.0, 0.36, M.CHAIN], plan["hits"])
		var main: Array = beats.filter(func(b: Dictionary) -> bool: return str(b["kind"]) == row[2])
		assert(main.size() == int(row[3]))
		for i in main.size():
			var h: Dictionary = plan["hits"][i]
			assert(absf(float(main[i]["t"]) - float(h["t"]) - float(h["span"]) * 0.5) <= Snd.SNAP + 0.001)
		assert(beats.size() >= main.size() + 1)


func test_sound_peaks_land_on_the_real_passes() -> void:
	for dt: float in [1.0 / 144.0, 1.0 / 60.0, 1.0 / 30.0]:
		var host := Node2D.new()
		add_child(host)
		var icon := Sprite2D.new()
		host.add_child(icon)
		var rig: Node2D = Rig.attach(host, icon, host, Vector2.ZERO, Callable())
		rig.set_process(false)
		rig.call("add_sound", false, func() -> int: return 1, Callable())
		var clock: Array = [0.0]
		var played: Array = []
		(rig.get("snd") as Node).set("on_play", func(kind: String, remain: float, _lead: float, pitch: float) -> void:
			played.append([kind, float(clock[0]) + remain, pitch, float(clock[0])]))
		var cross: Array = []
		var starts: Array = []
		var run := func(sec: float) -> void:
			for i in ceili(sec / dt):
				var before: float = float(rig.get("_th"))
				clock[0] = float(clock[0]) + dt
				rig.call("_process", dt)
				var after: float = float(rig.get("_th"))
				var n0: int = floori((before - PI * 0.5) / PI)
				for n in range(n0 + 1, floori((after - PI * 0.5) / PI) + 1):
					cross.append(float(clock[0]) - dt * (1.0 - (PI * 0.5 + float(n) * PI - before) / (after - before)))
		run.call(2.0)
		var idle: int = played.size()
		assert(idle >= 8 and idle <= 10)
		for sp: float in [1.0, 1.8]:
			for k in 3:
				starts.append(float(clock[0]))
				rig.call("play", M.make_plan(k, 1.0, Vector2.ZERO, Vector2(70.0, -8.0), Vector2.RIGHT), sp, 0.0)
				run.call(M.busy_duration(sp, k) + 0.3)
		var worst: float = 0.0
		var kinds: Dictionary = {}
		for e: Array in played:
			kinds[e[0]] = int(kinds.get(e[0], 0)) + 1
			if e[0] == "sweep" or e[0] == "ring" or float(e[1]) > float(clock[0]) - 0.02:
				continue
			if e[0] == "idle" and starts.any(func(st: float) -> bool: return st >= float(e[3]) and st < float(e[1])):
				continue
			var best: float = INF
			for c: float in cross:
				best = minf(best, absf(c - float(e[1])))
			worst = maxf(worst, best)
		print("mincika ses dt ", snappedf(dt, 0.001), " ", kinds, " en büyük sapma ms ", snappedf(worst * 1000.0, 0.1))
		assert(int(kinds.get("swing", 0)) == 4 and int(kinds.get("sweep", 0)) == 2 and int(kinds.get("ring", 0)) == 2 and int(kinds.get("spin", 0)) >= 10)
		assert(worst < 0.02)
		host.free()


func test_hit_sound_is_limited_per_window() -> void:
	var s: Node2D = Snd.new()
	add_child(s)
	var got: Array = []
	s.set("on_play", func(kind: String, _r: float, _l: float, _p: float) -> void: got.append(kind))
	s.call("begin", [], [], [])
	for i in 6:
		s.call("hit", 0, false)
	assert(got.size() == 1)
	s.call("hit", 1, true)
	assert(got.size() == 2)
	s.free()
