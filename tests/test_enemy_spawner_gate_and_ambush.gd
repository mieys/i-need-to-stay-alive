extends Node

## Kullanıcı isteği (2026-09-20):
##  1) "Kademe ilerlemelerinde öldüremediğim yaratıkların yerini yeni kademe yaratıklar alıyor, eskilerini
##     öldürmeden yeni kademedekilerin gelememesi lazım" -> Kademe kapısı (enemy_spawner.gd _resolve_spawn_tier).
##  2) "bossların canını ve kalkanını %20 düşür (şuanki değerlerini direkt %20 azalt)".
##  3) "Tüm yaratıkların canını ve kalkanını %10 azalt ancak tekrar spawnlanma hızlarını arttır ve davranışsal
##     olarak gittiğim yönlerdeki duvarların arkasında hızlı hızlı çok sayıda spawnlanıp önünü kesmeye
##     çalışsınlar" -> SPAWN_RATE_MULT ve duvar-arkası pusu paketleri.

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const PathingScript: GDScript = preload("res://scripts/enemy_pathing.gd")
const WallLayerFactory: GDScript = preload("res://tests/wall_layer_factory.gd")
const RatScene: PackedScene = preload("res://scenes/creatures/enemy_rat1.tscn")

## Değişiklikten ÖNCEKİ değerler (oranları doğrulamak için).
const OLD_BOSS_HEALTH_MULT := 158.4
const OLD_HEALTH_SHIELD_MULT := 2.64
const TIER_SECONDS := 100.0


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var velocity: Vector2 = Vector2.ZERO


## Kademe kapısını tutan/tutmayan "sağ kalan" yaratığı taklit eder (sadece is_dead + meta okunuyor).
class FakeEnemy extends Node2D:
	var is_dead: bool = false


## Kapı hızlandırmasını (enemy.gd set_gate_rush) taklit eden sağ kalan yaratık.
class FakeRusher extends FakeEnemy:
	var gate_rush_mult: float = 1.0
	func set_gate_rush(mult: float) -> void:
		gate_rush_mult = mult


var _made: Array[Node] = []
var _prev_map: String = ""


func _track(n: Node) -> Node:
	_made.append(n)
	return n


func _spawner() -> Node:
	## Önceki (başarısız olmuş olabilecek) testten kalan yaratık/oyuncu bu testi kirletmesin.
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	GameManager.game_time = 0.0
	## TIER_ROSTER ve açık arazi geometrisi "ana" profili içindir; varsayılan dort_kose kendi havuzu ve ada sınırını kullanır (madde 1221).
	if _prev_map == "":
		_prev_map = GameManager.selected_map
	GameManager.selected_map = "ana"
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	sp.max_concurrent_enemies = 100000 ## kapasite testlerin konusu değil
	sp.tier_duration = 100.0 ## testler 100 sn'lik kademelere göre yazıldı (varsayılan 2026-10-10'da 150 oldu; kademe süresi bu testlerin konusu değil)
	get_tree().current_scene = self ## _spawn_creature current_scene'e ekliyor
	return _track(sp)


func _player(pos: Vector2, vel: Vector2 = Vector2.ZERO) -> FakePlayer:
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.global_position = pos
	p.velocity = vel
	return _track(p) as FakePlayer


func _survivor(spawn_tier: int) -> FakeEnemy:
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	e.set_meta("spawn_tier", spawn_tier)
	add_child(e)
	return _track(e) as FakeEnemy


func _real_enemies() -> Array[Node]:
	var out: Array[Node] = []
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not (e is FakeEnemy):
			out.append(e)
	return out


func _cleanup() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	GameManager.game_time = 0.0
	GameManager._terrain_forest_layer = null
	GameManager._terrain_layers_searched = false
	PathingScript.reset()
	PathingScript.set_enabled(true)
	NetworkManager.is_multiplayer_active = false
	if _prev_map != "":
		GameManager.selected_map = _prev_map
		_prev_map = ""


## Bir dalgayı hemen başlatıp kuyruğunu boşaltır (dalga doğuşu, madde 837).
func _wave(sp: Node) -> void:
	sp._spawn_timer = 0.0
	sp._wave_tick()
	while not sp._wave_queue.is_empty():
		sp._drain_wave_queue(1.0)


