extends Node

## Evcil hayvanlar (kullanıcı isteği 2026-10-12): katalog, menü seçici, oyuncuya kurulum (köpek).
## Kelebek Ruhu: +%10 saldırı hızı, İLK silah isabetine lazer atışı (gücünün %20'si), 4 yön, uzak kukla.
## Peri: can eksikken 6 sn'de bir gücünün %10'u kadar can, 4 yön + büyü kareleri, uzak kukla.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const PickerScript: GDScript = preload("res://scripts/menu_pet_picker.gd")
const PetCatalog := preload("res://scripts/pet_catalog.gd")
const PetBadge := preload("res://scripts/pet_badge.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")

var _nodes: Array = []
var _saved_pet: String = ""


## Hasar sayan sahte yaratık (enemy.gd take_damage imzası).
class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var taken: Array = []
	var health: float = 100.0
	var is_boss: bool = false
	var is_elite: bool = false

	func _ready() -> void:
		add_to_group("enemies")

	func take_damage(amount: float, _is_crit: bool = false, _shield_pen: float = 0.0, _is_area: bool = false) -> void:
		taken.append(amount)


func _begin() -> void:
	_saved_pet = GameManager.selected_pet


func _end() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			if n.is_in_group("enemies"):
				n.remove_from_group("enemies") ## queue_free kare sonunda işler; sonraki test eski sahte yaratığı görmesin
			n.queue_free()
	_nodes.clear()
	GameManager.selected_pet = _saved_pet


func _player(pet: String) -> Node:
	GameManager.selected_pet = pet
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_nodes.append(p)
	return p


func test_catalog() -> void:
	_begin()
	assert(PetCatalog.KEYS.slice(0, 5) == ["kopek", "kelebek", "peri", "slime", "hayalet"] and PetCatalog.DEFAULT_KEY == "kopek", "beş özel hayvan (madde 509: Minik Cadı + Hayalet), varsayılan köpek")
	assert(PetCatalog.KEYS.slice(5) == PetCatalog.SIMPLE_KEYS + ["ayi", "dovuscu"], "ardından basit evciller + Ayı + Dövüşçü Kedi")
	GameManager.selected_pet = "bozuk"
	assert(PetCatalog.selected() == "kopek", "geçersiz seçim varsayılana düşmeli")
	GameManager.selected_pet = "slime"
	assert(PetCatalog.selected() == "slime")
	GameManager.selected_pet = "papagan"
	assert(PetCatalog.selected() == "kopek", "kaldırılan evcilin eski kaydı varsayılana düşer")
	for k in PetCatalog.KEYS:
		var ic: Texture2D = PetCatalog.icon(k)
		assert(ic != null, "%s ikonu yüklenmeli" % k)
		assert(ic.get_width() > 4 and ic.get_width() <= 48 and ic.get_height() <= 48, "ikon kırpılmış kare olmalı: %s" % str(ic.get_size()))
		assert(PetCatalog.description(k) != "" and PetCatalog.display_name(k) != "")
	_end()


func test_picker_writes_selection_and_emits() -> void:
	_begin()
	GameManager.selected_pet = ""
	MetaProgressScript.set_unlock_all(true) ## Ruh Mağazası kilitleri bu testin konusu değil (bkz. test_meta_progress.gd)
	var picker: PanelContainer = PickerScript.new()
	add_child(picker)
	_nodes.append(picker)
	picker.setup(false)
	assert(GameManager.selected_pet == "kopek", "açılınca varsayılan köpek yazılmalı")
	var got: Array = []
	picker.picked.connect(func(k: String) -> void: got.append(k))
	picker.select("slime")
	assert(GameManager.selected_pet == "slime" and got == ["slime"], "seçim yazılmalı + sinyal")
	picker.select("yok_boyle")
	assert(GameManager.selected_pet == "kopek", "geçersiz anahtar varsayılan olur")
	MetaProgressScript.set_unlock_all(false)
	_end()


func test_dog_pet_spawns_with_owner_stats() -> void:
	_begin()
	var p: Node = _player("kopek")
	assert(p._pet_kind == "kopek", "köpek seçili")
	var base: Node = _player("")
	assert(is_equal_approx(p.luck, base.luck), "köpek şans vermez")
	p._process_pet(0.016)
	assert(p._matthew_pet_alive and is_instance_valid(p._matthew_pet), "köpek ilk karede doğmalı")
	assert(p._matthew_pet.owner_player == p, "köpek sahibine bağlı (statlar sahibinden)")
	assert(p._matthew_pet.is_in_group("player_ally"))
	if is_instance_valid(p._matthew_pet):
		p._matthew_pet.queue_free()
	_end()


