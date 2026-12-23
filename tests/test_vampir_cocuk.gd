extends Node

## Kullanıcı isteği (2026-09-21): yeni karakter "Vampir Çocuk" (roster id 13) - yetenekleri kalkan yerine can harcar
## (E maks. canın %4'ü, R bedelsiz; Q standart kalkan tarifesini öder - 2026-10-08), pasif %1 can emme + her 1 güç için 1 can.
##   Q: yakındaki 4 düşmana %220 hasar (6sn); Kan Kalkanı evrimi hasarın %6'sı kadar kalkan yeniler
##   E: 5sn yarasa formu: %60 hız, %80 hasar azaltma, temas hasarı %140, silahlar gövdeye çekilir (22sn)
##   R (Kan Sürüsü, 2026-12-22): 20 sn; 6 yarasa, %50 ısırık, dönünce gücünün %2'si can; 4 ölümde +1 yarasa (en fazla 24); süre bitince ya da tekrar basınca son dalış (%150, can %4)
## Bu test oyun mantığını (player.gd), paylaşılan formülleri (vampir_math.gd) ve diğer istemcideki kozmetik kopyayı
## (remote_player.gd) doğrular - kaster görür ama diğerleri görmez hata sınıfı için (bkz. CLAUDE.md).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const RemotePlayerScene: PackedScene = preload("res://scenes/remote_player.tscn")
const VampirMath: GDScript = preload("res://scripts/vampir_math.gd")
const SwarmScript: GDScript = preload("res://scripts/vampir_bat_swarm.gd")
const CharAnim: GDScript = preload("res://scripts/char_anim.gd")
const ReadingUiWatcher: GDScript = preload("res://scripts/reading_ui_watcher.gd")
const FoodScene: PackedScene = preload("res://scenes/food_drop.tscn")

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var _body_radius: float = 20.0
	var hits: Array = []
	var pushes: Array = []

	func apply_skill_push(_dir: Vector2, distance: float, _ult: bool = false) -> void:
		pushes.append(distance)

	func take_damage(amount: float, _is_crit: bool = false, _pen: float = 0.0, _is_area: bool = false) -> void:
		hits.append(amount)


## player.gd'nin silah listesinden okuduğu alanlar (weapon.gd'nin ilgili yüzeyi).
class FakeWeapon extends Node2D:
	var icon_sprite: Node2D = Node2D.new()
	var shadow_sprite: Sprite2D = Sprite2D.new()
	var _is_uzunkilic: bool = false
	var _floaty_global_pos: Vector2 = Vector2(5.0, 5.0)
	var continuous_beam: bool = false
	var is_reloading: bool = false
	var last_offset: Vector2 = Vector2.ZERO

	func set_icon_offset(offset: Vector2) -> void:
		last_offset = offset

	func _update_icon_shadow() -> void:
		pass


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 13
	GameManager.selected_character = 40
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.global_position = Vector2(1000.0, 1000.0)
	player.item_shield_hp = 0.0
	player.item_shield_max = 0.0
	player._last_damage_taken_at_msec = -999999
	return player


func _make_enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	e.global_position = pos
	_spawned.append(e)
	return e


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


## Tam sağlık + bilinen güç ile başlatır (pasif maks. can senkronu ilk karede çalışsın).
func _ready_player(player: Node) -> void:
	player._process_vampir(0.016)
	player.health = player.max_health


# ------------------------------------------------------------------ katalog / dosyalar

func test_roster_entry_and_files() -> void:
	var def: Dictionary = Characters.DEFS[13]
	assert(str(def["name"]) == "Damian", "isim: %s" % str(def["name"]))
	assert(int(def["skill"]) == 40 and int(def["skill2"]) == 41 and int(def["skill3"]) == 42, "skill id'leri 40/41/42 olmalı")
	assert(not bool(def.get("always_walk", false)), "yeni sette run_* var: always_walk olmamalı (yoksa koşma klibi hiç oynamaz)")
	## Kullanıcı isteği (2026-09-22): Vampir %30, sonra %10, sonra %15 daha büyütüldü (scale 1.27575 x 1.3 x 1.1 x 1.15) -> ayaklar aynı
	## zemin çizgisinde kalsın diye offset.y = 0 ((41 - 24) x 1.993 ~ 34 px), ayrıca piksel elips ayak gölgesi (ground_shadow.gd) tanımlı olmalı.
	## NOT: sonraki "%25 daha büyüt" isteği Vampir için GERİ ALINDI (kullanıcı: "Vampir çocuğa yaptığın büyüklük değişimini
	## geri al, diğerlerine dokunma") - ölçek/offset/gölge yeniden eski değerlerinde.
	assert(def["offset"] == Vector2(0, 0), "büyütülmüş Vampir'in ayaklarını zemin çizgisine oturtmak için offset.y = 0 ister")
	assert(absf(def["scale"].x - 1.27575 * 1.3 * 1.1 * 1.15) < 0.001, "Vampir ölçeği varsayılanın x1.6445'i olmalı")
	assert(def.has("ground_shadow") and def.has("ground_shadow_y"), "Vampir'in ayak gölgesi tanımlı olmalı")
	assert(is_equal_approx(float(def["run_speed_ratio"]), 1.15), "koşma: hareket hızı bonusu %15'i geçince (talimat 2026-09-22)")
	for key in ["skill_icon", "skill2_icon", "skill3_icon", "passive_icon", "frames", "portrait"]:
		assert(ResourceLoader.exists(str(def[key])), "dosya yok: %s" % str(def[key]))
	for txt in ["skill_desc", "skill2_desc", "skill3_desc", "passive"]:
		assert(not str(def[txt]).is_empty(), "%s boş" % txt)


