extends Node

## Kullanıcı isteği (2026-10-05):
##  1) "kademe atlamaları önceki kademenin yaratıkları tamamen öldüğünde başlamalı" -> bildirim, o kademenin bossu ve Final,
##     önceki kademenin sağ kalan yaratıkları ölene kadar (enemy_spawner.gd KADEME KAPISI) BAŞLAMAZ.
##  2) "kademelerin numaralarını da romen rakamlarıyla yaz" ve "sadece KADEME <NUMARA> + altında zorluğu gösteren 6 kuru kafa
##     (yarım yarım da artabilir)" -> scripts/tier_display.gd.

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const TierDisplay: GDScript = preload("res://scripts/tier_display.gd")
const SkullIcon: GDScript = preload("res://scripts/skull_icon.gd")
const MainScript: GDScript = preload("res://scripts/main.gd")
const TIER_SECONDS := 100.0


## Boss/Final tetiklerinin kaç kez bakıldığını sayan, geri kalan akışı etkisizleştiren spawner (bkz. test_boss_and_final_triggers_are_polled).
class CountingSpawner extends "res://scripts/enemy_spawner.gd":
	var boss_checks: int = 0

	func _any_living_player_outdoors() -> bool:
		return true

	func _process_waves(_delta: float) -> void:
		pass

	func _check_tier_announcement() -> void:
		pass

	func _check_victory() -> void:
		pass

	func _process_endless() -> void:
		pass

	func _check_boss_tiers() -> void:
		boss_checks += 1

	func _check_final_tier() -> void:
		pass

	func _check_endless_boss_wave() -> void:
		pass


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var velocity: Vector2 = Vector2.ZERO


## Kapıyı tutan "sağ kalan" yaratık taklidi (sadece is_dead + spawn_tier meta okunuyor).
class FakeEnemy extends Node2D:
	var is_dead: bool = false


var _made: Array[Node] = []
var _heard: Array = []


func _on_tier(tier: int) -> void:
	_heard.append(tier)


func _cleanup() -> void:
	if NetworkManager.creature_tier_reached.is_connected(_on_tier):
		NetworkManager.creature_tier_reached.disconnect(_on_tier)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for e: Node in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	GameManager.game_time = 0.0
	NetworkManager.is_multiplayer_active = false


func _spawner() -> Node:
	_cleanup()
	_heard.clear()
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	sp.max_concurrent_enemies = 100000
	sp.tier_duration = 100.0 ## testler 100 sn'lik kademelere göre yazıldı (varsayılan 2026-10-10'da 150 oldu; kademe süresi bu testlerin konusu değil)
	get_tree().current_scene = self ## _spawn_creature current_scene'e ekliyor
	_made.append(sp)
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.global_position = Vector2(500.0, 500.0)
	_made.append(p)
	NetworkManager.creature_tier_reached.connect(_on_tier)
	return sp


func _survivor(spawn_tier: int) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	e.set_meta("spawn_tier", spawn_tier)
	add_child(e)
	e.global_position = Vector2(520.0, 500.0) ## oyuncunun yanında: kapıyı tutar
	_made.append(e)
	return e


# ---------------------------------------------------------------- kapı: bildirim
func test_tier_is_announced_only_after_the_older_creatures_are_dead() -> void:
	var sp: Node = _spawner()
	var old: FakeEnemy = _survivor(1)
	GameManager.game_time = TIER_SECONDS + 1.0 ## saat kademe 2'ye geçti
	sp._check_tier_announcement()
	assert(_heard.is_empty(), "Eski kademeden yaratık sağken Kademe II BAŞLAMAMALI: %s" % str(_heard))
	GameManager.game_time = TIER_SECONDS + 60.0
	sp._check_tier_announcement()
	assert(_heard.is_empty(), "Saat ilerlese de yaratık sağ olduğu sürece başlamamalı: %s" % str(_heard))
	old.is_dead = true
	sp._announce_poll_msec = 0 ## test: 250 ms'lik sayım aralığını bekleme
	sp._check_tier_announcement()
	assert(_heard == [2], "Son eski yaratık ölünce Kademe 2 başlamalı (TEK bildirim): %s" % str(_heard))
	sp._check_tier_announcement()
	assert(_heard == [2], "Aynı kademe tekrar bildirilmemeli: %s" % str(_heard))
	_cleanup()