func _enemy(pos: Vector2) -> FakeEnemy:
	var e := FakeEnemy.new()
	add_child(e)
	_nodes.append(e)
	e.global_position = pos
	return e


## İki sahte silah: [0] = ilk silah, [1] = ikinci.
func _fake_weapons(p: Node) -> Array:
	p.owned_weapon_nodes.clear()
	var out: Array = []
	for i in 2:
		var w := Node.new()
		add_child(w)
		_nodes.append(w)
		p.owned_weapon_nodes.append(w)
		out.append(w)
	return out


func test_kelebek_gives_attack_speed_and_attaches() -> void:
	_begin()
	assert(PetCatalog.KELEBEK_ATTACK_SPEED == 0.10 and PetCatalog.KELEBEK_CURRENT_HP_PERCENT == 0.08 and PetCatalog.KELEBEK_BOSS_CURRENT_HP_PERCENT == 0.006,
			"kullanıcı değerleri: %10 hız, mevcut canın %8'i (boss/elit %0,6)")
	assert(PetCatalog.KELEBEK_SHOT_INTERVAL == 0.2 and PetCatalog.KELEBEK_BOSS_SHOT_INTERVAL == 1.0, "aynı hedefe 0,2 sn (boss/elit 1 sn)")
	var base: Node = _player("")
	var p: Node = _player("kelebek")
	assert(p._pet_kind == "kelebek" and p.has_node("KelebekRuhu"), "kelebek düğümü kurulmalı")
	assert(is_equal_approx(p.pet_attack_speed, 0.10) and is_equal_approx(base.pet_attack_speed, 0.0))
	assert(is_equal_approx(p._attack_interval_mult_uncapped(), base._attack_interval_mult_uncapped() / 1.1), "atış aralığı /1,1 (+%10 hız; eşyadaki +%10 ile aynı havuz)")
	assert(p.get_attack_speed_bonus_percent() > base.get_attack_speed_bonus_percent(), "stat ekranındaki saldırı hızı artmalı")
	assert(is_equal_approx(p.luck, base.luck), "kelebek şans vermez")
	p._setup_pet()
	assert(is_equal_approx(p.pet_attack_speed, 0.10), "ikinci çağrı tekrar eklememeli")
	_end()


func test_kelebek_shoots_for_every_weapon_hit() -> void:
	_begin()
	var p: Node = _player("kelebek")
	var k: Node = p.get_node("KelebekRuhu")
	var ws: Array = _fake_weapons(p)
	var e1: FakeEnemy = _enemy(Vector2(60, 0))
	var e2: FakeEnemy = _enemy(Vector2(0, 60))
	p.evo_weapon_hit(ws[1], e1, 5.0, Vector2.RIGHT)
	assert(k._bolts == 1, "ikinci silahın isabeti de atış yaptırır")
	p.evo_weapon_hit(ws[0], e1, 5.0, Vector2.RIGHT)
	assert(k._bolts == 1, "aynı yaratığa KELEBEK_SHOT_INTERVAL dolmadan ikinci atış yok")
	p.evo_weapon_hit(ws[0], e2, 5.0, Vector2.DOWN)
	assert(k._bolts == 2, "başka yaratık: ayrı atış")
	e2.is_dead = true
	var e3: FakeEnemy = _enemy(Vector2(-60, 0))
	e3.is_dead = true
	p.evo_weapon_hit(ws[0], e3, 5.0, Vector2.LEFT)
	assert(k._bolts == 2, "ölü yaratığa atış yok")
	p.is_dead = true
	var e4: FakeEnemy = _enemy(Vector2(0, -60))
	p.evo_weapon_hit(ws[0], e4, 5.0, Vector2.UP)
	assert(k._bolts == 2, "sahip yerdeyken atış yok")
	assert(e1.taken.is_empty() and e2.taken.is_empty(), "hasar ışının ilk karesinde verilir, isabet çağrısının içinde değil")
	_end()


