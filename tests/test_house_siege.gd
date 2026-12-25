extends Node

## EV KUŞATMASI + AÇILIŞ (2026-10-19, madde 313): ev canı süreyle (evde 10 sn'den uzun kalınca sn'de 1, 5 dk), dışarıda savaşırken onarım,
## yıkılış/açılış, babaanne canı + kalıcı ölüm, çatlak aşamaları, açılış evreleri (huzur -> geri sayım -> saldırı; yaratık/saat kapısı),
## babaannenin evreye göre işi (endişe / pencere / kuşatmada endişe), oyuncunun açılış yeri.

const HouseInteriorScript: GDScript = preload("res://scripts/house_interior.gd")
const SiegeScript: GDScript = preload("res://scripts/house_siege.gd")
const IntroScript: GDScript = preload("res://scripts/house_intro.gd")
const DamageFxScript: GDScript = preload("res://scripts/house_damage_fx.gd")
const BabaanneScript: GDScript = preload("res://scripts/babaanne_npc.gd")
const FakePlayerScript = preload("res://tests/test_babaanne.gd").FakePlayer

var _spawned: Array = []
var _prev_map: String = ""


func _track(n: Node) -> Node:
	_spawned.append(n)
	return n


## Yerleşime bakan testler C'yi sınar; varsayılan harita dort_kose D kullanır (madde 971, sınaması test_ev_ici_d). C'li harita: bataklik_ada.
func _use_c_layout() -> void:
	if _prev_map == "":
		_prev_map = GameManager.selected_map
	GameManager.selected_map = "bataklik_ada"


func _cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	if _prev_map != "":
		GameManager.selected_map = _prev_map
		_prev_map = ""
	GameManager.invasion_pending = false
	GameManager.babaanne_target = null
	GameManager.babaanne_dead = false
	GameManager.bebek_kacirildi = false
	for c: Node in get_children():
		if c is GrannyDeathCinematic:
			c.free()
	Engine.time_scale = 1.0


func _siege() -> HouseSiege:
	var s: HouseSiege = _track(SiegeScript.new())
	add_child(s)
	s.set_process(false)
	return s


func _run(s: HouseSiege, seconds: float, inside: Array, outside: Array = []) -> void:
	var t: float = 0.0
	while t < seconds - 0.0001:
		s.step(1.0, inside, outside)
		t += 1.0


# ------------------------------------------------------------------ ev canı

func test_drain_starts_after_10s_inside_and_lasts_5_minutes() -> void:
	var s: HouseSiege = _siege()
	var p: Node = _track(Node.new())
	_run(s, 30.0, [p])
	assert(is_equal_approx(s.hp, SiegeScript.MAX_HP) and s.shield < SiegeScript.SHIELD_BASE, "kalkan varken içeride beklemek cana değil kalkana yazar: %s" % s.hp)
	s = _siege()
	s.ward_down = true
	_run(s, 9.0, [p])
	assert(is_equal_approx(s.hp, SiegeScript.MAX_HP) and not s.under_attack, "ilk 10 sn ev canı azalmaz: %s" % s.hp)
	_run(s, 2.0, [p])
	assert(s.under_attack and s.hp < SiegeScript.MAX_HP, "10 sn'yi geçince saldırı başlar")
	var collapsed_at: float = -1.0
	var hits: Array = []
	s.collapsed_changed.connect(func(c: bool) -> void: hits.append(c))
	for i in 400:
		s.step(1.0, [p], [])
		if s.collapsed:
			collapsed_at = 11.0 + float(i + 1)
			break
	assert(collapsed_at > 0.0, "ev sonunda yıkılır")
	assert(absf(collapsed_at - 310.0) <= 2.0, "evde beklemeyle 5 dk (10 sn + 300 sn) dayanır: %s" % collapsed_at)
	assert(hits == [true], "yıkılış sinyali bir kez: %s" % [hits])
	assert(not s.under_attack and s.hp == 0.0, "yıkılınca saldırı durumu biter")
	_cleanup()


func test_drain_rate_is_independent_of_player_count_and_timer_resets_on_exit() -> void:
	var s: HouseSiege = _siege()
	var a: Node = _track(Node.new())
	var b: Node = _track(Node.new())
	s.ward_down = true
	_run(s, 20.0, [a, b])
	var two: float = SiegeScript.MAX_HP - s.hp
	var s2: HouseSiege = _siege()
	s2.ward_down = true
	_run(s2, 20.0, [a])
	assert(is_equal_approx(two, SiegeScript.MAX_HP - s2.hp), "iki oyuncu bir oyuncuyla aynı hızda yıpratır")
	## çıkıp tekrar giren: süre sıfırdan
	var s3: HouseSiege = _siege()
	_run(s3, 8.0, [a])
	_run(s3, 1.0, [])
	_run(s3, 8.0, [a])
	assert(is_equal_approx(s3.hp, SiegeScript.MAX_HP), "kısa girip çıkmak saldırı başlatmaz (kesintisiz 10 sn)")
	_cleanup()


func test_regen_only_when_nobody_inside_and_fighting_outside_then_reopens() -> void:
	var s: HouseSiege = _siege()
	var p: Node = _track(Node.new())
	s.hp = 50.0
	s.test_combat = 0
	_run(s, 10.0, [], [p])
	assert(is_equal_approx(s.hp, 50.0), "dışarıda savaş yokken onarılmaz")
	s.test_combat = 1
	_run(s, 10.0, [], [p])
	assert(is_equal_approx(s.hp, 50.0 + 10.0 * SiegeScript.REGEN_PER_SEC), "savaşırken yavaşça onarılır: %s" % s.hp)
	_run(s, 3.0, [p], [p])
	assert(is_equal_approx(s.hp, 50.0 + 10.0 * SiegeScript.REGEN_PER_SEC), "biri içerideyken onarım yok")
	## yıkık ev %40'ta açılır
	s.hp = 0.0
	s._apply_collapsed(true)
	var opened: Array = []
	s.collapsed_changed.connect(func(c: bool) -> void: opened.append(c))
	var secs: int = 0
	while s.collapsed and secs < 1000:
		s.step(1.0, [], [p])
		secs += 1
	assert(not s.collapsed and opened == [false], "onarılınca kapı açılır")
	assert(absf(float(secs) - SiegeScript.MAX_HP * SiegeScript.REOPEN_RATIO / SiegeScript.REGEN_PER_SEC) <= 2.0,
			"sıfırdan açılış ~4 dk savaş: %d sn" % secs)
	_cleanup()


func test_smithy_interior_is_not_the_house() -> void:
	var s: HouseSiege = _siege()
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.is_indoors = true
	p.add_to_group("player")
	add_child(p)
	p.global_position = HouseInterior.INTERIOR_OFFSET
	assert(HouseSiege.in_house(p), "ev iç mekanındaki oyuncu evde sayılır")
	p.global_position = HouseSiege.SMITHY_INTERIOR_OFFSET
	assert(not HouseSiege.in_house(p) and HouseSiege.in_smithy(p), "demircideki oyuncu evde sayılmaz")
	assert(not s._living_players(true).has(p) and not s._living_players(false).has(p), "demirci iki listeye de girmez")
	for i in 30:
		s.step(1.0, s._living_players(true), s._living_players(false))
	assert(not s.under_attack and is_equal_approx(s.hp, SiegeScript.MAX_HP), "demircide ev canı azalmaz")
	_cleanup()


func test_invasion_pending_freezes_siege_and_game_clock() -> void:
	var s: HouseSiege = _siege()
	GameManager.invasion_pending = true
	s.set_process(true)
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.is_indoors = true
	p.add_to_group("player")
	add_child(p)
	for i in 30:
		s._process(1.0)
	assert(is_equal_approx(s.hp, SiegeScript.MAX_HP), "açılışta ev yıpranmaz")
	var t0: float = GameManager.game_time
	GameManager._process(5.0)
	assert(is_equal_approx(GameManager.game_time, t0), "açılış sürerken oyun saati işlemez")
	GameManager.invasion_pending = false
	GameManager._process(5.0)
	assert(GameManager.game_time > t0, "saldırı başlayınca saat işler")
	GameManager.game_time = t0
	_cleanup()


func test_client_applies_host_state_and_collapse_event() -> void:
	var s: HouseSiege = _siege()
	var got: Array = []
	s.collapsed_changed.connect(func(c: bool) -> void: got.append(c))
	var attacks: Array = []
	s.attack_started.connect(func() -> void: attacks.append(1))
	s.apply_state(120.0, SiegeScript.F_ATTACK)
	assert(is_equal_approx(s.hp, 120.0) and s.under_attack and attacks.size() == 1, "durum paketi uygulanır")
	s.apply_state(0.0, SiegeScript.F_COLLAPSED)
	assert(s.collapsed and got == [true], "yıkılış bayrağı olay olarak işlenir")
	s.apply_state(130.0, 0)
	assert(not s.collapsed and got == [true, false], "açılış")
	_cleanup()


# ------------------------------------------------------------------ babaanne canı