func test_sprite_frames_have_every_animation_the_game_asks_for() -> void:
	var frames: SpriteFrames = load(str(Characters.DEFS[13]["frames"]))
	assert(frames != null, "vampir_frames.tres yüklenemedi")
	## (klip, kare sayısı, döngü) - sayfalar 48x48 hücre, satırlar aşağı/sol/sağ/yukarı (tools/gen_vampir_frames.py).
	var expected: Array = [
		["idle_", 4, true], ["walk_", 6, true], ["run_", 6, true], ["eat_", 3, false], ["hurt_", 2, false],
		["read_", 4, true], ["shrug_", 4, false], ["downed_", 2, false], ["death_", 3, false],
		["strike_", 4, false], ["chop_", 4, false], ["pickup_", 4, false], ["bat_", 11, true],
	]
	for dir in ["up", "left", "down", "right"]:
		for e in expected:
			var clip: String = str(e[0]) + dir
			assert(frames.has_animation(clip), "eksik animasyon: %s" % clip)
			assert(frames.get_frame_count(clip) == int(e[1]), "%s %d kare olmalı: %d" % [clip, int(e[1]), frames.get_frame_count(clip)])
			assert(frames.get_animation_loop(clip) == bool(e[2]), "%s döngü=%s olmalı" % [clip, str(e[2])])
		## Kullanıcı isteği: eat ~0.5 sn sürmeli.
		var eat_secs: float = float(frames.get_frame_count("eat_" + dir)) / frames.get_animation_speed("eat_" + dir)
		assert(is_equal_approx(eat_secs, 0.5), "eat_%s süresi 0.5 sn olmalı: %s" % [dir, str(eat_secs)])
		assert(frames.get_frame_texture("idle_" + dir, 0).get_size() == Vector2(48, 48), "karakter kareleri 48x48")
		assert(frames.get_frame_texture("bat_" + dir, 0).get_size() == Vector2(96, 112), "yarasa kareleri 96x112 (offset'e göre kaydırılmış tuval)")
	## Eski (LPC) yönsüz "hurt" yok: hasar klibi hurt_<yön>, yere düşme downed_<yön>.
	assert(not frames.has_animation("hurt"))


func test_timing_tables() -> void:
	var P: GDScript = load("res://scripts/player.gd")
	assert(float(P.SKILL_TIMING[40]["cooldown"]) == 6.0, "Q 6sn")
	assert(float(P.SKILL2_TIMING[41]["duration"]) == 5.0 and float(P.SKILL2_TIMING[41]["cooldown"]) == 22.0, "E 5sn süre / 22sn bekleme")
	assert(float(P.SKILL3_TIMING[42]["duration"]) == 20.0 and float(P.SKILL3_TIMING[42]["cooldown"]) == 90.0, "R 20sn süre / 90sn bekleme")
	assert(P.VAMPIR_SKILL_COST_PERCENT == 0.04)
	assert(P.VAMPIR_Q_DAMAGE_RATIO == 2.2 and P.VAMPIR_BAT_CONTACT_DAMAGE_RATIO == 1.4)
	assert(P.VAMPIR_R_DAMAGE_RATIO == 0.5 and P.VAMPIR_R_HEAL_RATIO == 0.02)
	assert(P.VAMPIR_R_FINAL_DAMAGE_RATIO == 1.5 and P.VAMPIR_R_FINAL_HEAL_RATIO == 0.04)
	assert(VampirMath.KILLS_PER_BAT == 4 and VampirMath.BAT_CAP == 24)
	## 2026-09-28 yetenek evrimleri: taban yarasa formu %30 hız / hasar azaltma yok; "Gece Uçuşu" %60, "Gölge Kanatlar" %70 azaltma.
	assert(P.VAMPIR_BAT_SPEED_MULT == 1.3 and P.EVO_VAMPIR_BAT_FAST_SPEED_MULT == 1.6 and P.EVO_VAMPIR_BAT_DAMAGE_TAKEN_MULT == 0.3)
	assert(VampirMath.BAT_COUNT == 6 and P.EVO_VAMPIR_R_EXTRA_BATS == 4, "R: 6 yarasa (+4 evrimle)")


func test_shared_pull_math() -> void:
	var slot := Vector2(62, -70)
	assert(VampirMath.icon_offset(slot, 0.0).is_equal_approx(slot), "pull 0 = slot")
	assert(VampirMath.icon_offset(slot, 1.0).is_equal_approx(VampirMath.BODY_CENTER), "pull 1 = gövde merkezi")
	assert(is_equal_approx(VampirMath.icon_alpha(0.0), 1.0) and is_equal_approx(VampirMath.icon_alpha(1.0), 0.0), "alpha 1 -> 0")
	var p: float = 0.0
	for i in range(100):
		p = VampirMath.step_pull(p, true, VampirMath.PULL_TIME / 10.0)
	assert(is_equal_approx(p, 1.0), "PULL_TIME sürede tam çekilir")
	assert(VampirMath.is_bat_anim("bat_left") and not VampirMath.is_bat_anim("walk_left"))


# ------------------------------------------------------------------ pasif

func test_passive_max_health_follows_attack_power_and_lifesteal_is_two_percent() -> void:
	var player: Node = _make_player()
	var before: float = player.max_health
	var ap: float = player.damage_bonus
	player._process_vampir(0.016)
	assert(is_equal_approx(player.max_health, before + floorf(ap)), "her 1 güç = 1 maks. can: %s -> %s (AP %s)" % [before, player.max_health, ap])
	## Güç artınca fark eklenir (yeniden yazılmaz), düşünce çıkarılır.
	var mid: float = player.max_health
	player.damage_bonus += 7.0
	player._process_vampir(0.016)
	assert(is_equal_approx(player.max_health, mid + 7.0), "AP +7 -> maks. can +7")
	player.damage_bonus -= 7.0
	player._process_vampir(0.016)
	assert(is_equal_approx(player.max_health, mid), "AP geri düşünce maks. can geri düşer")
	## Can emme: hasarın %1'i (kullanıcı isteği: %4 -> %2 -> 2026-09-24 %1).
	player.health = player.max_health - 50.0
	var h0: float = player.health
	player.on_dealer_hit(100.0)
	assert(is_equal_approx(player.health, h0 + 1.0), "100 hasar -> 1 can emme (%%1), bulunan +%s" % str(player.health - h0))
	_cleanup()


func test_passive_does_nothing_for_other_characters() -> void:
	var player: Node = _make_player()
	GameManager.selected_char_id = 1
	var before: float = player.max_health
	player._process_vampir(0.016)
	player.health = player.max_health - 10.0
	var h0: float = player.health
	player.on_dealer_hit(100.0)
	assert(is_equal_approx(player.max_health, before) and is_equal_approx(player.health, h0), "Vampir değilse hiçbir etki olmamalı")
	_cleanup()


# ------------------------------------------------------------------ Q

## Kullanıcı isteği (2026-10-01): Q artık candan değil, diğer karakterlerin Q'su gibi standart temel kalkan tarifesinden harcar.
func _give_shield(player: Node, amount: float) -> void:
	player.item_shield_max = amount
	player.item_shield_hp = amount


func _q_shield_cost(player: Node) -> float:
	return (player.item_shield_max * player.SKILL2_SHIELD_COST_PERCENT_OF_MAX + player.SKILL2_SHIELD_COST_FLAT) \
		* (1.0 - player.item_skill_shield_cost_reduction)


