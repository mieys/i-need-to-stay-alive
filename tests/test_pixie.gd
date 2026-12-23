extends Node


const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const PM: GDScript = preload("res://scripts/pixie_math.gd")
const Fx: GDScript = preload("res://scripts/pixie_fx.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const PIXIE := 19
const HP := 600000.0

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player(char_id: int = PIXIE) -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = char_id
	GameManager.selected_character = int(Characters.DEFS[char_id]["skill"])
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(3000.0, 3000.0)
	player.damage_bonus = 200.0
	player.max_health = 1000.0
	player.health = 100.0
	player.item_shield_max = 5000.0
	player.item_shield_hp = 1000.0
	player.level = 20
	return player


func _ally(at: Vector2) -> Node:
	var rp: Node = RemotePlayerScene.instantiate()
	rp.set("peer_id", 5)
	add_child(rp)
	_spawned.append(rp)
	rp.global_position = at
	rp.set("max_health", 1000.0)
	rp.set("health", 100.0)
	rp.set("item_shield_max", 1000.0)
	rp.set("item_shield_hp", 0.0)
	return rp


func _enemy(at: Vector2) -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.global_position = at
	e.set("speed", 0.0)
	e.max_health = HP
	e.health = HP
	_spawned.append(e)
	return e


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
	var def: Dictionary = Characters.DEFS[PIXIE]
	assert(int(def["skill"]) == PM.Q_SKILL_ID and int(def["skill2"]) == PM.E_SKILL_ID and int(def["skill3"]) == PM.R_SKILL_ID, "yetenek kimlikleri")
	for key: String in ["skill_icon", "skill2_icon", "skill3_icon", "passive_icon", "frames", "portrait"]:
		assert(ResourceLoader.exists(str(def[key])), "kaynak var: %s" % str(def[key]))
	for p: String in PM.ICONS + PM.SOUNDS:
		assert(ResourceLoader.exists(p), "kaynak var: %s" % p)
	assert(ResourceLoader.exists("res://assets/ui/portrait_bg/19.png"), "portre zemini var")
	var fr: SpriteFrames = load(str(def["frames"])) as SpriteFrames
	for pre: String in ["idle_", "walk_", "run_", "hurt_", "death_", "downed_", "eat_", "shrug_", "strike_", "chop_", "sit_", PM.CAST_PREFIX, PM.FLY_PREFIX]:
		for d: String in ["down", "left", "right", "up"]:
			assert(fr.has_animation(pre + d) and fr.get_frame_count(pre + d) > 0, "klip var: %s%s" % [pre, d])
	assert(Characters.DISPLAY_ORDER.has(PIXIE) and Characters.BASE_STATS.has(PIXIE) and Characters.LEVEL_GAINS.has(PIXIE), "tablolar")


func test_numbers_scale_without_cap() -> void:
	assert(is_equal_approx(PM.attack_speed(0.0), 0.30) and is_equal_approx(PM.attack_speed(200.0), 0.35) and is_equal_approx(PM.attack_speed(1000.0), 0.55), "Q hızı 40 güçte +%1")
	assert(is_equal_approx(PM.team_damage(0.0), 0.20) and is_equal_approx(PM.team_damage(400.0), 0.25) and is_equal_approx(PM.team_damage(1000.0), 0.325), "R-Q 80 güçte +%1")
	assert(is_equal_approx(PM.hit_bonus(200.0), 10.0), "Q isabet %5")


func test_q_speeds_weapons_and_adds_hit_damage() -> void:
	var player: Node = _make_player()
	var e: Node2D = _enemy(Vector2(3300.0, 3000.0))
	await _phys(2)
	var before: float = player.get_attack_interval_mult()
	player._activate_skill()
	assert(is_equal_approx(player.pixie_attack_speed, 0.35), "saldırı hızı")
	assert(player.get_attack_interval_mult() < before, "aralık kısaldı")
	assert(is_equal_approx(player.skill_timer, 10.0), "tek başınayken %25 uzun")
	BalanceLogScript.tag(&"w:yay")
	var hp0: float = e.health
	e.take_damage(50.0, false, 1.0)
	assert(is_equal_approx(hp0 - float(e.health), 60.0), "silah isabeti +10: %s" % str(hp0 - float(e.health)))
	BalanceLogScript.tag(&"s:pixie_e")
	hp0 = e.health
	e.take_damage(50.0, false, 1.0)
	assert(is_equal_approx(hp0 - float(e.health), 50.0), "yetenek isabetine eklenmez")
	player._process_pixie(10.1)
	assert(player.pixie_attack_speed == 0.0 and player.pixie_hit_bonus == 0.0 and not player.pixie_buffed, "süre bitti")
	assert(is_equal_approx(player.get_attack_interval_mult(), before), "hız geri döndü")
	_cleanup()


func test_e_flight_speed_and_shield() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player.item_shield_regen_delay = 6.0
	var sh: float = player.item_shield_hp
	player._activate_skill2()
	assert(player.item_shield_regen_delay == 0.0, "yenilenme beklemesi sıfır")
	assert(is_equal_approx(player.item_shield_hp - sh, 50.0), "gücün %25'i kalkan, mana harcamaz")
	assert(is_equal_approx(player._current_temp_speed_boost(), 0.25), "%25 hız")
	player._update_animation(false)
	assert(String(player.anim.animation).begins_with("fly_"), "uçuş klibi: %s" % player.anim.animation)
	player._process_pixie(6.3)
	assert(player.pixie_speed_bonus == 0.0, "hız bitti")
	_cleanup()


func _check_hover(host: Node, step: Callable) -> void:
	var sprite: AnimatedSprite2D = host.anim
	var base: Vector2 = host.cadi_base_offset
	var bar_y: float = host.get_node("OverheadBar").y_offset
	sprite.play("fly_right")
	var lifts: Array[float] = []
	for i in 180:
		step.call(1.0 / 60.0)
		if i >= 30:
			lifts.append(base.y - sprite.offset.y)
	assert(lifts.min() > 0.5 and lifts.max() < 9.0, "havada kalır: %.1f..%.1f" % [lifts.min(), lifts.max()])
	assert(lifts.max() - lifts.min() > 5.0, "alçalıp yükselir")
	assert(host.pixie_hover < 0.0, "sırttaki silah da kalkar")
	sprite.play("idle_right")
	for i in 30:
		step.call(1.0 / 60.0)
	assert(sprite.offset == base and is_zero_approx(host.pixie_hover), "yere iner")
	assert(is_equal_approx(host.get_node("OverheadBar").y_offset, bar_y), "can barı yerine döner")


func test_flight_bobs_up_and_down() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player.set_process(false)
	player.set_physics_process(false)
	_check_hover(player, player._process_pixie_hover)
	var rp: Node = _ally(Vector2(3100.0, 3000.0))
	rp.set("character_id", PIXIE)
	rp.set("char_id", PIXIE)
	rp.anim.sprite_frames = load(Characters.DEFS[PIXIE]["frames"])
	rp.set_process(false)
	rp.set_physics_process(false)
	_check_hover(rp, rp._process_pixie_hover_remote)
	_cleanup()


func test_wish_opens_free_and_picks() -> void:
	var player: Node = _make_player()
	await _phys(2)
	var sh: float = player.item_shield_hp
	player._pixie_toggle_wish()
	assert(player._pixie_wish_left > 0.0 and player.skill3_state == "ready" and player.item_shield_hp == sh, "seçim bedelsiz açılır")
	player._pixie_toggle_wish()
	assert(player._pixie_wish_left == 0.0 and player.skill3_state == "ready", "tekrar R kapatır")
	player._pixie_toggle_wish()
	player._process_pixie(PM.R_CHOICE_TIME + 0.1)
	assert(player._pixie_wish_left == 0.0 and player.skill3_state == "ready", "süre dolunca bedelsiz kapanır")
	player._pixie_toggle_wish()
	player._pixie_pick_wish(PM.WISH_POWER)
	assert(player.skill3_state == "active" and player.item_shield_hp < sh, "seçince ulti başlar")
	assert(is_equal_approx(player.pixie_damage_bonus, 0.225), "takım hasarı")
	sh = player.item_shield_hp
	assert(player._has_enough_ability_shield(1.0e9), "yetenekler bedava")
	player._activate_skill()
	assert(player.item_shield_hp == sh, "Q mana harcamadı")
	var e: Node2D = _enemy(Vector2(3300.0, 3000.0))
	await _phys(2)
	BalanceLogScript.tag(&"s:pixie_e")
	var hp0: float = e.health
	e.take_damage(100.0, false, 1.0)
	assert(is_equal_approx(hp0 - float(e.health), 122.5), "yetenek hasarı da artar: %s" % str(hp0 - float(e.health)))
	hp0 = e.health
	e._take_dot_damage(100.0, 1.0, "dot:yanma")
	assert(is_equal_approx(hp0 - float(e.health), 122.5), "süregelen hasar da artar")
	_cleanup()


func test_heal_wish_ticks_every_second() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player.set_process(false)
	player.set_physics_process(false)
	player._pixie_wish = PM.WISH_HEAL
	player._activate_skill3()
	var hp0: float = player.health
	var sh0: float = player.item_shield_hp
	for _i in range(16 * 20):
		player._process_pixie(0.05)
	assert(is_equal_approx(player.health - hp0, 15.0 * 12.0), "tek başına 15 kez %%6 can: %s" % str(player.health - hp0))
	assert(is_equal_approx(player.item_shield_hp - sh0, 15.0 * 24.0), "15 kez %%12 kalkan: %s" % str(player.item_shield_hp - sh0))
	_cleanup()


func test_allies_get_support_and_feed_passive() -> void:
	var player: Node = _make_player()
	var rp: Node = _ally(Vector2(3080.0, 3000.0))
	await _phys(2)
	rp.set("health", 100.0)
	rp.set("max_health", 1000.0)
	rp.set("item_shield_max", 1000.0)
	rp.set("item_shield_hp", 0.0)
	player._activate_skill2()
	assert(is_equal_approx(float(rp.get("item_shield_hp")), 50.0), "dost kalkanı: %s" % str(rp.get("item_shield_hp")))
	assert(is_equal_approx(player.skill2_timer, PM.E_DURATION), "dost varken süre uzamaz")
	assert(is_equal_approx(player.damage_bonus, 210.0) and is_equal_approx(player.get_pixie_joy_power(), 10.0), "neşe +%5")
	player._activate_skill()
	assert(is_equal_approx(player.damage_bonus, 210.0), "yeni yetenek yığmaz, tazeler: %s" % str(player.damage_bonus))
	player._process_pixie(PM.PASSIVE_TIME + 0.1)
	assert(is_equal_approx(player.damage_bonus, 200.0), "neşe bitti")
	var fx: Node = rp.get_node_or_null(Fx.NODE_NAME)
	assert(fx != null and fx.is_showing(PM.E), "dostta efekt var")
	_cleanup()


func test_ally_buff_on_other_character() -> void:
	var player: Node = _make_player(1)
	await _phys(2)
	player.apply_pixie_buff(PM.Q, 400.0, 8.0, false)
	player.apply_pixie_buff(PM.WISH_POWER, 400.0, 12.0, false)
	assert(is_equal_approx(player.pixie_attack_speed, 0.40) and is_equal_approx(player.pixie_hit_bonus, 20.0), "Pixie'nin gücüyle")
	assert(player.pixie_source(PM.Q) == PM.ALLY_SOURCE, "hasar tablosunda dost desteği")
	var kinds: Array = player.get_status_effects().map(func(d: Dictionary) -> String: return str(d["kind"]))
	assert(kinds.has("pixie_q") and kinds.has("pixie_rq"), "rozetler")
	player.is_dead = true
	player._process_pixie(0.01)
	assert(player.pixie_attack_speed == 0.0 and player.pixie_damage_bonus == 0.0, "ölünce biter")
	player.is_dead = false
	_cleanup()


func test_team_damage_table_expires() -> void:
	PM.note_team_damage(77, 0.25, 0.05)
	assert(is_equal_approx(PM.peer_damage(77), 0.25), "kayıt")
	OS.delay_msec(90)
	assert(PM.peer_damage(77) == 0.0, "süre doldu")