func test_granny_damage_and_permanent_death() -> void:
	var s: HouseSiege = _siege()
	var seen: Array = []
	s.granny_hp_changed.connect(func(h: float, d: bool) -> void: seen.append([h, d]))
	s.granny_damage(30.0)
	assert(is_equal_approx(s.granny_hp, 70.0) and not s.granny_dead, "can 100'den düşer")
	s.granny_damage(80.0)
	assert(s.granny_dead and s.granny_hp == 0.0 and GameManager.babaanne_dead, "ölüm kalıcı (GameManager'a da)")
	s.granny_damage(10.0)
	s._set_granny(100.0, false)
	assert(s.granny_dead and s.granny_hp == 0.0, "ölmüş babaanne dirilmez / iyileşmez")
	assert(seen.size() == 2 and seen[1] == [0.0, true], "sinyaller: %s" % [seen])
	_cleanup()


func test_granny_regens_after_calm_and_outside_grandma_can_be_healed() -> void:
	var w: Node2D = _track(Node2D.new())
	add_child(w)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var bab: BabaanneNpc = house.get_babaanne()
	var siege: HouseSiege = house.get_siege()
	bab.go_outside(w, Vector2(1000.0, 1000.0))
	assert(bab.is_in_group(&"healable_npc"), "dışarıdayken iyileştirme hedefi")
	bab.take_damage(40.0, null)
	siege.regen_granny(HouseSiege.GRANNY_REGEN_DELAY - 0.1)
	assert(is_equal_approx(siege.granny_hp, 60.0), "vuruştan hemen sonra yenilenmez: %s" % siege.granny_hp)
	siege.regen_granny(1.0)
	assert(is_equal_approx(siege.granny_hp, 60.0 + HouseSiege.GRANNY_REGEN_PER_SEC), "sakinleşince yenilenir: %s" % siege.granny_hp)
	bab.heal(10.0)
	assert(is_equal_approx(bab.health, 70.0 + HouseSiege.GRANNY_REGEN_PER_SEC), "yetenekle can basılır: %s" % bab.health)
	bab.heal(500.0)
	assert(is_equal_approx(bab.health, HouseSiege.GRANNY_MAX_HP), "üst sınır")
	bab.come_home(Vector2(1000.0, 980.0))
	assert(not bab.is_in_group(&"healable_npc"), "eve dönerken hedef değil")
	_cleanup()


func test_grandma_goes_outside_is_targetable_takes_damage_and_dies() -> void:
	var w: Node2D = _track(Node2D.new())
	add_child(w)
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var bab: BabaanneNpc = house.get_babaanne()
	var siege: HouseSiege = house.get_siege()
	assert(bab != null and siege != null and house.get_intro() != null and house.get_damage_fx() != null, "kuşatma düğümleri kuruldu")
	assert(siege.name == "HouseSiege" and house.get_intro().name == "HouseIntro", "RPC yolları sabit adlarla")
	bab.go_outside(w, Vector2(1000.0, 1000.0))
	assert(bab.outside and bab.get_parent() == w and GameManager.babaanne_target == bab, "dışarıda, yaratıklar hedefler")
	assert((bab.feet() - Vector2(1000.0, 1000.0)).length() < 0.5, "kapının yanında durur")
	bab.take_damage(40.0, null)
	assert(is_equal_approx(siege.granny_hp, 60.0), "vuruş babaanne canından düşer: %s" % siege.granny_hp)
	bab.take_damage(70.0, null)
	assert(bab.is_dead and GameManager.babaanne_target == null and GameManager.babaanne_dead, "öldü, hedef değil")
	assert(bab.current_clip().begins_with("death_"), "ölüm klibi: %s" % bab.current_clip())
	assert(not bab.can_talk(p), "ölüyle konuşulmaz")
	var cin: GrannyDeathCinematic = get_node_or_null("GrannyDeathCinematic") as GrannyDeathCinematic
	assert(cin != null and is_equal_approx(Engine.time_scale, GrannyDeathCinematic.SLOW_SCALE), "ölünce ağır çekim sahnesi başlar")
	var baby: BebekNpc = house.get_bebek()
	assert(baby != null and baby.fallen and GameManager.bebek_kacirildi, "babaanne ölünce bebek düşer")
	assert(cin.camera != null and cin.camera.is_current() and cin.target == baby, "kamera düşen bebeğe döner")
	cin.free()
	assert(is_equal_approx(Engine.time_scale, 1.0), "sahne kalkınca zaman normale döner")
	## eve dönüş: yaşayan babaanne
	_cleanup()


func test_grandma_comes_home_when_house_reopens() -> void:
	var w: Node2D = _track(Node2D.new())
	add_child(w)
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var bab: BabaanneNpc = house.get_babaanne()
	bab.go_outside(w, Vector2(500.0, 500.0))
	bab.come_home(Vector2(520.0, 480.0))
	assert(GameManager.babaanne_target == null, "eve yönelince hedef olmaktan çıkar")
	for i in 80:
		bab._process(0.1)
	assert(not bab.outside and bab.get_parent() == house._interior_instance, "kapıya varınca içeri girer")
	_cleanup()


# ------------------------------------------------------------------ görseller

func test_cracks_appear_in_order_and_grow_as_hp_drops() -> void:
	const F = DamageFxScript
	for i in F.CRACK_AT.size():
		assert(F.crack_stage(i, 1.0) == -1, "tam canda çatlak yok")
		assert(F.crack_stage(i, 0.0) == 2, "yıkıkken hepsi tam boy")
	var prev: int = 0
	for k in range(100, -1, -5):
		var n: int = 0
		for i in F.CRACK_AT.size():
			if F.crack_stage(i, k / 100.0) >= 0:
				n += 1
		assert(n >= prev, "can düştükçe çatlak sayısı azalmaz")
		prev = n
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var fx: HouseDamageFx = house.get_damage_fx()
	var slots: Array[Vector2] = fx.crack_slots()
	assert(slots.size() >= 6, "duvar yüzünde çatlak yeri bulundu: %d" % slots.size())
	for q: Vector2 in slots:
		assert(q.y >= 32.0 and q.y < 240.0, "çatlak duvarda (zemin değil): %s" % q)
	house.get_siege().hp = 0.3 * SiegeScript.MAX_HP
	fx._process(0.3)
	assert(fx.visible_crack_count() >= 5, "can %%30'da çatlaklar görünür: %d" % fx.visible_crack_count())
	fx.debris_burst(Vector2(300.0, 250.0), 4, true)
	for i in 30:
		fx._process(0.05)
	assert(fx.debris_count() == 4, "döküntü yere düşüp kalır")
	_cleanup()


# ------------------------------------------------------------------ açılış

func test_intro_phases_gate_invasion() -> void:
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var intro: HouseIntro = house.get_intro()
	intro.set_process(false)
	intro.begin()
	assert(GameManager.invasion_pending and intro.phase == IntroScript.Phase.PEACE, "huzur: yaratık kapısı kapalı")
	for i in int(ceil(IntroScript.PEACE_SECONDS)):
		intro._process(1.0)
	assert(intro.phase == IntroScript.Phase.COUNTDOWN and GameManager.invasion_pending, "deprem + geri sayım başladı")
	assert(is_equal_approx(IntroScript.COUNTDOWN_SECONDS, 15.0), "geri sayım 15 sn (2026-11-07, 30'dan yarıya)")
	assert(intro.countdown_left() > IntroScript.COUNTDOWN_SECONDS - 1.0, "geri sayım tam başlar: %s" % intro.countdown_left())
	for i in int(IntroScript.COUNTDOWN_SECONDS) + 1:
		intro._process(1.0)
	assert(intro.phase == IntroScript.Phase.DONE and not GameManager.invasion_pending, "geri sayım bitti: saldırı")
	_cleanup()


## 2026-11-07: yükleme katmanı (grup "loading_overlay") ekrandayken açılış saati işlemez - ısınma onun arkasında biter.
func test_intro_clock_waits_for_loading_overlay() -> void:
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var intro: HouseIntro = house.get_intro()
	intro.set_process(false)
	intro.begin()
	var cover: Node = _track(Node.new())
	cover.add_to_group(&"loading_overlay")
	add_child(cover)
	for i in 20:
		intro._process(1.0)
	assert(intro.phase == IntroScript.Phase.PEACE and intro._t == 0.0, "katman ekrandayken huzur saati durur")
	cover.remove_from_group(&"loading_overlay")
	for i in int(ceil(IntroScript.PEACE_SECONDS)):
		intro._process(1.0)
	assert(intro.phase == IntroScript.Phase.COUNTDOWN, "katman kalkınca saat işler")
	_cleanup()


## 2026-11-06 (madde 418, kullanıcı: "deprem seslerini iptal et"): açılış depremi sessiz - sarsıntı/toz/bildirim kalır, ses oynatıcısı kurulmaz.
func test_intro_quake_has_no_sound() -> void:
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var intro: HouseIntro = house.get_intro()
	intro.set_process(false)
	intro.begin()
	intro._set_phase(IntroScript.Phase.COUNTDOWN, 0.0)
	assert(intro._quake_fx_done, "deprem başladı (sarsıntı + toz)")
	for c: Node in intro.get_children():
		assert(not (c is AudioStreamPlayer or c is AudioStreamPlayer2D), "deprem sesi yok: %s" % c.name)
	_cleanup()