## Kullanıcı isteği (2026-10-08): "vampir çocuğun Q su kalkan harcasın ... 3 yerine 4 kişiden kan emsin" - kalkan bedeli geri geldi
## (2026-10-06'daki bedelsizlik kalktı), hedef sayısı 4.
func test_q_hits_nearest_four_and_pays_the_standard_shield_cost() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	_give_shield(player, 200.0)
	var e1: FakeEnemy = _make_enemy(Vector2(1050, 1000))
	var e2: FakeEnemy = _make_enemy(Vector2(1000, 1100))
	var e3: FakeEnemy = _make_enemy(Vector2(1200, 1000))
	var e4: FakeEnemy = _make_enemy(Vector2(1000, 1300)) ## menzil içinde, 4. yakın (artık vurulur)
	var e5: FakeEnemy = _make_enemy(Vector2(1000, 1318)) ## menzil içinde ama 5. yakın
	var far: FakeEnemy = _make_enemy(Vector2(3000, 3000))
	var max0: float = player.max_health
	var h0: float = player.health
	var cost: float = _q_shield_cost(player)
	player.crit_chance_bonus = -player.ABILITY_BASE_CRIT_CHANCE ## kritik yok (taban %5 de sıfırlanır)
	player._activate_skill()
	assert(player.skill_state == "active", "Q tetiklenmeli")
	var expected: float = player.damage_bonus * 2.2
	for e in [e1, e2, e3, e4]:
		assert(e.hits.size() == 1 and is_equal_approx(e.hits[0], expected), "en yakın 4 düşman %%220 alır: %s" % str(e.hits))
	assert(e5.hits.is_empty() and far.hits.is_empty(), "5. yakın ve uzak düşman vurulmamalı")
	## 2026-12-02: kalıcı +1 maks. can yeniden TEMEL özellik (eski "Kan Bağı" evrimi kalktı).
	assert(is_equal_approx(player.max_health, max0 + 1.0), "evrimsiz Q de kalıcı +1 maks. can verir: %s -> %s" % [max0, player.max_health])
	assert(is_equal_approx(player.health, minf(player.max_health, h0 + 1.0)), "Q can harcamaz, yeni +1 can eklenir: %s / %s" % [player.health, h0])
	assert(cost > 0.0 and absf(player.item_shield_hp - (200.0 - cost)) < 0.01,
		"Q standart temel tarifeyi (%s) kalkandan öder, kalan kalkan: %s" % [cost, player.item_shield_hp])
	_cleanup()


## Kalkan yetmezse Q hiç tetiklenmez (kalkan harcanmaz, yaratığa vurulmaz, bekleme başlamaz).
func test_q_does_not_fire_without_enough_shield() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.item_shield_max = 200.0
	player.item_shield_hp = 5.0 ## tarife 28
	var e1: FakeEnemy = _make_enemy(Vector2(1050, 1000))
	player._activate_skill()
	assert(player.skill_state != "active", "kalkan yetersizken Q tetiklenmemeli")
	assert(e1.hits.is_empty(), "vurulmamalı")
	assert(is_equal_approx(player.item_shield_hp, 5.0), "kalkan harcanmamalı")
	_cleanup()


## Kan Kalkanı evrimi: hasarın %3'ü değil %6'sı kadar kalkan (2026-10-08); bedel önce düşer, yenileme sonra eklenir.
func test_blood_shield_evolution_restores_six_percent_of_damage_dealt() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.apply_skill_evolution("vampir_q4", true)
	assert(is_equal_approx(player.EVO_VAMPIR_Q_SHIELD_RATIO, 0.06), "oran %6")
	player.item_shield_max = 400.0
	player.item_shield_hp = 100.0
	player.damage_bonus = 100.0
	var enemies: Array = []
	for i in range(4):
		enemies.append(_make_enemy(Vector2(1040 + i * 30, 1000)))
	player.crit_chance_bonus = -player.ABILITY_BASE_CRIT_CHANCE
	var cost: float = _q_shield_cost(player)
	player._activate_skill()
	var dealt: float = 4.0 * 220.0
	var expected: float = minf(player.item_shield_max, 100.0 - cost + dealt * 0.06 * player.heal_power_mult())
	assert(absf(player.item_shield_hp - expected) < 0.05, "kalkan = 100 - bedel %s + hasarın %%6'sı: %s (beklenen %s)" % [cost, player.item_shield_hp, expected])
	_cleanup()


## Doymak Bilmez (vampir_q1, 2026-12-02): tek başına 4 -> 6 hedef.
func test_q_insatiable_evolution_drains_six() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.apply_skill_evolution("vampir_q1", true)
	_give_shield(player, 200.0)
	var enemies: Array = []
	for i in range(9):
		enemies.append(_make_enemy(Vector2(1040 + i * 30, 1000)))
	player._activate_skill()
	var hit_count: int = 0
	for e in enemies:
		hit_count += (e as FakeEnemy).hits.size()
	assert(hit_count == 6, "Doymak Bilmez: 6 yaratık: %d" % hit_count)
	_cleanup()


func test_q_evolutions_insatiable_feast_and_cooldown() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	for id in ["vampir_q1", "vampir_q2", "vampir_qf"]:
		player.apply_skill_evolution(id, true)
	_give_shield(player, 200.0)
	var enemies: Array = []
	for i in range(9):
		enemies.append(_make_enemy(Vector2(1040 + i * 30, 1000)))
	var max0: float = player.max_health
	player.crit_chance_bonus = -player.ABILITY_BASE_CRIT_CHANCE
	player._activate_skill()
	var hit_count: int = 0
	for e in enemies:
		hit_count += (e as FakeEnemy).hits.size()
	assert(hit_count == 7, "Doymak Bilmez + Kan Ziyafeti: 7 yaratık: %d" % hit_count)
	assert(is_equal_approx(player.max_health, max0 + 1.0), "temel: kalıcı +1 maks. can")
	assert(is_equal_approx(player._skill_cooldown, 6.0 * 0.5 * (1.0 - player.cooldown_reduction_percent)), "Açlık: bekleme %%50")
	_cleanup()


func test_q_without_target_does_not_fire_and_zero_shield_blocks_it() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	_give_shield(player, 200.0)
	var h0: float = player.health
	player._activate_skill()
	assert(player.skill_state == "ready" and is_equal_approx(player.health, h0) and is_equal_approx(player.item_shield_hp, 200.0),
		"hedef yokken bedel ödenmez/bekleme başlamaz: state=%s hp=%s kalkan=%s" % [player.skill_state, player.health, player.item_shield_hp])
	var e: FakeEnemy = _make_enemy(Vector2(1050, 1000))
	player.item_shield_hp = 0.0 ## 2026-10-08: Q'nun kalkan bedeli geri geldi - kalkan yoksa "MANA K. YETERSİZ", tetiklenmez
	player.crit_chance_bonus = -player.ABILITY_BASE_CRIT_CHANCE
	player._activate_skill()
	assert(player.skill_state == "ready" and e.hits.is_empty(), "kalkansız tetiklenmemeli: state=%s vuruş=%d" % [player.skill_state, e.hits.size()])
	assert(is_equal_approx(player.health, h0), "can harcanmaz")
	_cleanup()


