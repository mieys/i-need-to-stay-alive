extends Node

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemoteScript: GDScript = preload("res://scripts/remote_player.gd")
const Leap := preload("res://scripts/korsan_leap.gd")
const KMath := preload("res://scripts/korsan_fx_math.gd")
const CharAnim := preload("res://scripts/char_anim.gd")

var _prev_char_id: int = 1
var _prev_character: int = 1
var _prev_scene: Node = null


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var hits: Array = []
	var pushes: Array = []
	var stun: float = 0.0

	func take_damage(amount: float, _c: bool = false, _s: float = 0.0, _a: bool = false) -> void:
		hits.append(amount)

	func apply_skill_push(dir: Vector2, distance: float, _ult: bool = false) -> void:
		pushes.append([dir, distance])

	func apply_stun(t: float) -> void:
		stun = maxf(stun, t)


func _make_player() -> Node:
	if get_tree().current_scene != self:
		_prev_scene = get_tree().current_scene
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 9
	GameManager.selected_character = 18
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	p.global_position = Vector2(2000.0, 2000.0)
	p.max_health = 100000.0
	p.health = 100000.0
	p.item_shield_max = 1000.0
	p.item_shield_hp = 1000.0
	p.crit_chance_bonus = -p.ABILITY_BASE_CRIT_CHANCE
	p.facing = "right"
	return p


func _enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	return e


func _cleanup() -> void:
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	if get_tree().current_scene == self:
		get_tree().current_scene = _prev_scene
	for c in get_children():
		c.free()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, false, true).timeout


func _wait_leap(p: Node) -> void:
	for i in range(600):
		if not p._korsan_leaping:
			return
		await get_tree().physics_frame


func test_clips_and_height_curve() -> void:
	var sf: SpriteFrames = load("res://assets/characters/korsan_frames.tres")
	for d in CharAnim.DIRECTIONS:
		for prefix in [Leap.SIT_PREFIX, Leap.LAND_PREFIX] + Leap.FLIGHT_PREFIXES:
			assert(sf.has_animation(prefix + d), "klip yok: %s%s" % [prefix, d])
			assert(sf.get_frame_texture(prefix + d, 0) != null, "kare yok: %s%s" % [prefix, d])
		for i in range(3):
			var clip: String = Leap.FLIGHT_PREFIXES[i] + d
			var total: float = 0.0
			for f in range(sf.get_frame_count(clip)):
				total += sf.get_frame_duration(clip, f)
			assert(absf(total / sf.get_animation_speed(clip) - Leap.flight_time(i)) < 0.01, "klip suresi ucus suresine esit: %s" % clip)
	assert(Leap.height(0, 0.5) > Leap.height(0, 0.0) and is_zero_approx(Leap.height(0, 1.0)), "kalkar ve yere iner")
	assert(Leap.height(1, 0.5) < Leap.height(0, 0.5), "sekme daha alcak")


func test_base_leap_flies_over_and_blasts_only_at_takeoff() -> void:
	var p: Node = _make_player()
	var start: Vector2 = p.global_position
	var near: FakeEnemy = _enemy(start + Vector2(-60.0, 0.0))
	var far: FakeEnemy = _enemy(start + Vector2(Leap.DISTANCE + 60.0, 0.0))
	p._korsan_try_leap()
	assert(p._korsan_leaping and not p._korsan_airborne, "once bombaya oturur")
	assert(str(p.anim.animation) == "leapsit_right", "oturma klibi: %s" % p.anim.animation)
	assert(near.hits.is_empty(), "fitil yanarken hasar yok")
	assert(p.item_shield_hp < 1000.0, "kalkan bedeli odenir")
	await _wait(Leap.SIT_TIME + Leap.FLIGHT_TIME * 0.5)
	assert(p._korsan_airborne and p.is_ghost_now(), "havada")
	assert(str(p.anim.animation) == "leap0_right", "ucus klibi: %s" % p.anim.animation)
	assert(p.leap_lift < -40.0 and p.anim.offset.y < -20.0, "govde yukselir: %f" % p.leap_lift)
	assert(not p.is_leap_untargetable(), "gelistirme yokken hedef alinabilir")
	assert(near.hits.size() == 1 and is_equal_approx(near.hits[0], 32.0 + p.damage_bonus), "kalkis hasari: %s" % str(near.hits))
	await _wait_leap(p)
	assert(absf(p.global_position.x - start.x - Leap.DISTANCE) < 2.0, "mesafe: %f" % (p.global_position.x - start.x))
	assert(far.hits.is_empty(), "gelistirme yokken inis patlamaz")
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(is_zero_approx(p.leap_lift), "yere indi: %f" % p.leap_lift)
	_cleanup()