func test_grandma_worries_then_looks_out_of_window_then_worries_on_siege() -> void:
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var bab: BabaanneNpc = house.get_babaanne()
	var intro: HouseIntro = house.get_intro()
	assert(bab.window_feet.is_finite(), "pencerenin önü bulundu")
	assert(not bab.chop_spot.is_empty(), "tezgah bulundu (doğrama yeri)")
	var kazan_x: float = bab.stir_spot["feet"].x
	assert(bab.chop_spot["feet"].x - kazan_x > 20.0 and bab.chop_spot["feet"].x - kazan_x < 80.0, "tezgah kazanın sağında")
	assert(bab.stir_spot["face"] == "up" and bab.chop_spot["face"] == "up", "kazanın ve tezgahın önünde, yukarı dönük (madde 313)")
	intro.set_process(false)
	intro.begin()
	assert(bab.current_activity() == BabaanneScript.Act.COOK, "huzurda mutfakta")
	intro._set_phase(IntroScript.Phase.COUNTDOWN, 1.0)
	assert(bab.current_activity() == BabaanneScript.Act.WORRY, "deprem: endişe")
	intro._set_phase(IntroScript.Phase.COUNTDOWN, 5.0)
	assert(bab.current_activity() == BabaanneScript.Act.WINDOW, "pencereden bakar")
	intro._set_phase(IntroScript.Phase.DONE, 0.0)
	house.get_siege().under_attack = true
	assert(bab.current_activity() != BabaanneScript.Act.WORRY, "kuşatmada çoğunlukla işinin başında")
	var worried: float = 0.0
	for i in 600: ## 60 sn kuşatma
		bab._tick_siege_worry(0.1)
		if bab.current_activity() == BabaanneScript.Act.WORRY:
			worried += 0.1
	assert(worried > 3.0 and worried < 20.0, "arada kısa endişe anları (60 sn'de %.1f sn)" % worried)
	house.get_siege().under_attack = false
	assert(bab.at_war(), "saldırıdan sonra savaşın farkında")
	_cleanup()


func test_intro_spots_seat_first_player_and_spread_others() -> void:
	_use_c_layout()
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var walk: Dictionary = house.walkable_cells()
	var feet_seen: Array = []
	var seated: int = 0
	for i in 8:
		var sp: Dictionary = house.intro_spot(i)
		var f: Vector2 = sp["feet"]
		for q in feet_seen:
			assert((q as Vector2).distance_to(f) > 20.0, "açılış yerleri üst üste değil (%d)" % i)
		feet_seen.append(f)
		if sp["seat"]:
			seated += 1
		else:
			assert(walk.has(Vector2i(floori(f.x / 16.0), floori(f.y / 16.0))), "ayakta duran açık zeminde (%d: %s)" % [i, f])
	assert(house.intro_spot(0)["seat"], "ilk oyuncu koltukta oturur")
	assert(not house.intro_spot(1)["seat"], "ikinci şöminenin yanında ayakta")
	var want_seats: int = 2 if HouseInteriorScript.EV_YERLESIMI_C else 3 ## C (2026-12-02): okuma köşesi yok
	assert(seated == want_seats, "%d koltuk (2 şömine + okuma): %d" % [want_seats, seated])
	_cleanup()


func _outside_granny() -> Dictionary:
	var w: Node2D = _track(Node2D.new())
	add_child(w)
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var bab: BabaanneNpc = house.get_babaanne()
	p.global_position = Vector2(-9000.0, -9000.0) ## oyuncu uzakta (çekim yok)
	bab.go_outside(w, Vector2(1000.0, 1000.0))
	return {"w": w, "bab": bab, "house": house, "player": p}


func test_grandma_flees_walking_from_creatures_then_returns_home() -> void:
	var g: Dictionary = _outside_granny()
	var bab: BabaanneNpc = g["bab"]
	var foe := Node2D.new()
	foe.add_to_group("enemies")
	g["w"].add_child(foe)
	_track(foe)
	foe.global_position = Vector2(1040.0, 1000.0)
	var d0: float = bab.feet_world().distance_to(foe.global_position)
	var walked: bool = false
	for i in 30:
		bab._process(0.1)
		walked = walked or bab.current_clip().begins_with("carry_walk_")
	var d1: float = bab.feet_world().distance_to(foe.global_position)
	assert(walked, "bebek kucağında yürüyerek kaçar (carry_walk klibi)")
	assert(d1 > d0 + 80.0, "yaratıktan uzaklaştı: %.0f -> %.0f" % [d0, d1])
	assert(bab.feet_world().x < 1000.0, "yaratığın tersine (sola) kaçtı: %s" % bab.feet_world())
	assert(GameManager.babaanne_target == bab, "kaçarken de hedef (yaratıklar saldırabilir)")
	foe.queue_free()
	await get_tree().process_frame
	var far: float = bab.feet_world().distance_to(Vector2(1000.0, 1000.0))
	for i in 140:
		bab._process(0.1)
	assert(bab.feet_world().distance_to(Vector2(1000.0, 1000.0)) < far - 40.0, "sakinleşince evin önüne döner")
	_cleanup()


func test_grandma_flees_toward_nearest_outdoor_player() -> void:
	var g: Dictionary = _outside_granny()
	var bab: BabaanneNpc = g["bab"]
	g["player"].global_position = Vector2(1000.0, 1400.0) ## aşağıda, DIŞARIDA bir oyuncu (ev _ready'de içeri almıştı)
	g["player"].is_indoors = false
	var foe := Node2D.new()
	foe.add_to_group("enemies")
	g["w"].add_child(foe)
	_track(foe)
	foe.global_position = Vector2(1060.0, 1000.0)
	for i in 20:
		bab._process(0.1)
	var f: Vector2 = bab.feet_world()
	assert(f.y > 1020.0 and f.x < 1000.0, "yaratıktan uzağa VE oyuncuya doğru (sol-aşağı): %s" % f)
	_cleanup()


func test_client_grandma_follows_host_position() -> void:
	var g: Dictionary = _outside_granny()
	var bab: BabaanneNpc = g["bab"]
	var siege: HouseSiege = g["house"].get_siege()
	siege.granny_net_pos = Vector2(1300.0, 1000.0)
	bab._follow_net(0.1, siege)
	assert(bab.feet_world().distance_to(Vector2(1300.0, 1000.0)) < 0.5, "çok uzaksa ışınlanır")
	siege.granny_net_pos = Vector2(1330.0, 1000.0)
	for i in 20:
		bab._follow_net(0.05, siege)
		bab._step_walk(0.05)
	assert(bab.feet_world().distance_to(Vector2(1330.0, 1000.0)) < 2.0, "yakınsa yürüyerek yetişir: %s" % bab.feet_world())
	_cleanup()


func test_grandma_pauses_for_breath_while_fleeing() -> void:
	var g: Dictionary = _outside_granny()
	var bab: BabaanneNpc = g["bab"]
	var foe := Node2D.new()
	foe.add_to_group("enemies")
	g["w"].add_child(foe)
	_track(foe)
	var rested: bool = false
	var walked_after: bool = false
	for i in 70:
		foe.global_position = bab.feet_world() + Vector2(50.0, 0.0) ## yaratık peşinde
		bab._process(0.1)
		if bab._rest_t > 0.0 and not bab.is_walking():
			rested = true
		elif rested and bab.is_walking():
			walked_after = true
	assert(rested, "kaçarken soluklanır (yaratıklar yetişebilsin)")
	assert(walked_after, "soluklandıktan sonra yine kaçar")
	_cleanup()


# ------------------------------------------------------------------ iç mekan çarpışma v2 + derinlik (madde 313)

func _blocked(rects: Array, p: Vector2) -> bool:
	for r in rects:
		if (r as Rect2).has_point(p):
			return true
	return false