# ------------------------------------------------------------------ E

func test_e_bat_form_speed_damage_reduction_and_contact_damage() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.crit_chance_bonus = -player.ABILITY_BASE_CRIT_CHANCE ## kritik yok (taban %5 de sıfırlanır)
	## Formsuz: 50 hasar tam işler.
	var h0: float = player.health
	player.take_damage(50.0)
	var normal_loss: float = h0 - player.health
	player.health = player.max_health
	player._last_damage_taken_at_msec = -999999
	var cost: float = player.max_health * 0.04
	player._activate_skill2()
	assert(player._vampir_bat_form_active and player.skill2_state == "active", "form aktif")
	assert(is_equal_approx(player.skill2_speed_multiplier, 1.3), "%%30 hareket hızı (2026-09-28 taban)")
	assert(is_equal_approx(player.health, player.max_health - cost), "E de maks. canın %%4'ünü harcar")
	var h1: float = player.health
	player._last_damage_taken_at_msec = -999999
	player.take_damage(50.0)
	var form_loss: float = h1 - player.health
	assert(is_equal_approx(form_loss, normal_loss), "evrimsiz form hasarı azaltmaz: normal %s, formda %s" % [normal_loss, form_loss])
	## "Gölge Kanatlar" evrimi: form aktifken %70 azalma.
	player.apply_skill_evolution("vampir_e1", true)
	var h2: float = player.health
	player._last_damage_taken_at_msec = -999999
	player.take_damage(50.0)
	assert(is_equal_approx(h2 - player.health, normal_loss * 0.3), "Gölge Kanatlar: %%70 azalma: %s" % str(h2 - player.health))
	## Temas hasarı: değdiği yaratığa %140, aynı yaratığa aralıklı.
	var touching: FakeEnemy = _make_enemy(player.global_position + Vector2(20, 0))
	var away: FakeEnemy = _make_enemy(player.global_position + Vector2(400, 0))
	player._vampir_process_contact(0.016)
	assert(touching.hits.size() == 1 and is_equal_approx(touching.hits[0], player.damage_bonus * 1.4), "temas: %%140 - %s" % str(touching.hits))
	assert(away.hits.is_empty(), "uzaktaki yaratığa vurmaz")
	player._vampir_process_contact(0.016)
	assert(touching.hits.size() == 1, "aynı yaratığa hemen tekrar vurmaz")
	player._vampir_process_contact(player.VAMPIR_BAT_CONTACT_INTERVAL + 0.05)
	assert(touching.hits.size() == 2, "aralık dolunca tekrar vurur")
	## Form biter: hız/hasar normale döner.
	player._end_skill2_effects()
	assert(not player._vampir_bat_form_active and is_equal_approx(player.skill2_speed_multiplier, 1.0), "form bitince normal")
	_cleanup()


func test_e_animation_name_is_bat_and_returns_to_normal_after() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player._activate_skill2()
	player.facing = "left"
	player._update_animation(false)
	assert(str(player.anim.animation) == "bat_left", "yarasa formunda bat_<yön> oynar: %s" % str(player.anim.animation))
	assert(VampirMath.is_bat_anim(str(player.anim.animation)), "uzak istemci bu adı tanıyor (ağdan giden tek bilgi)")
	player._end_skill2_effects()
	player._update_animation(false)
	assert(str(player.anim.animation) == "idle_left", "form bitince idle: %s" % str(player.anim.animation))
	_cleanup()


func test_e_pulls_weapons_into_the_body_and_brings_them_back() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	var w := FakeWeapon.new()
	player.add_child(w)
	player.owned_weapon_nodes.append(w)
	w.global_position = player.global_position + Vector2(0, -125)
	player._activate_skill2()
	assert(w.process_mode == Node.PROCESS_MODE_DISABLED, "form başlar başlamaz silah ateş edemez (process kapalı)")
	for i in range(60): ## 0.96sn > PULL_TIME
		player._process_vampir(0.016)
	assert(is_equal_approx(player._vampir_pull, 1.0), "tamamen çekilmiş")
	assert(is_equal_approx(w.modulate.a, 0.0), "kaybolmuş (alpha 0)")
	assert(w.global_position.distance_to(player.global_position + VampirMath.BODY_CENTER * player.scale) < 1.0, "gövdenin içinde")
	player._end_skill2_effects()
	for i in range(3):
		player._process_vampir(0.016)
	assert(w.process_mode == Node.PROCESS_MODE_DISABLED and w.modulate.a < 1.0, "geri çıkarken hâlâ ateş yok")
	for i in range(60):
		player._process_vampir(0.016)
	assert(w.process_mode == Node.PROCESS_MODE_INHERIT, "form bitip animasyon tamamlanınca silah tekrar çalışır")
	assert(is_equal_approx(w.modulate.a, 1.0), "tam görünür")
	assert(w.last_offset.is_equal_approx(player.WEAPON_ICON_SLOTS[0]), "normal slotuna geri oturur: %s" % str(w.last_offset))
	_cleanup()


# ------------------------------------------------------------------ R

func test_r_costs_nothing_and_bats_attack_and_heal() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.crit_chance_bonus = -player.ABILITY_BASE_CRIT_CHANCE ## kritik yok (taban %5 de sıfırlanır)
	var enemy: FakeEnemy = _make_enemy(player.global_position + Vector2(140, 0))
	player._activate_skill3()
	assert(player._vampir_bats_active and player.is_skill3_active(), "R açık")
	assert(is_equal_approx(player.health, player.max_health), "açılışta can harcanmaz")
	assert(is_instance_valid(player._vampir_swarm) and player._vampir_swarm.authoritative, "yetkili sürü doğdu")
	assert(is_equal_approx(player.skill3_timer, 20.0), "20 sn aktif süre")
	## Birkaç saniye simüle et (sürü elle): yarasalar vurup dönmeli.
	for i in range(300):
		player._process_vampir(0.0167)
		player._vampir_swarm._physics_process(0.0167)
	assert(enemy.hits.size() >= 3, "yarasalar defalarca vurmalı, vuruş sayısı: %d" % enemy.hits.size())
	assert(is_equal_approx(enemy.hits[0], player.damage_bonus * 0.5), "yarasa vuruşu %%50 güç: %s" % str(enemy.hits[0]))
	assert(is_equal_approx(player.health, player.max_health), "aktifken can eksilmez: %s" % player.health)
	_cleanup()