func test_tier_with_no_survivors_starts_immediately() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = TIER_SECONDS + 1.0
	sp._check_tier_announcement()
	assert(_heard == [2], "Sağ kalan yoksa kademe saatinde hemen başlamalı: %s" % str(_heard))
	_cleanup()


func test_creatures_far_from_every_player_do_not_hold_the_tier() -> void:
	var sp: Node = _spawner()
	var stuck: FakeEnemy = _survivor(1)
	stuck.global_position = Vector2(500.0 + sp.GATE_SURVIVOR_RADIUS + 400.0, 500.0) ## çok uzakta takılı kalmış
	GameManager.game_time = TIER_SECONDS + 1.0
	sp._check_tier_announcement()
	assert(_heard == [2], "Uzaktaki/ulaşılamaz yaratık kademeyi sonsuza dek bekletmemeli: %s" % str(_heard))
	_cleanup()


func test_wait_limit_still_starts_the_tier_if_a_creature_never_dies() -> void:
	var sp: Node = _spawner()
	_survivor(1)
	GameManager.game_time = TIER_SECONDS + 1.0
	sp._check_tier_announcement()
	assert(_heard.is_empty(), "süre dolmadan başlamamalı")
	assert(sp.GATE_MAX_WAIT_MSEC >= 60000, "tamamen ölmesini beklemek için bekleme sınırı kısa olmamalı (en az 60 sn)")
	sp._gate_wait_started_msec = Time.get_ticks_msec() - sp.GATE_MAX_WAIT_MSEC - 10
	sp._announce_poll_msec = 0
	sp._check_tier_announcement()
	assert(_heard == [2], "Sınır dolunca (hiç ölmese de) kademe başlamalı: %s" % str(_heard))
	_cleanup()


# ---------------------------------------------------------------- takılan yaratık kurtarma (2026-10-14)
class StuckEnemy extends Node2D:
	var is_dead: bool = false
	var teleports: int = 0

	func set_gate_rush(_m: float) -> void:
		pass

	func teleport_to(p: Vector2) -> void:
		teleports += 1
		global_position = p


func test_gate_holder_that_stays_out_of_sight_is_teleported_out_to_the_spawn_ring() -> void:
	var sp: Node = _spawner()
	var e := StuckEnemy.new()
	e.add_to_group("enemies")
	e.set_meta("spawn_tier", 1)
	add_child(e)
	_made.append(e)
	e.global_position = Vector2(500.0 + 1000.0, 500.0) ## görüş dışı ama kapıyı tutan (<1600 px) = duvar dibinde takılı
	GameManager.game_time = TIER_SECONDS + 1.0
	sp._check_tier_announcement()
	assert(e.teleports == 0, "kapı daha yeni beklemeye başladı: ışınlanmamalı")
	sp._gate_wait_started_msec = Time.get_ticks_msec() - sp.GATE_RESCUE_DELAY_MSEC - 10
	sp._announce_poll_msec = 0
	sp._check_tier_announcement()
	assert(e.teleports == 1, "kapıyı GATE_RESCUE_DELAY_MSEC'tir tutan görüş dışı yaratık ışınlanmalı: %d" % e.teleports)
	var d: float = e.global_position.distance_to(Vector2(500.0, 500.0))
	assert(d >= sp.min_spawn_distance - 1.0 and d <= sp.max_spawn_distance + 1.0, "oyuncunun doğuş halkasına gitmeli: %f" % d)
	sp._announce_poll_msec = 0
	sp._check_tier_announcement()
	assert(e.teleports == 1, "aralık dolmadan tekrar ışınlanmamalı")
	_cleanup()


func test_stuck_tier_boss_out_of_sight_is_teleported_while_it_holds_the_clock() -> void:
	var sp: Node = _spawner()
	var boss := StuckEnemy.new()
	boss.add_to_group("enemies")
	boss.add_to_group("boss")
	add_child(boss)
	_made.append(boss)
	boss.global_position = Vector2(500.0 + 3000.0, 500.0) ## çok uzakta takılı
	sp._tier_bosses[1] = [boss]
	GameManager.game_time = TIER_SECONDS + 30.0 ## boss sağken saat 1. kademenin sonunda tutulur
	assert(sp.is_tier_held_by_boss(), "boss saati tutmalı")
	sp._boss_hold_rescue_tick()
	assert(boss.teleports == 0, "tutuş yeni başladı")
	sp._boss_hold_started_msec = Time.get_ticks_msec() - sp.BOSS_HOLD_RESCUE_MSEC - 10
	sp._boss_hold_rescue_tick()
	assert(boss.teleports == 1, "görüş dışında takılı boss ışınlanmalı: %d" % boss.teleports)
	assert(boss.global_position.distance_to(Vector2(500.0, 500.0)) < 1500.0, "boss oyuncunun yakınına gelmeli")
	boss.is_dead = true
	sp._boss_hold_rescue_tick()
	assert(sp._boss_hold_started_msec == 0, "boss ölünce sayaç sıfırlanmalı")
	_cleanup()