## ---------------------------------------------------------------- 1) kademe kapısı
func test_new_tier_waits_until_older_tier_survivors_are_dead() -> void:
	var sp: Node = _spawner()
	_player(Vector2(500.0, 500.0))
	GameManager.game_time = TIER_SECONDS * 2.0 + 5.0 ## zaman kademesi 3
	assert(sp._current_tier() == 3, "test kurulumu: zaman kademesi 3 olmalı")
	sp._spawn_tier = 1 ## oyun 1. kademede spawn ediyordu
	var alive_old: FakeEnemy = _survivor(1)
	var alive_old2: FakeEnemy = _survivor(2)

	for _i in range(3):
		_wave(sp)
	assert(_real_enemies().is_empty(), "Eski kademeden sağ kalan varken YENİ kademe yaratığı doğmamalı (doğan: %d)" % _real_enemies().size())
	assert(sp._spawn_tier == 1, "Kapı kapalıyken spawn kademesi ilerlememeli (bulunan: %d)" % sp._spawn_tier)
	assert(sp.is_tier_gate_waiting(), "Kapı 'bekliyor' durumunda olmalı")

	alive_old.is_dead = true
	for _i in range(3):
		_wave(sp)
	assert(_real_enemies().is_empty(), "Hâlâ bir eski yaratık sağ (2. kademe) - kapı açılmamalı")

	alive_old2.is_dead = true
	_wave(sp)
	assert(sp._spawn_tier == 3, "Son eski yaratık ölünce spawn kademesi zaman kademesine yetişmeli (bulunan: %d)" % sp._spawn_tier)
	assert(not _real_enemies().is_empty(), "Kapı açılınca yeni kademenin yaratıkları doğmalı")
	for e: Node in _real_enemies():
		assert(int(e.get_meta("spawn_tier", 0)) == 3, "Yeni doğanlar 3. kademeden olmalı")
		assert(sp.TIER_ROSTER[3].has(str(e.get_meta("creature_id", ""))), "3. kademe listesinden bir yaratık olmalı: %s" % str(e.get_meta("creature_id", "")))
	assert(not sp.is_tier_gate_waiting(), "Kapı artık beklemiyor olmalı")
	_cleanup()


## Aynı kademedeyken (kapı hiç devreye girmez) normal spawn aynen sürer.
func test_no_gate_within_the_same_tier() -> void:
	var sp: Node = _spawner()
	_player(Vector2(500.0, 500.0))
	GameManager.game_time = 10.0
	_survivor(1)
	_wave(sp)
	assert(_real_enemies().size() >= 5, "Aynı kademede sağ kalan yaratık spawn'ı engellememeli (doğan: %d)" % _real_enemies().size())
	_cleanup()


## Sağ kalan bir BOSS kapıyı tutmamalı (bosslar kendi zaman tetikleyicisiyle gelir); meta'sız yaratıklar da saymaz.
func test_bosses_and_unmarked_creatures_do_not_hold_the_gate() -> void:
	var sp: Node = _spawner()
	_player(Vector2(500.0, 500.0))
	GameManager.game_time = TIER_SECONDS + 5.0 ## zaman kademesi 2
	sp._spawn_tier = 1
	var boss: FakeEnemy = _survivor(1)
	boss.add_to_group("boss")
	var unmarked := FakeEnemy.new()
	unmarked.add_to_group("enemies")
	add_child(unmarked)
	_track(unmarked)
	_wave(sp)
	assert(sp._spawn_tier == 2, "Boss / meta'sız yaratık kapıyı tutmamalı (spawn kademesi: %d)" % sp._spawn_tier)
	_cleanup()