func test_cooldown_and_second_charge() -> void:
	var p: Node = _make_player()
	assert(is_equal_approx(float(p._skill_timing_for(18)["cooldown"]), 12.0))
	p._korsan_try_leap()
	assert(p.korsan_leap_charges == 0 and int(p.get_korsan_leap_charge_state()["max"]) == 1)
	await _wait_leap(p)
	p._korsan_try_leap()
	assert(not p._korsan_leaping, "bekleme surerken kullanilamaz")
	p.apply_skill_evolution("korsan_q2", true)
	assert(p.korsan_leap_charges == 1 and p.get_korsan_leap_max_charges() == 2, "ikinci yuk hemen gelir")
	p._tick_korsan_leap_charges(12.1)
	assert(p.korsan_leap_charges == 2, "yuk 12 sn'de dolar")
	p.apply_skill_evolution("korsan_q4", true)
	assert(is_equal_approx(float(p._skill_timing_for(18)["cooldown"]), 10.2), "bekleme -%15")
	assert(is_equal_approx(Leap.flight_distance(0, true), Leap.DISTANCE * 1.4))
	_cleanup()


func test_hard_landing_pushes_and_untargetable_in_air() -> void:
	var p: Node = _make_player()
	p.apply_skill_evolution("korsan_q1", true)
	p.apply_skill_evolution("korsan_q3", true)
	var far: FakeEnemy = _enemy(p.global_position + Vector2(Leap.DISTANCE + 60.0, 0.0))
	p._korsan_try_leap()
	assert(not p.is_invisible_now(), "otururken hedef alinabilir")
	await _wait(Leap.SIT_TIME + 0.2)
	assert(p.is_invisible_now() and p.is_leap_untargetable(), "havada hedef alinamaz")
	var hp: float = p.health
	var sh: float = p.item_shield_hp
	p.take_damage(500.0)
	assert(p.health >= hp and p.item_shield_hp >= sh, "havada hasar almaz")
	await _wait_leap(p)
	assert(not p.is_invisible_now(), "inince yine hedef")
	assert(far.hits.size() == 1 and far.pushes.size() == 1, "inis patlamasi: %s" % str(far.hits))
	assert((far.pushes[0][0] as Vector2).x > 0.0 and is_equal_approx(far.pushes[0][1], Leap.EVO_PUSH), "disari iter")
	_cleanup()


func test_bouncing_cannonball_lands_three_times() -> void:
	var p: Node = _make_player()
	for id in ["korsan_q1", "korsan_qf"]:
		p.apply_skill_evolution(id, true)
	var start: Vector2 = p.global_position
	var total: float = Leap.DISTANCE * (1.0 + 2.0 * Leap.BOUNCE_DISTANCE_MULT)
	var last: FakeEnemy = _enemy(start + Vector2(total + 140.0, 0.0))
	p._korsan_try_leap()
	var seen: Dictionary = {}
	for i in range(600):
		if not p._korsan_leaping:
			break
		seen[str(p.anim.animation)] = true
		await get_tree().physics_frame
	assert(seen.has("leap0_right") and seen.has("leap1_right") and seen.has("leap2_right"), "uc ucus klibi: %s" % str(seen.keys()))
	assert(absf(p.global_position.x - start.x - total) < 3.0, "toplam yol: %f / %f" % [p.global_position.x - start.x, total])
	assert(last.hits.size() == 1 and is_equal_approx(last.hits[0], (32.0 + p.damage_bonus) * 0.6), "sekme %%60 hasar: %s" % str(last.hits))
	_cleanup()


func test_bomb_waits_for_a_creature_then_explodes() -> void:
	var p: Node = _make_player()
	p._korsan_try_place_bomb()
	var b: Node2D = p._korsan_bombs[0]
	await _wait(1.0)
	assert(is_instance_valid(b) and not b.is_lit(), "yaratik yokken bekler")
	var e: FakeEnemy = _enemy(b.global_position + Vector2(100.0, 0.0))
	await _wait(0.4)
	assert(not b.is_lit(), "patlama alaninda ama ustunde degil: bekler")
	e.global_position = b.global_position + Vector2(10.0, 0.0)
	await _wait(0.2)
	assert(b.is_lit() and e.hits.is_empty(), "basinca fitil yanar")
	await _wait(KMath.BOMB_FUSE_TIME + 0.15)
	assert(e.hits.size() == 1 and p._korsan_bombs.is_empty(), "patlar: %s" % str(e.hits))
	_cleanup()


