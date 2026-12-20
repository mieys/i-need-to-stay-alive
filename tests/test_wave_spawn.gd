extends Node

## Kullanıcı isteği (2026-11-30, madde 837): yaratıklar devamlı değil, 30 saniyede bir dalga dalga toplu gelir; kademe başına gelen yaratık
## sayısı bozulmaz; sahadaki yaratık tavanı aynen kalır, sığmayan kısım yer açılınca küme olarak gelir (enemy_spawner.gd DALGA DOĞUŞU).

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const TIER_SECONDS := 150.0
const STEP := 0.25


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var velocity: Vector2 = Vector2.ZERO


var _made: Array[Node] = []


func _cleanup() -> void:
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	GameManager.game_time = 0.0
	NetworkManager.is_multiplayer_active = false


func _spawner(max_enemies: int = 100000) -> Node:
	_cleanup()
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	sp.max_concurrent_enemies = max_enemies
	sp.tier_duration = TIER_SECONDS
	get_tree().current_scene = self ## _spawn_creature current_scene'e ekliyor
	_made.append(sp)
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.global_position = Vector2(500.0, 500.0)
	_made.append(p)
	return sp


func _alive() -> Array[Node]:
	var out: Array[Node] = []
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.get("is_dead") != true:
			out.append(e)
	return out


## `seconds` boyunca saati ve dalga akışını ilerletir.
func _run(sp: Node, seconds: float) -> void:
	for _i in range(roundi(seconds / STEP)):
		sp._process_waves(STEP)
		GameManager.game_time += STEP


func _kill(count: int) -> void:
	var list: Array[Node] = _alive()
	for i in range(mini(count, list.size())):
		list[i].free()


func test_creatures_arrive_only_in_waves_every_thirty_seconds() -> void:
	var sp: Node = _spawner()
	assert(is_equal_approx(sp.WAVE_INTERVAL, 30.0))
	_run(sp, 5.0) ## test adımı 0,25 sn: kare başı sınır yüzünden dalga birkaç saniyede kurulur
	var first: int = _alive().size()
	assert(first >= 40, "ilk dalga oyunun başında toplu gelmeli: %d" % first)
	_run(sp, 24.0) ## 29. saniyeye kadar
	assert(_alive().size() == first, "dalga arasında hiç yaratık doğmamalı: %d -> %d" % [first, _alive().size()])
	_run(sp, 6.0) ## 35. saniye
	assert(_alive().size() >= first * 2 - 3, "30. saniyede yeni dalga (sahada kalanlar geciktirmez): %d" % _alive().size())
	_cleanup()


func test_a_tier_brings_as_many_creatures_as_the_old_continuous_flow() -> void:
	var sp: Node = _spawner()
	var expected: float = 0.0
	for i in range(int(TIER_SECONDS / STEP)):
		GameManager.game_time = i * STEP
		expected += STEP / sp._current_interval() * SpawnerScript.EARLY_TIER_SPAWN_MULT
	GameManager.game_time = 0.0
	_run(sp, TIER_SECONDS - STEP)
	var got: int = _alive().size()
	assert(absf(got - expected) <= expected * 0.02, "1. kademede toplam: %d, eski akış: %.1f" % [got, expected])
	_cleanup()


func test_wave_window_covers_exactly_the_tier() -> void:
	var w := func(t: float, tier: int, held: bool) -> float: return SpawnerScript.wave_window(t, tier, 150.0, held)
	assert(is_equal_approx(w.call(0.0, 1, false), 30.0))
	assert(is_equal_approx(w.call(120.0, 1, false), 30.0), "son dalga kalan 30 sn")
	assert(is_equal_approx(w.call(115.0, 1, false), 35.0), "10 sn'den kısa artık önceki dalgaya katılır")
	assert(is_equal_approx(w.call(130.0, 1, false), 20.0), "kapı beklediyse son dalga küçülür")
	assert(w.call(145.0, 1, false) == 0.0, "artık süre zaten verildi")
	assert(is_equal_approx(w.call(149.999, 1, true), 30.0), "boss saati tutarken dalgalar sürer")
	assert(is_equal_approx(w.call(1600.0, SpawnerScript.LAST_TIER, false), 30.0), "son kademede sınır yok")