## KULLANICI BİLDİRİMİ: "bazen seyyar satıcı spawnlandığında veya kademe atlandığında yaratıklar spawnlanmamaya başlıyor".
## Kök neden: kapı, ulaşılamaz/uzakta takılı TEK bir eski yaratık yüzünden süresiz kapalı kalabiliyordu.
func test_gate_ignores_survivors_far_from_every_player() -> void:
	var sp: Node = _spawner()
	var player: FakePlayer = _player(Vector2(500.0, 500.0))
	GameManager.game_time = TIER_SECONDS * 2.0 + 5.0 ## zaman kademesi 3
	sp._spawn_tier = 1
	var far: FakeEnemy = _survivor(1)
	far.global_position = player.global_position + Vector2(sp.GATE_SURVIVOR_RADIUS + 500.0, 0.0) ## çok uzakta takılı kalmış
	_wave(sp)
	assert(sp._spawn_tier == 3, "Oyunculardan çok uzaktaki eski yaratık kapıyı tutmamalı (spawn kademesi: %d)" % sp._spawn_tier)
	assert(not _real_enemies().is_empty(), "Kapı açık olduğu için yeni kademe yaratıkları doğmalı")
	## Yakındaki eski yaratık ise (asıl amaç) kapıyı hâlâ tutar.
	sp._spawn_tier = 1
	for e: Node in _real_enemies():
		e.free()
	far.global_position = player.global_position + Vector2(300.0, 0.0)
	_wave(sp)
	assert(sp._spawn_tier == 1 and _real_enemies().is_empty(), "Yakındaki eski yaratık kapıyı tutmaya devam etmeli")
	_cleanup()


func test_gate_opens_after_the_wait_limit_even_if_a_survivor_never_dies() -> void:
	var sp: Node = _spawner()
	_player(Vector2(500.0, 500.0))
	GameManager.game_time = TIER_SECONDS * 2.0 + 5.0
	sp._spawn_tier = 1
	_survivor(1) ## yakında ama hiç ölmeyecek (ör. duvar dibinde sıkışmış)
	_wave(sp)
	assert(sp._spawn_tier == 1 and _real_enemies().is_empty(), "Süre dolmadan kapı kapalı")
	assert(sp._gate_wait_started_msec > 0, "bekleme sayacı başladı")
	sp._gate_wait_started_msec = Time.get_ticks_msec() - sp.GATE_MAX_WAIT_MSEC - 10
	_wave(sp)
	assert(sp._spawn_tier == 3, "Bekleme sınırı dolunca kapı açılmalı (spawn kademesi: %d)" % sp._spawn_tier)
	assert(not _real_enemies().is_empty(), "Yeni kademe yaratıkları artık doğuyor")
	assert(sp._gate_wait_started_msec == 0, "sayaç sıfırlandı")
	_cleanup()


## 2026-10-06 KULLANICI BİLDİRİMİ: "kademe aralarında yaratıklar bi anda gelmemeye başlıyor" - kapıyı tutanlar görüş dışında yavaş yürüyen
## eski yaratıklardı. Kapı kısa bir süre bekledikten sonra SADECE görüş elipsi dışındaki kapı tutucular hızlanır.
func _rusher(spawn_tier: int, pos: Vector2) -> FakeRusher:
	var e := FakeRusher.new()
	e.add_to_group("enemies")
	e.set_meta("spawn_tier", spawn_tier)
	add_child(e)
	e.global_position = pos
	return _track(e) as FakeRusher


func test_gate_rush_speeds_up_only_out_of_sight_gate_holders_after_a_short_wait() -> void:
	var sp: Node = _spawner()
	var p: Vector2 = Vector2(500.0, 500.0)
	_player(p)
	GameManager.game_time = TIER_SECONDS * 2.0 + 5.0 ## zaman kademesi 3
	sp._spawn_tier = 1
	var unseen: FakeRusher = _rusher(1, p + Vector2(600.0, 0.0)) ## görüş (250x350) dışında, kapıyı tutar
	var seen: FakeRusher = _rusher(2, p + Vector2(100.0, 0.0)) ## görüş içinde
	var far: FakeRusher = _rusher(1, p + Vector2(sp.GATE_SURVIVOR_RADIUS + 400.0, 0.0)) ## kapıyı tutmaz
	var boss: FakeRusher = _rusher(1, p + Vector2(700.0, 0.0))
	boss.add_to_group("boss")
	_wave(sp) ## kapı beklemeye başlar
	assert(sp._gate_wait_started_msec > 0 and sp._spawn_tier == 1, "kapı bekliyor olmalı")
	sp._gate_rush_tick()
	assert(is_equal_approx(unseen.gate_rush_mult, 1.0), "bekleme GATE_RUSH_DELAY_MSEC'ten kısaysa hızlanma yok")
	sp._gate_wait_started_msec = Time.get_ticks_msec() - sp.GATE_RUSH_DELAY_MSEC - 10
	sp._gate_rush_tick()
	assert(is_equal_approx(unseen.gate_rush_mult, sp.GATE_RUSH_SPEED_MULT), "görüş dışındaki kapı tutucu hızlanmalı: %s" % unseen.gate_rush_mult)
	assert(is_equal_approx(seen.gate_rush_mult, 1.0), "görüşteki yaratık normal hızda kalmalı")
	assert(is_equal_approx(far.gate_rush_mult, 1.0), "kapıyı tutmayan uzaktaki yaratık hızlanmamalı")
	assert(is_equal_approx(boss.gate_rush_mult, 1.0), "boss hızlanmamalı")
	## Görüşe girince normal hıza döner (oyuncu hızlanmış yaratık görmez).
	unseen.global_position = p + Vector2(120.0, 0.0)
	sp._gate_rush_tick()
	assert(is_equal_approx(unseen.gate_rush_mult, 1.0), "görüşe giren yaratık normal hıza dönmeli")
	## Kapı açılınca (ya da zaman aşımında) hızlanan herkes sıfırlanır.
	unseen.global_position = p + Vector2(600.0, 0.0)
	sp._gate_rush_tick()
	assert(is_equal_approx(unseen.gate_rush_mult, sp.GATE_RUSH_SPEED_MULT) and sp._gate_rush_active, "tekrar görüş dışında -> yine hızlanır")
	sp._gate_wait_started_msec = 0
	sp._gate_rush_tick()
	assert(is_equal_approx(unseen.gate_rush_mult, 1.0) and not sp._gate_rush_active, "bekleme bitince hız sıfırlanmalı")
	_cleanup()


