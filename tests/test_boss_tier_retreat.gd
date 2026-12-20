extends Node

## madde 934 (kullanıcı 2026-12-03): "boss doğduğunda yaratıklar spawnlanmamalı bunu dengelemek için bossları bufflamalıyız ... bossun kademesi
## başlamadan önce yaratıklar korkmaya ve suya geri dönüp gitsinler haritadan yok olsunlar (ödül falan düşürmeyecek)".
## enemy_spawner.gd "BOSS KADEMESİ = YALNIZ BOSS" bloğu + enemy.gd begin_boss_retreat / boss öfkesi.

const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const TIER_SECONDS := 100.0

var _made: Array[Node] = []
var _heard: Array = []


class FakePlayer extends Node2D:
	var is_dead: bool = false
	var velocity: Vector2 = Vector2.ZERO


func _on_tier(t: int) -> void:
	_heard.append(t)


func _cleanup() -> void:
	if NetworkManager.creature_tier_reached.is_connected(_on_tier):
		NetworkManager.creature_tier_reached.disconnect(_on_tier)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.free()
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	GameManager.game_time = 0.0
	GameManager.victory_reached = false
	GameManager.endless_active = false
	NetworkManager.is_multiplayer_active = false


func _spawner() -> Node:
	_cleanup()
	_heard.clear()
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	sp.max_concurrent_enemies = 100000
	sp.tier_duration = TIER_SECONDS
	get_tree().current_scene = self
	_made.append(sp)
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	p.global_position = Vector2(500.0, 500.0)
	_made.append(p)
	NetworkManager.creature_tier_reached.connect(_on_tier)
	return sp


func _regular(sp: Node, tier: int, pos: Vector2) -> Node:
	var id: String = str(SpawnerScript.TIER_ROSTER[tier][0])
	var e: Node = sp._spawn_regular_at(id, pos, tier, tier, false)
	assert(e != null, "sıradan yaratık doğdu: %s" % id)
	return e


func _bosses() -> Array:
	var out: Array = []
	for e: Node in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(e) and e.get("is_dead") != true:
			out.append(e)
	return out


# ---------------------------------------------------------------- kaçış + boss zamanı
func test_boss_tier_starts_without_waiting_old_creatures_flee_then_the_boss_spawns() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = 4.0 * TIER_SECONDS - 5.0
	sp._check_tier_announcement() ## Kademe 4 (eskiler yok: hemen başlar)
	var near: Node = _regular(sp, 4, Vector2(540.0, 500.0)) ## görüşte
	var far: Node = _regular(sp, 4, Vector2(500.0 + 2000.0, 500.0)) ## görüş dışı
	GameManager.game_time = 4.0 * TIER_SECONDS + 1.0
	sp._announce_poll_msec = 0
	sp._check_tier_announcement()
	assert(_heard.has(5), "boss kademesi eskileri BEKLEMEDEN başlar: %s" % str(_heard))
	assert(near.is_retreating and near.is_feared and near.has_meta(&"untargetable"), "görüşteki eski yaratık korkup kaçıyor")
	assert(far.is_queued_for_deletion() or far.get("_retreat_fading") == true, "görüş dışındaki kaçan hemen solup silinir")
	assert(sp.is_boss_retreat_active() and sp.is_boss_tier_quiet(), "kaçış sürüyor, dalga yok")
	sp._check_boss_tiers()
	assert(_bosses().is_empty(), "kaçış bitmeden boss doğmaz")
	sp._boss_retreat_until_msec = 1 ## BOSS_RETREAT_MAX_SEC doldu
	sp._boss_retreat_tick()
	assert(near.get("_retreat_fading") == true and not sp.is_boss_retreat_active(), "süre dolunca kalan da solar, kaçış biter")
	sp._check_boss_tiers()
	assert(_bosses().size() == 1 and sp._tier_bosses.has(5), "kaçış bitince boss HEMEN doğar (kademenin %75'ini beklemez)")
	assert(sp.is_boss_tier_quiet(), "boss sağken dalga yok")
	sp._spawn_timer = 0.0
	sp._wave_tick()
	assert(sp._wave_pending == 0 and sp._wave_queue.is_empty(), "boss kademesinde dalga kurulmaz")
	_cleanup()


func test_creature_reaching_the_water_vanishes() -> void:
	var sp: Node = _spawner()
	var e: Node = _regular(sp, 4, Vector2(540.0, 500.0))
	sp._start_boss_retreat(5)
	assert(e.is_retreating and not e.get("_retreat_fading"), "görüşte, karada: kaçıyor")
	## Suya giriş TerrainCollision.in_water ile; testte su hücresi yok -> görüş dışına çıkınca da silinir (aynı yol).
	e.teleport_to(Vector2(500.0 + 3000.0, 500.0))
	sp._boss_retreat_tick()
	assert(e.get("_retreat_fading") == true and not sp.is_boss_retreat_active(), "kaçan görüşten çıkınca silinir, kaçış biter")
	_cleanup()


func test_retreating_creature_takes_no_damage_and_drops_nothing() -> void:
	var sp: Node = _spawner()
	var e: Node = _regular(sp, 4, Vector2(540.0, 500.0))
	e.begin_boss_retreat(Vector2(500.0, 500.0))
	var hp: float = e.health
	e.take_damage(1.0e9)
	e.take_damage_host(1.0e9, true, 0.0, 0)
	e._apply_damage(1.0e9, false, 0.0)
	assert(e.health == hp and not e.is_dead, "kaçan yaratık hasar almaz (doğrudan / host / süreli)")
	e.die()
	assert(not e.is_dead, "die() kaçanı öldürmez (ödül yolu kapalı)")
	var orbs_before: int = get_tree().get_nodes_in_group("xp_orbs").size()
	e.finish_boss_retreat()
	await get_tree().create_timer(e.RETREAT_FADE_SEC + 0.2).timeout
	assert(not is_instance_valid(e), "solup silindi")
	assert(get_tree().get_nodes_in_group("xp_orbs").size() == orbs_before, "XP küresi düşmedi")
	_cleanup()