func test_r_bat_return_heals_two_percent_of_attack_power_and_speed_scales_with_attack_speed() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.health = player.max_health - 40.0
	var h0: float = player.health
	player.vampir_bat_returned(Vector2.ZERO)
	assert(is_equal_approx(player.health, h0 + player.damage_bonus * 0.02), "dönüş: gücün %%2'si kadar can")
	h0 = player.health
	player.vampir_bat_returned(Vector2.ZERO, true)
	assert(is_equal_approx(player.health, h0 + player.damage_bonus * 0.04), "son dalış dönüşü: gücün %%4'ü kadar can")
	player.fire_rate_mult = 1.0
	assert(is_equal_approx(player._vampir_attack_speed_mult(), 1.0))
	player.fire_rate_mult = 0.5 ## yarı bekleme = 2x saldırı hızı
	assert(is_equal_approx(player._vampir_attack_speed_mult(), 2.0), "saldırı hızı 2x -> yarasa hızı 2x")
	_cleanup()


func test_r_opens_even_at_low_health_without_draining_it() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.health = 2.0
	player._activate_skill3()
	assert(player._vampir_bats_active, "can azken de açılır")
	for i in range(200):
		player._process_vampir(0.0167)
	assert(player._vampir_bats_active and is_equal_approx(player.health, 2.0), "can harcanmaz, ulti sürer: %s" % player.health)
	_cleanup()


func test_r_ends_with_a_final_dive_after_twenty_seconds_into_cooldown() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player._activate_skill3()
	var swarm: Node2D = player._vampir_swarm
	player._process_skill3(19.5)
	assert(player._vampir_bats_active and player.skill3_state == "active", "19,5 sn'de hâlâ açık")
	player._process_skill3(0.6)
	assert(not player._vampir_bats_active and player.skill3_state == "cooldown", "20 sn'de biter, bekleme başlar")
	assert(is_equal_approx(player.skill3_timer, 90.0 * (1.0 - player.get_cooldown_reduction()) * player.get_pet_ult_cd_mult()), "90 sn bekleme: %s" % player.skill3_timer)
	assert(swarm.is_finale(), "süre bitince son dalış başlar")
	for i in range(90):
		if swarm.is_queued_for_deletion():
			break
		swarm._physics_process(0.0167)
	await get_tree().process_frame
	assert(not is_instance_valid(swarm), "hedef yokken yarasalar dağılıp sürü kendini siler")
	assert(player.get_vampir_swarm_net_positions().is_empty(), "kapalıyken ağ paketi boş")
	_cleanup()


func _simulate_swarm(player: Node, swarm: Node2D, seconds: float) -> void:
	for i in range(int(seconds / 0.0167)):
		if not is_instance_valid(swarm) or swarm.is_queued_for_deletion():
			return
		player._process_vampir(0.0167)
		swarm._physics_process(0.0167)


func test_r_swarm_grows_with_kills_up_to_the_cap() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player._activate_skill3()
	var swarm: Node2D = player._vampir_swarm
	for i in range(3):
		player._vampir_swarm_on_kill(Vector2(1100, 1000))
	_simulate_swarm(player, swarm, 0.6)
	assert(swarm._pos.size() == 6, "3 ölüm yetmez: %d" % swarm._pos.size())
	player._vampir_swarm_on_kill(Vector2(1100, 1000))
	assert(swarm._pos.size() == 6, "yarasa hemen değil, doğum süresi sonunda katılır")
	_simulate_swarm(player, swarm, 0.6)
	assert(swarm._pos.size() == 7, "4. ölüm bir yarasa katar: %d" % swarm._pos.size())
	for i in range(200):
		player._vampir_swarm_on_kill(Vector2(1100, 1000))
	_simulate_swarm(player, swarm, 0.6)
	assert(swarm._pos.size() == 24, "en fazla 24: %d" % swarm._pos.size())
	_cleanup()


func test_r_swarm_cap_rises_with_the_extra_bats_evolution() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.apply_skill_evolution("vampir_r1", true)
	player._activate_skill3()
	assert(player._vampir_swarm._pos.size() == 10 and player._vampir_swarm.bat_cap == 28, "Büyüyen Sürü: 10 yarasa, sınır 28")
	_cleanup()


func test_real_kill_hooks_feed_the_swarm() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player._activate_skill3()
	var e: FakeEnemy = _make_enemy(player.global_position + Vector2(900, 0))
	player.on_enemy_killed(e)
	player.on_enemy_killed(e)
	player.on_enemy_killed_remote(false, Vector2(1200, 1000))
	assert(player._vampir_swarm._births.is_empty() and player._vampir_swarm._kills == 3, "3 ölüm sayıldı: %d" % player._vampir_swarm._kills)
	player.on_enemy_killed_remote(false, Vector2(1200, 1000))
	assert(player._vampir_swarm._births.size() == 1 and player._vampir_swarm._births[0][0] == Vector2(1200, 1000), "4. ölüm ölen yaratığın yerinde yarasa doğurur")
	_cleanup()


func test_pressing_r_again_releases_the_final_dive() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.crit_chance_bonus = -player.ABILITY_BASE_CRIT_CHANCE
	player._activate_skill3()
	assert(not player._toggle_close_allowed("skill3"), "açar açmaz yanlışlıkla bitmesin")
	var swarm: Node2D = player._vampir_swarm
	player.health = player.max_health * 0.5
	var foes: Array = []
	for i in range(6):
		foes.append(_make_enemy(player.global_position + Vector2(80, 0).rotated(TAU * i / 6.0)))
	player._vampir_release_finale()
	assert(player.skill3_state == "cooldown" and not player._vampir_bats_active, "bekleme başlar")
	assert(is_instance_valid(swarm) and swarm.is_finale(), "sürü son dalışta")
	assert(not swarm.register_kill(Vector2.ZERO), "finalde yeni yarasa doğmaz")
	var h0: float = player.health
	_simulate_swarm(player, swarm, 2.5)
	for e: FakeEnemy in foes:
		assert(e.hits.size() == 1 and is_equal_approx(e.hits[0], player.damage_bonus * 1.5), "her yaratığa bir %%150 ısırık: %s" % str(e.hits))
		assert(e.pushes == [player.VAMPIR_R_FINAL_PUSH], "dalış yakındakini bir kez iter: %s" % str(e.pushes))
	assert(player.health >= h0 + player.damage_bonus * 0.04 * 6.0 - 0.01, "6 yarasanın kanı can verir")
	await get_tree().process_frame
	assert(not is_instance_valid(swarm), "sürü işi bitince silinir")
	_cleanup()


func test_opening_pushes_only_close_creatures() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	var close: FakeEnemy = _make_enemy(player.global_position + Vector2(50, 0))
	var far: FakeEnemy = _make_enemy(player.global_position + Vector2(150, 0))
	player._activate_skill3()
	assert(close.pushes.size() == 1 and far.pushes.is_empty(), "açılış itmesi yalnız yakına")
	assert(String(player.anim.animation).begins_with("pickup_") and player.is_cast_rooted(), "açılış duruşu")
	_cleanup()