## enemy.gd: çarpan saklanır, aynı değer tekrar verilince bir şey yapmaz, kayıtsız (EnemyWorld'e bağlı olmayan) yaratıkta hata vermez.
func test_enemy_gate_rush_multiplier_is_stored_and_idempotent() -> void:
	var rat: Node = RatScene.instantiate()
	add_child(rat)
	_track(rat)
	assert(is_equal_approx(float(rat.get("gate_rush_mult")), 1.0), "varsayılan çarpan 1")
	rat.set_gate_rush(3.0)
	assert(is_equal_approx(float(rat.get("gate_rush_mult")), 3.0))
	rat.set_gate_rush(3.0)
	rat.set_gate_rush(1.0)
	assert(is_equal_approx(float(rat.get("gate_rush_mult")), 1.0), "sıfırlanabilmeli")
	_cleanup()


## ---------------------------------------------------------------- 2) boss -%20, normal -%10
## Sonraki tur (kullanıcı isteği: "Bossların canını %15 kalkanını %10 azalt") bu testteki hedefleri güncelledi:
## OLD_* = %20 turundan ÖNCEKİ değerler; şimdiki = OLD x 0.8 (dördüncü tur) x 0.85 can, kalkan x 0.8 x 0.9.
func test_boss_health_and_shield_are_exactly_twenty_percent_lower() -> void:
	assert(is_equal_approx(SpawnerScript.BOSS_HEALTH_MULT, OLD_BOSS_HEALTH_MULT * 0.8 * 0.85),
		"BOSS_HEALTH_MULT eskisinin %%80'inin %%85'i olmalı: %s" % SpawnerScript.BOSS_HEALTH_MULT)
	assert(is_equal_approx(SpawnerScript.BOSS_SHIELD_RATIO, 1.3 * 0.9 / 0.85),
		"BOSS_SHIELD_RATIO can %%15, kalkan %%10 düşecek şekilde 1.3 x 0.9 / 0.85 olmalı: %s" % SpawnerScript.BOSS_SHIELD_RATIO)
	## 2026-09-25: "tüm yaratıklar can/kalkan -%15" bosslara da uygulandı (x0.85).
	assert(is_equal_approx(SpawnerScript.BOSS_HEALTH_SHIELD_MULT, OLD_HEALTH_SHIELD_MULT * 0.85),
		"Bosslar 'tüm yaratıklar %%10' azaltmasına dahil olmamalı (bosslar tam %%20 iner), 2026-09-25 x0.85'e dahil")

	var sp: Node = _spawner()
	_player(Vector2(500.0, 500.0))
	sp._spawn_boss_group(["iskelet3"], 3)
	var boss: Node = null
	for e: Node in get_tree().get_nodes_in_group("boss"):
		boss = e
	assert(boss != null, "boss doğmalı")
	var family: String = SpawnerScript.ID_FAMILY.get("iskelet3", "")
	var mult: Dictionary = SpawnerScript.FAMILY_MULT.get(family, {"hp": 1.0, "dmg": 1.0})
	var raw: float = (10.0 + 3.0 * 9.0) * float(mult["hp"])
	var expected_old_health: float = raw * OLD_BOSS_HEALTH_MULT * SpawnerScript.GLOBAL_DEFENSE_BUFF * OLD_HEALTH_SHIELD_MULT
	## 2026-10-06 (Kademe 3 denge turu): Kademe 3 bossu ayrıca BOSS_PACING can çarpanıyla (x0.6) ölçeklenir.
	var pace: float = SpawnerScript.boss_health_pacing(3) * SpawnerScript.late_durability_mult(3) ## 2026-10-06: BOSS_PACING + Kademe 3+ x0.9
	assert(absf(float(boss.max_health) - expected_old_health * 0.8 * 0.85 * 0.85 * SpawnerScript.BOSS_CUT_2026_09_25B * SpawnerScript.DURABILITY_CUT_2026_09_26 * pace * SpawnerScript.BOSS_DEFENSE_CUT_2026_12_13) < 0.01,
		"Boss canı eski değerin x0.8 x0.85 (x0.85 2026-09-25) x pacing'i olmalı: %s (eski %s)" % [boss.max_health, expected_old_health])
	assert(absf(float(boss.item_shield_max) - expected_old_health * 1.3 * 0.8 * 0.9 * 0.85 * SpawnerScript.BOSS_CUT_2026_09_25B * SpawnerScript.DURABILITY_CUT_2026_09_26 * pace * SpawnerScript.BOSS_DEFENSE_CUT_2026_12_13) < 0.01,
		"Boss kalkanı eski (x0.8'lik) kalkanın TAM %%90'ı olmalı: %s" % boss.item_shield_max)
	assert(absf(float(boss.item_shield_max) / float(boss.max_health) - 1.3 * 0.9 / 0.85) < 0.001, "Boss kalkan/can oranı 1.3x0.9/0.85 olmalı")
	_cleanup()