# ---------------------------------------------------------------- kapı: boss
## madde 934 (2026-12-03): boss kademesi eskileri BEKLEMEZ - eskiler korkup kaçar (enemy.gd begin_boss_retreat), kaçış bitince boss doğar.
## (Eskiden: eskiler ölmeden boss doğmazdı.) Ayrıntılı kaçış testleri tests/test_boss_tier_retreat.gd.
class Retreater extends FakeEnemy:
	var begun: bool = false
	var gone: bool = false

	func begin_boss_retreat(_center: Vector2) -> void:
		begun = true
		add_to_group(&"boss_retreat")

	func finish_boss_retreat() -> void:
		gone = true
		remove_from_group(&"boss_retreat")


func _retreater(spawn_tier: int) -> Retreater:
	var e := Retreater.new()
	e.add_to_group("enemies")
	e.set_meta("spawn_tier", spawn_tier)
	add_child(e)
	e.global_position = Vector2(520.0, 500.0) ## oyuncunun yanında, görüşte
	_made.append(e)
	return e


func test_tier_boss_does_not_wait_for_older_creatures_they_flee_first() -> void:
	var sp: Node = _spawner()
	var old: Retreater = _retreater(4)
	GameManager.game_time = 4.0 * TIER_SECONDS + 1.0
	sp._check_boss_tiers()
	assert(old.begun and not old.gone, "boss kademesi başlar başlamaz eski yaratık kaçar")
	assert(not sp._boss_tiers_spawned.has(5), "kaçış bitmeden boss doğmaz")
	sp._boss_retreat_until_msec = 1 ## kaçış süresi doldu
	sp._boss_retreat_tick()
	assert(old.gone, "süre dolunca kaçan silinir")
	sp._check_boss_tiers()
	assert(sp._tier_bosses.has(5) and sp._boss_tiers_spawned.has(5), "kaçış bitince boss doğar")
	_cleanup()


# ---------------------------------------------------------------- kapı: SON boss (madde 597: ayrı Final kademesi yok)
func test_the_last_boss_also_starts_after_the_retreat() -> void:
	var sp: Node = _spawner()
	var old: Retreater = _retreater(9)
	sp._boss_tiers_spawned[5] = true ## zaman atlandığı için K5 bossu da doğmuş sayılır: onu doğurma
	GameManager.game_time = 9.0 * TIER_SECONDS + 1.0
	sp._check_boss_tiers()
	assert(old.begun and not sp._final_spawned and not sp._boss_tiers_spawned.has(10), "9. kademenin yaratığı kaçarken son boss doğmamalı")
	sp._boss_retreat_until_msec = 1
	sp._boss_retreat_tick()
	sp._check_boss_tiers()
	## Son kademe bir grup olabilir (ana harita: Üç Kardeş, 2026-11-14) - grubun tamamı kaydedilmeli.
	var final_ids: Array = sp._active_boss_tiers()[10]
	assert(sp._final_spawned and sp._final_bosses.size() == final_ids.size(),
		"kaçış bitince son boss(lar) doğmalı ve zafer için kaydedilmeli: %d / %d" % [sp._final_bosses.size(), final_ids.size()])
	_cleanup()


func test_new_game_resets_the_started_tier() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = TIER_SECONDS * 3.0 + 1.0
	sp._check_tier_announcement()
	assert(_heard == [4], "Kademe 4 başlamalı: %s" % str(_heard))
	GameManager.game_time = 0.0 ## yeni oyun
	sp._check_tier_announcement()
	assert(sp._announced_tier == 1 and sp._spawn_tier == 1, "Yeni oyunda başlayan kademe 1'e dönmeli (%d / %d)" % [sp._announced_tier, sp._spawn_tier])
	GameManager.game_time = TIER_SECONDS + 1.0
	sp._check_tier_announcement()
	assert(_heard == [4, 2], "Yeni oyunda kademe 2 tekrar başlamalı: %s" % str(_heard))
	_cleanup()


