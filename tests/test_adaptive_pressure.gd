extends Node

## Gizli zorluk çarpanı (2026-12-15, madde 1252): kolay geçen 30 sn'de yavaş çıkar, düşen oyuncuda hemen iner; yaratık + boss + Sonsuz Mod.

const PressureScript: GDScript = preload("res://scripts/adaptive_pressure.gd")
const SpawnerScript: GDScript = preload("res://scripts/enemy_spawner.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

var _made: Array[Node] = []


func _cleanup() -> void:
	for n: Node in _made:
		if is_instance_valid(n):
			n.free()
	_made.clear()
	for g: String in ["enemies", "boss"]:
		for e: Node in get_tree().get_nodes_in_group(g):
			if is_instance_valid(e):
				e.free()


func _spawner() -> Node:
	_cleanup()
	get_tree().current_scene = self
	var sp: Node = SpawnerScript.new()
	add_child(sp)
	_made.append(sp)
	return sp


func _p(id: int, hp: float, taken: float, down: bool = false) -> Dictionary:
	return {"id": id, "hp": hp, "max_hp": 100.0, "taken": taken, "down": down}


func _run(pr: Object, seconds: float, tier: int, endless: bool, make: Callable, crowd: float = 0.3) -> void:
	for i in range(int(seconds / 0.5)):
		if pr.due(0.5):
			pr.sample(make.call(i), crowd, tier, endless)


func test_easy_play_climbs_slowly_to_each_cap() -> void:
	var easy: Callable = func(_i: int) -> Array: return [_p(1, 100.0, 0.0)]
	var pr: Object = PressureScript.new()
	_run(pr, 29.0, 1, false, easy)
	assert(pr.value == 1.0, "pencere dolmadan değişmez")
	_run(pr, 1.0, 1, false, easy)
	assert(is_equal_approx(pr.value, 1.02), "ilk kolay pencere +0,02: %s" % pr.value)
	_run(pr, 3000.0, 5, false, easy)
	assert(is_equal_approx(pr.value, 1.10), "K1-5 tavanı: %s" % pr.value)
	_run(pr, 3000.0, 6, false, easy)
	assert(is_equal_approx(pr.value, 1.25), "K6-10 tavanı: %s" % pr.value)
	_run(pr, 3000.0, 10, true, easy)
	assert(is_equal_approx(pr.value, 1.50), "Sonsuz Mod tavanı: %s" % pr.value)
	assert(is_equal_approx(PressureScript.damage_mult(1.25), 1.10), "hasar payı")


func test_struggle_lowers_and_worst_player_decides() -> void:
	var pr: Object = PressureScript.new()
	pr.restore(1.2)
	_run(pr, 1.0, 8, false, func(_i: int) -> Array: return [_p(1, 100.0, 0.0), _p(2, 100.0, 0.0)])
	_run(pr, 5.0, 8, false, func(_i: int) -> Array: return [_p(1, 100.0, 0.0), _p(2, 0.0, 0.0, true)])
	assert(is_equal_approx(pr.value, 1.12), "düşme hemen ve BİR kez -0,08: %s" % pr.value)
	pr.restore(1.2)
	_run(pr, 30.0, 8, false, func(i: int) -> Array: return [_p(1, 100.0, 0.0), _p(2, 80.0, float(i) * 5.0)])
	assert(is_equal_approx(pr.value, 1.12), "bir oyuncu 30 sn'de ~3 can barı yedi -> iner: %s" % pr.value)
	pr.restore(1.2)
	_run(pr, 30.0, 8, false, func(_i: int) -> Array: return [_p(1, 100.0, 0.0), _p(2, 40.0, 0.0)])
	assert(is_equal_approx(pr.value, 1.2), "normal mücadele: değişmez")
	pr.restore(1.2)
	_run(pr, 30.0, 8, false, func(_i: int) -> Array: return [_p(1, 100.0, 0.0)], 1.0)
	assert(is_equal_approx(pr.value, 1.2), "saha doluysa yükselmez")
	pr.restore(1.03)
	_run(pr, 30.0, 8, false, func(_i: int) -> Array: return [_p(1, 10.0, 0.0)])
	assert(pr.value == 1.0, "1,00'ın altına inmez")
	pr.restore(1.2)
	_run(pr, 60.0, 8, false, func(_i: int) -> Array: return [])
	assert(is_equal_approx(pr.value, 1.2), "ayakta kimse yoksa ölçülmez")


func _spawn_client(sp: Node, id: String, tier: int, boss: bool, nid: int, pressure: float) -> Node:
	sp.call("_rpc_client_spawn_creature", id, Vector2(300, 300), tier, boss, nid, false, false, 1, pressure)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if int(e.get_meta("network_enemy_id", 0)) == nid:
			return e
	return null


func test_creatures_and_bosses_scale_and_client_matches_host() -> void:
	var sp: Node = _spawner()
	var base: Node = sp.call("_spawn_regular_at", "rat1", Vector2(100, 100), 4, 4, false)
	sp._pressure.restore(1.25)
	var hard: Node = sp.call("_spawn_regular_at", "rat1", Vector2(100, 100), 4, 4, false)
	assert(is_equal_approx(hard.max_health / base.max_health, 1.25), "yaratık canı x1,25")
	assert(is_equal_approx(hard.item_shield_max, base.item_shield_max * 1.25), "yaratık kalkanı x1,25")
	assert(is_equal_approx(hard.contact_damage / base.contact_damage, 1.10), "yaratık hasarı x1,10")
	assert(hard.health == hard.max_health and hard.xp_value == base.xp_value, "can dolu, XP aynı")
	sp._pressure.restore(1.0)
	var remote: Node = _spawn_client(sp, "rat1", 4, false, 7001, 1.25)
	assert(is_equal_approx(remote.max_health, hard.max_health) and is_equal_approx(remote.contact_damage, hard.contact_damage), "istemci = host (yaratık)")
	for boss_tier: int in [5, 10, 16]:
		var b0: Node = _spawn_client(sp, "minotaur1", boss_tier, true, 7100 + boss_tier, 1.0)
		var b1: Node = _spawn_client(sp, "minotaur1", boss_tier, true, 7200 + boss_tier, 1.25)
		assert(is_equal_approx(b1.max_health / b0.max_health, 1.25), "boss canı x1,25 (K%d)" % boss_tier)
		assert(is_equal_approx(b1.contact_damage / b0.contact_damage, 1.10), "boss hasarı x1,10 (K%d)" % boss_tier)
		assert(is_equal_approx(float(b1.get_meta("boss_damage_mult")) / float(b0.get_meta("boss_damage_mult")), 1.10), "boss yetenek hasarı")
		assert(b1.xp_value == b0.xp_value, "boss XP'si aynı")
	sp._pressure.restore(1.25)
	var hb: Node = sp.call("_spawn_creature", "minotaur1", Vector2(200, 200), 7300)
	hb.add_to_group("boss")
	sp.call("_setup_boss_enemy", hb, "minotaur1", 5, 1)
	var cb: Node = _spawn_client(sp, "minotaur1", 5, true, 7301, float(hb.get_meta("pressure")))
	assert(is_equal_approx(hb.max_health, cb.max_health) and is_equal_approx(hb.contact_damage, cb.contact_damage), "istemci = host (boss)")
	_cleanup()


func test_handover_and_balance_log_carry_the_value() -> void:
	var a: Node = _spawner()
	a._pressure.restore(1.18)
	var packed: Dictionary = a.export_handover()
	var b: Node = SpawnerScript.new()
	add_child(b)
	_made.append(b)
	b.import_handover(packed)
	assert(is_equal_approx(b._pressure.value, 1.18), "host devri çarpanı taşır")
	BalanceLogScript.reset()
	BalanceLogScript.note_pressure(1.2)
	BalanceLogScript.note_pressure(1.12)
	var rec: Dictionary = BalanceLogScript.build_record(null, {}, "end")
	assert(rec["pressure"].values()[0] == [1.12, 1.2], "kayıt [son, en yüksek]: %s" % rec["pressure"])
	BalanceLogScript.reset()
	_cleanup()


class FakePlayer extends Node2D:
	var health: float = 100.0
	var max_health: float = 100.0
	var match_damage_taken: float = 0.0
	var is_dead: bool = false
	var is_downed: bool = false


func test_spawner_tick_reads_living_players() -> void:
	var sp: Node = _spawner()
	var p := FakePlayer.new()
	p.add_to_group("player")
	add_child(p)
	_made.append(p)
	for i in range(60):
		sp.call("_pressure_tick", 0.5)
	assert(is_equal_approx(sp._pressure.value, 1.02), "oyuncu zorlanmıyor -> +0,02: %s" % sp._pressure.value)
	p.is_downed = true
	sp.call("_pressure_tick", 0.5)
	assert(sp._pressure.value == 1.0, "düşünce hemen iner")
	_cleanup()