func test_seventh_bomb_sets_off_the_oldest() -> void:
	var p: Node = _make_player()
	for i in range(6):
		p.korsan_bomb_charges = 3
		p._korsan_try_place_bomb()
	var oldest: Node2D = p._korsan_bombs[0]
	p.korsan_bomb_charges = 3
	p._korsan_try_place_bomb()
	assert(p._korsan_bombs.size() == 6 and not p._korsan_bombs.has(oldest), "en fazla 6")
	assert(oldest.is_queued_for_deletion(), "en eski patladi")
	_cleanup()


func test_takeoff_chains_nearby_bombs() -> void:
	var p: Node = _make_player()
	p._korsan_try_place_bomb()
	p._cast_root_left = 0.0
	p._korsan_try_leap()
	await _wait_leap(p)
	assert(p._korsan_bombs.is_empty(), "kalkis patlamasi alandaki bombayi da patlatir")
	_cleanup()


func test_bomb_evolutions_moved_to_e() -> void:
	var p: Node = _make_player()
	p.apply_skill_evolution("korsan_e3", true)
	p.apply_skill_evolution("korsan_e4", true)
	p._korsan_try_place_bomb()
	var e: FakeEnemy = _enemy(p.global_position + Vector2(KMath.BOMB_RADIUS * 1.2, 0.0))
	p.korsan_explode_bomb(p._korsan_bombs[0])
	assert(e.hits.size() == 1 and is_equal_approx(e.stun, 1.0), "genis alan + sersemletme: %s %f" % [str(e.hits), e.stun])
	_cleanup()


func test_leap_interrupted_by_death_cleans_up() -> void:
	var p: Node = _make_player()
	p._korsan_try_leap()
	await _wait(Leap.SIT_TIME + 0.2)
	p.is_downed = true
	await _wait(Leap.FLIGHT_TIME)
	assert(not p._korsan_leaping and not p._korsan_airborne, "dusunce ucus biter")
	_cleanup()


func test_remote_copy_shows_bombs_and_air_state() -> void:
	if get_tree().current_scene != self:
		_prev_scene = get_tree().current_scene
		get_tree().current_scene = self
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	rp.set("char_id", 9)
	add_child(rp)
	rp.korsan_bomb_event("add", 1, Vector2(100.0, 100.0))
	assert(rp._korsan_bomb_copies.size() == 1, "bomba kopyasi")
	var copy: Node = rp._korsan_bomb_copies[1]
	rp.korsan_bomb_event("lit", 1, Vector2.ZERO)
	assert(copy.is_lit(), "fitil yanar")
	rp.korsan_bomb_event("gone", 1, Vector2.ZERO)
	assert(rp._korsan_bomb_copies.is_empty() and copy.is_queued_for_deletion(), "patlayinca kalkar")
	rp.update_position_and_anim_from_net(Vector2.ZERO, "leap0_right")
	assert(rp._korsan_airborne and rp.is_ghost_now() and not rp.is_leap_untargetable(), "havada")
	rp._evolutions["korsan_q3"] = true
	assert(rp.is_leap_untargetable(), "gelistirmeyle hedef alinamaz")
	rp.update_position_and_anim_from_net(Vector2.ZERO, "idle_right")
	assert(not rp._korsan_airborne)
	_cleanup()


func test_bomb_is_lowered_from_the_hands_to_the_ground() -> void:
	var p: Node = _make_player()
	for f: String in KMath.PLACE_FACINGS:
		assert(p.anim.sprite_frames.has_animation("place_" + f), "place_" + f)
		var put: AtlasTexture = p.anim.sprite_frames.get_frame_texture("place_" + f, 0)
		var lift: AtlasTexture = p.anim.sprite_frames.get_frame_texture("pickup_" + f, 3)
		assert(put.region == lift.region and put.atlas == lift.atlas, "eller havada başlar: " + f)
		assert(KMath.place_carry_offset(f, 0.0).y < KMath.place_carry_offset(f, 0.18).y, "önce yukarıda: " + f)
		assert(KMath.place_carry_offset(f, 1.0).is_zero_approx(), "sonunda yerde: " + f)
	p._korsan_try_place_bomb()
	var b: Node2D = p._korsan_bombs[0]
	assert(b.is_carried() and not b._anim.visible, "önce elde")
	assert(b.global_position.is_equal_approx(p.global_position + (KMath.PLACE_GROUND["right"] as Vector2)))
	await _wait(KMath.PLACE_GROUND_TIME + KMath.PLACE_BLEND + 0.1)
	assert(not b.is_carried() and b._anim.visible and b._held == null, "yere kondu")
	assert(b._anim.z_index == b.FRONT_Z, "önündeki bomba bacakların önünde çizilir")
	p.global_position += Vector2(0.0, 60.0)
	await _wait(0.1)
	assert(b._anim.z_index == 0, "Flint uzaklaşınca normal sıraya döner")
	_cleanup()