## 2026-11-15 kullanıcı: gücünün %20'si yerine hedefin MEVCUT canının yüzdesi (2026-11-30: %8; boss/elit %0,6).
func test_kelebek_bolt_deals_current_hp_percent_on_arrival() -> void:
	_begin()
	var p: Node = _player("kelebek")
	var k: Node = p.get_node("KelebekRuhu")
	var ws: Array = _fake_weapons(p)
	p.damage_bonus = 999.0 ## güç hasarı DEĞİŞTİRMEZ
	var e: FakeEnemy = _enemy(k.global_position + Vector2(80, 0))
	e.health = 300.0
	p.evo_weapon_hit(ws[0], e, 5.0, Vector2.RIGHT)
	e.health = 200.0 ## silah vuruşundan sonra: varıştaki can okunur
	var bolt: Node = null
	for c in k.get_children():
		if c.has_method("launch"):
			bolt = c
	assert(bolt != null, "atış düğümü kelebeğin çocuğu olmalı")
	assert(e.taken.is_empty(), "ışın kurulurken (silah vuruşuyla aynı anda) hasar yok")
	bolt._process(0.016)
	assert(e.taken.size() == 1 and is_equal_approx(e.taken[0], 16.0), "ilk karede: o anki can 200 -> %%8 = 16 hasar: %s" % str(e.taken))
	bolt._process(0.1)
	assert(e.taken.size() == 1, "sönme kareleri tekrar hasar vermez")
	assert(bolt._frame == 1, "80 ms'lik 3 kare: 0,1 sn'de 2. kare")
	bolt._process(0.2)
	assert(bolt.is_queued_for_deletion(), "3 kare (0,24 sn) sonra ışın biter")
	## Görsel sınırı doluyken: atış görseli yok ama hasar yine verilir.
	var e2: FakeEnemy = _enemy(k.global_position + Vector2(0, 80))
	e2.health = 1000.0
	k._bolts = k.MAX_BOLTS
	k.fire_at(e2)
	assert(e2.taken.size() == 1 and is_equal_approx(e2.taken[0], 80.0), "sınır doluyken anında hasar (1000 x %8)")
	## Boss ve elit: %0,6.
	var eb: FakeEnemy = _enemy(k.global_position + Vector2(0, -80))
	eb.health = 10000.0
	eb.is_boss = true
	k.fire_at(eb)
	assert(eb.taken.size() == 1 and is_equal_approx(eb.taken[0], 60.0), "boss 10000 x %%0,6 = 60: %s" % str(eb.taken))
	var ee: FakeEnemy = _enemy(k.global_position + Vector2(0, -90))
	ee.health = 5000.0
	ee.is_elite = true
	k.fire_at(ee)
	assert(ee.taken.size() == 1 and is_equal_approx(ee.taken[0], 30.0), "elit 5000 x %0,6 = 30")
	## Yolda ölen yaratık hasar almaz.
	k._bolts = 0
	var e3: FakeEnemy = _enemy(k.global_position + Vector2(-80, 0))
	k.fire_at(e3)
	e3.is_dead = true
	for c in k.get_children():
		if c.has_method("launch"):
			c._process(1.0)
	assert(e3.taken.is_empty(), "varışta ölü olan yaratığa hasar yok")
	_end()


func test_kelebek_has_four_directions() -> void:
	_begin()
	var p: Node = _player("kelebek")
	var k: Node = p.get_node("KelebekRuhu")
	for a in [&"fly_down", &"fly_up", &"fly_side"]:
		assert(k.FRAMES.has_animation(a) and k.FRAMES.get_frame_count(a) == 4 and k.FRAMES.get_animation_loop(a), "%s: 4 karelik döngü" % a)
	k._face("up")
	assert(k._sprite.animation == &"fly_up" and not k._sprite.flip_h)
	k._face("right")
	assert(k._sprite.animation == &"fly_side" and not k._sprite.flip_h, "yan sayfa sağa bakar")
	k._face("left")
	assert(k._sprite.animation == &"fly_side" and k._sprite.flip_h, "sol = yanın aynası")
	k._face("down")
	assert(k._sprite.animation == &"fly_down" and not k._sprite.flip_h)
	assert(PetCatalog.NAMES["kelebek"] == "Savaş Kuşu" and PetCatalog.is_playable("kelebek"), "Kelebek Ruhu artık Savaş Kuşu ve seçilebilir")
	var sc: float = absf(k.global_scale.y)
	var body: Vector2 = k.to_global(k._sprite.position)
	assert(is_equal_approx(k._sprite.scale.x, PetCatalog.visual_scale("kelebek")) and PetCatalog.visual_scale("kelebek") < 1.0, "kuş karaktere göre küçültülür")
	assert(k.muzzle().y < body.y - 7.0 * sc, "lazer kuşun kafasının üstünden çıkar")
	k._face("right")
	var r: Vector2 = k.muzzle() - k.to_global(k._sprite.position)
	k._face("left")
	var l: Vector2 = k.muzzle() - k.to_global(k._sprite.position)
	assert(r.x > 2.0 * sc and is_equal_approx(l.x, -r.x) and r.y < 0.0, "yanda kafa ileride, sola dönünce aynalanır")
	_end()