func test_cap_is_never_exceeded_and_the_rest_arrives_as_one_group() -> void:
	var sp: Node = _spawner(100) ## 1. kademede tavan ~25
	_run(sp, 3.0)
	var cap: int = sp._scaled_enemy_cap()
	assert(_alive().size() <= cap and _alive().size() >= cap - 1, "dalga tavana kadar gelir: %d / %d" % [_alive().size(), cap])
	var pending: int = sp._wave_pending
	assert(pending > 0, "sığmayan kısım beklemeli")
	_kill(3)
	var before: int = _alive().size()
	_run(sp, 2.0)
	assert(_alive().size() == before, "tavanın yarısı kadar yer açılmadan damla damla gelmemeli")
	_kill(18)
	before = _alive().size()
	_run(sp, 2.0)
	var arrived: int = _alive().size() - before
	assert(arrived >= mini(pending, ceili(cap * 0.5)), "yer açılınca bekleyenler küme olarak gelmeli: %d (bekleyen %d)" % [arrived, pending])
	assert(_alive().size() <= sp._scaled_enemy_cap(), "tavan aşılmamalı")
	assert(sp._wave_pending == pending - arrived)
	_cleanup()


func test_the_next_wave_replaces_the_leftover_instead_of_piling_it_up() -> void:
	var sp: Node = _spawner(100)
	_run(sp, 29.0)
	var first_pending: int = sp._wave_pending
	_run(sp, 3.0) ## ikinci dalga: saha hâlâ dolu
	var wave: int = roundi(sp.WAVE_INTERVAL / sp._current_interval() * SpawnerScript.EARLY_TIER_SPAWN_MULT)
	assert(first_pending > 0 and sp._wave_pending <= wave, "bekleyen birikmemeli (en çok bir dalga %d): %d -> %d" % [wave, first_pending, sp._wave_pending])
	_cleanup()


func test_opening_the_tier_gate_starts_a_wave_at_once_unless_spawns_are_muted() -> void:
	var sp: Node = _spawner()
	sp._spawn_timer = 17.0
	GameManager.game_time = TIER_SECONDS + 1.0
	sp._resolve_spawn_tier()
	assert(sp._spawn_tier == 2 and sp._spawn_timer == 0.0, "kapı açılınca dalga beklemez")
	sp._spawn_timer = 1.0e9
	GameManager.game_time = TIER_SECONDS * 2.0 + 1.0
	sp._resolve_spawn_tier()
	assert(sp._spawn_tier == 3 and sp._spawn_timer > 1.0e8, "susturulmuş doğuş (araç betikleri) susturulmuş kalır")
	_cleanup()


func test_elite_due_after_the_last_wave_comes_with_it() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = 3.0 * TIER_SECONDS + 120.0 ## Kademe 4'ün son dalgası
	sp._spawn_tier = 4
	sp._elite_due_time[4] = 3.0 * TIER_SECONDS + 138.0 ## son dalgadan sonra dolan vade
	_run(sp, 3.0)
	assert(sp._elite_spawned_tiers.has(4), "kademenin eliti kaybolmamalı")
	_cleanup()


func test_clump_members_do_not_land_closer_to_the_player_than_the_spawn_ring() -> void:
	var sp: Node = _spawner()
	var anchor := Vector2(500.0, 500.0)
	var center := anchor + Vector2(sp.min_spawn_distance + 5.0, 0.0)
	for i in range(1, 60):
		var p: Vector2 = sp._wave_member_position(center, anchor, i, 30)
		assert(p.distance_to(anchor) >= sp.min_spawn_distance - 0.01, "ekranın içine doğmamalı: %s" % str(p))
		assert(p.distance_to(center) <= sp.WAVE_CLUMP_SPACING * sqrt(30.0) + 0.01, "küme dar kalmalı")
	_cleanup()