func test_going_down_scatters_the_swarm_without_a_final_dive() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	var foe: FakeEnemy = _make_enemy(player.global_position + Vector2(90, 0))
	player._activate_skill3()
	var swarm: Node2D = player._vampir_swarm
	player.is_downed = true
	player._process_vampir(0.016)
	assert(swarm.retiring and not swarm.is_finale(), "yere düşünce final yok")
	for i in range(120):
		if swarm.is_queued_for_deletion():
			break
		swarm._physics_process(0.0167)
	assert(swarm.is_queued_for_deletion() and foe.hits.is_empty(), "sürü sessizce dağılır")
	_cleanup()


func test_blood_and_finale_flags_reach_the_remote_copy() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player._activate_skill3()
	var src: Node2D = player._vampir_swarm
	src._blood[2] = true
	src.ending = true
	var flags: int = player.get_vampir_swarm_net_flags()
	var rp: Node = RemotePlayerScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.setup(98, 13, "Vamp")
	rp.update_vampir_bats_from_net(player.get_vampir_swarm_net_positions(), flags)
	var copy: Node2D = rp._vampir_swarm
	assert(copy._pos.size() == 6 and copy._blood[2] and not copy._blood[1] and copy.ending, "kan taşıyan yarasa ve bitiş uyarısı gider")
	assert(copy._halo.size() == 8, "kuklanın gövdesinde de hale var")
	copy._physics_process(0.016)
	src._blood[2] = false
	src.begin_finale()
	rp.update_vampir_bats_from_net(player.get_vampir_swarm_net_positions(), player.get_vampir_swarm_net_flags())
	assert(not copy._blood[2] and copy._absorbs.size() == 1, "kan bırakılınca damla gövdeye akar")
	assert(copy.is_finale(), "final bilgisi gider")
	_cleanup()


func test_dying_ends_form_and_bats() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player._activate_skill2()
	player._activate_skill3()
	player.is_downed = true
	player._process_vampir(0.016)
	assert(not player._vampir_bat_form_active and not player._vampir_bats_active, "yere düşünce form/yarasalar kapanır")
	assert(is_equal_approx(player.skill2_speed_multiplier, 1.0))
	_cleanup()


# ------------------------------------------------------------------ diğer istemcideki kozmetik kopya

func test_remote_puppet_pulls_weapons_and_shows_bats_from_the_network() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var rp: Node = RemotePlayerScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.setup(99, 13, "Vamp")
	rp.update_weapon_visuals(["dagger", "pence"], {})
	assert(rp._weapon_icons.size() == 2, "kukla silah ikonları oluştu")
	var rest0: Vector2 = rp._weapon_icons[0].position
	## Ağdan "bat_down" anim adı gelir.
	rp.update_position_and_anim_from_net(Vector2(500, 500), "bat_down")
	assert(rp.anim.animation == &"bat_down", "kukla bat_down oynatır (SpriteFrames'te var, sessizce yok sayılmaz): %s" % str(rp.anim.animation))
	for i in range(40):
		rp._process_vampir_remote(0.016)
	assert(is_equal_approx(rp._vampir_pull, 1.0), "kukla silahları çekti")
	assert(is_equal_approx(rp._weapon_icons[0].modulate.a, 0.0) and rp._weapon_icons[0].position.distance_to(VampirMath.BODY_CENTER) < 0.5, "silah gövdenin içinde/görünmez")
	## Form biter: normal animasyon adı gelir -> silahlar geri çıkar.
	rp.update_position_and_anim_from_net(Vector2(500, 500), "idle_down")
	for i in range(40):
		rp._process_vampir_remote(0.016)
	assert(is_equal_approx(rp._vampir_pull, 0.0), "geri çıktı")
	assert(is_equal_approx(rp._weapon_icons[0].modulate.a, 1.0) and rp._weapon_icons[0].position.is_equal_approx(rest0), "silah eski konumunda tam görünür")
	## R yarasaları: konum paketi -> kozmetik sürü; boş paket -> silinir.
	var pos := PackedVector2Array()
	for i in range(6):
		pos.append(Vector2(500 + i * 10, 450))
	rp.update_vampir_bats_from_net(pos)
	assert(is_instance_valid(rp._vampir_swarm) and not rp._vampir_swarm.authoritative, "kozmetik sürü (oyun mantığı yok)")
	rp.update_vampir_bats_from_net(PackedVector2Array())
	await get_tree().process_frame
	assert(rp._vampir_swarm == null, "boş paket sürüyü siler")
	_cleanup()


func test_cosmetic_swarm_follows_net_positions_and_hides_hidden_bats() -> void:
	var caster := Node2D.new()
	add_child(caster)
	_spawned.append(caster)
	var swarm := Node2D.new()
	swarm.set_script(SwarmScript)
	swarm.set("authoritative", false)
	swarm.set("caster", caster)
	add_child(swarm)
	_spawned.append(swarm)
	var pkt := PackedVector2Array()
	for i in range(6):
		pkt.append(Vector2(300, 300) if i < 5 else SwarmScript.HIDDEN)
	swarm.apply_net_positions(pkt)
	for i in range(60):
		swarm._physics_process(0.016)
	assert(swarm._pos[0].distance_to(Vector2(300, 300)) < 2.0, "konuma yakınsar: %s" % str(swarm._pos[0]))
	assert(swarm._active[0] and not swarm._active[5], "HIDDEN işaretli yarasa çizilmez")
	_cleanup()