func test_boss_and_its_summons_do_not_flee() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = 4.0 * TIER_SECONDS + 1.0
	sp._check_boss_tiers()
	var b: Array = _bosses()
	assert(b.size() == 1, "boss doğdu")
	sp._start_boss_retreat(5)
	assert(not b[0].is_retreating, "boss kaçmaz")
	_cleanup()


# ---------------------------------------------------------------- boss ölünce kademe atlar
func test_early_boss_kill_jumps_the_clock_to_the_next_tier() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = 4.0 * TIER_SECONDS + 1.0
	sp._check_tier_announcement()
	sp._check_boss_tiers()
	var b: Array = _bosses()
	assert(b.size() == 1, "K5 bossu doğdu")
	GameManager.game_time = 4.0 * TIER_SECONDS + 20.0 ## kademenin 1/5'inde öldü
	assert(sp._current_tier() == 5, "boss sağken K5")
	b[0].is_dead = true
	assert(sp._current_tier() == 6, "boss ölünce boş beklenmez: saat K6'ya atlar (%.2f)" % sp._tier_time())
	assert(not sp.is_boss_tier_quiet(), "boss ölünce sessizlik biter")
	sp._announce_poll_msec = 0
	sp._check_tier_announcement()
	assert(_heard.has(6), "Kademe 6 hemen başlar: %s" % str(_heard))
	GameManager.game_time = 4.0 * TIER_SECONDS + 30.0
	assert(absf(sp._tier_time() - (5.0 * TIER_SECONDS + 10.0)) < 0.01, "atlama bir kez, saat 1:1 akmaya devam eder: %.2f" % sp._tier_time())
	_cleanup()


# ---------------------------------------------------------------- denge
func test_tier_boss_gets_the_solo_buff_and_enrages_once_at_half_health() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = 4.0 * TIER_SECONDS + 1.0
	sp._check_boss_tiers()
	var boss: Node = _bosses()[0]
	var fixed: Dictionary = SpawnerScript.boss_fixed_stats("minotaur1", 5)
	assert(is_equal_approx(boss.max_health, float(fixed["health"]) * SpawnerScript.BOSS_SOLO_HEALTH_MULT * SpawnerScript.BOSS_DEFENSE_CUT_2026_12_13), "can x1,2: %.0f" % boss.max_health)
	assert(is_equal_approx(boss.item_shield_max, float(fixed["shield"]) * SpawnerScript.BOSS_SOLO_HEALTH_MULT * SpawnerScript.BOSS_DEFENSE_CUT_2026_12_13), "kalkan x1,2")
	assert(is_equal_approx(float(boss.get_meta("boss_damage_mult")), SpawnerScript.boss_slot_damage_mult("minotaur1", 5) * SpawnerScript.BOSS_SOLO_DAMAGE_MULT), "özel saldırı x1,35")
	assert(boss.boss_rage_on and not boss.boss_enraged, "öfke açık, henüz tetiklenmedi")
	var spd: float = boss.speed
	var dmg: float = boss.contact_damage
	var mult: float = float(boss.get_meta("boss_damage_mult"))
	boss.health = boss.max_health * 0.6
	boss.health_changed.emit(boss.health, boss.max_health)
	assert(not boss.boss_enraged, "%60 canda öfke yok")
	boss.health = boss.max_health * 0.49
	boss.health_changed.emit(boss.health, boss.max_health)
	assert(boss.boss_enraged, "%50 altında öfke")
	assert(is_equal_approx(boss.speed, spd * boss.BOSS_RAGE_SPEED) and is_equal_approx(boss.contact_damage, dmg * boss.BOSS_RAGE_DAMAGE), "hız x1,2, hasar x1,25")
	assert(is_equal_approx(float(boss.get_meta("boss_damage_mult")), mult * boss.BOSS_RAGE_DAMAGE), "özel saldırılar da x1,25")
	boss.health_changed.emit(boss.health * 0.5, boss.max_health)
	assert(is_equal_approx(boss.speed, spd * boss.BOSS_RAGE_SPEED), "öfke bir kez")
	_cleanup()


func test_boss_gets_the_xp_of_the_missed_tier() -> void:
	var sp: Node = _spawner()
	GameManager.game_time = 4.0 * TIER_SECONDS - 5.0
	var reg: Node = _regular(sp, 4, Vector2(2500.0, 500.0))
	var avg: float = float(reg.xp_value)
	assert(is_equal_approx(sp._regular_xp_avg, avg), "sıradan XP ortalaması kaydedildi")
	reg.free()
	var probe: Node = sp._spawn_creature("minotaur1", Vector2(3000.0, 500.0), 99999)
	probe.add_to_group("boss")
	sp._setup_boss_enemy(probe, "minotaur1", 5)
	var base_xp: float = probe.xp_value
	probe.free()
	GameManager.game_time = 4.0 * TIER_SECONDS + 1.0
	sp._check_boss_tiers()
	var boss: Node = _bosses()[0]
	var want: float = base_xp + avg * TIER_SECONDS / sp._current_interval()
	assert(absf(boss.xp_value - want) <= 1.0 and boss.xp_value > base_xp, "boss XP = kendi + kaçırılan kademe (%.0f / %.0f)" % [boss.xp_value, want])
	_cleanup()