func test_remote_kelebek_puppet_is_created_on_first_event_and_never_deals_damage() -> void:
	_begin()
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_nodes.append(rp)
	assert(not rp.has_node("KelebekRuhu"), "başlangıçta kukla yok")
	rp.kelebek_ruhu_event(Vector2.ZERO, false)
	var k: Node = rp.get_node_or_null("KelebekRuhu")
	assert(k != null and k.is_puppet and k._bolts == 0, "\"buradayım\" olayı kuklayı kurar, atış yok")
	rp.kelebek_ruhu_event(Vector2(90, 0), true)
	assert(k._bolts == 1 and rp.get_node("KelebekRuhu") == k, "atış olayı: görsel atış, ikinci kukla yok")
	var e: FakeEnemy = _enemy(Vector2(90, 0))
	k.fire_at(e)
	k._deal(e)
	assert(k._bolts == 1 and e.taken.is_empty(), "kukla hasar vermez / kendi atış kararı yok")
	_end()


func test_peri_heals_ten_percent_attack_power_every_six_seconds_when_hurt() -> void:
	_begin()
	assert(PetCatalog.PERI_HEAL_INTERVAL == 6.0 and PetCatalog.PERI_HEAL_RATIO == 0.10 and PetCatalog.PERI_HEAL_MAX_HP_RATIO == 0.015, "kullanıcı değerleri: 6 sn, %10 / azami canın %1,5'i (2026-11-14)")
	var p: Node = _player("peri")
	var k: Node = p.get_node_or_null("Peri")
	assert(p._pet_kind == "peri" and k != null and not p.has_node("KelebekRuhu"), "peri düğümü kurulmalı")
	p.damage_bonus = 50.0
	var want: float = 5.0 * p.heal_power_mult()
	p.health = p.max_health
	k.process_heal(1.0)
	assert(is_equal_approx(p.health, p.max_health) and not k._casting, "can doluyken büyü yok")
	k.process_heal(30.0)
	p.health = p.max_health - 30.0
	k.process_heal(0.016)
	assert(is_equal_approx(p.health, p.max_health - 30.0 + want), "can eksilir eksilmez: güç 50 -> 5 can (%f / %f)" % [p.health, p.max_health])
	assert(k._casting and k._glow_t == 0.0 and k._sprite.animation == &"fly_down", "can basınca kuş parlamaya başlar")
	k.process_heal(5.9)
	assert(is_equal_approx(p.health, p.max_health - 30.0 + want), "6 sn dolmadan ikinci büyü yok")
	k.process_heal(0.2)
	assert(is_equal_approx(p.health, p.max_health - 30.0 + want * 2.0), "6 sn sonra ikinci büyü")
	p.is_dead = true
	k.process_heal(10.0)
	assert(is_equal_approx(p.health, p.max_health - 30.0 + want * 2.0), "sahip yerdeyken/ölüyken can basmaz")
	p.is_dead = false
	p.health = p.max_health - 1.0
	k.process_heal(0.016)
	assert(is_equal_approx(p.health, p.max_health), "can üst sınırı aşmaz")
	## 2026-11-14 denge turu: düşük güç + yüksek azami can -> can = azami canın %1,5'i (güç x %10 daha küçükse)
	k.process_heal(30.0)
	p.damage_bonus = 2.0
	p.max_health = 1000.0
	p.health = 500.0
	k.process_heal(0.016)
	assert(is_equal_approx(p.health, 500.0 + 15.0 * p.heal_power_mult()), "düşük güç, azami can 1000 -> 15 can (%f)" % p.health)
	_end()