# ---------------------------------------------------------------- Romen rakamları + kafa satırı
func test_roman_numerals() -> void:
	var want := {1: "I", 2: "II", 3: "III", 4: "IV", 5: "V", 6: "VI", 7: "VII", 8: "VIII", 9: "IX", 10: "X", 11: "XI",
			12: "XII", 13: "XIII", 14: "XIV", 15: "XV", 16: "XVI", 19: "XIX", 40: "XL", 49: "XLIX", 90: "XC", 1994: "MCMXCIV"}
	for n: int in want.keys():
		assert(TierDisplay.to_roman(n) == want[n], "%d -> %s olmalı (bulunan %s)" % [n, want[n], TierDisplay.to_roman(n)])
	assert(TierDisplay.to_roman(0) == "-" and TierDisplay.to_roman(-3) == "-", "0 ve eksi değerler tire")
	assert(TierDisplay.to_roman(5000) == "5000", "çok büyük değer düz sayı kalır")


func test_titles_and_ordinals() -> void:
	assert(TierDisplay.title(4) == "KADEME IV", "başlık sadece KADEME + Romen rakamı: %s" % TierDisplay.title(4))
	assert(TierDisplay.title(1) == "KADEME I")
	assert(TierDisplay.title(9) == "KADEME IX")
	assert(TierDisplay.title(10) == "FİNAL KADEMESİ", "son kademe (madde 597) kendi adıyla")
	assert(TierDisplay.ordinal(5) == "V. Kademe" and TierDisplay.ordinal(10) == "X. Kademe")


func test_skull_steps_grow_with_the_tier_from_half_a_skull_to_six() -> void:
	assert(TierDisplay.skull_steps(1) == 1, "Kademe I: yarım kafa")
	assert(TierDisplay.skull_steps(5) == 6, "Kademe V: tam 3 kafa")
	assert(TierDisplay.skull_steps(9) == 11, "Kademe IX: 5.5 kafa")
	assert(TierDisplay.skull_steps(10) == 12, "son kademe: 6 kafa")
	assert(TierDisplay.skull_steps(40) == 12 and TierDisplay.skull_steps(0) == 0, "sınırlar")
	var prev: int = 0
	for t in range(1, 11):
		var s: int = TierDisplay.skull_steps(t)
		assert(s >= prev, "kafa sayısı azalmamalı (kademe %d: %d < %d)" % [t, s, prev])
		prev = s
	assert(TierDisplay.skull_steps(9) < TierDisplay.skull_steps(10), "son kademe, IX'ten belirgin biçimde ayrı olmalı")
	assert(TierDisplay.skull_steps(10) > TierDisplay.skull_steps(1), "ilk ve son aynı olmamalı")


func test_skull_fills_are_full_half_empty_per_skull() -> void:
	assert(TierDisplay.skull_fills(1) == [1, 0, 0, 0, 0, 0], "I: ilk kafa yarım: %s" % str(TierDisplay.skull_fills(1)))
	assert(TierDisplay.skull_fills(5) == [2, 2, 2, 0, 0, 0], "V: 3 tam: %s" % str(TierDisplay.skull_fills(5)))
	assert(TierDisplay.skull_fills(4) == [2, 2, 1, 0, 0, 0], "IV: 2.5 kafa: %s" % str(TierDisplay.skull_fills(4)))
	assert(TierDisplay.skull_fills(10) == [2, 2, 2, 2, 2, 2], "son kademe: 6 tam kafa")
	assert(TierDisplay.skull_fills(9) == [2, 2, 2, 2, 2, 1], "IX: son kafa yarım: %s" % str(TierDisplay.skull_fills(9)))
	for t in range(1, 11):
		var total: int = 0
		for f: int in TierDisplay.skull_fills(t):
			total += f
		assert(total == TierDisplay.skull_steps(t), "kafa dolulukları adım sayısıyla uyuşmalı (kademe %d)" % t)


func test_skull_row_control_sizes_and_draws_every_tier_without_errors() -> void:
	_cleanup()
	var row := Control.new()
	row.set_script(TierDisplay)
	add_child(row)
	_made.append(row)
	for t in range(1, 11):
		row.call("set_tier", t, 3)
		await get_tree().process_frame ## _draw bu karede çalışır (hata varsa test çıktısında görünür)
		assert(row.custom_minimum_size == Vector2(TierDisplay.ROW_W, TierDisplay.SKULL_H) and row.custom_minimum_size == TierDisplay.row_size(3),
				"satır boyutu 157x30 (arayüz birimi 3 = doku 1 kat): %s" % str(row.custom_minimum_size))
		assert(int(row.call("get_tier")) == t)
	_cleanup()


