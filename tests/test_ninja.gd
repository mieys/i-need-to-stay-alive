extends Node

## NİNJA (id 20): Q zehirli duman + görünmezlik kararması, E gölge kesiği + geri ışınlanma, R shuriken halkası, pasif shuriken, evrimler, uzak oyuncu.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const NM: GDScript = preload("res://scripts/ninja_math.gd")
const Fx: GDScript = preload("res://scripts/ninja_fx.gd")
const Gas: GDScript = preload("res://scripts/ninja_gas.gd")
const Ring: GDScript = preload("res://scripts/ninja_ring.gd")
const BackMount: GDScript = preload("res://scripts/weapon_back_mount.gd")
const CA: GDScript = preload("res://scripts/char_anim.gd")
const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const NINJA := 20
const HP := 600000.0

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = NINJA
	GameManager.selected_character = int(Characters.DEFS[NINJA]["skill"])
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
	e.set("anchored", true)
	e.max_health = hp
	e.health = hp
	_spawned.append(e)
	return e


func _lost(e: Node2D) -> float:
	return HP - float(e.health)


func _phys(n: int) -> void:
	for _i in range(n):
		await get_tree().physics_frame


func _until(cond: Callable, sec: float) -> bool:
	var left: int = int(sec * 60.0)
	while left > 0:
		if cond.call():
			return true
		left -= 1
		await get_tree().physics_frame
	return bool(cond.call())


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in get_children():
		if n.get_script() in [Gas, Ring] or n is Sprite2D:
			n.free()
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_definition_and_clips() -> void:
	var def: Dictionary = Characters.DEFS[NINJA]
	assert(int(def["skill"]) == NM.Q_SKILL_ID and int(def["skill2"]) == NM.E_SKILL_ID and int(def["skill3"]) == NM.R_SKILL_ID, "yetenek kimlikleri 66/67/68")
	for key: String in ["skill_icon", "skill2_icon", "skill3_icon", "passive_icon", "frames", "portrait"]:
		assert(ResourceLoader.exists(str(def[key])), "kaynak var: %s" % str(def[key]))
	assert(ResourceLoader.exists("res://assets/ui/portrait_bg/20.png"), "portre arka planı var")
	var fr: SpriteFrames = load(str(def["frames"])) as SpriteFrames
	for pre: String in ["idle_", "walk_", "run_", "hurt_", "death_", "downed_", "eat_", "shrug_", "strike_", "chop_", "sit_", "dash_", "odak_", NM.BOMB_PREFIX, NM.SLASH_PREFIX, NM.POWER_PREFIX]:
		for d: String in ["down", "left", "right", "up"]:
			assert(fr.has_animation(pre + d) and fr.get_frame_count(pre + d) > 0, "klip var: %s%s" % [pre, d])
	for pre: String in [NM.BOMB_PREFIX, NM.SLASH_PREFIX, NM.POWER_PREFIX]:
		assert(CA.is_action_anim(pre + "left"), "aksiyon klibi: %s" % pre)
	for key: StringName in NM.SOUNDS:
		assert(ResourceLoader.exists(NM.sound_path(key)), "ses var: %s" % key)
	assert(SkillEvolutions.slot_list(NINJA, "skill").size() == 5 and SkillEvolutions.slot_list(NINJA, "skill2").size() == 5 and SkillEvolutions.slot_list(NINJA, "skill3").size() == 3, "evrim sayıları")
	assert(Characters.DISPLAY_ORDER.has(NINJA), "seçim ekranında var")