func test_peri_has_four_directions_and_body_glow() -> void:
	_begin()
	var p: Node = _player("peri")
	var k: Node = p.get_node("Peri")
	assert(PetCatalog.NAMES["peri"] == "Metanet Kuşu" and PetCatalog.is_playable("peri"), "Peri artık Metanet Kuşu ve seçilebilir")
	for d in ["down", "up", "side"]:
		assert(k.FRAMES.has_animation("fly_" + d) and k.FRAMES.get_frame_count("fly_" + d) == 4 and k.FRAMES.get_animation_loop("fly_" + d), "fly_%s: 4 karelik döngü" % d)
	k._face("up")
	assert(k._sprite.animation == &"fly_up" and not k._sprite.flip_h)
	k._face("left")
	assert(k._sprite.animation == &"fly_side" and k._sprite.flip_h, "sol = yanın aynası")
	assert(k._glow.get_parent() == k._sprite and k._glow.position == Vector2.ZERO and k._sprite.scale.x < 1.0, "parıltı bedenin çocuğu: aynı yer ve boy")
	assert(not k._glow.visible and k.glow_amount(0.0) == 0.0 and k.glow_amount(k.GLOW_TIME) == 0.0, "boşta parıltı yok")
	k._play_cast()
	k._process(0.1)
	assert(k._glow.visible and k._glow.frame == k._sprite.frame and k._glow.animation == k._sprite.animation and k._glow.flip_h == k._sprite.flip_h, "parıltı bedenin karesini birebir izler")
	assert(k.glow_amount(k.GLOW_RISE) > 0.8, "tüm beden parlar")
	var fx: Node = p.get_node_or_null("PeriHealFx")
	assert(fx != null and fx._u > 0.0 and fx._head.y < fx._feet.y and fx.source == k, "büyüde sahibin üstünde can efekti kurulur (ayaktan başa)")
	assert(fx._from.distance_to(p.to_local(k.body_global())) < 1.0, "parçacıklar kuşun bedeninden çıkar")
	for i in 12:
		k._process(0.1)
	assert(not k._casting and not k._glow.visible, "parıltı söner")
	_end()


func test_remote_peri_puppet_is_created_on_first_event_and_never_heals() -> void:
	_begin()
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_nodes.append(rp)
	assert(not rp.has_node("Peri"), "başlangıçta kukla yok")
	rp.peri_event(false)
	var k: Node = rp.get_node_or_null("Peri")
	assert(k != null and k.is_puppet and not k._casting, "\"buradayım\" olayı kuklayı kurar, büyü yok")
	rp.peri_event(true)
	assert(k._casting and rp.get_node("Peri") == k, "büyü olayı: görsel büyü, ikinci kukla yok")
	assert(rp.has_node("PeriHealFx"), "kuklada da can efekti oynar (MP iki-yer kuralı)")
	k.process_heal(100.0)
	assert(k._cooldown == 0.0, "kukla can basma kararı vermez")
	_end()


func _hit(p: Node, amount: float, src: Node2D) -> float:
	p._last_damage_taken_at_msec = 0 ## temas kilidi sonraki vuruşu yutmasın
	p._shield_combat_timer = 0.0
	p.max_health = 100000.0
	p.health = 100000.0
	var before: float = p.health
	p.take_damage(amount, src)
	return before - p.health