func test_skull_icon_textures_and_whole_multiple_sizes() -> void:
	## Kullanıcının kafatası çizimi (skull_icon.gd): normal 22x30, küçük 11x15 (2x2 ortalama), kırmızılar aynı boyda.
	assert(SkullIcon.tex().get_size() == SkullIcon.BIG_SIZE and SkullIcon.tex(true).get_size() == SkullIcon.BIG_SIZE, "büyük doku 22x30")
	assert(SkullIcon.tex(false, true).get_size() == SkullIcon.SMALL_SIZE and SkullIcon.tex(true, true).get_size() == SkullIcon.SMALL_SIZE, "küçük doku 11x15")
	## Her yuvaya TAM KATLI boy: 18 px -> küçük 11x15, 27 / 36 -> 22x30 (1 kat), 54 -> 2 kat (44x60), çok küçükte yine küçük.
	assert(SkullIcon.pick(18.0) == [true, 1], "18 px: küçük: %s" % str(SkullIcon.pick(18.0)))
	assert(SkullIcon.pick(27.0) == [false, 1] and SkullIcon.pick(36.0) == [false, 1], "27/36 px: 1 kat")
	assert(SkullIcon.pick(54.0) == [false, 2] and SkullIcon.pick(64.8) == [false, 2], "54/65 px: 2 kat")
	assert(SkullIcon.pick(10.0) == [true, 1], "çok küçük yuva yine küçük doku")
	## Yarım / boş / dolu çizimi hatasız (her doku ve her doluluk): geçici Control'ün çizim sinyalinde çizdirilir.
	var c := Control.new()
	add_child(c)
	_made.append(c)
	c.draw.connect(func() -> void:
		for red in [false, true]:
			for fill in [0, 1, 2]:
				SkullIcon.draw_fit(c, Vector2(40, 40), 30.0, fill, red)
				SkullIcon.draw_fit(c, Vector2(40, 40), 15.0, fill, red))
	c.queue_redraw()
	await get_tree().process_frame


func test_tier_banner_has_the_roman_title_and_the_skull_row() -> void:
	var m: Node = MainScript.new() ## ağaca eklenmez: _ready çalışmaz, sadece _tier_banner kurulur
	## 2026-10-18 (madde 264): duyuru artık game_notice.gd levhası (kurdelede başlık, çizimle) - yazı Label değil, title/body alanı.
	var banner: Control = m.call("_tier_banner", TierDisplay.title(7), 7)
	var row: Control = null
	for c: Node in banner.get_children():
		if c.get_script() == TierDisplay:
			row = c
	assert(str(banner.get("title")) == "KADEME VII", "başlık 'KADEME VII' olmalı: %s" % str(banner.get("title")))
	assert(row != null and int(row.call("get_tier")) == 7, "altında kademe VII'nin kuru kafa satırı olmalı")
	assert(str(banner.get("body")) == "", "başlıktan başka yazı olmamalı (eski 'BAŞLADI - güçlendi' yok): %s" % str(banner.get("body")))
	## madde 403: küçük levhada kafalar başlığın sağında, tek satır
	assert(Rect2(Vector2.ZERO, banner.size).encloses(Rect2(row.position, row.custom_minimum_size)), "kuru kafalar levhanın içinde")
	banner.free()
	m.free()


## 2026-10-05: kapı kapalıyken _check_boss_tiers -> _resolve_spawn_tier "enemies" grubunu her karede tarıyordu (CLAUDE.md #9b) - tetikler
## artık çeyrek saniyede bir bakılır; ilk karede hemen bakılır.
func test_boss_and_final_triggers_are_polled_not_every_frame() -> void:
	_cleanup()
	var sp := CountingSpawner.new()
	add_child(sp)
	_made.append(sp)
	sp._process(0.016)
	assert(sp.boss_checks == 1, "ilk karede hemen bakmalı: %d" % sp.boss_checks)
	for i in 40: ## ~0.64 sn
		sp._process(0.016)
	assert(sp.boss_checks >= 2 and sp.boss_checks <= 4, "çeyrek saniyede bir bakmalı (41 karede %d kez)" % sp.boss_checks)