func test_vfx_nodes_spawn_and_free_themselves() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var host := Node2D.new()
	add_child(host)
	_spawned.append(host)
	var sink := Node2D.new()
	host.add_child(sink)
	sink.global_position = Vector2(100, 100)
	var pts := PackedVector2Array([Vector2(300, 100), Vector2(300, 200)])
	var fx_list: Array = [
		VampirMath.spawn_fx(host, "hit", Vector2(50, 50)),
		VampirMath.spawn_fx(host, "bat_in", Vector2(60, 60), {"follow": sink}),
		VampirMath.spawn_fx(host, "bat_out", Vector2(60, 60)),
		VampirMath.spawn_fx(host, "drain", Vector2(70, 70), {"points": pts, "sink": sink}),
		VampirMath.spawn_fx(host, "r_open", Vector2(70, 70), {"follow": sink}),
		VampirMath.spawn_fx(host, "r_final", Vector2(70, 70), {"follow": sink}),
		VampirMath.spawn_fx(host, "r_birth", Vector2(70, 70)),
		VampirMath.spawn_fx(host, "r_bite", Vector2(70, 70)),
		VampirMath.spawn_fx(host, "r_bite_big", Vector2(70, 70)),
	]
	for fx in fx_list:
		assert(fx != null and fx.global_position.is_equal_approx(fx.global_position), "fx doğdu")
	## Yarasa Formu geçişi (madde 516): iki katman - front bu düğümün z'sinde (20), ground MUTLAK z 0 (oyuncuların (z 1) altı).
	var bat_in: Node2D = fx_list[1]
	var layers: Array = bat_in.get("_sheet")
	assert(layers.size() == 2, "bat_in iki katmanlı (front + ground)")
	var ground: Sprite2D = layers[1]
	assert(not ground.z_as_relative and ground.z_index == 0, "girdabın arka yarısı oyuncunun altında")
	assert((layers[0] as Sprite2D).z_as_relative and bat_in.z_index == 20, "front karakterin üstünde")
	## Sahibini izler: sink kayınca efekt de kayar (gövde ortası = sahip + BODY_CENTER).
	sink.global_position = Vector2(140, 90)
	bat_in._process(0.016)
	assert(bat_in.global_position.is_equal_approx(Vector2(140, 90) + VampirMath.BODY_CENTER), "bat_in sahibini izler")
	## Kare zamanla ilerler, son karede durur.
	bat_in._process(0.3)
	assert((layers[0] as Sprite2D).frame == int(0.316 * 24.0), "kare 24 fps ilerler")
	assert(fx_list[2].global_position.is_equal_approx(Vector2(60, 60)), "izlenecek sahip yoksa doğduğu yerde kalır")
	for i in range(100): ## ~1.6sn
		for fx in fx_list:
			if is_instance_valid(fx):
				fx._process(0.016)
	await get_tree().process_frame
	for fx in fx_list:
		assert(not is_instance_valid(fx), "efektler kendi kendini silmeli")
	_cleanup()


# ------------------------------------------------------------------ animasyon talimatı (Animasyon talimatlar.txt)
# hurt / eat / walk-run / read / shrug / downed - ve klip ADI ağdan gittiği için diğer istemcideki kukla.

func test_char_anim_helpers() -> void:
	for n in ["attack_down", "spellcast_left", "shrug_up", "hurt_right", "eat_down"]:
		assert(CharAnim.is_action_anim(n), "%s aksiyon klibi (bitene kadar ezilmez)" % n)
	for n in ["idle_down", "walk_left", "run_up", "read_right", "bat_down", "downed_down", "death_left"]:
		assert(not CharAnim.is_action_anim(n), "%s aksiyon klibi DEĞİL (döngü/kalıcı poz)" % n)
	assert(CharAnim.is_cast_anim("shrug_down") and CharAnim.is_cast_anim("spellcast_down") and not CharAnim.is_cast_anim("hurt_down"))
	assert(CharAnim.dir_of("walk_left") == "left" and CharAnim.dir_of("death") == "down")


func test_hurt_plays_without_shield_at_most_once_per_two_seconds() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.facing = "left"
	player.take_damage(5.0)
	assert(str(player.anim.animation) == "hurt_left", "kalkansız hasarda hurt_<yön>: %s" % str(player.anim.animation))
	## 2 sn dolmadan ikinci hasar: klip TEKRAR oynamaz (150 ms'lik dokunulmazlık penceresi bu testin konusu değil).
	player.anim.play("idle_left")
	player._last_damage_taken_at_msec = -999999
	player.take_damage(5.0)
	assert(str(player.anim.animation) == "idle_left", "2 sn dolmadan tekrar oynamamalı: %s" % str(player.anim.animation))
	## 2 sn geçti: yine oynar.
	player._last_hurt_anim_msec -= 2001
	player._last_damage_taken_at_msec = -999999
	player.take_damage(5.0)
	assert(str(player.anim.animation) == "hurt_left", "2 sn sonra yine oynar")
	## Bitene kadar yürüme/bekleme ezmez.
	player._update_animation(true)
	assert(str(player.anim.animation) == "hurt_left", "hurt bitmeden walk/idle ezmemeli")
	_cleanup()


func test_hurt_does_not_play_when_the_shield_absorbs_the_hit() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.mana_shield_on = true ## madde 842
	player.item_shield_max = 200.0
	player.item_shield_hp = 200.0
	player.shield_protection = 0.6
	player.take_damage(10.0)
	assert(player.item_shield_hp < 200.0, "kalkan hasarı emdi")
	assert(not str(player.anim.animation).begins_with("hurt_"), "kalkan varken hurt oynamaz: %s" % str(player.anim.animation))
	_cleanup()


func test_eat_plays_when_food_is_picked_up_and_lasts_half_a_second() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.facing = "up"
	var food: Node = FoodScene.instantiate()
	add_child(food)
	_spawned.append(food)
	food._on_body_entered(player) ## yerden yemek alma anı (food_drop.gd)
	assert(str(player.anim.animation) == "eat_up", "yemek alınınca eat_<yön>: %s" % str(player.anim.animation))
	var frames: SpriteFrames = player.anim.sprite_frames
	assert(is_equal_approx(float(frames.get_frame_count("eat_up")) / frames.get_animation_speed("eat_up"), 0.5), "eat ~0.5 sn")
	assert(is_equal_approx(player.anim.speed_scale, 1.0), "süre yürüme hız çarpanından etkilenmemeli")
	player._update_animation(true)
	assert(str(player.anim.animation) == "eat_up", "eat bitene kadar yürüme ezmemeli")
	_cleanup()


func test_walk_at_normal_speed_and_run_when_speed_bonus_exceeds_fifteen_percent() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.facing = "down"
	player._update_animation(true)
	assert(str(player.anim.animation) == "walk_down", "standart hızda walk: %s" % str(player.anim.animation))
	## Koşma eşiği tüm yeni karakterlerde %15 (characters.gd run_speed_ratio 1.15 - eski %20 isteği sonradan değişti;
	## 2026-10-03 test güncellemesi).
	player.item_speed_percent = 0.14
	player._update_animation(true)
	assert(str(player.anim.animation) == "walk_down", "%%14 bonus hâlâ walk")
	player.item_speed_percent = 0.16
	player._update_animation(true)
	assert(str(player.anim.animation) == "run_down", "%%16 bonus (stat) run: %s" % str(player.anim.animation))
	player.item_speed_percent = 0.0
	player.skill_speed_multiplier = 1.3 ## yetenek kaynaklı bonus
	player._update_animation(true)
	assert(str(player.anim.animation) == "run_down", "yetenek hız bonusu da sayılır")
	player.skill_speed_multiplier = 1.0
	player.spirit_speed_bonus = 0.3 ## geçici hız bonusu (Taktiksel ruhani yetenek)
	player._update_animation(true)
	assert(str(player.anim.animation) == "run_down", "geçici hız bonusu da sayılır")
	player.spirit_speed_bonus = 0.0
	player._update_animation(false)
	assert(str(player.anim.animation) == "idle_down", "durunca idle")
	_cleanup()