## Doğal takip (kullanıcı 2026-10-13): hayvan sahibin hızını kopyalamaz; yakınken durur, uzaklaşınca uzaklığa göre koşar, sahip sabit hızla giderken geride kalır.
func test_pet_follow_ground_is_not_locked_to_owner_speed() -> void:
	var f = load("res://scripts/pet_follow.gd").new()
	var pos := Vector2.ZERO
	var owner_pos := Vector2(20, 0)
	assert(f.ground_velocity(pos, owner_pos, 0.016, 300.0) == Vector2.ZERO, "rahat bölgede durur")
	owner_pos = Vector2(50, 0)
	assert(f.ground_velocity(pos, owner_pos, 0.016, 300.0) == Vector2.ZERO, "başlama yarıçapının içinde (histerezis) hâlâ durur")
	owner_pos = Vector2(200, 0)
	var v: Vector2 = f.ground_velocity(pos, owner_pos, 0.016, 300.0)
	assert(v.x > 100.0 and absf(v.y) < 0.001, "uzaktaki sahibe doğru koşar: %s" % str(v))
	var near: Vector2 = Vector2(45, 0)
	var slow: Vector2 = f.ground_velocity(Vector2.ZERO, near, 0.016, 300.0)
	assert(slow.length() < v.length(), "yaklaştıkça yavaşlar")
	## Sahip sabit 240 px/sn ile gider: hayvan dur-kalk geride kalır, hızı sahibinkine eşit olmaz.
	pos = Vector2.ZERO
	owner_pos = Vector2(100, 0)
	var vel := Vector2.ZERO
	var speeds: Array = []
	for i in 300:
		owner_pos.x += 240.0 * 0.016
		vel = vel.move_toward(f.ground_velocity(pos, owner_pos, 0.016, 400.0), 1100.0 * 0.016)
		pos += vel * 0.016
		if i > 150:
			speeds.append(vel.x)
	var mn: float = speeds.min()
	var mx: float = speeds.max()
	assert(mx - mn > 5.0, "hız sabit değil, dalgalanır (%f..%f)" % [mn, mx])
	var gap: float = owner_pos.x - pos.x
	assert(gap > 60.0 and gap < 160.0, "koşan sahibin geride kalır ama kopmaz (%f)" % gap)


func test_pet_follow_air_spring_lags_then_settles() -> void:
	var f = load("res://scripts/pet_follow.gd").new()
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var dest := Vector2.ZERO
	var last_gap: float = 0.0
	for i in 200:
		dest.x += 240.0 * 0.016
		var st: Array = f.spring_step(pos, vel, dest, 0.016)
		pos = st[0]
		vel = st[1]
		last_gap = dest.x - pos.x
	assert(last_gap > 20.0 and last_gap < 120.0, "koşan sahibin gerisinde süzülür (%f)" % last_gap)
	for i in 300:
		var st2: Array = f.spring_step(pos, vel, dest, 0.016)
		pos = st2[0]
		vel = st2[1]
	assert(pos.distance_to(dest) < 0.5 and vel.length() < 0.5, "sahip durunca hedefe oturur")


## 2026-12-12: iki kuş savaş dışındayken arada bir sahibin kafasına tüner (madde 1184).
func test_birds_perch_on_head_when_calm_and_leave_on_fight() -> void:
	_begin()
	var BirdPerch: GDScript = load("res://scripts/bird_perch.gd")
	for kind: String in ["kelebek", "peri"]:
		var p: Node = _player(kind)
		var k: Node = p.get_node("KelebekRuhu" if kind == "kelebek" else "Peri")
		var bp = k._perch
		seed(7)
		var t: float = 0.0
		while bp.state == BirdPerch.FLY and t < 60.0:
			bp.tick(p, get_tree(), 0.25)
			t += 0.25
		assert(t >= BirdPerch.CALM_NEEDED and bp.state == BirdPerch.GOING, "%s: sakin kalınca arada bir kafaya gider (%.1f sn)" % [kind, t])
		for i in 120:
			k._process(0.016)
			if k.perch_state() == BirdPerch.SAT:
				break
		assert(k.perch_state() == BirdPerch.SAT, kind + ": kafaya varınca oturur")
		var head: Vector2 = BirdPerch.head_global(p, p.get_node("AnimatedSprite2D"))
		assert(k.global_position.distance_to(head) < 0.01 and String(k._sprite.animation).begins_with("perch_"), kind + ": kafada tünek karesi")
		assert(k._sprite.position.y < 0.0, kind + ": ayaklar kafanın üstünde (sprite yukarı kaydırılır)")
		p.global_position += Vector2(40, 0)
		k._process(0.016)
		assert(k.global_position.distance_to(BirdPerch.head_global(p, p.get_node("AnimatedSprite2D"))) < 0.01, kind + ": sahip yürürken kafada kalır")
		p.health -= 5.0
		k._process(0.016)
		assert(k.perch_state() == BirdPerch.FLY and String(k._sprite.animation).begins_with("fly_"), kind + ": hasar alınca kalkar")
		assert(bp.rest > 0.0 and bp.calm == 0.0, kind + ": kalkınca bir süre tünemez")
		bp.state = BirdPerch.SAT
		assert(bp.notify_fight() and bp.state == BirdPerch.FLY, kind + ": savaş bildirimi kuşu kaldırır")
	_end()


