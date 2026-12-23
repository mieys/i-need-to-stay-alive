extends Node

## PEMBE / CAM PERİSİ (roster id 16, madde 975): Q Pembe Cam (3 yüklü duvar), E Süper Uçuş (Diken salvoları), R Kristal Işın (gerçek hasar
## hattı). Pasif henüz yok (kullanıcı kararı bekleniyor). Kapsam: tanım + sprite sözleşmesi, player.gd mekanikleri, duvarın canı /
## vekilleri / kırılması (pembe_wall.gd + network_manager.gd), görsel sürücü (pembe_fx.gd) kasterde hasar verir, kuklada vermez.

const EnemyProjectileScene: PackedScene = preload("res://scenes/enemy_projectile.tscn")
const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const CameraShakeTest := preload("res://scripts/camera_shake.gd")
const PembeArmorFx := preload("res://scripts/pembe_armor_fx.gd")
const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const PembeFxScript := preload("res://scripts/pembe_fx.gd")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const PM: GDScript = preload("res://scripts/pembe_math.gd")
const CA: GDScript = preload("res://scripts/char_anim.gd")
const PEMBE := 16
const HP := 600000.0

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = PEMBE
	GameManager.selected_character = int(Characters.DEFS[PEMBE]["skill"])
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(3000.0, 3000.0)
	player.damage_bonus = 100.0
	player.crit_chance_bonus = -10.0 ## yetenek kritiği kapalı: hasar miktarları tam ölçülsün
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


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for g: String in ["pembe_walls", "pembe_wall_targets"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			if is_instance_valid(n):
				n.free()
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _phys(n: int) -> void:
	for _i in range(n):
		await get_tree().physics_frame


func _walls() -> Array:
	var out: Array = []
	for n: Node in get_tree().get_nodes_in_group("pembe_walls"):
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			out.append(n)
	return out


# ------------------------------------------------------------------ tanım / sayfalar

func test_definition_and_clips() -> void:
	var def: Dictionary = Characters.DEFS[PEMBE]
	assert(int(def["skill"]) == PM.FLIGHT_SKILL_ID and int(def["skill2"]) == PM.WALL_SKILL_ID and int(def["skill3"]) == PM.R_SKILL_ID, "yetenek kimlikleri 54/55/56")
	for key: String in ["skill_icon", "skill2_icon", "skill3_icon", "passive_icon", "frames", "portrait"]:
		assert(ResourceLoader.exists(str(def[key])), "kaynak var: %s" % str(def[key]))
	var fr: SpriteFrames = load(str(def["frames"])) as SpriteFrames
	for d: String in ["down", "left", "right", "up"]:
		for pre: String in ["idle_", "walk_", "run_", "hurt_", "death_", "shrug_", PM.FLY_ANIM_PREFIX, PM.FLY_HOVER_PREFIX, PM.RIN_PREFIX, PM.RFORM_PREFIX, PM.ROUT_PREFIX, "push_", PM.WALL_HOLD_PREFIX]:
			assert(fr.has_animation(pre + d) and fr.get_frame_count(pre + d) > 0, "klip var: %s%s" % [pre, d])
	assert(fr.get_animation_loop("flyh_down") and fr.get_animation_loop("rform_down") and not fr.get_animation_loop("rin_down"), "süzülme/form döngü, kalkış tek sefer")
	## E 3. sürüm (madde 996): boşta dik süzülme (flyh_, 8 kare salınım), el itişi (fly_) yalnız salvoda TEK sefer; eğik klip YOK
	assert(fr.get_frame_count("flyh_down") == PM.FLY_BOB.size() and absf(fr.get_animation_speed("flyh_down") - PM.E_HOVER_FPS) < 0.01, "süzülme klibi")
	assert(not fr.get_animation_loop("fly_down") and fr.get_frame_count("fly_down") == PM.E_PUSH_FRAMES and absf(fr.get_animation_speed("fly_down") - PM.E_PUSH_FPS) < 0.01, "tek itiş")
	for d: String in ["down", "left", "right", "up"]:
		assert(not fr.has_animation("flyl_" + d) and not fr.has_animation("flyr_" + d), "eğik uçuş klibi kalmadı: %s" % d)
		assert(PM.fly_clip(d, true) == PM.FLY_ANIM_PREFIX + d and PM.fly_clip(d, false) == PM.FLY_HOVER_PREFIX + d, "klip seçimi")
		assert((PM.HANDS[d] as Array).size() == 2 and PM.DISC_POS.has(d), "el / cam disk noktası: %s" % d)
	assert(CA.is_action_anim("push_left"), "push_ aksiyon klibi (bitmeden yürümeye geçmez, kukla da sonuna kadar oynatır)")
	assert(ResourceLoader.exists("res://assets/fx/pembe/diken_16.png"), "bıçak sayfası")
	assert(is_equal_approx(PM.WORLD_TEXEL, 2.2368375 * EntityScale.SIZE * 0.5), "efekt pikseli = karakter pikseli")
	for tag: String in ["s:pembe_cam", "s:pembe_diken", "s:pembe_isin"]:
		assert(FileAccess.get_file_as_string("res://scripts/damage_stats.gd").contains('"%s"' % tag), "hasar istatistiği etiketi: %s" % tag)


# ------------------------------------------------------------------ E: Pembe Cam (madde 1006: Q<->E takası)

func test_q_three_charges_cost_and_recharge() -> void:
	var player: Node = _make_player()
	var state: Dictionary = player.get_pembe_wall_charge_state()
	assert(int(state["charges"]) == 3 and int(state["max"]) == 3, "3 yükle başlar")
	for i in 3:
		player._pembe_try_wall()
	assert(_walls().size() == 3 and player.pembe_q_charges == 0, "3 duvar, yük bitti: %d" % _walls().size())
	assert(is_equal_approx(player.item_shield_hp, 1000.0 - 3.0 * 60.0), "her duvar temel bedel (%%4 + 20): %s" % player.item_shield_hp)
	assert(player.skill2_state == "ready", "standart makine hazırda kalır (asıl kısıt yük)")
	player._pembe_try_wall()
	assert(_walls().size() == 3, "yük yokken duvar yok")
	assert(is_equal_approx(player._pembe_q_recharge_time(), PM.Q_RECHARGE * (1.0 - player.get_cooldown_reduction())), "yük başına 8 sn")
	player._process_pembe_q_charges(player._pembe_q_recharge_time() + 0.01)
	assert(player.pembe_q_charges == 1, "8 sn'de bir yük dolar")
	state = player.get_pembe_wall_charge_state()
	assert(state["fraction"] < 0.05 and state["remaining"] > 0.0, "sıradaki yük dolmaya başladı: %s" % state)
	_cleanup()


func test_q_direction_follows_movement_then_facing() -> void:
	var player: Node = _make_player()
	assert(player._pembe_wall_dir().is_equal_approx(Vector2.RIGHT), "durağanken baktığı yön")
	player._pembe_steer(Vector2(1.0, 0.9).normalized(), 0.016)
	assert(player._pembe_wall_dir().is_equal_approx(Vector2(1.0, 1.0).normalized()), "yürürken hareket yönü (8 yöne): %s" % player._pembe_wall_dir())
	_cleanup()


func test_wall_sweeps_once_and_blocks() -> void:
	var player: Node = _make_player()
	var feet: Vector2 = player.to_global(PM.FEET_LOCAL)
	var e: Node2D = _enemy(feet + Vector2(26.0, 0.0))
	await _phys(2)
	player._pembe_try_wall()
	var wall: Node = _walls()[0]
	assert(is_equal_approx(float(wall.hp_max), 100.0 * PM.WALL_HP_RATIO), "duvar canı %%400 SG: %s" % wall.hp_max)
	assert(bool(wall.authoritative) and bool(wall.block_authority), "tekli oyunda tek kopya iki rolü taşır")
	await _phys(40)
	assert(is_equal_approx(_lost(e), 100.0 * PM.WALL_DAMAGE_RATIO), "süpürme bir kez %%150 SG: %s" % _lost(e))
	var c: Vector2 = wall.global_position + wall._center_art * PM.WORLD_TEXEL
	assert((e.global_position - c).dot(Vector2.RIGHT) > PM.WALL_THICK * 0.5 * PM.WORLD_TEXEL, "yaratık duvarın önünde kaldı")
	_cleanup()


func test_wall_hold_charges_reach_and_mana() -> void:
	## E basılı tutulur: Freya kilitli durur, menzil süreyle uzar, bırakınca duvar o menzile gider, mana menzille artar (en az normal bedel).
	var player: Node = _make_player()
	assert(is_equal_approx(PM.wall_cost_mult(PM.WALL_D1), 1.0) and is_equal_approx(PM.wall_cost_mult(PM.WALL_REACH_MAX), PM.WALL_COST_MAX_MULT), "bedel 1x -> 3x")
	assert(PM.wall_cost_mult(100.0) < PM.wall_cost_mult(120.0), "her mesafe için daha çok mana")
	Input.action_press("skill2")
	player._pembe_begin_charge()
	assert(player._pembe_charging and player._skill_keys_blocked() and _walls().is_empty(), "basılıyken şarj, duvar yok, öbür yetenekler kapalı")
	assert(is_equal_approx(player.item_shield_hp, 1000.0), "basılıyken mana harcanmaz")
	player._update_animation(false)
	assert(str(player.anim.animation) == PM.WALL_HOLD_PREFIX + "right", "el ileri pozu: %s" % str(player.anim.animation))
	assert(player.get_pembe_net_state()[3] == 1 and player.pembe_fx_state()[3] == true, "el parıltısı durumu öbür oyunculara gider")
	player._process_pembe_charge(PM.WALL_CHARGE_TIME * 0.5)
	var half: float = player._pembe_wall_reach
	assert(player._hold_bar != null and player._hold_bar.visible and is_equal_approx(player._hold_bar._ratio, 0.5), "basılı tutma çubuğu yarı dolu")
	assert(is_equal_approx(half, lerpf(PM.WALL_D1, PM.WALL_REACH_MAX, 0.5)), "yarı süre yarı menzil: %s" % half)
	assert(is_equal_approx(float(player.pembe_wall_aim()[1]), half), "gösterge aynı menzili okur")
	player._pembe_steer(Vector2.UP, 0.1)
	assert((player.pembe_wall_aim()[0] as Vector2).is_equal_approx(Vector2.UP) and player.facing == "up", "yön tuşu yerinde çevirir")
	Input.action_release("skill2")
	player._process_pembe_charge(0.016)
	assert(not player._pembe_charging and _walls().size() == 1 and player.pembe_q_charges == 2, "bırakınca tek duvar, bir yük")
	assert(player._hold_bar.visible and not player._hold_bar._holding, "bırakınca çubuk kısa süre solarak kalır")
	player._hold_bar._process(player._hold_bar.LINGER + player._hold_bar.FADE_OUT + 0.05)
	assert(not player._hold_bar.visible, "çubuk söner")
	assert(is_equal_approx(player.item_shield_hp, 1000.0 - 60.0 * PM.wall_cost_mult(half)), "mana menzile göre: %s" % player.item_shield_hp)
	var wall: Node2D = _walls()[0]
	assert(is_equal_approx(float(wall.reach), half) and wall.global_position.is_equal_approx(player.to_global(PM.FEET_LOCAL) + Vector2.UP * half * PM.WORLD_TEXEL), "duvar gösterilen yere gider")
	## mana yetmeyen mesafeye uzamaz
	player.item_shield_hp = 90.0
	Input.action_press("skill2")
	player._pembe_begin_charge()
	player._process_pembe_charge(PM.WALL_CHARGE_TIME)
	assert(player._pembe_wall_reach < PM.WALL_REACH_MAX and player._has_enough_ability_shield(60.0 * PM.wall_cost_mult(player._pembe_wall_reach)), "menzil manayla sınırlı")
	## sersemleme iptal eder: duvar yok, mana ve yük durur
	player.is_stunned = true
	player._process_pembe_charge(0.016)
	assert(not player._pembe_charging and _walls().size() == 1 and player.pembe_q_charges == 2 and is_equal_approx(player.item_shield_hp, 90.0), "iptal bedelsiz")
	assert(not player._hold_bar.visible, "iptalde çubuk hemen kapanır")
	player.is_stunned = false
	player.item_shield_hp = 10.0
	player._pembe_begin_charge()
	assert(not player._pembe_charging, "en az bedel yoksa başlamaz")
	Input.action_release("skill2")
	_cleanup()


func test_far_wall_carries_enemies_on_its_path() -> void:
	var player: Node = _make_player()
	var feet: Vector2 = player.to_global(PM.FEET_LOCAL)
	var near: Node2D = _enemy(feet + Vector2(30.0, 0.0))
	var mid: Node2D = _enemy(feet + Vector2(PM.WALL_REACH_MAX * 0.6 * PM.WORLD_TEXEL, 10.0))
	await _phys(2)
	player._pembe_wall_reach = PM.WALL_REACH_MAX
	player._pembe_try_wall(Vector2.RIGHT)
	var wall: Node2D = _walls()[0]
	await _phys(70)
	for e: Node2D in [near, mid]:
		assert(is_equal_approx(_lost(e), 100.0 * PM.WALL_DAMAGE_RATIO), "yoldaki her yaratık bir kez vurulur: %s" % _lost(e))
		assert(e.global_position.x > wall.global_position.x, "duvarın önüne taşındı: %s / %s" % [e.global_position.x, wall.global_position.x])
	_cleanup()


func test_wall_glass_reads_fresh_screen() -> void:
	## RECT kopya 4.7.2'de bölgeyi yenilemiyor (madde 556): arkadaki karakter camda görünmüyordu.
	var wall: Node = NetworkManager.spawn_pembe_wall(self, 0, 321, Vector2.DOWN, Vector2(5000.0, 5000.0), 50.0, false, false)
	assert(wall._bbc.copy_mode == BackBufferCopy.COPY_MODE_VIEWPORT, "cam taze ekran kopyası okur")
	assert(is_equal_approx(float(wall.reach), PM.WALL_D1), "menzil verilmezse en kısa")
	_cleanup()


func test_wall_depth_covers_character_behind_it() -> void:
	## Duvar oyuncunun (z 1) üstünde ya da altında: arkasındaysa duvar z 2 (önde), önündeyse z 0 (oakley/totem kuralı).
	var d := Vector2.DOWN
	var n: Vector2 = PM.wall_normal(d)
	assert(PM.wall_hides_feet(Vector2(0, -8), 4.0, d, n, 48.0, 26.0, 0.0, PM.WALL_THICK), "yatay duvarın kuzeyinde: örter")
	assert(not PM.wall_hides_feet(Vector2(0, 8), 4.0, d, n, 48.0, 26.0, 0.0, PM.WALL_THICK), "güneyinde: örtmez")
	assert(not PM.wall_hides_feet(Vector2(0, -40), 4.0, d, n, 48.0, 26.0, 0.0, PM.WALL_THICK), "tepesinin üstünde: örtüşme yok")
	assert(not PM.wall_hides_feet(Vector2(70, -8), 4.0, d, n, 48.0, 26.0, 0.0, PM.WALL_THICK), "ucun dışında: örtmez")
	var player: Node = _make_player()
	player.facing = "down"
	await _phys(2)
	player._pembe_try_wall()
	var wall: Node2D = _walls()[0]
	await _phys(40)
	var c: Vector2 = wall.global_position + wall._center_art * PM.WORLD_TEXEL
	var p2 := player as Node2D
	var feet_off: float = float(wall.DepthScript.FEET_OFFSET)
	for case: Array in [[-40.0, wall.DEPTH_Z, "duvar tepesinin de üstünde: örtüşme yok"], [-8.0, wall.DEPTH_FRONT_Z, "hemen arkasında (kuzeyinde): duvar önde"],
			[8.0, wall.DEPTH_Z, "önünde (güneyinde): duvar geride"]]:
		p2.global_position = Vector2(c.x, c.y + float(case[0]) * PM.WORLD_TEXEL - feet_off)
		wall._update_depth()
		assert(wall.z_index == int(case[1]), "oyuncu %s, z %d" % [case[2], wall.z_index])
	assert(is_equal_approx(float(wall.get_meta("_foot_local")), wall._center_art.y * PM.WORLD_TEXEL), "sıralama ayağı = duvar merkezi")
	_cleanup()


func test_wall_proxies_take_hits_and_break() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	var wall: Node = NetworkManager.spawn_pembe_wall(self, 0, 99, Vector2.RIGHT, Vector2(5000.0, 5000.0), 50.0, false, true)
	await get_tree().process_frame
	var proxies: Array = get_tree().get_nodes_in_group("pembe_wall_targets")
	assert(proxies.size() >= 2, "host kopyasında vekil hedefler: %d" % proxies.size())
	assert(NetworkManager._find_pembe_wall(0, 99) == wall, "kopya (sahip, kimlik) ile bulunur")
	proxies[0].take_damage(20.0, null)
	assert(is_equal_approx(float(wall.hp), 30.0) and not wall.is_broken(), "vekile vuruş duvarın canından düşer")
	proxies[1].take_damage(40.0, null)
	assert(wall.is_broken() and get_tree().get_nodes_in_group("pembe_wall_targets").is_empty(), "can bitince kırılır, vekiller hedef olmaktan çıkar")
	## uzak kopya: host'un kırılma yayını (tekli oyunda _from_host doğru) kopyayı kırar
	var copy: Node = NetworkManager.spawn_pembe_wall(self, 5, 7, Vector2.UP, Vector2(5200.0, 5000.0), 50.0, false, false)
	assert(get_tree().get_nodes_in_group("pembe_wall_targets").is_empty(), "host olmayan kopyada vekil yok")
	NetworkManager.broadcast_pembe_wall_break(5, 7)
	assert(copy.is_broken(), "kırılma yayını kopyayı kırar")
	## süre: yerine oturduktan 10 sn sonra çözülür
	var w3: Node = NetworkManager.spawn_pembe_wall(self, 0, 100, Vector2.LEFT, Vector2(5400.0, 5000.0), 50.0, false, true)
	w3._process(PM.WALL_TRAVEL + 0.01)
	w3._process(PM.WALL_LIFE - 0.1)
	assert(w3.is_solid(), "10 sn dolmadan duruyor")
	w3._process(0.2)
	assert(not w3.is_solid(), "10 sn sonra çözülmeye başlar")
	w3._process(PM.WALL_EXPIRE_TIME)
	assert(w3.is_queued_for_deletion(), "çözülünce silinir")
	_cleanup()


# ------------------------------------------------------------------ Q: Süper Uçuş (madde 1006)

func test_flight_glass_disc_and_trail() -> void:
	var player: Node = _make_player()
	player.skill_state = "ready"
	player._activate_skill()
	player._update_animation(true)
	player._process_pembe(0.016)
	var driver: Node = player.get_node_or_null("PembeFxDriver")
	driver._process(PM.DISC_IN)
	var disc: Node2D = player.anim.get_node_or_null("PembeDisc")
	assert(disc != null and disc.visible and disc.show_behind_parent, "cam disk karakterin arkasında, ayağının altında")
	assert(is_equal_approx(PM.disc_grow(PM.DISC_IN), 1.0) and is_equal_approx(PM.disc_grow(0.0), 0.0), "disk sıfırdan büyür")
	var feet: Vector2 = player.to_global(PM.FEET_LOCAL)
	assert(disc.global_position.distance_to(feet) < 10.0 * disc.global_scale.x and disc.global_position.y < feet.y, "disk ayak hizasında, yerden yukarıda: %s / %s" % [disc.global_position, feet])
	assert(driver.trail.visible and driver.trail.z_index == 0, "iz yerde")
	for _i in 10:
		player.global_position += Vector2(8.0, 0.0)
		driver._process(0.05)
	var tail: Vector2 = driver._trail_at(driver._t - PM.DISC_TRAIL_SPAN)
	var head: Vector2 = driver._hist[driver._hist.size() - 1][1]
	assert(head.x - tail.x > 60.0 and absf(head.y - tail.y) < 0.01, "iz geride kalır: %s -> %s" % [tail, head])
	player._end_pembe_flight()
	driver._process(PM.DISC_OUT * 0.5)
	assert(disc.visible, "biterken söner, bir anda kaybolmaz")
	driver._process(PM.DISC_OUT)
	assert(not disc.visible and not driver.trail.visible and float(driver.disc_light.get("glow_energy")) == 0.0, "uçuş bitince disk, iz, ışık yok")
	_cleanup()


func test_e_flight_speed_clip_and_blades() -> void:
	var player: Node = _make_player()
	player.skill_state = "ready"
	player._activate_skill()
	assert(player._pembe_e_active and player.skill_state == "active", "uçuş (standart skill makinesi, Q yuvası)")
	assert(is_equal_approx(player._skill_duration, PM.E_DURATION) and is_equal_approx(player.skill_speed_multiplier, 1.0 + PM.E_SPEED_BONUS), "6 sn, +%30 hız")
	player._update_animation(true)
	assert(str(player.anim.animation) == PM.FLY_HOVER_PREFIX + "right", "hedef yokken el itmez, süzülür: %s" % str(player.anim.animation))
	assert(player.pembe_salvo_interval() <= PM.E_SALVO + 0.0001 and player.pembe_salvo_interval() >= PM.E_SALVO_MIN, "salvo aralığı")
	assert(is_equal_approx(PM.E_SALVO_SHOTS / PM.E_SALVO, 10.0), "saniyede 10 bıçak (eski akışla aynı hasar)")
	var e: Node2D = _enemy(player.global_position + Vector2(120.0, 0.0))
	var far: Node2D = _enemy(player.global_position + Vector2(PM.E_RANGE + 200.0, 0.0))
	await _phys(2)
	player._process_pembe(0.016)
	var driver: Node = player.get_node_or_null("PembeFxDriver")
	assert(driver != null, "görsel sürücü kuruldu")
	for _i in 20:
		driver._process(0.05)
	var per: float = 100.0 * PM.E_BLADE_RATIO
	## 1 sn: salvolar 0,15 / 0,45 / 0,75 sn -> 9 bıçak çıkar (son salvonun bıçakları varmamış olabilir)
	assert(_lost(e) >= per * 6.0 and _lost(e) <= per * 9.0 and is_equal_approx(fmod(_lost(e), per), 0.0), "kasterde salvolar hasar verir (%%30 SG): %s" % _lost(e))
	assert(_lost(far) == 0.0, "menzil dışı vurulmaz")
	## yüz hedefe döner, ters yöne uçarken bile (hedef solda, karakter sağa bakıyor/uçuyor)
	var left_e: Node2D = _enemy(player.global_position + Vector2(-90.0, 10.0))
	driver.aim_target = left_e
	player.facing = "right"
	player._pembe_face_aim()
	assert(player.facing == "left", "yüz salvo hedefine: %s" % player.facing)
	assert(PM.aim_facing(Vector2(10.0, 9.0), "down") == "down" and PM.aim_facing(Vector2(-10.0, 1.0), "right") == "left", "çaprazda titremez")
	## el itişi yalnız salvoda: yeni salvo -> fly_ baştan (tek sefer), itiş bitince süzülme; yana uçarken de DİK (eğik klip yok)
	player.velocity = Vector2(200.0, 0.0)
	var seq0: int = int(driver.push_seq)
	assert(seq0 > 0, "hedef varken salvo sayacı arttı")
	player._pembe_face_aim()
	player._update_animation(true)
	assert(str(player.anim.animation) == PM.FLY_ANIM_PREFIX + player.facing, "salvoda el itişi: %s" % str(player.anim.animation))
	driver.push_seq = seq0 + 1
	player.anim.set_frame_and_progress(3, 0.5)
	player._pembe_face_aim()
	player._update_animation(true)
	assert(player.anim.frame == 0, "yeni salvoda itiş baştan")
	player._pembe_push_end_msec = 0
	player._pembe_face_aim()
	player._update_animation(true)
	assert(str(player.anim.animation) == PM.FLY_HOVER_PREFIX + player.facing, "itiş bitince süzülme, eğik değil: %s" % str(player.anim.animation))
	assert(PM.push_time(PM.E_SALVO) <= PM.E_SALVO and PM.push_time(PM.E_SALVO_MIN) < PM.E_SALVO_MIN, "itiş salvo aralığına sığar")
	e.queue_free()
	left_e.queue_free()
	far.queue_free()
	await _phys(1)
	var seq1: int = int(driver.push_seq)
	for _i in 20:
		driver._process(0.05)
	assert(int(driver.push_seq) == seq1, "hedef yokken salvo / el hareketi yok")
	player.velocity = Vector2.ZERO
	player._end_skill_effects()
	assert(not player._pembe_e_active and is_equal_approx(player.skill_speed_multiplier, 1.0), "inince hız normale döner")
	_cleanup()


# ------------------------------------------------------------------ R: Kristal Işın

func test_r_invulnerable_steers_and_ticks_true_damage() -> void:
	var player: Node = _make_player()
	player.skill3_state = "ready"
	player._activate_skill3()
	assert(player._pembe_r_active and is_equal_approx(player._skill3_duration, PM.R_DURATION), "8 sn ışın")
	var hp0: float = player.health
	player.take_damage(50.0, null)
	player.apply_stun(1.0)
	assert(is_equal_approx(player.health, hp0) and not player.is_stunned, "ışında hasar görmez, sersemlemez")
	assert(player._pembe_anim_clip() == PM.RIN_PREFIX + "right", "kalkış klibi")
	player._pembe_r_t = 1.0
	assert(player._pembe_anim_clip() == PM.RFORM_PREFIX + "right", "form klibi")
	player.skill3_timer = 0.2
	assert(player._pembe_anim_clip() == PM.ROUT_PREFIX + "right", "iniş klibi")
	player.skill3_timer = 5.0
	player._pembe_steer(Vector2.UP, 1.0)
	assert(is_equal_approx(player._pembe_r_angle, -PM.R_TURN_RATE), "yön tuşu ışını yavaşça çevirir: %s" % player._pembe_r_angle)
	player._pembe_steer(Vector2.UP, 10.0)
	assert(is_equal_approx(player._pembe_r_angle, -PI / 2.0) and player.facing == "up", "yüz ışına döner")
	player._pembe_r_angle = 0.0
	player.facing = "right"
	player._pembe_r_next_tick = 100.0 ## beklerken gerçek _process tik atmasın (tikler aşağıda elle)
	var origin: Vector2 = player.global_position + PM.chest_offset("right")
	var on_line: Node2D = _enemy(origin + Vector2(1500.0, 0.0))
	var near_line: Node2D = _enemy(origin + Vector2(400.0, 3.0))
	var off_line: Node2D = _enemy(origin + Vector2(300.0, 160.0))
	var behind: Node2D = _enemy(origin + Vector2(-300.0, 0.0))
	await _phys(2)
	player._pembe_beam_tick()
	var per: float = 100.0 * PM.R_DAMAGE_RATIO
	assert(is_equal_approx(_lost(on_line), per) and is_equal_approx(_lost(near_line), per), "hat boyunca her hedef %%220 SG: %s %s" % [_lost(on_line), _lost(near_line)])
	assert(_lost(off_line) == 0.0 and _lost(behind) == 0.0, "hat dışı / arkası vurulmaz")
	## tam süre: ilk tik 0,6 sn, sonra 0,5 sn'de bir, inişe kadar -> 15 tik
	on_line.health = HP
	player._pembe_r_t = 0.0
	player._pembe_r_next_tick = PM.R_FIRST_TICK
	CameraShakeTest.set_strength_override(1.0)
	CameraShakeTest.reset()
	for _i in 160:
		player._process_pembe(0.05)
	assert(CameraShakeTest.trauma >= PM.R_SHAKE - 0.001, "ışın açıkken ekran hafif sarsılır: %s" % CameraShakeTest.trauma)
	CameraShakeTest.set_strength_override(-1.0)
	CameraShakeTest.reset()
	assert(is_equal_approx(_lost(on_line), per * 15.0), "8 sn'de 15 tik: %s" % (_lost(on_line) / per))
	player._end_skill3_effects()
	assert(not player._pembe_r_active, "bitince iner")
	_cleanup()


func test_r_hits_raised_body_and_marks_every_target() -> void:
	var player: Node = _make_player()
	player._pembe_r_angle = 0.0
	var origin: Vector2 = player.global_position + PM.chest_offset("right")
	var raised: Node2D = (load("res://scenes/creatures/enemy_balkabagi1.tscn") as PackedScene).instantiate()
	add_child(raised)
	_spawned.append(raised)
	raised.set("speed", 0.0)
	raised.max_health = HP
	raised.health = HP
	var lift: float = raised.get_aim_lift()
	var half_w: float = PM.R_BEAM_W * 0.5 * PM.WORLD_TEXEL
	var reach: float = half_w + PM.R_HIT_PAD + float(raised.get("_body_radius")) * 0.5
	assert(lift > reach, "gövdesi ayağından yukarıda bir yaratık: %s / %s" % [lift, reach])
	raised.global_position = origin + Vector2(400.0, lift)
	var far_below: Node2D = _enemy(origin + Vector2(700.0, 260.0))
	var crowd: Array[Node2D] = []
	for i in 30:
		crowd.append(_enemy(origin + Vector2(60.0 + i * 18.0, 0.0)))
	await _phys(2)
	raised.global_position = origin + Vector2(400.0, lift)
	var hit: Array = PM.beam_targets(get_tree(), origin, 0.0, half_w)
	assert(hit.has(raised), "gövdesi ışında olan yaratık vurulur")
	assert(not hit.has(far_below), "ışının çok altındaki vurulmaz")
	var drv: Node = PembeFxScript.ensure_driver(player)
	await _phys(1)
	drv._r_angle_shown = 0.0
	drv._scan_dis_targets()
	assert(drv._dis_targets.size() == hit.size() and hit.size() >= 31, "vurulan her yaratık parçacık alır: %s / %s" % [drv._dis_targets.size(), hit.size()])
	assert(PembeFxScript.dis_rate(PembeFxScript.R_DIS_MAX) * PembeFxScript.R_DIS_MAX * 0.475 <= PembeFxScript.R_DIS_CAP, "kalabalıkta parçacık sınırı aşılmaz")
	_cleanup()


func test_r_evolutions_push_focus_true_damage() -> void:
	var list: Array = SkillEvolutions.slot_list(PEMBE, "skill3")
	assert(list.size() == 4 and bool(list[3].get("final", false)) and str(list[3]["id"]) == "pembe_rf", "R: 3 evrim + final (madde 989)")
	var player: Node = _make_player()
	var cd0: float = float(player._skill3_timing_for(56)["cooldown"])
	player.skill_evolutions["pembe_r2"] = true
	assert(is_equal_approx(float(player._skill3_timing_for(56)["cooldown"]), cd0 * PM.EVO_R_CD_MULT), "Odak: 130 -> 100 sn")
	player._pembe_r_angle = 0.0
	player.facing = "right"
	var origin: Vector2 = player.global_position + PM.chest_offset("right")
	var shielded: Node2D = _enemy(origin + Vector2(400.0, 0.0))
	shielded.set("item_shield_max", 1000000.0)
	shielded.set("item_shield_hp", 1000000.0)
	shielded.set("shield_protection", 0.5)
	await _phys(2)
	var per: float = 100.0 * PM.R_DAMAGE_RATIO
	player._pembe_beam_tick()
	assert(_lost(shielded) < per - 1.0, "temel ışın gerçek hasar DEĞİL: kalkan emer (%s)" % _lost(shielded))
	shielded.health = HP
	player.skill_evolutions["pembe_rf"] = true
	player._pembe_beam_tick()
	assert(is_equal_approx(_lost(shielded), per), "Saf Kristal: gerçek hasar kalkanı deler (%s)" % _lost(shielded))
	var x0: float = shielded.global_position.x
	player.skill_evolutions["pembe_r1"] = true
	player._pembe_beam_tick()
	await _phys(20)
	assert(shielded.global_position.x > x0 + 5.0, "İtici Işın: ışın yönünde itilir (%s -> %s)" % [x0, shielded.global_position.x])
	_cleanup()


func test_q_evolutions_thick_sharp_explode() -> void:
	assert(is_equal_approx(PM.wall_hp(100.0, true), 600.0) and is_equal_approx(PM.wall_hp(100.0), 400.0), "Kalın Cam: %400 -> %600")
	var player: Node = _make_player()
	var e1: Node2D = _enemy(player.global_position + Vector2(200.0, 0.0))
	await _phys(2)
	player._pembe_on_wall_sweep(e1)
	assert(is_equal_approx(_lost(e1), 150.0), "temel çarpma %%150: %s" % _lost(e1))
	e1.health = HP
	player.skill_evolutions["pembe_e2"] = true
	player._pembe_on_wall_sweep(e1)
	assert(is_equal_approx(_lost(e1), 220.0), "Keskin Kenar %%220: %s" % _lost(e1))
	e1.health = HP
	var far: Node2D = _enemy(player.global_position + Vector2(900.0, 0.0))
	await _phys(2)
	player._pembe_on_wall_end(null, e1.global_position + Vector2(10.0, 0.0), 60.0)
	assert(is_equal_approx(_lost(e1), 200.0) and _lost(far) == 0.0, "Patlayan Cam: çevresine %%200, uzağa yok: %s %s" % [_lost(e1), _lost(far)])
	assert(e1.get("is_stunned") == true or e1.get("is_frozen") == true, "Patlayan Cam: 1 sn sersemletir")
	_cleanup()


func test_q_evolutions_stun_and_absorb() -> void:
	## Sersemleten Çarpma (pembe_e3, madde 986)
	var player: Node = _make_player()
	var e1: Node2D = _enemy(player.global_position + Vector2(200.0, 0.0))
	await _phys(2)
	player._pembe_on_wall_sweep(e1)
	assert(e1.get("is_stunned") != true, "q3 yokken sersemletme yok")
	e1.health = HP
	player.skill_evolutions["pembe_e3"] = true
	player._pembe_on_wall_sweep(e1)
	assert(e1.get("is_stunned") == true or e1.get("is_frozen") == true, "Sersemleten Çarpma: süpürülen yaratık sersemler")
	_cleanup()
	## Q duvarı HER ZAMAN yaratık mermisini yutar (madde 986, 2026-12-06 tabana taşındı); pembe_e4 artık Cam Prizma
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	var plain: Node = NetworkManager.spawn_pembe_wall(self, 0, 201, Vector2.RIGHT, Vector2(7000.0, 5000.0), 100.0, false, true)
	var wall: Node = NetworkManager.spawn_pembe_wall(self, 0, 202, Vector2.RIGHT, Vector2(9000.0, 5000.0), 100.0, false, true)
	var amp_wall: Node = NetworkManager.spawn_pembe_wall(self, 0, 203, Vector2.RIGHT, Vector2(11000.0, 5000.0), 100.0, false, true,
		Callable(), false, Callable(), true)
	await get_tree().process_frame
	var c: Vector2 = wall.global_position + wall._center_art * PM.WORLD_TEXEL
	var pc: Vector2 = plain.global_position + plain._center_art * PM.WORLD_TEXEL
	var PW: GDScript = load("res://scripts/pembe_wall.gd")
	assert(PW.absorbing_wall(get_tree(), pc - Vector2(40.0, 0.0), pc, 2.0) == plain, "temel duvar da mermi yutar")
	assert(PW.absorbing_wall(get_tree(), c - Vector2(40.0, 0.0), c, 2.0) == wall, "dilimin içindeki mermi yutulur")
	await get_tree().physics_frame
	assert(PW.absorbing_wall(get_tree(), c - Vector2(60.0, 0.0), c + Vector2(60.0, 0.0), 2.0) == wall, "hızlı mermi duvarın içinden atlayamaz")
	await get_tree().physics_frame
	assert(PW.absorbing_wall(get_tree(), c + Vector2(-60.0, 300.0), c + Vector2(60.0, 300.0), 2.0) == null, "duvarın ucundan geçen yutulmaz")
	var shot: Node2D = EnemyProjectileScene.instantiate()
	shot.direction = Vector2.RIGHT
	shot.damage = 30.0
	add_child(shot)
	shot.global_position = c - Vector2(60.0, 0.0)
	await _phys(40)
	assert(not is_instance_valid(shot), "duvara çarpan mermi söner")
	assert(is_equal_approx(float(wall.hp), 70.0) and not wall.is_broken(), "mermi hasarı duvarın canından: %s" % wall.hp)
	## Cam Prizma (pembe_e4): amp'li duvardan geçen dost yetenek atışı %15 güçlenir
	var ac: Vector2 = amp_wall.global_position + amp_wall._center_art * PM.WORLD_TEXEL
	assert(is_equal_approx(PW.skill_amp(get_tree(), pc - Vector2(40.0, 0.0), pc), 1.0), "q4 yokken duvar atışı güçlendirmez")
	assert(is_equal_approx(PW.skill_amp(get_tree(), ac - Vector2(60.0, 0.0), ac + Vector2(60.0, 0.0)), 1.15), "Cam Prizma: duvardan geçen atış +%15")
	assert(is_equal_approx(PW.skill_amp(get_tree(), ac + Vector2(-60.0, 300.0), ac + Vector2(60.0, 300.0)), 1.0), "duvarın yanından geçen atış güçlenmez")
	var copy_shot: Node2D = EnemyProjectileScene.instantiate()
	copy_shot.direction = Vector2.RIGHT
	copy_shot.damage = 30.0
	copy_shot.set_meta("network_spawned", true)
	add_child(copy_shot)
	copy_shot.global_position = c - Vector2(60.0, 0.0)
	await _phys(40)
	assert(not is_instance_valid(copy_shot) and is_equal_approx(float(wall.hp), 70.0), "MP görsel kopyası söner ama can düşürmez")
	_cleanup()


const EA: GDScript = preload("res://scripts/enemy_abilities.gd")
const Bridge: GDScript = preload("res://scripts/enemy_world/enemy_world_bridge.gd")


func _settled_wall(id: int, feet: Vector2, hp: float) -> Node2D:
	var wall: Node2D = NetworkManager.spawn_pembe_wall(self, 0, id, Vector2.RIGHT, feet, hp, false, true)
	await _phys(50)
	return wall


func test_wall_stops_every_flying_skill_shot() -> void:
	var player: Node = _make_player()
	var p2 := player as Node2D
	var wall: Node2D = await _settled_wall(301, p2.global_position, 100000.0)
	var c: Vector2 = wall.global_position + wall._center_art * PM.WORLD_TEXEL
	p2.global_position = c - Vector2(30.0, 0.0)
	var from: Vector2 = c + Vector2(90.0, 0.0)
	var dir := Vector2.LEFT
	var shots: Array = [["creature_shot", {"style": "spear"}], ["creature_shot", {"style": "spit", "acid": 5.0}], ["creature_shot", {"style": "crystal"}],
		["bone", {}], ["fireball", {}], ["boss_spell", {}], ["demon_fire", {}], ["worm_acid", {}],
		["kardes_shot", {"style": "arrow"}], ["kardes_shot", {"style": "fireball", "kind": "fireball", "splash": 20.0}], ["kardes_shot", {"style": "ice", "kind": "kardes_frost"}]]
	for s: Array in shots:
		var data: Dictionary = (s[1] as Dictionary).duplicate()
		data["dir"] = dir
		data["speed"] = 240.0
		var hp0: float = float(player.health) + float(player.item_shield_hp)
		var wall0: float = float(wall.hp)
		var shot: Node2D = EA.spawn_world_fx(get_tree(), str(s[0]), from, data, true, null, 30.0)
		var min_x: float = INF
		for _i in 60:
			await get_tree().physics_frame
			if not is_instance_valid(shot):
				break
			min_x = minf(min_x, shot.global_position.x)
		assert(min_x > c.x - 4.0, "%s duvarın arkasına geçti: %s / %s" % [s, min_x, c.x])
		assert(is_equal_approx(float(wall.hp), wall0 - 30.0), "%s hasarı duvara: %s" % [s, wall0 - float(wall.hp)])
		assert(float(player.health) + float(player.item_shield_hp) >= hp0 - 0.01, "%s oyuncuya hasar verdi" % [s])
	## duvara yapışık yaratığın namlusu duvarın içinden / ötesinden başlasa da yutulur
	var near0: float = float(wall.hp)
	EA.spawn_world_fx(get_tree(), "bone", c - Vector2(8.0, 0.0), {"dir": dir, "speed": 240.0}, true, null, 30.0)
	await _phys(20)
	assert(is_equal_approx(float(wall.hp), near0 - 30.0), "yapışık atış da duvarda kalır")
	_cleanup()


func test_wall_cuts_beams() -> void:
	var player: Node = _make_player()
	var p2 := player as Node2D
	var feet: Vector2 = p2.global_position
	for s: Array in [["laser", {"length": 400.0}], ["banshee_wave", {"length": 400.0, "width": 40.0}], ["medusa_gaze", {"length": 400.0, "angles": [PI]}]]:
		for wall_hp: float in [100000.0, 10.0]:
			var wall: Node2D = NetworkManager.spawn_pembe_wall(self, 0, 310, Vector2.RIGHT, feet, wall_hp, false, true)
			await _phys(2)
			var c: Vector2 = wall.global_position
			p2.global_position = c - Vector2(16.0, 0.0)
			var data: Dictionary = (s[1] as Dictionary).duplicate()
			data.merge({"dir": Vector2.LEFT, "warn": 1.0, "fire": 0.3})
			var hp0: float = float(player.health) + float(player.item_shield_hp)
			var beam: Node2D = EA.spawn_world_fx(get_tree(), str(s[0]), c + Vector2(120.0, 0.0), data, true, null, 30.0)
			await _phys(50)
			var l: float = float(beam._lens[0]) if s[0] == "medusa_gaze" else float(beam._length)
			assert(l > 80.0 and l < 120.0, "%s uyarısı duvarda biter: %s" % [s[0], l])
			await get_tree().create_timer(1.2).timeout
			assert(float(player.health) + float(player.item_shield_hp) >= hp0 - 0.01, "%s duvarın arkasındakini vurdu (duvar canı %s)" % [s[0], wall_hp])
			if wall_hp > 30.0:
				assert(is_equal_approx(float(wall.hp), wall_hp - 30.0), "%s hasarı bir kez duvara: %s" % [s[0], wall_hp - float(wall.hp)])
			else:
				assert(not is_instance_valid(wall) or wall.is_broken(), "%s zayıf duvarı kırar" % s[0])
			if is_instance_valid(wall):
				wall.free()
			await _phys(2)
	_cleanup()


func test_pushed_keep_attacking_blocked_hit_for_two_seconds_then_walk_around() -> void:
	var player: Node = _make_player()
	var p2 := player as Node2D
	var feet: Vector2 = player.to_global(PM.FEET_LOCAL)
	var pushed: Node2D = _enemy(feet + Vector2(26.0, 0.0))
	await _phys(2)
	player._pembe_try_wall(Vector2.RIGHT)
	var wall: Node2D = _walls()[0]
	wall.hp = 100000.0
	wall.hp_max = 100000.0
	await _phys(50)
	var c: Vector2 = wall.global_position + wall._center_art * PM.WORLD_TEXEL
	pushed.teleport_to(c + Vector2(60.0, 0.0))
	await _phys(20)
	assert(wall.attackers.has(pushed.get_instance_id()), "itilen yaratık duvarın saldırganı")
	var pt: Node2D = Bridge.target_of(get_tree(), pushed)
	assert(pt != null and pt.is_in_group("pembe_wall_targets"), "itilen yaratık duvara yönelir: %s" % pt)
	pushed.teleport_to(c + Vector2(400.0, 0.0))
	await _phys(60)
	var wall_hp: float = float(wall.hp)
	var late: Array[Node2D] = []
	for y: float in [0.0, 25.0]:
		var e: Node2D = _enemy(c + Vector2(90.0, y))
		e.set("speed", 90.0)
		late.append(e)
	var crossed: Dictionary = {}
	var held: Dictionary = {}
	var aimed: Dictionary = {}
	for f in 480:
		p2.set("health", 100000.0)
		await get_tree().physics_frame
		for e: Node2D in late:
			if wall.attackers.has(e.get_instance_id()):
				held[e] = int(held.get(e, 0)) + 1
				var t: Node2D = Bridge.target_of(get_tree(), e)
				if t != null and t.is_in_group("pembe_wall_targets"):
					aimed[e] = true
			var rel: Vector2 = e.global_position - c
			if rel.x < -10.0 and not crossed.has(e):
				crossed[e] = f
	for e: Node2D in late:
		var secs: float = float(held.get(e, 0)) / float(Engine.physics_ticks_per_second)
		assert(absf(secs - PM.WALL_BLOCK_TIME) < 0.15, "önü kesilen 2 sn duvarda kalır: %s" % secs)
		assert(aimed.has(e), "o sürede duvarı hedef alır")
		assert(not wall.attackers.has(e.get_instance_id()), "sonra vazgeçer")
		assert(Bridge.target_of(get_tree(), e) == p2, "yeniden oyuncuya yönelir")
	assert(crossed.size() == late.size(), "hepsi duvarın çevresinden dolaştı: %d" % crossed.size())
	assert(float(wall.hp) < wall_hp, "önü kesilenler duvara vurdu: %s" % wall.hp)
	assert(wall.attackers.has(pushed.get_instance_id()), "itilen yaratık vazgeçmez")
	_cleanup()


func test_wall_ends_and_ranged_enemies_are_not_blocked() -> void:
	var player: Node = _make_player()
	await _phys(2)
	player._pembe_try_wall(Vector2.RIGHT)
	var wall: Node2D = _walls()[0]
	wall.hp = 100000.0
	wall.hp_max = 100000.0
	await _phys(50)
	var c: Vector2 = wall.global_position + wall._center_art * PM.WORLD_TEXEL
	var hl: float = float(wall._shape["hl"]) * PM.WORLD_TEXEL
	var mid: Node2D = _enemy(c + Vector2(50.0, -hl * 0.4))
	var edge: Node2D = _enemy(c + Vector2(50.0, hl * 0.95))
	var shooter: Node2D = _enemy(c + Vector2(50.0, hl * 0.4))
	shooter.set("is_ranged", true)
	await _phys(3)
	var spots: Array = [[mid, -hl * 0.4], [edge, hl * 0.95], [shooter, hl * 0.4]]
	for f in 20:
		for s: Array in spots:
			if f < 2 or not wall.attackers.has((s[0] as Node).get_instance_id()):
				s[0].teleport_to(c + Vector2(4.0, float(s[1])))
		await get_tree().physics_frame
	assert(wall.attackers.has(mid.get_instance_id()), "yüzüne toslayan yakın dövüşçü durur")
	assert(not wall.attackers.has(edge.get_instance_id()), "ucuna değen kayıp geçer")
	assert(not wall.attackers.has(shooter.get_instance_id()), "menzilli durmaz")
	await _phys(130)
	assert(not wall.attackers.has(mid.get_instance_id()), "2 sn sonra bırakır")
	for f in 20:
		mid.teleport_to(c + Vector2(4.0, -hl * 0.4))
		await get_tree().physics_frame
	assert(not wall.attackers.has(mid.get_instance_id()), "aynı duvarda ikinci kez takılmaz")
	_cleanup()


func test_e_evolutions_echo_and_crystal_heart() -> void:
	## Kristal Kalp (pembe_q3, madde 987): bıçak öldürmesi başına %1 can, uçuş başına en çok %15
	var player: Node = _make_player()
	player.max_health = 1000.0
	player.health = 500.0
	var mult: float = float(player.heal_power_mult())
	var victims: Array = []
	for i in 20:
		victims.append(_enemy(player.global_position + Vector2(120.0 + 30.0 * i, 200.0)))
	await _phys(2)
	victims[0].health = 1.0
	player._pembe_on_blade_hit(victims[0])
	assert(is_equal_approx(float(player.health), 500.0), "evrim yokken can yok: %s" % player.health)
	player.skill_evolutions["pembe_q3"] = true
	player._skill_pembe_flight()
	for i in range(1, 20):
		if is_instance_valid(victims[i]):
			victims[i].health = 1.0
			player._pembe_on_blade_hit(victims[i])
		if i == 1:
			assert(is_equal_approx(float(player.health), 500.0 + 10.0 * mult), "öldürme başına %%1: %s" % player.health)
	assert(is_equal_approx(float(player.health), 500.0 + 150.0 * mult), "uçuş başına en çok %%15: %s" % player.health)
	_cleanup()
	## Cam Yankısı (pembe_q2): Q duvarından geçen bıçak ikiye ayrılır
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	player = _make_player()
	var wall: Node = NetworkManager.spawn_pembe_wall(self, 0, 301, Vector2.RIGHT, player.global_position + Vector2(200.0, 0.0), 100.0, false, true)
	await get_tree().process_frame
	var c: Vector2 = wall.global_position + wall._center_art * PM.WORLD_TEXEL
	var t1: Node2D = _enemy(c + Vector2(150.0, 0.0))
	var t2: Node2D = _enemy(c + Vector2(50.0, 40.0))
	await _phys(2)
	var drv: Node = PembeFxScript.ensure_driver(player)
	var blade := {"from": c - Vector2(100.0, 0.0), "target": t1, "to": c + Vector2(150.0, 0.0), "t": 0.0, "T": 1.0, "sg": 1.0}
	drv._blades = [blade.duplicate()]
	drv._process_blades(0.5)
	assert(drv._blades.size() == 1, "evrim yokken ayrılmaz")
	player.skill_evolutions["pembe_q2"] = true
	drv._blades = [blade.duplicate()]
	drv._process_blades(0.5)
	assert(drv._blades.size() == 2 and drv._blades[1]["target"] == t2, "duvardan geçen bıçak ikiye ayrılır, ikinci bıçak başka yaratığa: %d" % drv._blades.size())
	drv._process_blades(0.3)
	assert(drv._blades.size() <= 2, "bir bıçak yalnız bir kez ayrılır")
	_cleanup()


func test_e_evolution_flying_fortress() -> void:
	## Uçan Kale (pembe_q4, madde 988): uçarken gelen hasar %20 az - can + kalkan düşüşüyle ölçülür
	var player: Node = _make_player()
	player.max_health = 100000.0
	var hit := func() -> float:
		player.health = 100000.0
		player.item_shield_hp = 0.0
		player._last_damage_taken_at_msec = -100000 ## temas kilidi (CONTACT_DAMAGE_IFRAME_MS)
		player.take_damage(100.0, null)
		return 100000.0 - float(player.health) - float(player.item_shield_hp)
	player._pembe_e_active = true
	var base: float = hit.call()
	assert(base > 0.0, "hasar alındı: %s" % base)
	player.skill_evolutions["pembe_q4"] = true
	var cut: float = hit.call()
	assert(is_equal_approx(cut, base * 0.8), "uçarken %%20 az: %s -> %s" % [base, cut])
	player._pembe_e_active = false
	assert(is_equal_approx(hit.call(), base), "uçmuyorken tam hasar")
	_cleanup()


func test_r_evolution_pink_terror() -> void:
	## Pembe Dehşet (pembe_r3, madde 989): ışın başlarken haritadaki tüm yaratıklar 3 sn korkar (boss hariç), ışın açıkken ekran pembe
	var PT: GDScript = load("res://scripts/pembe_screen_tint.gd")
	var player: Node = _make_player()
	var near: Node2D = _enemy(player.global_position + Vector2(100.0, 0.0))
	var far: Node2D = _enemy(player.global_position + Vector2(4000.0, 3000.0))
	var boss: Node2D = _enemy(player.global_position + Vector2(-3000.0, 0.0))
	boss.set("is_boss", true)
	await _phys(2)
	player._skill_pembe_beam()
	assert(far.get("is_feared") != true, "evrim yokken korku yok")
	player._end_pembe_beam()
	player.skill_evolutions["pembe_r3"] = true
	player._skill_pembe_beam()
	assert(near.get("is_feared") == true and far.get("is_feared") == true, "haritadaki tüm yaratıklar korkar (uzaktaki de)")
	assert(is_equal_approx(float(far.get("_fear_timer")), PM.EVO_R_FEAR_TIME), "3 sn")
	assert(boss.get("is_feared") != true, "boss korkmaz")
	var tint: CanvasLayer = PT.new()
	add_child(tint)
	_spawned.append(tint)
	var drv: Node = PembeFxScript.ensure_driver(player)
	drv._process(0.016)
	tint._process(1.0)
	assert(tint.amount > 0.99 and tint._rect.visible, "ışın açıkken ekran pembe: %s" % tint.amount)
	player._end_pembe_beam()
	for _i in 4: ## ilk await aynı karede dönebilir - istek "son kare" penceresinden çıksın
		await get_tree().process_frame
	drv._process(0.016)
	tint._process(1.0)
	assert(tint.amount < 0.01 and not tint._rect.visible, "ışın bitince filtre söner: %s" % tint.amount)
	_cleanup()


func test_e_evolutions_prison_and_glass_weapons() -> void:
	var player: Node = _make_player()
	var elite: Node2D = _enemy(player.global_position + Vector2(150.0, 0.0))
	elite.set("is_elite", true)
	var normal: Node2D = _enemy(player.global_position + Vector2(60.0, 0.0))
	await _phys(2)
	player.skill_evolutions["pembe_q1"] = true
	player._skill_pembe_flight()
	var drv: Node = PembeFxScript.ensure_driver(player)
	var near: Array = drv._near_targets()
	assert(not near.is_empty() and near[0][1] == elite, "Cam Hapis: elit yakındakinden önce hedeflenir")
	drv.aim_target = elite
	player._pembe_driver = drv
	player._process_pembe_focus(0.1)
	player._pembe_on_blade_hit(elite)
	player._pembe_on_blade_hit(elite)
	assert(is_equal_approx(player._pembe_focus_dmg, 60.0), "odak hasarı birikir: %s" % player._pembe_focus_dmg)
	player._process_pembe_focus(1.0)
	assert(not elite.call("is_pembe_prisoned"), "2 sn dolmadan hapis yok")
	player._process_pembe_focus(1.0)
	assert(elite.call("is_pembe_prisoned") and elite.get("is_frozen") == true, "2 sn sonra hapis: hareketsiz")
	assert(is_equal_approx(float(elite.get("_pembe_prison_hp")), 60.0), "bariyer canı = odak hasarı")
	elite.set("contact_damage", 0.0)
	elite.call("_process_freeze", 3.1)
	assert(not elite.call("is_pembe_prisoned") and elite.get("is_frozen") != true, "en fazla 3 sn")
	player._pembe_focus_t = 0.0
	player._process_pembe_focus(2.5)
	assert(not elite.call("is_pembe_prisoned"), "uçuş başına hedef başına bir kez")
	## Cam Silahlar: E sürerken silah isabetine %10 ayrı gerçek hasar
	normal.health = HP
	BalanceLogScript.tag(&"w:test")
	normal.take_damage(100.0)
	var base: float = _lost(normal)
	assert(not player.pembe_weapon_glow(), "final yokken ton yok")
	player.skill_evolutions["pembe_qf"] = true
	assert(player.pembe_weapon_glow() and is_equal_approx(player.pembe_weapon_true_ratio(), 0.1), "final: ton + %%10")
	normal.health = HP
	BalanceLogScript.tag(&"w:test")
	normal.take_damage(100.0)
	assert(_lost(normal) > base * 1.05, "silah isabetine ek gerçek hasar: %s -> %s" % [base, _lost(normal)])
	normal.health = HP
	BalanceLogScript.tag(&"s:test")
	normal.take_damage(100.0)
	assert(is_equal_approx(_lost(normal), base), "yetenek isabetine ek yok")
	_cleanup()


# ------------------------------------------------------------------ pasif: Pembe Zırh (madde 1037)

func test_passive_armor_absorbs_first_and_refreshes() -> void:
	var def: Dictionary = Characters.DEFS[PEMBE]
	assert(str(def["passive"]).begins_with("Pembe Zırh") and str(def["passive_short_desc"]) != "", "pasif metni")
	assert(is_equal_approx(PM.armor_absorb(120.0, 75.0).x, 45.0) and PM.armor_absorb(120.0, 75.0).y == 0.0, "75'lik vuruş zırhtan 75 düşer")
	var brk: Vector2 = PM.armor_absorb(20.0, 75.0)
	assert(brk.x == 0.0 and is_equal_approx(brk.y, 55.0), "kırılırken artan hasar geçer: %s" % brk)
	var sp: Vector2 = PM.shield_bar_split(100.0, 100.0, 100.0)
	assert(is_equal_approx(sp.x, 1.0) and is_equal_approx(sp.y, 0.5), "dolu kalkanda zırh taşar: %s" % sp)
	var player: Node = _make_player()
	player._skip_early_softening = true
	player._process_pembe(0.01)
	var full: float = player.damage_bonus * PM.P_ARMOR_RATIO
	assert(full > 1.0 and is_equal_approx(player._pembe_armor, full) and is_equal_approx(player._pembe_armor_max, full), "oyun başında SG x 2 zırh: %s" % player._pembe_armor)
	assert(is_equal_approx(player.overhead_bar.armor_current, full), "baş üstü çubuğunda")
	var hp0: float = player.health + player.item_shield_hp
	player._last_damage_taken_at_msec = -100000
	player.take_damage(full * 0.25, null)
	assert(is_equal_approx(player.health + player.item_shield_hp, hp0), "hasar önce zırhtan: can / kalkan aynı")
	assert(is_equal_approx(player._pembe_armor, full * 0.75), "zırha vuruşun tamamı işler, azaltma yok: %s / %s" % [player._pembe_armor, full])
	player._last_damage_taken_at_msec = -100000
	player.take_damage(full * 0.75 + 20.0, null)
	assert(player._pembe_armor == 0.0 and player.health + player.item_shield_hp < hp0, "kırılınca artan hasar kalkana / cana geçer")
	var net: Array = player.get_pembe_net_state()
	assert(net.size() == 6 and int(net[4]) == 0 and int(net[5]) == int(ceil(full)), "ağ durumu zırhı taşır: %s" % [net])
	for _i in 45:
		player._process_pembe(1.0)
	assert(is_equal_approx(player._pembe_armor, full), "45 sn sonra tazelenir")
	player.is_downed = true
	player._process_pembe(0.1)
	assert(player._pembe_armor == 0.0 and player.pembe_armor_values() == Vector2.ZERO, "yere düşünce silinir")
	player.is_downed = false
	_cleanup()


func test_armor_look_follows_every_clip() -> void:
	var player: Node = _make_player()
	player._process_pembe(0.01)
	var fx: Sprite2D = player.anim.get_node_or_null("PembeArmorFx")
	assert(fx != null, "zırh görüntüsü karakterde")
	var sf: SpriteFrames = player.anim.sprite_frames
	for clip: String in sf.get_animation_names():
		var pre: String = clip.get_slice("_", 0)
		var tex := sf.get_frame_texture(clip, 0) as AtlasTexture
		var sheet: Texture2D = PembeArmorFx.armor_sheet(tex.atlas)
		if pre in ["downed", "death", "rin", "rform", "rout"]:
			assert(sheet == null, "%s zırhsız" % clip)
			continue
		assert(sheet != null and sheet.get_size() == tex.atlas.get_size(), "%s zırh sayfası aynı dizilim" % clip)
	player.anim.play("idle_down")
	fx._process(1.0)
	assert(fx.visible and fx.region_rect == (sf.get_frame_texture("idle_down", player.anim.frame) as AtlasTexture).region, "kareyi izler")
	assert(fx.light_strength() > 0.0, "gece ışığı")
	var body: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/characters/pembe/sheets/idle.png"))
	var arm: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/characters/pembe/armor/idle.png"))
	var cape: Array[String] = ["c13856", "952452", "711848", "e26095"]
	var seen: Dictionary = {}
	for y in 48:
		for x in 48:
			var c: Color = arm.get_pixel(x, y)
			if c.a8 == 0:
				continue
			seen[int(round(c.r8 / 40.0))] = true
			assert(body.get_pixel(x, y).a8 == 0 or body.get_pixel(x, y).to_html(false) not in cape, "pelerin açıkta: %d,%d" % [x, y])
	assert(seen.size() == 5, "kask / göğüslük / iki kolluk / bacaklık: %s" % [seen.keys()])
	player._pembe_armor = 0.0
	fx._process(0.01)
	assert(fx.visible and fx.self_modulate.a == 0.0 and not fx._shards.is_empty(), "kırılınca kıymık")
	fx._process(1.0)
	assert(not fx.visible, "kıymık söner")
	_cleanup()


# ------------------------------------------------------------------ kukla (diğer oyuncunun ekranı)

func test_remote_copy_shows_but_never_damages() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	NetworkManager.is_multiplayer_active = false
	var rp: Node = RemotePlayerScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.set_physics_process(false)
	rp.setup(77, PEMBE, "pembe")
	rp.global_position = Vector2(4000.0, 4000.0)
	rp._apply_pembe_net_state([1, 0, 0.0])
	assert(bool(rp.pembe_fx_state()[0]) and not bool(rp.pembe_fx_state()[1]), "uçuş durumu ağdan")
	var driver: Node = rp.get_node_or_null("PembeFxDriver")
	assert(driver != null, "kuklada aynı sürücü")
	var e: Node2D = _enemy(rp.global_position + Vector2(100.0, 0.0))
	await _phys(2)
	for _i in 20:
		driver._process(0.05)
	assert(_lost(e) == 0.0, "kuklanın bıçakları yalnız görünüş")
	assert(rp.pembe_armor_values() == Vector2.ZERO, "eski 3 elemanlı durumda zırh yok")
	rp._apply_pembe_net_state([0, 0, 0.0, 0, 120, 200])
	assert(rp.pembe_armor_values() == Vector2(120, 200) and rp.overhead_bar.armor_current == 120.0, "zırh ağdan + çubukta")
	assert(rp.anim.get_node_or_null("PembeArmorFx") != null, "kuklada aynı zırh görüntüsü")
	rp._apply_pembe_net_state(null)
	assert(not bool(rp.pembe_fx_state()[0]), "durum kapanır")
	assert(rp.pembe_armor_values() == Vector2.ZERO, "zırh kapanır")
	_cleanup()