func test_e_cuts_wide_always_crits_and_returns() -> void:
	var player: Node = _make_player()
	var from: Vector2 = player.global_position
	var path: Node2D = _enemy(from + Vector2(80.0, 30.0))
	var tip: Node2D = _enemy(from + Vector2(200.0, 0.0))
	var behind: Node2D = _enemy(from + Vector2(-90.0, 0.0))
	await _phys(2)
	player._ninja_press("skill2")
	assert(await _until(func() -> bool: return not player._ninja_busy, 2.0), "hamle bitti")
	await _phys(2)
	var crit: float = 100.0 * (player.ABILITY_BASE_CRIT_DAMAGE + player.crit_damage_bonus)
	assert(absf(player.global_position.x - from.x - NM.E_DISTANCE) < 3.0, "150 ileri: %s" % (player.global_position - from))
	assert(is_equal_approx(_lost(path), crit) and is_equal_approx(_lost(tip), crit), "kritik ve bir kez: %s %s / %s" % [_lost(path), _lost(tip), crit])
	assert(_lost(behind) == 0.0, "arkadaki kesilmedi")
	assert(player.skill2_state == "active" and is_instance_valid(player._ninja_shadow), "gölge bekliyor")
	player._ninja_press("skill2")
	assert(player.global_position.x > from.x + 100.0, "ilk 1 saniyede çift basış geri ışınlamaz")
	player._toggle_opened_msec["skill2"] = -1000000
	player._ninja_press("skill2")
	assert(player.global_position.distance_to(from) < 0.5, "gölgesine döndü")
	assert(player.skill2_state == "cooldown" and player.skill2_timer < NM.E_COOLDOWN and player.skill2_timer > NM.E_COOLDOWN - 2.0, "bekleme atılıştan sayılır: %s" % player.skill2_timer)
	assert(is_equal_approx(_lost(path), crit), "dönüş hasar vermez")
	_cleanup()


func test_e_shadow_expires_after_four_seconds() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player._ninja_press("skill2")
	await _until(func() -> bool: return not player._ninja_busy, 2.0)
	assert(await _until(func() -> bool: return player.skill2_state == "cooldown", 5.0), "gölge 4 sn sonra gitti")
	assert(player._ninja_shadow_at == Vector2.INF and absf(player.skill2_timer - 6.0) < 0.3, "kalan bekleme 6: %s" % player.skill2_timer)
	_cleanup()


func test_q_hides_darkens_and_poisons_once() -> void:
	var player: Node = _make_player()
	var near: Node2D = _enemy(player.global_position + Vector2(45.0, 5.0))
	var far: Node2D = _enemy(player.global_position + Vector2(330.0, 0.0))
	await _phys(2)
	player._ninja_press("skill")
	assert(player._ninja_busy and String(player.anim.animation) == "bomb_right", "bombayı vuruyor: %s" % player.anim.animation)
	assert(player.stealth_vision_amount() == 0.0, "vurmadan kararma yok")
	assert(await _until(func() -> bool: return player._ninja_hidden, 2.0), "dumanda görünmez")
	assert(player.is_invisible and player.is_invisible_now() and player.stealth_vision_amount() == 1.0, "ekran kararması Felix'teki gibi açık")
	var hp0: float = player.health
	player.take_damage(50.0, null)
	assert(player.health == hp0, "görünmezken hasar almaz")
	await _phys(270)
	assert(absf(_lost(near) - 100.0 * NM.Q_POISON_AP) < 1.0, "4 sn'de %%200: %s" % _lost(near))
	assert(_lost(far) == 0.0, "uzaktaki zehirlenmedi")
	player.global_position += Vector2(500.0, 0.0)
	await _phys(20)
	assert(not player.is_invisible and player.stealth_vision_amount() == 0.0, "dumandan çıkınca görünür")
	assert(await _until(func() -> bool: return player.skill_state == "cooldown", 4.0), "beklemeye geçti")
	assert(absf(player.skill_timer - NM.Q_COOLDOWN) < 0.3, "14 sn bekleme: %s" % player.skill_timer)
	assert(await _until(func() -> bool: return not is_instance_valid(player._ninja_gas), 3.0), "duman dağıldı")
	assert(is_equal_approx(player.modulate.a, 1.0), "saydamlık geri geldi")
	_cleanup()