func test_remote_bird_perch_event_sets_puppet_state() -> void:
	_begin()
	var BirdPerch: GDScript = load("res://scripts/bird_perch.gd")
	var rp: Node = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	add_child(rp)
	_nodes.append(rp)
	rp.pet_perch_event("kelebek", true)
	var k: Node = rp.get_node_or_null("KelebekRuhu")
	assert(k != null and k.is_puppet and k.perch_state() == BirdPerch.GOING, "tünek olayı kuklayı kurar ve kafaya yollar")
	rp.pet_perch_event("kelebek", false)
	assert(k.perch_state() == BirdPerch.FLY, "kalk olayı")
	rp.pet_perch_event("peri", true)
	var m: Node = rp.get_node_or_null("Peri")
	assert(m != null and m.perch_state() == BirdPerch.GOING, "metanet kuşu kuklası da tüner")
	_end()


func test_war_bird_laser_is_two_pixels_without_glow() -> void:
	_begin()
	var p: Node = _player("kelebek")
	var k: Node = p.get_node("KelebekRuhu")
	var e: FakeEnemy = _enemy(k.global_position + Vector2(90, 20))
	k.fire_at(e)
	var bolt: Node = null
	for c in k.get_children():
		if c.has_method("launch"):
			bolt = c
	assert(bolt != null)
	for r: Rect2 in bolt.runs():
		assert(minf(r.size.x, r.size.y) == 2.0, "lazer 2 sanat pikseli kalın")
	assert(bolt.get_node_or_null("Halo") == null and bolt.material == null, "gündüz parıltısı yok (kullanıcı: yakışmadı, 2026-12-12)")
	assert(k._sprite.z_index > bolt.z_index, "ateş ederken kuş ışının üstünde (ışın bedenin arkasından çıkar)")
	bolt.free()
	assert(k._sprite.z_index == 0, "ışın bitince kuş normal katmanına döner")
	_end()


class BirdFakeMain extends Node2D:
	func _creature_foot_y(n: Node2D) -> float:
		return n.global_position.y


## 2026-12-12: kuşlar top_level (tuval kökü) olduğu için derinlik sırasına girmiyordu; görsel Main altındaki vekilde,
## ayak = kuşun altındaki sanal yer noktası (hedefinden kuzeye kaydıysa sahibin arkası, yanında / kafada ise önü).
func test_birds_join_depth_order_with_ground_point() -> void:
	_begin()
	var BirdPerch: GDScript = load("res://scripts/bird_perch.gd")
	var Depth: GDScript = load("res://scripts/depth_occluders.gd")
	for kind: String in ["kelebek", "peri"]:
		var main := BirdFakeMain.new()
		add_child(main)
		_nodes.append(main)
		GameManager.selected_pet = kind
		var p: Node2D = PlayerScene.instantiate()
		main.add_child(p)
		await get_tree().process_frame
		await get_tree().process_frame
		var k: Node2D = p.get_node("KelebekRuhu" if kind == "kelebek" else "Peri")
		var proxy: Node2D = k._sprite.get_parent()
		assert(proxy != k and proxy.get_parent() == main and proxy.is_in_group("ysort_pets"), kind + ": görsel Main altındaki derinlik vekilinde")
		assert(proxy.get_meta("_foot_visual") == k._foot_mark, kind + ": ayak = sanal yer işareti")
		var feet: float = Depth.feet_of(p).y
		var dest: Vector2 = k._hover_global()
		assert(BirdPerch.ground_y(p, dest, dest) > feet, kind + ": yanında uçarken sahibin önünde")
		assert(BirdPerch.ground_y(p, dest + Vector2(0, -15), dest) < feet, kind + ": geride (kuzeyde) kalınca sahibin arkasında")
		assert(BirdPerch.ground_y(p, dest + Vector2(0, 15), dest) > feet, kind + ": güneye kayınca önünde")
		for i in 30:
			k._process(0.016)
		await get_tree().process_frame
		assert(absf(k._foot_mark.global_position.y - BirdPerch.ground_y(p, k.global_position, k._hover_global())) < 1.0, kind + ": vekilin ayağı sanal yer noktasında")
		var ext: Vector2 = proxy.get_meta("_depth_extent")
		assert(k._foot_mark.global_position.y - ext.y < k.global_position.y - 4.0, kind + ": derinlik yüksekliği havadaki kuşu da kapsar (yoksa öndeyken öne çıkarılmaz)")
	_end()