func test_regular_creature_health_and_shield_are_ten_percent_lower() -> void:
	assert(is_equal_approx(SpawnerScript.HEALTH_SHIELD_MULT, OLD_HEALTH_SHIELD_MULT * 0.9 * 0.85),
		"Normal yaratık çarpanı eskisinin %%90'ı (x0.85 2026-09-25) olmalı: %s" % SpawnerScript.HEALTH_SHIELD_MULT)
	var sp: Node = _spawner()
	var enemy: Node = RatScene.instantiate()
	add_child(enemy)
	_track(enemy)
	enemy.max_health = 100.0
	enemy.item_shield_max = 100.0
	enemy.item_shield_hp = 100.0
	enemy.set("_current_tier", 6) ## Kademe 1-5 ek kesintisi (EARLY_TIER_DURABILITY_CUT + 3-5 yumuşatması) bu testin konusu değil
	sp._apply_global_buff(enemy)
	var old_health: float = 100.0 * SpawnerScript.GLOBAL_DEFENSE_BUFF * OLD_HEALTH_SHIELD_MULT
	## 2026-10-06: Kademe 3+ ayrıca can/kalkan x0.9 (late_durability_mult).
	var late: float = SpawnerScript.late_durability_mult(6)
	## 2026-10-10: sıradan yaratığın canı/kalkanı ayrıca x1,5 (CREATURE_STAT_BOOST).
	var boost: float = SpawnerScript.CREATURE_STAT_BOOST * SpawnerScript.tier_toughness_mult(6) ## 2026-11-15: + kademeyle artan dayanıklılık (K6 x1,22)
	assert(absf(float(enemy.max_health) - old_health * 0.9 * 0.85 * SpawnerScript.DURABILITY_CUT_2026_09_26 * late * boost) < 0.01, "Normal yaratığın canı eskisinin %%90'ı (x0.85) x1,5 olmalı: %s (eski %s)" % [enemy.max_health, old_health])
	assert(absf(float(enemy.item_shield_max) - old_health * 0.9 * 0.85 * SpawnerScript.DURABILITY_CUT_2026_09_26 * late * boost) < 0.01, "Normal yaratığın kalkanı eskisinin %%90'ı (x0.85) x1,5 olmalı: %s" % enemy.item_shield_max)
	_cleanup()