func test_gas_drifts_toward_run_direction() -> void:
	var player: Node = _make_player()
	await _phys(2)
	var g: Node2D = Gas.spawn(player, player.global_position, Vector2.LEFT, 5, 1.0, NM.Q_GAS_TIME)
	await _phys(20)
	var a: Vector2 = g.call("center")
	assert(bool(g.call("covers", a)), "merkez dolu")
	await _phys(150)
	var b: Vector2 = g.call("center")
	assert(b.x < a.x - 30.0 and absf(b.y - a.y) < 20.0, "rüzgar yöne savuruyor: %s" % (b - a))
	_cleanup()


func test_r_ring_hits_out_and_back() -> void:
	var player: Node = _make_player()
	var c: Vector2 = player.global_position
	var foe: Node2D = _enemy(c + NM.slot_offset(0, NM.R_COUNT) * 0.62 + Vector2(0.0, -2.0))
	await _phys(2)
	player._ninja_press("skill3")
	var ring: Node2D = player._ninja_ring
	assert(ring != null and ring.call("star_count") == 8, "8 shuriken")
	await _phys(40)
	assert(ring.get("phase") == Ring.HANG, "havada asılı")
	assert(is_equal_approx(_lost(foe), 150.0), "giderken %%150: %s" % _lost(foe))
	for s: Dictionary in ring.get("_stars"):
		assert(absf((s["p"] as Vector2).distance_to(c + Ring.LIFT) - NM.R_RADIUS) < 3.0, "tek daire")
	player._toggle_opened_msec["skill3"] = -1000000
	player._ninja_press("skill3")
	assert(player.skill3_state == "cooldown" and absf(player.skill3_timer - NM.R_COOLDOWN) < 0.2, "15 sn bekleme")
	assert(await _until(func() -> bool: return not is_instance_valid(ring), 2.0), "geri döndü")
	assert(is_equal_approx(_lost(foe), 300.0), "dönerken bir daha %%150: %s" % _lost(foe))
	_cleanup()


func test_r_returns_by_itself() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player._ninja_press("skill3")
	assert(await _until(func() -> bool: return player.skill3_state == "cooldown", 5.0), "4 sn sonra kendiliğinden")
	_cleanup()


func test_passive_throws_every_fifteen_kills() -> void:
	var player: Node = _make_player()
	var a: Node2D = _enemy(player.global_position + Vector2(120.0, 0.0))
	var b: Node2D = _enemy(player.global_position + Vector2(240.0, 0.0))
	await _phys(2)
	for _i in range(NM.PASSIVE_KILLS - 1):
		player._ninja_on_kill()
	await _phys(20)
	assert(player.get_ninja_kills() == 14 and _lost(a) == 0.0, "14'te atmaz")
	player._ninja_on_kill()
	await _phys(80)
	assert(player.get_ninja_kills() == 0, "sayaç sıfırlandı")
	assert(is_equal_approx(_lost(a), 100.0) and is_equal_approx(_lost(b), 100.0), "delip geçti: %s %s" % [_lost(a), _lost(b)])
	player._ninja_press("skill3")
	await _phys(30)
	for _i in range(NM.PASSIVE_KILLS):
		player._ninja_on_kill()
	await _phys(20)
	assert(player._ninja_ring.call("star_count") == 9, "havadaki halkaya katıldı")
	_cleanup()


func test_evolution_numbers() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player.skill_evolutions = {"ninja_q3": true, "ninja_q4": true, "ninja_e3": true, "ninja_r2": true}
	assert(is_equal_approx(float(player._skill_timing_for(NM.Q_SKILL_ID)["cooldown"]), 10.0), "Q bekleme 10")
	assert(is_equal_approx(float(player._skill_timing_for(NM.Q_SKILL_ID)["duration"]), NM.Q_SLAM_TIME + 8.0), "Q duman 8 sn")
	assert(is_equal_approx(float(player._skill2_timing_for(NM.E_SKILL_ID)["cooldown"]), 7.0), "E bekleme 7")
	assert(is_equal_approx(float(player._skill3_timing_for(NM.R_SKILL_ID)["cooldown"]), 11.0), "R bekleme 11")
	player.skill_evolutions = {"ninja_r1": true, "ninja_rf": true, "ninja_ef": true}
	var foe: Node2D = _enemy(player.global_position + Vector2(0.0, 60.0))
	player._ninja_press("skill2")
	await _until(func() -> bool: return not player._ninja_busy, 2.0)
	var before: float = _lost(foe)
	player._toggle_opened_msec["skill2"] = -1000000
	player._ninja_press("skill2")
	assert(_lost(foe) > before, "gölgeye dönüşte keser")
	player._ninja_press("skill3")
	assert(player._ninja_ring.call("star_count") == 11 and player._ninja_ring.get("orbit") == true, "11 shuriken ve dönen halka")
	await _phys(60)
	assert(float(player._ninja_ring.get("_turn")) > 0.3, "halka dönüyor")
	_cleanup()