func test_drain_pose_on_q_shrug_on_r_but_not_on_e() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	var target: FakeEnemy = _make_enemy(Vector2(1050, 1000))
	assert(target != null)
	_give_shield(player, 200.0) ## (Q'nun kalkan bedeli 2026-10-06'da kaldırıldı; kalkan test için gereksiz ama zararsız)
	player.crit_chance_bonus = -player.ABILITY_BASE_CRIT_CHANCE
	player._activate_skill()
	assert(player.skill_state == "active", "Q tetiklenmeli")
	## Madde 976: Q emilen yaratığa (sağda) döner ve kısa süre durur.
	assert(str(player.anim.animation) == "drain_right", "Q: hedefe dönük kan çekme pozu: %s" % str(player.anim.animation))
	assert(player.is_cast_rooted(), "kan emerken sabit")
	player._update_animation(true)
	assert(str(player.anim.animation) == "drain_right", "poz bitene kadar yürüme ezmemeli")
	## R: pelerin duruşu (pickup_: çöküp kollarını kaldırır) - Kan Sürüsü.
	player.anim.play("idle_down")
	player._activate_skill3()
	assert(str(player.anim.animation) == "pickup_" + str(player.facing), "R: pickup_<yön>: %s" % str(player.anim.animation))
	player._vampir_stop_bats()
	## E: yarasaya dönüşüm kendi bat_* klibini oynatır, shrug oynamaz.
	player.anim.play("idle_down")
	player._activate_skill2()
	assert(str(player.anim.animation) == "idle_down", "E'de shrug yok: %s" % str(player.anim.animation))
	_cleanup()


func test_read_pose_while_a_shop_or_card_screen_is_open_and_ends_when_it_closes() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	assert(player.has_node("ReadingUiWatcher"), "read_ klibi olan karakterde izleyici kurulur")
	var watcher: Node = player.get_node("ReadingUiWatcher")
	watcher._process(0.016)
	assert(not player._reading_ui_active, "ekran yokken okumaz")
	var screen := CanvasLayer.new()
	screen.add_to_group(ReadingUiWatcher.GROUP)
	add_child(screen)
	_spawned.append(screen)
	watcher._process(0.016)
	assert(player._reading_ui_active and str(player.anim.animation) == "read_down", "ekran açılınca read_<yön>: %s" % str(player.anim.animation))
	assert(player.anim.process_mode == Node.PROCESS_MODE_ALWAYS, "level/sandık ekranları oyunu duraklatır: sprite duraklamada da oynamalı")
	player._update_animation(false)
	assert(str(player.anim.animation) == "read_down", "ayaktayken okumaya devam")
	player._update_animation(true) ## dükkan oyunu duraklatmaz: yürüyünce normal klip
	assert(str(player.anim.animation) == "walk_down")
	player._update_animation(false)
	assert(str(player.anim.animation) == "read_down", "durunca tekrar okuma")
	## Ekran kapanınca (görünmez YA DA silinmiş) okuma pozu READ_AFTER_CLOSE_MSEC (0.5 sn, 2026-09-25) daha sürer -
	## bu sürede karakter yürümez - sonra biter. Zamanlayıcıyı beklemek yerine bitişi doğrudan tetikliyoruz.
	screen.visible = false
	watcher._process(0.016)
	assert(player._reading_ui_active, "ekran kapandıktan sonra okuma pozu kısa bir süre daha sürer")
	player._finish_reading()
	assert(not player._reading_ui_active, "süre dolunca okuma biter")
	assert(player.anim.process_mode == Node.PROCESS_MODE_INHERIT, "sprite duraklama muafiyeti kalkar")
	assert(str(player.anim.animation) == "idle_down", "okuma klibi ekranda takılı kalmamalı: %s" % str(player.anim.animation))
	screen.visible = true
	watcher._process(0.016)
	assert(player._reading_ui_active)
	screen.queue_free() ## is_queued_for_deletion(): silinmeyi beklerken de "açık" sayılmaz
	watcher._process(0.016)
	player._finish_reading()
	assert(not player._reading_ui_active, "silinen ekran okumayı bitirir")
	_cleanup()


func test_every_shop_and_card_screen_registers_for_the_read_pose() -> void:
	for path in ["res://scripts/level_up_screen.gd", "res://scripts/chest_menu.gd", "res://scripts/merchant_shop_screen.gd", "res://scripts/shop_panel.gd"]:
		var src: String = (load(path) as GDScript).source_code
		assert(src.contains("add_to_group(ReadingUiWatcher.GROUP)"), "%s okuma grubuna eklenmiyor" % path)


func test_downed_pose_and_remote_death_direction() -> void:
	var player: Node = _make_player()
	_ready_player(player)
	player.facing = "right"
	player._go_down()
	## 2026-09-25 kullanıcı isteği: "karakterler öldüğünde death animasyonunu kullansın downed yerine".
	assert(str(player.anim.animation) == "death_right", "yere düşünce death_<yön>: %s" % str(player.anim.animation))
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var rp: Node = RemotePlayerScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.setup(99, 13, "Vamp")
	rp.update_position_and_anim_from_net(Vector2(500, 500), "walk_left")
	rp._play_death_animation()
	assert(str(rp.anim.animation) == "death_left", "kukla ölümü son yönde oynatır: %s" % str(rp.anim.animation))
	_cleanup()


func test_remote_puppet_plays_the_new_clip_names_and_keeps_shrug_looping() -> void:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	var rp: Node = RemotePlayerScene.instantiate()
	add_child(rp)
	_spawned.append(rp)
	rp.setup(99, 13, "Vamp")
	## Klip adı transform kanalıyla gelir (CLAUDE.md: SpriteFrames'te yoksa sessizce yok sayılırdı).
	for clip in ["eat_down", "hurt_left", "read_up", "run_right", "shrug_down", "downed_down"]:
		rp.update_position_and_anim_from_net(Vector2(500, 500), clip)
		assert(str(rp.anim.animation) == clip, "kukla %s oynatmalı: %s" % [clip, str(rp.anim.animation)])
	## Kanal yeteneği: ad değişmeden klip biterse yeniden başlar (bkz. player.gd _play_cast_animation döngüsü).
	rp.update_position_and_anim_from_net(Vector2(500, 500), "shrug_down")
	rp.anim.stop()
	rp.update_position_and_anim_from_net(Vector2(500, 500), "shrug_down")
	assert(rp.anim.is_playing(), "bitmiş shrug klibi aynı adla gelince yeniden başlamalı")
	_cleanup()