## 2026-09-26: "ilk 2 kademedeki yaratıkların canlarını ve kalkanlarını %20 azalt" - Kademe 1-2 ek x0.8, Kademe 6+ etkilenmez.
## (2026-10-06: Kademe 3-5'te kesinti artık kademeli kalkıyor - EARLY_CUT_TAPER, bkz. test_tier_pacing; bu yüzden karşılaştırma Kademe 6'ya.)
func test_first_two_tiers_are_twenty_percent_weaker() -> void:
	assert(is_equal_approx(SpawnerScript.EARLY_TIER_DURABILITY_CUT, 0.8) and SpawnerScript.EARLY_TIER_MAX == 2)
	var sp: Node = _spawner()
	var results: Dictionary = {}
	for tier in [1, 2, 6]:
		var enemy: Node = RatScene.instantiate()
		add_child(enemy)
		_track(enemy)
		enemy.max_health = 100.0
		enemy.item_shield_max = 100.0
		enemy.item_shield_hp = 100.0
		enemy.set("_current_tier", tier)
		sp._apply_global_buff(enemy)
		results[tier] = [float(enemy.max_health), float(enemy.item_shield_max)]
	## Kademe 6 değeri Kademe 3+ x0.9'u (late_durability_mult) içerir; 1-2'nin x0.8'i o çarpan HARİÇ Kademe 6'ya göre.
	var late6: float = SpawnerScript.late_durability_mult(6) * SpawnerScript.tier_toughness_mult(6) ## 2026-11-15: K6'nın dayanıklılık artışı da ayıklanır
	for tier in [1, 2]:
		results[tier] = [results[tier][0] / SpawnerScript.tier_toughness_mult(tier), results[tier][1] / SpawnerScript.tier_toughness_mult(tier)]
		assert(absf(results[tier][0] - results[6][0] / late6 * 0.8) < 0.01, "Kademe %d canı Kademe 6'nın %%80'i olmalı: %s" % [tier, results[tier]])
		assert(absf(results[tier][1] - results[6][1] / late6 * 0.8) < 0.01, "Kademe %d kalkanı Kademe 6'nın %%80'i olmalı: %s" % [tier, results[tier]])
	_cleanup()


## ---------------------------------------------------------------- 3) spawn hızı
func test_spawn_interval_is_one_and_a_half_times_faster() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = 0.0
	assert(absf(sp._current_interval() - (sp.base_interval / 1.5)) < 0.0001,
		"Başta aralık eskisinin 1/1.5'i olmalı: %s" % sp._current_interval())
	GameManager.game_time = 2000.0 ## tavan (min_interval) bölgesi (2026-10-06: doğuş artışı yavaşladı - difficulty_ramp 0.0006, tavana ~1230 sn'de varılır)
	assert(absf(sp._current_interval() - (sp.min_interval / 1.5)) < 0.0001,
		"Geç oyunda aralık min_interval/1.5 olmalı: %s" % sp._current_interval())
	_cleanup()


## ---------------------------------------------------------------- 4) duvar-arkası pusu
## x=40..41 sütunu (dünya x~640) yüksek bir duvar: oyuncu solda (400,300), sağa gidiyor.
func _wall_ahead() -> TileMapLayer:
	var layer: TileMapLayer = WallLayerFactory.make_layer(self, WallLayerFactory.rect_cells(40, -80, 41, 100))
	_track(layer)
	GameManager._terrain_forest_layer = layer
	GameManager._terrain_layers_searched = true
	PathingScript.reset()
	PathingScript.set_enabled(true)
	return layer


func test_ambush_position_is_behind_a_wall_ahead_of_the_player() -> void:
	var sp: Node = _spawner()
	_wall_ahead()
	var center := Vector2(400.0, 300.0)
	var found: int = 0
	for _i in range(40):
		var pos: Variant = sp._ambush_spawn_position(center, Vector2.RIGHT)
		if pos == null:
			continue
		found += 1
		var p: Vector2 = Vector2(pos)
		assert(PathingScript.line_blocked(center, p), "Pusu noktası ile oyuncu arasında duvar olmalı: %s" % str(p))
		assert(p.x > 660.0, "Pusu noktası duvarın ARKASINDA (sağında) olmalı: %s" % str(p))
		assert(not GameManager.is_position_blocked_by_terrain(p), "Pusu noktası duvarın içinde olmamalı")
		assert(p.distance_to(center) >= sp.min_spawn_distance - 1.0, "Pusu noktası ekranın dışında olmalı")
		assert(absf(rad_to_deg((p - center).angle())) <= sp.AMBUSH_ARC_DEG * 0.5 + 0.5, "Pusu oyuncunun gittiği yönde olmalı")
	assert(found >= 20, "Duvar varken pusu noktası çoğu denemede bulunmalı (%d/40)" % found)
	_cleanup()