func test_interior_walls_are_continuous_doors_open_furniture_only_footprint() -> void:
	_use_c_layout()
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var rects: Array = house.collision_rects()
	## odaları ayıran dikey duvarlar boydan boya (eskiden kesik kesik: içinden geçiliyordu)
	## B yerleşimi (madde 790): sol yatak odası dış sol duvarda (bölme direği sütun 9), mutfak-salon arası direk yok; ön duvar/kapı 176 px solda
	## C yerleşimi (2026-12-02): kapılar B ile aynı sütunda (6-7), sağ bölme direği sütun 27, ön duvar yalnız kapı bölümü (sütun 5..9),
	## kanatların geri kalanı dış kiriş (satır 11) -> alt köşeler kapalı; koltuklar 3 sütun (48 px) solda
	var yc: bool = HouseInteriorScript.EV_YERLESIMI_C
	var yb: bool = HouseInteriorScript.EV_YERLESIMI_B or yc
	var dx: int = -176 if yb else 0
	var sofa_dx: float = -48.0 if yc else 0.0
	var walls: Array = [[136.0, 164.0], [424.0, 452.0]] if yc else ([[136.0, 164.0], [478.0, 504.0]] if yb else [[168.0, 200.0], [312.0, 340.0], [478.0, 504.0]])
	for wall_x: Array in walls:
		for y in range(100, 172, 4):
			var hit: bool = false
			var x: float = wall_x[0]
			while x <= wall_x[1] and not hit:
				hit = _blocked(rects, Vector2(x, float(y)))
				x += 1.0
			assert(hit, "dikey duvar %s y=%d kesintisiz" % [str(wall_x), y])
	## sol yatak odası ön duvarı: kapı dışında geçilmez, kapı aralığı açık
	var front_xs: Array = [88, 92, 132, 136, 140, 144, 148, 152] if yc else range(200 + dx, 268 + dx, 4)
	for x: int in front_xs:
		var hit: bool = false
		for y in range(188, 224):
			hit = hit or _blocked(rects, Vector2(float(x), float(y)))
		assert(hit, "ön duvar x=%d kapalı" % x)
	for x in range(280 + dx, 298 + dx, 2):
		for y in range(180, 230, 2):
			assert(not _blocked(rects, Vector2(float(x), float(y))), "kapı aralığı açık (%d,%d)" % [x, y])
	## koltuk: yalnız taban izi engel, sırtın arkası yürünebilir (oyuncu koltuğun arkasına geçer, koltuk onu örter)
	assert(not _blocked(rects, Vector2(361.0 + sofa_dx, 168.0)), "koltuk sırtının arkası açık")
	assert(_blocked(rects, Vector2(361.0 + sofa_dx, 176.0)), "koltuğun tabanı engel")
	if yc: ## basamak: kanatların dış kirişi + kapı önü girintilerinin yan duvarları geçilmez (evin dışına çıkılmaz)
		for x in range(24, 76, 8):
			var hit: bool = false
			for y in range(168, 192):
				hit = hit or _blocked(rects, Vector2(float(x), float(y)))
			assert(hit, "sol kanat dış kirişi x=%d kapalı" % x)
		for y in range(228, 268, 8):
			var hit_l: bool = false
			var hit_r: bool = false
			for x in range(78, 98):
				hit_l = hit_l or _blocked(rects, Vector2(float(x), float(y)))
			for x in range(478, 498):
				hit_r = hit_r or _blocked(rects, Vector2(float(x), float(y)))
			assert(hit_l and hit_r, "girinti yan duvarları y=%d kapalı" % y)
	## eşya/duvar ön kopyaları kuruldu; yatak odası kapısı da var ama yalnız SABİT çerçevesiyle (aşağıdaki test)
	var occ: Node = house._interior_instance.get_node_or_null("DepthOccluders")
	assert(occ != null, "derinlik ön kopyaları kuruldu")
	var names: Array = []
	for f in occ.fronts:
		names.append(String(f["layer"].name))
	assert(names.has("Duvarlar") and names.has("ekstra") and names.has("Oda kapıları"), "ön kopya katmanları: %s" % str(names))
	_cleanup()


## 2026-10-20 "kapılardan geçerken kapının üstü üstümüzde görünmüyor, duvar da aynı şekilde" (madde 328): kapı kirişi + yan sütunlar karakteri örter,
## açılan aralık (kapı kanadı + arkasındaki zemin pikseli) ÖRTMEZ (kare tamamen opak: tümü öne alınsaydı aralıktaki karakter de gizlenirdi).
func test_room_door_frame_front_covers_lintel_but_not_the_opening() -> void:
	_use_c_layout()
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var occ: Node = house._interior_instance.get_node_or_null("DepthOccluders")
	assert(occ != null, "derinlik ön kopyaları kuruldu")
	var door_front: Dictionary = {}
	for f: Dictionary in occ.fronts:
		if String(f["layer"].name) == HouseInteriorScript.ROOM_DOOR_LAYER:
			door_front = f
	assert(not door_front.is_empty(), "kapı katmanının ön kopyası var")
	var front: TileMapLayer = door_front["front"]
	assert(front.get_used_cells().size() == 12, "iki kapı x 6 karo: %d" % front.get_used_cells().size())
	## ön kopyanın dokusu maskeli: kiriş/sütun opak, açılan aralık saydam (her açılma karesinde aynı)
	## sol kapının sol üst karosu: A (cozy_ev.tmx) sütun 17, B (cozy_ev_b.tmx, madde 790) sütun 6
	var cell: Vector2i = Vector2i(6, 11) if (HouseInteriorScript.EV_YERLESIMI_B or HouseInteriorScript.EV_YERLESIMI_C) else Vector2i(17, 11)
	assert(front.get_cell_source_id(cell) >= 0, "kapı hücresi ön kopyada")
	var src := front.tile_set.get_source(front.get_cell_source_id(cell)) as TileSetAtlasSource
	var img: Image = src.texture.get_image()
	for k in HouseInteriorScript.ROOM_DOOR_FRAMES:
		var ox: int = k * 32
		assert(img.get_pixel(ox + 5, 5).a > 0.99, "kare %d: üst kiriş opak" % k)
		assert(img.get_pixel(ox + 3, 24).a > 0.99 and img.get_pixel(ox + 28, 24).a > 0.99, "kare %d: yan sütunlar opak" % k)
		assert(img.get_pixel(ox + 16, 28).a < 0.01, "kare %d: kapı aralığı saydam (karakter görünür kalır)" % k)
	## kök: kapının tabanı (yerel y ~221) - kapı aralığında duran (ayağı ~216) karakterin ARKASINDA kalan nesne sayılır, önünde duran (ayağı > kök) örtülmez
	var base: float = float((door_front["bases"] as Dictionary)[cell]) - house.INTERIOR_OFFSET.y
	assert(base > 216.0 and base <= 224.0, "kapı kökü kapı tabanında: %.1f" % base)
	## maske yardımcısı: kareler arasında değişen piksel saydam, değişmeyen aynen kalır
	var sheet := Image.create(64, 2, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.RED)
	sheet.set_pixel(40, 1, Color.BLUE) ## 2. karenin (x 32..63) yerel (8, 1) pikseli farklı
	var masked: Image = HouseInteriorScript.door_frame_image(sheet, 2)
	assert(masked.get_pixel(0, 0).a == 1.0 and masked.get_pixel(40, 0).a == 1.0, "aynı piksel kalır")
	assert(masked.get_pixel(8, 1).a == 0.0 and masked.get_pixel(40, 1).a == 0.0, "değişen piksel her karede saydam")
	_cleanup()


func test_indoor_collider_moves_to_feet_and_restores_outside() -> void:
	_use_c_layout()
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	p.scale = Vector2(0.5, 0.5)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var circle := CircleShape2D.new()
	circle.radius = 16.0
	cs.shape = circle
	cs.position = Vector2(0.0, 2.0)
	p.add_child(cs)
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	## ev _ready'de oyuncuyu içeri aldı
	var r: float = (cs.shape as CircleShape2D).radius * 0.5
	assert(absf(r - HouseInteriorScript.INDOOR_FOOT_RADIUS) < 0.01, "içeride küçük ayak dairesi: %s" % r)
	var center_y: float = cs.position.y * 0.5
	assert(absf(center_y - (HouseInteriorScript.PLAYER_FEET_OFFSET - HouseInteriorScript.INDOOR_FOOT_RADIUS)) < 0.01, "daire ayakta: %s" % center_y)
	house._do_exit_house()
	assert(cs.shape == circle and cs.position == Vector2(0.0, 2.0), "dışarıda eski daire")
	_cleanup()


func test_sleeping_grandma_not_occluded_by_bed() -> void:
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var bab: BabaanneNpc = house.get_babaanne()
	bab._switch_activity(BabaanneScript.Act.SLEEP, true)
	assert(bab.is_sleeping() and not bab.is_in_group(NpcActor.GROUP), "uyurken derinlik listesinde değil (yatak onu örtmesin)")
	bab._switch_activity(BabaanneScript.Act.COOK, true)
	assert(bab.is_in_group(NpcActor.GROUP), "kalkınca yine derinlikte")
	_cleanup()