func test_teardown_mid_skill_is_safe() -> void:
	for slot: String in ["skill", "skill2", "skill3"]:
		var player: Node = _make_player()
		await _phys(2)
		player._ninja_press(slot)
		await _phys(3)
		player.free()
		await _phys(30)
		_cleanup()


func test_down_clears_everything() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player._ninja_press("skill3")
	await _phys(30)
	player._ninja_press("skill")
	assert(await _until(func() -> bool: return player._ninja_hidden, 2.0), "gizli")
	player.is_downed = true
	player._ninja_end_all()
	assert(not player.is_invisible and player._ninja_ring == null and player.modulate.a == 1.0 and player.stealth_vision_amount() == 0.0, "düşünce temizlendi")
	_cleanup()


func test_back_weapon_stays_behind_drawn_katana() -> void:
	var player: Node = _make_player()
	await _phys(2)
	var back := Sprite2D.new()
	player.add_child(back)
	var icon := Sprite2D.new()
	icon.texture = load("res://assets/fx/ninja/shuriken.png")
	player.add_child(icon)
	BackMount.place(back, player, icon, BackMount.pose(0, "up", Vector2.ZERO, 0.0, ""), Vector2.ONE, 0.0, true)
	assert(back.get_index() < player.anim.get_index(), "arkadan bakışta silah katananın arkasında")
	_cleanup()


func test_remote_player_mirrors_every_event() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var rp: Node2D = RemotePlayerScene.instantiate()
	rp.set("char_id", NINJA)
	add_child(rp)
	_spawned.append(rp)
	await _phys(2)
	(rp.get("anim") as AnimatedSprite2D).sprite_frames = load(NM.FRAMES_PATH)
	(rp.get("anim") as AnimatedSprite2D).animation = &"idle_right"
	var at: Vector2 = rp.global_position
	Fx.remote_event(rp, "slam", at, {"f": "right"})
	Fx.remote_event(rp, "gas", at, {"d": Vector2.RIGHT, "s": 7, "z": 1.0, "l": 6.0})
	Fx.remote_event(rp, "dash", at, {"t": at + Vector2(150, 0), "d": Vector2.RIGHT, "w": 1.0})
	Fx.remote_event(rp, "ring", at, {"n": 8, "o": false})
	Fx.remote_event(rp, "ring_add", at, {})
	Fx.remote_event(rp, "stray", at, {"d": Vector2.UP})
	Fx.remote_event(rp, "cuts", at, {"p": PackedVector2Array([at])})
	var st: Dictionary = rp.get_meta(&"ninja_fx")
	var ring: Node2D = st["ring"]
	assert(is_instance_valid(st["shadow"]), "uzakta gölge var")
	assert(ring.get("authoritative") == false and ring.call("star_count") == 9, "uzakta halka var, hasar vermez")
	await _phys(30)
	Fx.remote_event(rp, "back", at, {"f": at + Vector2(150, 0), "c": true, "w": 1.0})
	Fx.remote_event(rp, "ring_back", at, {})
	assert(await _until(func() -> bool: return not is_instance_valid(ring), 2.0), "uzak halka döndü")
	Fx.remote_event(rp, "bozuk", Vector2.INF, {})
	_cleanup()