func test_no_ambush_position_in_open_terrain() -> void:
	var sp: Node = _spawner()
	## duvar oyuncunun ARKASINDA (sol): gittiği yönde duvar yok
	var layer: TileMapLayer = WallLayerFactory.make_layer(self, WallLayerFactory.rect_cells(5, -80, 6, 100))
	_track(layer)
	GameManager._terrain_forest_layer = layer
	GameManager._terrain_layers_searched = true
	PathingScript.reset()
	for _i in range(20):
		assert(sp._ambush_spawn_position(Vector2(400.0, 300.0), Vector2.RIGHT) == null, "Gittiği yönde duvar yokken pusu noktası olmamalı")
	_cleanup()


## Gerçek akış: hareket eden oyuncu + önünde duvar -> dalga kümeleri duvarın ARKASINDA, pusu payı kadar fazlasıyla doğar.
func test_moving_player_gets_ambush_packs_behind_the_wall() -> void:
	var sp: Node = _spawner()
	_wall_ahead()
	_player(Vector2(400.0, 300.0), Vector2(220.0, 0.0))
	GameManager.game_time = 10.0
	var waves: int = 3
	var base: int = roundi(sp.WAVE_INTERVAL / sp._current_interval() * SpawnerScript.EARLY_TIER_SPAWN_MULT)
	for _i in range(waves):
		_wave(sp)
	var enemies: Array[Node] = _real_enemies()
	assert(enemies.size() > base * waves, "Pusu payı dalgayı büyütmeli (%d yaratık / taban %d)" % [enemies.size(), base * waves])
	var behind_wall: int = 0
	for e: Node in enemies:
		var p: Vector2 = (e as Node2D).global_position
		if PathingScript.line_blocked(Vector2(400.0, 300.0), p) and p.x > 660.0:
			behind_wall += 1
	assert(behind_wall >= enemies.size() / 2, "Yaratıkların büyük kısmı duvarın arkasında doğmalı (%d/%d)" % [behind_wall, enemies.size()])
	_cleanup()


## Duran oyuncuya pusu payı yok (önünü kesecek bir 'gidiş yönü' yok) - dalga tam taban büyüklüğünde.
func test_standing_player_gets_no_ambush_packs() -> void:
	var sp: Node = _spawner()
	_wall_ahead()
	_player(Vector2(400.0, 300.0), Vector2.ZERO)
	GameManager.game_time = 10.0
	var base: int = roundi(sp.WAVE_INTERVAL / sp._current_interval() * SpawnerScript.EARLY_TIER_SPAWN_MULT)
	_wave(sp)
	assert(_real_enemies().size() == base, "Duran oyuncuya dalga TAM taban kadar olmalı (bulunan: %d, taban: %d)" % [_real_enemies().size(), base])
	_cleanup()


## Birden fazla dışarıdaki oyuncu varsa çapa hepsi arasından seçilir (çoğul "oyuncuların").
func test_spawn_anchor_is_chosen_among_all_outdoor_players() -> void:
	var sp: Node = _spawner()
	_player(Vector2(0.0, 0.0))
	var remote := FakePlayer.new()
	remote.add_to_group("remote_players")
	add_child(remote)
	remote.global_position = Vector2(5000.0, 0.0)
	_track(remote)
	NetworkManager.is_multiplayer_active = true
	assert(sp._outdoor_living_players().size() == 2, "İki dışarıdaki oyuncu bulunmalı")
	assert(sp._wave_anchors().size() == 2, "Dalga iki oyuncuya da bölünmeli")
	remote.is_dead = true
	assert(sp._outdoor_living_players().size() == 1, "Ölü oyuncu çapa adayı olmamalı")
	_cleanup()