## 2026-10-19 "kazan büyükannenin üstünde duruyor": ışıksız eşya karolarının malzemesi (cozy_ev_light.gd) ön kopyanın derinlik shader'ını
## eziyordu - kazan/mum/fener herkesin üstüne çiziliyordu. Artık hiçbir ön kopyada karo malzemesi yok; ışıksız eşyalar ayrı, ışıksız
## derinlik kopyasında; karıştıran babaannenin ayağı kazanın kökünün önünde (örtülmez).
func test_unlit_furniture_front_copies_keep_depth_and_grandma_stirs_in_front() -> void:
	var p: FakePlayerScript = _track(FakePlayerScript.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var occ: Node = house._interior_instance.get_node_or_null("DepthOccluders")
	assert(occ != null, "derinlik ön kopyaları kuruldu")
	var kazan_base: float = -INF
	for f: Dictionary in occ.fronts:
		for key: String in ["front", "front_unlit"]:
			if not f.has(key):
				continue
			var fl: TileMapLayer = f[key]
			assert(fl.material is ShaderMaterial, "%s derinlik malzemeli" % fl.name)
			for cell: Vector2i in fl.get_used_cells():
				var td: TileData = fl.get_cell_tile_data(cell)
				assert(td == null or td.material == null, "%s %s karo malzemesi derinliği ezmez" % [fl.name, str(cell)])
				var src := fl.tile_set.get_source(fl.get_cell_source_id(cell)) as TileSetAtlasSource
				if key == "front_unlit" and src.texture.resource_path.get_file() == "Kazan_ocak.png":
					kazan_base = maxf(kazan_base, float(f["bases"][cell]))
		if f.has("front_unlit"):
			var code: String = ((f["front_unlit"] as TileMapLayer).material as ShaderMaterial).shader.code
			assert(code.contains("render_mode unshaded"), "ışıksız kopya ışıksız çizilir (asıl karo gibi)")
	assert(kazan_base > -INF, "kazan ışıksız derinlik kopyasında")
	var bab: BabaanneNpc = house.get_babaanne()
	assert(not bab.stir_spot.is_empty(), "kazan noktası bulundu")
	var feet_y: float = house._interior_instance.to_global(bab.stir_spot["feet"]).y
	assert(feet_y >= kazan_base, "karıştırırken kazanın önünde: ayak %.1f, kazan kökü %.1f" % [feet_y, kazan_base])
	_cleanup()


# ------------------------------------------------------------------ akıncılar (eve vuran yaratık payı)

class FakeRaider extends Node2D:
	var is_dead: bool = false
	var is_boss: bool = false
	var is_elite: bool = false
	var anchored: bool = false
	var _ew_slot: int = 3


func _eligible_raider() -> FakeRaider:
	for i in 64:
		var e: FakeRaider = _track(FakeRaider.new())
		add_child(e)
		if HouseSiege.raid_share_ok(e.get_instance_id()):
			return e
	return null


func test_raid_damage_is_capped_marks_raided_and_collapses() -> void:
	var s: HouseSiege = _siege()
	s.shield = 0.0
	var attacks: Array = []
	s.attack_started.connect(func() -> void: attacks.append(1))
	s.apply_raid_damage(20, 1.0)
	var per_sec: float = float(SiegeScript.RAID_HIT_CAP) * SiegeScript.RAID_DPS
	assert(is_equal_approx(s.hp, SiegeScript.MAX_HP - per_sec), "en fazla RAID_HIT_CAP akıncı sayılır: %s" % s.hp)
	assert(s.raided and attacks.size() == 1 and (s._flags() & SiegeScript.F_RAID) != 0, "vuruluyor bayrağı + uyarı")
	s.apply_raid_damage(1, 1.0)
	assert(is_equal_approx(s.hp, SiegeScript.MAX_HP - per_sec - SiegeScript.RAID_DPS) and attacks.size() == 1, "tek akıncı az vurur, uyarı tekrarlanmaz")
	s.apply_raid_damage(0, 1.0)
	assert(not s.raided, "duvarda kimse yoksa bayrak iner")
	var secs: int = 0
	while not s.collapsed and secs < 200:
		s.apply_raid_damage(99, 1.0)
		secs += 1
	assert(s.collapsed and not s.raided and secs <= int(ceil(SiegeScript.MAX_HP / per_sec)), "kalkansız korunmayan ev ~75 sn'de yıkılır: %d" % secs)
	assert(per_sec <= 4.0, "hasar yavaş: sn'de %s" % per_sec)
	_cleanup()


func test_no_regen_while_raided() -> void:
	var s: HouseSiege = _siege()
	s.test_combat = 1
	s.hp = 200.0
	s.apply_raid_damage(1, 0.0)
	_run(s, 5.0, [], [])
	assert(is_equal_approx(s.hp, 200.0) and not s.regenerating, "vurulurken onarılmaz: %s" % s.hp)
	s.apply_raid_damage(0, 0.0)
	_run(s, 5.0, [], [])
	assert(s.hp > 200.0, "vuruş bitince onarım döner")
	_cleanup()


func test_raid_share_is_about_a_quarter() -> void:
	var n: int = 0
	for i in 4000:
		if HouseSiege.raid_share_ok(1000003 + i * 7919):
			n += 1
	assert(n > 800 and n < 1200, "yaratıkların ~%%25'i akıncı olabilir: %d / 4000" % n)


func test_raid_eligibility_skips_bosses_besiegers_and_released() -> void:
	var s: HouseSiege = _siege()
	var e: FakeRaider = _eligible_raider()
	assert(e != null and s.raid_eligible(e), "sıradan yaratık akıncı olabilir")
	e.is_boss = true
	assert(not s.raid_eligible(e), "boss olmaz")
	e.is_boss = false
	e.is_elite = true
	assert(not s.raid_eligible(e), "elit olmaz")
	e.is_elite = false
	e.add_to_group("besiegers")
	assert(not s.raid_eligible(e), "kuşatma grubu ayrı")
	e.remove_from_group("besiegers")
	e.set_meta(&"raid_done", true)
	assert(not s.raid_eligible(e), "oyuncuya dönen bir daha akıncı olmaz")
	e.remove_meta(&"raid_done")
	e._ew_slot = -1
	assert(not s.raid_eligible(e), "C++ yuvası olmayan olmaz")
	_cleanup()


func test_raider_wall_hit_and_player_pull_ranges() -> void:
	var s: HouseSiege = _siege()
	s.house_rect = Rect2(Vector2(0.0, 0.0), Vector2(200.0, 100.0))
	assert(s.raid_hitting_wall(Vector2(100.0, -30.0)) and s.raid_hitting_wall(Vector2(230.0, 50.0)), "duvar dibi vuruş sayılır")
	assert(not s.raid_hitting_wall(Vector2(100.0, -SiegeScript.RAID_HIT_GAP - 20.0)), "uzaktaki vurmaz")
	for i in 20:
		var g: Vector2 = s.wall_point()
		assert(s.raid_hitting_wall(g), "duvar hedefi vuruş alanında: %s" % g)
	var p: Node2D = _track(Node2D.new())
	add_child(p)
	p.global_position = Vector2(500.0, 500.0)
	assert(HouseSiege.near_any(Vector2(500.0 + SiegeScript.RAID_PULL_RADIUS - 5.0, 500.0), [p], SiegeScript.RAID_PULL_RADIUS), "yakın oyuncu akıncıyı üstüne çeker")
	assert(not HouseSiege.near_any(Vector2(500.0 + SiegeScript.RAID_PULL_RADIUS + 5.0, 500.0), [p], SiegeScript.RAID_PULL_RADIUS), "uzak oyuncu çekmez")
	_cleanup()


func test_release_marks_raider_done_and_collapse_releases_all() -> void:
	var s: HouseSiege = _siege()
	var e: FakeRaider = _eligible_raider()
	e.set_meta(&"raider", true)
	s._raiders.append(e)
	s._collapse_host()
	assert(s.raider_count() == 0 and not e.has_meta(&"raider") and e.has_meta(&"raid_done"), "yıkılınca akıncılar serbest (babaanneye/oyuncuya döner)")
	_cleanup()


func test_client_raid_flag_emits_attack_notice() -> void:
	var s: HouseSiege = _siege()
	var attacks: Array = []
	s.attack_started.connect(func() -> void: attacks.append(1))
	s.apply_state(250.0, SiegeScript.F_RAID)
	assert(s.raided and attacks.size() == 1, "istemci akın bayrağını alır")
	s.apply_state(240.0, SiegeScript.F_RAID)
	assert(attacks.size() == 1, "aynı bayrak tekrar uyarmaz")
	s.apply_state(240.0, 0)
	assert(not s.raided, "bayrak iner")
	_cleanup()


func test_raider_cap_grows_with_players() -> void:
	var s: HouseSiege = _siege()
	assert(s.raider_cap() == SiegeScript.RAID_BASE, "tek oyuncu: %d" % s.raider_cap())
	_cleanup()


func test_granny_cinematic_slows_time_then_finishes() -> void:
	var g: Node2D = _track(Node2D.new())
	add_child(g)
	g.global_position = Vector2(300.0, 200.0)
	var cin: GrannyDeathCinematic = GrannyDeathCinematic.play(self, g)
	var done: Array = []
	cin.finished.connect(func() -> void: done.append(1))
	assert(is_equal_approx(Engine.time_scale, GrannyDeathCinematic.SLOW_SCALE), "ağır çekim")
	assert(cin.camera.is_current(), "sahne kamerası devrede")
	cin._finish()
	assert(done.size() == 1 and is_equal_approx(Engine.time_scale, 1.0), "bitince zaman normal + sinyal")
	cin._finish()
	assert(done.size() == 1, "tek sefer biter")
	cin.free()
	_cleanup()


# ------------------------------------------------------------------ ev kalkanı + ön cephe + dış yıpranma

class ShieldPlayer extends CharacterBody2D:
	var is_dead: bool = false
	var is_downed: bool = false
	var is_indoors: bool = true
	var is_chat_typing: bool = false
	var item_shield_hp: float = 80.0
	var item_shield_max: float = 0.0
	var house_focus: bool = false

	func give_shield_to_house(amount: float) -> float:
		var got: float = minf(item_shield_hp, amount)
		item_shield_hp -= got
		return got


func _burst(s: HouseSiege, amount: float) -> void:
	s._feed_left = 0.0
	s.damage_house(amount / (1.0 - SiegeScript.SHIELD_DAMAGE_REDUCTION) + 0.0001)


func test_shield_has_damage_reduction() -> void:
	var s: HouseSiege = _siege()
	s.damage_house(100.0)
	assert(is_equal_approx(s.shield, SiegeScript.SHIELD_BASE - 100.0 * (1.0 - SiegeScript.SHIELD_DAMAGE_REDUCTION)), "kalkan hasarı azaltır: %s" % s.shield)
	s.apply_raid_damage(30, 1.0, 900.0)
	assert(is_equal_approx(s.shield, SiegeScript.SHIELD_BASE - 1000.0 * (1.0 - SiegeScript.SHIELD_DAMAGE_REDUCTION)), "tavan yok, kalabalık daha hızlı kırar: %s" % s.shield)
	_cleanup()


func test_ward_absorbs_then_breaks_and_hp_takes_hits() -> void:
	var s: HouseSiege = _siege()
	var changes: Array = []
	s.ward_changed.connect(func(up: bool) -> void: changes.append(up))
	assert(is_equal_approx(s.shield, SiegeScript.SHIELD_BASE) and SiegeScript.SHIELD_BASE > 150.0 and s.ward_up(), "ev kalkanı yüksek ve dolu başlar")
	_burst(s, 100.0)
	assert(is_equal_approx(s.shield, SiegeScript.SHIELD_BASE - 100.0) and is_equal_approx(s.hp, SiegeScript.MAX_HP), "kalkan ayaktayken can azalmaz")
	_burst(s, SiegeScript.SHIELD_BASE)
	assert(s.shield == 0.0 and s.ward_down and not s.ward_up() and is_equal_approx(s.hp, SiegeScript.MAX_HP), "kalkan kırılır, taşan hasar cana geçmez")
	assert(changes == [false], "kırılma olayı: %s" % [changes])
	s.damage_house(20.0)
	assert(is_equal_approx(s.hp, SiegeScript.MAX_HP - 20.0), "kırıkken hasar cana")
	_cleanup()


func test_ward_regenerates_slowly_and_comes_back() -> void:
	var s: HouseSiege = _siege()
	_burst(s, SiegeScript.SHIELD_BASE)
	s.regen_shield(1.0)
	assert(is_equal_approx(s.shield, SiegeScript.SHIELD_REGEN_PER_SEC) and s.ward_down, "sn'de azar azar dolar, eşiğe kadar kırık")
	s.regen_shield(SiegeScript.SHIELD_RESTORE)
	assert(not s.ward_down and s.ward_up(), "eşiği geçince kalkan geri gelir")
	s.shield = SiegeScript.SHIELD_BASE - 1.0
	s.regen_shield(10.0)
	assert(is_equal_approx(s.shield, SiegeScript.SHIELD_BASE), "kendiliğinden en çok başlangıç değerine")
	s.shield = 900.0
	s.regen_shield(10.0)
	assert(is_equal_approx(s.shield, 900.0), "aktarılan fazlası korunur, yenilenme eklemez")
	_cleanup()


func test_shield_transfer_is_unlimited_and_collapse_clears() -> void:
	var s: HouseSiege = _siege()
	assert(is_equal_approx(s.add_shield(800.0), 800.0) and is_equal_approx(s.shield, SiegeScript.SHIELD_BASE + 800.0), "istediğimiz kadar aktarılır")
	assert(s.shield_room() == INF, "tavan yok")
	_burst(s, SiegeScript.SHIELD_BASE + 800.0)
	assert(s.ward_down, "kırıldı")
	s.add_shield(SiegeScript.SHIELD_RESTORE)
	assert(s.ward_up(), "aktarım kırık kalkanı hemen geri getirir")
	s._collapse_host()
	assert(s.shield == 0.0 and s.ward_down and s.add_shield(30.0) == 0.0 and s.shield_room() == 0.0, "yıkık eve kalkan aktarılmaz")
	_cleanup()


func test_raid_hits_shield_while_up_then_hp() -> void:
	var s: HouseSiege = _siege()
	s.apply_raid_damage(4, 1.0, 10.0)
	assert(is_equal_approx(s.hp, SiegeScript.MAX_HP) and is_equal_approx(s.shield, SiegeScript.SHIELD_BASE - 10.0 * (1.0 - SiegeScript.SHIELD_DAMAGE_REDUCTION)), "akın önce kalkana, azaltılmış hasar")
	s.shield = 1.0
	s.apply_raid_damage(4, 1.0, 40.0)
	assert(s.ward_down and is_equal_approx(s.hp, SiegeScript.MAX_HP), "kalkan kırıldı, can sağlam")
	s.apply_raid_damage(4, 1.0)
	assert(s.hp < SiegeScript.MAX_HP, "kırıkken akın cana")
	_cleanup()


func test_client_ward_down_flag() -> void:
	var s: HouseSiege = _siege()
	var changes: Array = []
	s.ward_changed.connect(func(up: bool) -> void: changes.append(up))
	s.apply_state(300.0, SiegeScript.F_WARD_DOWN, 0.0)
	assert(s.ward_down and changes == [false], "istemci kırılmayı alır")
	s.apply_state(300.0, 0, 80.0)
	assert(not s.ward_down and changes == [false, true], "geri gelişi alır")
	_cleanup()


func test_shield_syncs_in_state_packet() -> void:
	var s: HouseSiege = _siege()
	s.apply_state(200.0, 0, 42.0)
	assert(is_equal_approx(s.shield, 42.0), "istemci kalkanı paketten alır")
	s.apply_state(190.0, 0)
	assert(is_equal_approx(s.shield, 42.0), "eski paket biçimi kalkanı bozmaz")
	_cleanup()


func test_raid_goals_ward_front_arc_then_door() -> void:
	var s: HouseSiege = _siege()
	s.house_rect = Rect2(Vector2(1000.0, 1000.0), Vector2(160.0, 112.0))
	s.door_pos = Vector2(1080.0, 1104.0)
	var c: Vector2 = s.ward_center()
	for i in 100:
		var g: Vector2 = s.raid_goal_point()
		assert(g.y > c.y, "kalkan ayaktayken hedef kubbenin ÖN kenarı: %s" % g)
		assert(s.raider_hitting(g) and s.ward_edge_dist(g) > 0.0, "kenarda vurur, içeri girmez: %s" % g)
	assert(not s.raider_hitting(c + Vector2(0.0, 10.0)), "kubbenin içindeki vurmaz")
	_burst(s, SiegeScript.SHIELD_BASE)
	for i in 100:
		var g: Vector2 = s.raid_goal_point()
		assert(absf(g.x - s.door_pos.x) <= SiegeScript.RAID_DOOR_SPREAD and g.y > s.house_rect.end.y, "kalkan kırılınca kapıya: %s" % g)
		assert(s.raider_hitting(g), "kapıda vurur: %s" % g)
	_cleanup()


func test_shield_transfer_from_player_inside_house() -> void:
	var p: ShieldPlayer = _track(ShieldPlayer.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var siege: HouseSiege = house.get_siege()
	house._player = p
	siege.shield = 0.0
	var got: float = house.give_player_shield(0.5)
	assert(is_equal_approx(got, SiegeScript.SHIELD_TRANSFER_PER_SEC * 0.5), "basılı tutunca sn'de 60 aktarır: %s" % got)
	assert(is_equal_approx(siege.shield, got) and is_equal_approx(p.item_shield_hp, 80.0 - got), "oyuncunun kalkanı eve geçer")
	house.give_player_shield(5.0)
	assert(p.item_shield_hp == 0.0 and is_equal_approx(siege.shield, 80.0), "oyuncunun kalkanı kadar")
	assert(not house._can_give_shield(), "kalkanı biten aktaramaz")
	p.item_shield_hp = 2000.0
	house.give_player_shield(40.0)
	assert(p.item_shield_hp == 0.0 and is_equal_approx(siege.shield, 2080.0), "ev tavansız: hepsi eve geçer (%s)" % siege.shield)
	_cleanup()


func test_shield_transfer_speeds_up_with_max_shield() -> void:
	var base: float = SiegeScript.SHIELD_TRANSFER_PER_SEC
	assert(is_equal_approx(SiegeScript.shield_transfer_rate(0.0), base))
	assert(is_equal_approx(SiegeScript.shield_transfer_rate(200.0), base * 1.2))
	assert(is_equal_approx(SiegeScript.shield_transfer_rate(1000.0), base * 2.0))
	assert(is_equal_approx(SiegeScript.shield_transfer_rate(100000.0), base * SiegeScript.SHIELD_TRANSFER_MULT_MAX))
	assert(200.0 / SiegeScript.shield_transfer_rate(200.0) < 1000.0 / SiegeScript.shield_transfer_rate(1000.0), "çok kalkan yine daha uzun sürer")
	var p: ShieldPlayer = _track(ShieldPlayer.new())
	p.item_shield_max = 1000.0
	p.item_shield_hp = 1000.0
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	house._player = p
	house.get_siege().shield = 0.0
	var got: float = house.give_player_shield(0.5)
	assert(is_equal_approx(got, base * 2.0 * 0.5), "max kalkan 1000 -> sn'de 120: %s" % got)
	_cleanup()


class BoostedPlayer extends ShieldPlayer:
	func heal_power_mult() -> float:
		return 1.5


func test_heal_power_boosts_given_shield() -> void:
	var p: BoostedPlayer = _track(BoostedPlayer.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var siege: HouseSiege = house.get_siege()
	house._player = p
	siege.shield = 0.0
	var got: float = house.give_player_shield(0.5)
	assert(is_equal_approx(p.item_shield_hp, 80.0 - got) and is_equal_approx(siege.shield, got * 1.5), "iyileştirme gücü eve geçen kalkanı artırır: %s" % siege.shield)
	_cleanup()


func test_space_hold_inside_dome_gives_shield_and_focuses() -> void:
	var p: ShieldPlayer = _track(ShieldPlayer.new())
	p.add_to_group("player")
	add_child(p)
	var house: Node2D = _track(HouseInteriorScript.new())
	add_child(house)
	var siege: HouseSiege = house.get_siege()
	house._player = p
	p.is_indoors = false
	siege.house_rect = Rect2(Vector2(0.0, 0.0), Vector2(160.0, 112.0))
	siege.shield = 0.0
	p.global_position = Vector2(80.0, 115.0)
	assert(house._in_ward(p.global_position), "kubbenin önünde, içinde")
	assert(not house._in_ward(Vector2(80.0, 200.0)), "kubbenin dışı")
	Input.action_press("interact")
	var focus: bool = house._shield_prompt_and_give(0.5)
	assert(focus and house._prompt_label.visible, "Space basılı + duruyor: odak")
	assert(is_equal_approx(siege.shield, SiegeScript.SHIELD_TRANSFER_PER_SEC * 0.5), "dışarıda da aktarır: %s" % siege.shield)
	house._set_focus(focus)
	assert(p.house_focus, "oyuncu odak pozunda")
	Input.action_press("move_right")
	assert(not house._shield_prompt_and_give(0.5), "yürürken odak yok")
	Input.action_release("move_right")
	Input.action_release("interact")
	assert(not house._shield_prompt_and_give(0.5), "bırakınca odak biter")
	house._set_focus(false)
	assert(not p.house_focus, "poz kalkar")
	_cleanup()


func test_focus_pose_clips_for_every_character() -> void:
	var dir: DirAccess = DirAccess.open("res://assets/characters")
	var n: int = 0
	for f: String in dir.get_files():
		## isci_*: Kale kampı NPC'si (madde 1375), Space ile kalkan aktaran oynanır karakter değil
		if not f.ends_with("_frames.tres") or f.begins_with("isci_"):
			continue
		var sf: SpriteFrames = load("res://assets/characters/" + f)
		for d: String in ["down", "left", "right", "up"]:
			var clip: String = HouseFocusFx.ANIM_PREFIX + d
			assert(sf.has_animation(clip) and sf.get_frame_count(clip) >= 4 and sf.get_animation_loop(clip), "%s: %s döngülü odak klibi" % [f, clip])
		n += 1
	assert(n >= 15, "tüm karakterler: %d" % n)


func test_focus_light_starts_on_palms_for_every_character() -> void:
	for f: String in DirAccess.open("res://assets/characters").get_files():
		if not f.ends_with("_frames.tres") or f.begins_with("isci_"):
			continue
		var sf: SpriteFrames = load("res://assets/characters/" + f)
		for d: String in ["down", "left", "right", "up"]:
			var clip: String = HouseFocusFx.ANIM_PREFIX + d
			for fr: int in [0, HouseFocusFx.BREATH_FRAME]:
				var img: Image = sf.get_frame_texture(clip, fr).get_image()
				for v: Vector2 in HouseFocusFx.palm_pixels(clip, fr):
					var c: Color = img.get_pixelv(Vector2i(v))
					assert(c.a > 0.5 and (d == "up" or c.r > c.b), "%s %s kare %d: ışık avuçta başlar %s" % [f, clip, fr, v])


func test_focus_fx_follows_focus_anim_and_lands_on_dome() -> void:
	var s: HouseSiege = _siege()
	s.house_rect = Rect2(Vector2(0.0, 0.0), Vector2(160.0, 112.0))
	var c: Vector2 = s.ward_center()
	var r: float = s.ward_radius()
	var mid := Vector2(c.x, c.y - 10.0)
	var at_center: Vector2 = HouseFocusFx.landing_point(s, c, mid, false)
	assert(absf((c.y - at_center.y) - r * sqrt(1.0 - HouseSiege.WARD_K * HouseSiege.WARD_K)) <= 1.0, "ortada kubbenin tepesine yükselir: %s" % at_center)
	var edge: Vector2 = c + Vector2(0.0, r * HouseSiege.WARD_K - 2.0)
	var at_edge: Vector2 = HouseFocusFx.landing_point(s, edge, edge - Vector2(0.0, 10.0), false)
	assert(at_edge.y <= edge.y - 10.0 - HouseFocusFx.MIN_RISE + 0.5 and at_edge.y > at_center.y, "kenarda kısa ama en az %s" % HouseFocusFx.MIN_RISE)
	assert(HouseFocusFx.landing_point(s, c, mid, true) == mid - Vector2(0.0, HouseFocusFx.INDOOR_RISE), "içeride yukarı süzülür")
	var back: Node2D = _track(Node2D.new())
	add_child(back)
	var w: HouseWard = _track(HouseWard.new())
	add_child(w)
	w.setup(s, back, back)
	var fx: HouseFocusFx = _track(HouseFocusFx.new())
	add_child(fx)
	fx.setup(s, w)
	var body: Node2D = _track(FocusBody.new())
	body.add_to_group("remote_players")
	add_child(body)
	body.global_position = c + Vector2(20.0, 10.0)
	var a: AnimatedSprite2D = body.anim
	a.play("idle_down")
	fx._process(0.1)
	assert(fx.stream_count() == 0, "odakta değilken efekt yok")
	a.play("odak_down")
	var hands: Array[Vector2] = HouseFocusFx.hand_points(a)
	assert(hands.size() == 2 and hands[0].x < body.global_position.x and hands[1].x > body.global_position.x, "eller gövdenin iki yanında: %s" % [hands])
	for k in 12:
		fx._process(0.05)
	assert(fx.stream_count() == 1, "uzaktaki oyuncunun odağı da çizilir")
	var land: Vector2 = (fx._streams.values()[0] as Dictionary)["land"]
	var mid_pt: Vector2 = HouseFocusFx.ribbon_point(hands[0], land, -1.0, 0.5, 0.0, 1.0)
	assert(mid_pt.y < hands[0].y and mid_pt.y > land.y, "kurdele elden kubbeye yükselir")
	assert(w.is_feeding(), "kubbe dolarken parlar")
	var snds: Array[Node] = fx.find_children("*", "AudioStreamPlayer2D", false, false)
	assert(snds.size() == 1, "odakta tek aktarım sesi çalar: %d" % snds.size())
	var snd: AudioStreamPlayer2D = snds[0]
	assert(snd.playing and (snd.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "ses döngülü çalar")
	assert(snd.global_position.is_equal_approx(body.global_position), "ses aktaran oyuncudan gelir")
	a.play("idle_down")
	fx._process(0.05)
	assert(fx.stream_count() == 0, "odak bitince efekt kalkar")
	_cleanup()


class FocusBody extends Node2D:
	var anim: AnimatedSprite2D

	func _init() -> void:
		anim = AnimatedSprite2D.new()
		anim.sprite_frames = load("res://assets/characters/sovalye_frames.tres")
		anim.scale = Vector2(0.5, 0.5)
		add_child(anim)


func test_ward_centers_on_visual_house_bounds() -> void:
	var s: HouseSiege = _siege()
	s.house_rect = Rect2(Vector2(0.0, 0.0), Vector2(160.0, 112.0))
	assert(is_equal_approx(s.ward_center().x, 80.0), "görsel sınır yoksa çekirdek ev")
	s.ward_rect = Rect2(Vector2(0.0, -20.0), Vector2(190.0, 132.0))
	var c: Vector2 = s.ward_center()
	var r: float = s.ward_radius()
	assert(is_equal_approx(c.x, 95.0) and is_equal_approx(c.y, 112.0 - HouseSiege.WARD_LIFT), "kubbe evin GÖRÜNEN sınırının ortasında: %s" % c)
	assert(is_equal_approx(c.x - s.ward_rect.position.x, s.ward_rect.end.x - c.x), "iki yanda eşit pay")
	assert(c.y - r < s.ward_rect.position.y, "baca/çatı kubbenin içinde")
	assert(c.x - r < s.ward_rect.position.x and c.x + r > s.ward_rect.end.x, "ev iki yandan da içeride")
	_cleanup()


func test_house_ward_visual_hits_break_and_restore() -> void:
	var s: HouseSiege = _siege()
	s.house_rect = Rect2(Vector2(0.0, 0.0), Vector2(160.0, 112.0))
	var back: Node2D = _track(Node2D.new())
	var front: Node2D = _track(Node2D.new())
	add_child(back)
	add_child(front)
	var w: HouseWard = _track(HouseWard.new())
	add_child(w)
	w.setup(s, back, front)
	assert(w.back_rect.get_parent() == back and w.front_rect.get_parent() == front and back.get_child(0) == w.back_rect, "arka kabuk evin altında, ön kabuk üstünde")
	assert(is_equal_approx(w.radius, s.ward_radius()) and w.radius > s.house_rect.size.y, "kubbe evin çatısını aşar")
	assert(w.front_rect.global_position.y <= s.ward_center().y - w.radius, "dikdörtgen kubbenin tepesini kapsar")
	var tint: Color = (w.front_rect.material as ShaderMaterial).get_shader_parameter("inner_tint")
	assert(tint.a > 0.03 and tint.a < 0.12 and tint.b > tint.r, "kubbe içi çok hafif mavi")
	w.hit(w.edge_hit_point(s.ward_center() + Vector2(0.0, 200.0)))
	assert(w.active_hits() == 1, "vuruş efekti")
	w._process(HouseWard.HIT_LIFE + 0.05)
	assert(w.active_hits() == 0, "vuruş söner")
	_burst(s, SiegeScript.SHIELD_BASE)
	w._process(0.1)
	assert(w.front_rect.visible and float((w.front_rect.material as ShaderMaterial).get_shader_parameter("break_t")) > 0.0, "kırılma parçalanması")
	assert(not w.front_rect.z_as_relative and w.front_rect.z_index == HouseWard.BREAK_Z, "kırılma evin önde kopyasının üstünde çizilir")
	w._process(HouseWard.BREAK_SECONDS + 0.1)
	assert(not w.front_rect.visible, "kırık kalkan görünmez")
	assert(w.front_rect.z_as_relative and w.front_rect.z_index == 0, "kırılma bitince ön kabuk eski katmanına döner")
	s.add_shield(SiegeScript.SHIELD_RESTORE)
	w._process(0.1)
	w._show = 1.0
	w._process(0.1)
	assert(w.front_rect.visible and float((w.front_rect.material as ShaderMaterial).get_shader_parameter("ward_alpha")) < 1.0, "geri gelirken yavaş belirir")
	_cleanup()


func test_house_ward_shows_only_inside_or_when_struck() -> void:
	var s: HouseSiege = _siege()
	s.house_rect = Rect2(Vector2(0.0, 0.0), Vector2(160.0, 112.0))
	var back: Node2D = _track(Node2D.new())
	add_child(back)
	var me: Node2D = _track(Node2D.new())
	add_child(me)
	me.global_position = s.ward_center() + Vector2(0.0, 600.0)
	var w: HouseWard = _track(HouseWard.new())
	add_child(w)
	w.viewer = me
	w.setup(s, back, back)
	for k in 5:
		w._process(HouseWard.FADE_IN_SECONDS)
	assert(not w.front_rect.visible, "dışarıda ve vuruş yokken kalkan görünmez")
	w.hit(w.edge_hit_point(s.ward_center() + Vector2(0.0, 200.0)))
	w._process(HouseWard.SHOW_IN_SECONDS + 0.01)
	var a_hit: float = float((w.front_rect.material as ShaderMaterial).get_shader_parameter("ward_alpha"))
	assert(w.front_rect.visible and a_hit > 0.99, "vuruş alınca belirir: %s" % a_hit)
	w._process(HouseWard.SHOW_HOLD_SECONDS - HouseWard.SHOW_IN_SECONDS - 0.1)
	w._process(HouseWard.SHOW_OUT_SECONDS * 0.5)
	var a_mid: float = float((w.front_rect.material as ShaderMaterial).get_shader_parameter("ward_alpha"))
	assert(w.front_rect.visible and a_mid > 0.1 and a_mid < 0.9, "vuruş bitince yavaşça solar: %s" % a_mid)
	w._process(HouseWard.SHOW_OUT_SECONDS)
	assert(not w.front_rect.visible, "solunca görünmez")
	me.global_position = s.ward_center()
	w._process(HouseWard.SHOW_IN_SECONDS + 0.01)
	assert(w.front_rect.visible and w.show_amount() > 0.99, "kubbenin içindeyken görünür")
	me.global_position = s.ward_center() + Vector2(0.0, 600.0)
	w._process(0.1)
	assert(w.front_rect.visible and w.show_amount() < 1.0, "çıkınca hemen kaybolmaz, solar")
	_cleanup()


func test_house_ward_hit_sounds_and_muffle() -> void:
	var s: HouseSiege = _siege()
	s.house_rect = Rect2(Vector2(0.0, 0.0), Vector2(160.0, 112.0))
	var back: Node2D = _track(Node2D.new())
	add_child(back)
	var w: HouseWard = _track(HouseWard.new())
	add_child(w)
	w.setup(s, back, back)
	var c: Vector2 = s.ward_center()
	var at: Vector2 = c + Vector2(0.0, 200.0)
	w.hit(w.edge_hit_point(at))
	w.hit(w.edge_hit_point(at))
	assert(w.sounds_played == 1, "ust uste vurusta ses yigilmaz")
	assert(w.hit_players[0].stream == HouseWard.HIT_SOUNDS[0] and w.hit_players[0].global_position.is_equal_approx(w.edge_hit_point(at)), "ses vurulan yerden")
	w._process(HouseWard.HIT_SOUND_GAP + 0.01)
	w.hit(w.edge_hit_point(at))
	assert(w.sounds_played == 2 and w.hit_players[1].stream == HouseWard.HIT_SOUNDS[1], "iki ses sirayla")
	var buses: GDScript = load("res://scripts/audio_buses.gd")
	var body: Node2D = _track(FocusBody.new())
	body.add_to_group("player")
	add_child(body)
	body.global_position = c - Vector2(0.0, HouseSiege.PLAYER_FEET + 10.0)
	var outer := AudioStreamPlayer2D.new()
	back.add_child(outer)
	outer.global_position = c + Vector2(0.0, 400.0)
	for i in 3:
		await get_tree().process_frame
		await get_tree().physics_frame
	assert(buses.in_dome and outer.bus == buses.MUFFLE_BUS, "kalkanin icinde dis ses boguk: %s" % outer.bus)
	assert(w.hit_players[0].bus == &"Master", "kalkan vurus sesi bogulmaz")
	_burst(s, SiegeScript.SHIELD_BASE)
	for i in 3:
		await get_tree().process_frame
		await get_tree().physics_frame
	assert(not buses.in_dome and outer.bus == &"Master", "kalkan kirilinca ses normale doner")
	_cleanup()


func test_exterior_wear_cracks_grow_and_hits_drop_debris() -> void:
	var s: HouseSiege = _siege()
	var w: HouseExteriorWear = _track(HouseExteriorWear.new())
	add_child(w)
	var rect := Rect2(Vector2(0.0, 0.0), Vector2(112.0, 112.0))
	w.setup(s, rect, Vector2(56.0, 104.0), null)
	w._update_cracks()
	assert(w.visible_crack_count() == 0, "sağlam evde çatlak yok")
	s.hp = SiegeScript.MAX_HP * 0.6
	w._update_cracks()
	var mid: int = w.visible_crack_count()
	s.hp = SiegeScript.MAX_HP * 0.15
	w._update_cracks()
	assert(mid > 0 and w.visible_crack_count() > mid, "hasar arttıkça çatlak artar: %d -> %d" % [mid, w.visible_crack_count()])
	for c: Vector2 in w.crack_slots():
		assert(absf(c.x + 16.0 - 56.0) >= HouseExteriorWear.CRACK_DOOR_CLEAR, "çatlak kapının ortasına düşmez: %s" % c)
		assert(c.y >= rect.end.y - rect.size.y * HouseExteriorWear.CRACK_BAND.y - 0.5, "çatlak ön duvarda (çatıda değil): %s" % c)
	assert(w.crack_slots().size() >= 4, "7 karo genişlikte ev en az 4 çatlak yeri: %d" % w.crack_slots().size())
	w.hit()
	assert(w.debris_count() > 0, "vuruş döküntü düşürür")
	_cleanup()


func test_feeding_raises_damage_reduction() -> void:
	var s: HouseSiege = _siege()
	s.set_process(false)
	var full: float = SiegeScript.SHIELD_BASE
	s.add_shield(50.0)
	s.damage_house(100.0)
	var fed_loss: float = 100.0 * (1.0 - SiegeScript.SHIELD_FEED_REDUCTION)
	assert(is_equal_approx(s.shield, full + 50.0 - fed_loss), "aktarım sürerken %95 azaltma")
	s._process(SiegeScript.SHIELD_FEED_HOLD + 0.05)
	var before: float = s.shield
	s.damage_house(100.0)
	assert(is_equal_approx(before - s.shield, 100.0 * (1.0 - SiegeScript.SHIELD_DAMAGE_REDUCTION)), "aktarım bitince normal korumaya döner")
