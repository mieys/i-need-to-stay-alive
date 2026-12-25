extends Node

## Yaratık kontrol etkileri (yavaşlatma / sersemletme / taşlaşma / savurma) oyuncuyu kısır döngüye sokmaz:
## etki sürerken yenilenmez, bitince CREATURE_CC_IMMUNE_TIME boyunca aynı etki işlemez; hasar her zaman işler.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const STEP := 1.0 / 60.0

var _p: Node = null


func _make() -> Node:
	NetworkManager.is_multiplayer_active = false
	get_tree().current_scene = self
	_p = PlayerScene.instantiate()
	add_child(_p)
	_p.set_physics_process(false)
	_p.max_health = 100000.0
	_p.health = 100000.0
	return _p


func _done() -> void:
	if is_instance_valid(_p):
		_p.free()
	_p = null


func _hit(kind: String) -> float:
	var before: float = _p.health + _p.item_shield_hp
	_p._last_damage_taken_at_msec = -1000000
	_p.take_special_damage(100.0, null, kind)
	return before - (_p.health + _p.item_shield_hp)


func _run(seconds: float) -> void:
	for i in range(int(round(seconds / STEP))):
		_p._process_stun(STEP)
		_p._process_move_slow(STEP)
		_p._process_creature_cc_immunity(STEP)


func test_slow_is_not_refreshed_and_does_not_chain() -> void:
	_make()
	for kind: String in ["golem_slam", "kardes_frost", "medusa_gaze"]:
		_p._move_slow_left = 0.0
		_p._creature_slow_immune = 0.0
		assert(_hit(kind) > 0.0 and _p._move_slow_left > 0.0, "%s ilk vuruşta yavaşlatır" % kind)
		_run(1.0)
		var left: float = _p._move_slow_left
		assert(left > 0.0 and _hit(kind) > 0.0, "%s sürerken de hasar verir" % kind)
		assert(is_equal_approx(_p._move_slow_left, left), "%s sürerken süre uzamaz" % kind)
		_run(left + 0.1)
		assert(_p._move_slow_left <= 0.0, "%s biter" % kind)
		assert(_hit(kind) > 0.0 and _p._move_slow_left <= 0.0, "%s bağışıkken yalnız hasar" % kind)
		_run(_p.CREATURE_CC_IMMUNE_TIME + 0.1)
		_hit(kind)
		assert(_p._move_slow_left > 0.0, "%s bağışıklık bitince yeniden işler" % kind)
	_done()


func test_constant_spam_leaves_the_player_free_most_of_the_time() -> void:
	_make()
	var slowed: int = 0
	var stunned: int = 0
	var frames: int = 1200
	for i in range(frames):
		if i % 12 == 0:
			_hit("kardes_frost")
			_hit("kardes_shock")
		_run(STEP)
		slowed += 1 if _p._move_slow_left > 0.0 else 0
		stunned += 1 if _p.is_stunned else 0
	assert(slowed > 0 and float(slowed) / frames < 0.5, "sürekli vuruşta yavaş kalma oranı: %.2f" % (float(slowed) / frames))
	assert(stunned > 0 and float(stunned) / frames < 0.2, "sürekli vuruşta sersem kalma oranı: %.2f" % (float(stunned) / frames))
	_done()


func test_stun_petrify_and_fling_share_one_immunity() -> void:
	_make()
	_hit("kardes_shock")
	assert(_p.is_stunned, "yıldırım sersemletir")
	_run(1.0)
	assert(not _p.is_stunned, "sersemlik bitti")
	assert(_hit("minotaur") > 0.0, "boynuz hasarı işler")
	_p.apply_boss_fling(Vector2.RIGHT, 190.0)
	assert(not _p.is_stunned and not _p._cc_flung and _p._knockback_velocity == Vector2.ZERO, "bağışıkken savrulmaz")
	_hit("golem_slam")
	assert(_p._move_slow_left <= 0.0, "sersemlikten çıkar çıkmaz yavaşlatma da eklenmez")
	_run(_p.CREATURE_CC_IMMUNE_TIME + 0.1)
	_hit("minotaur")
	_p.apply_boss_fling(Vector2.RIGHT, 190.0)
	assert(_p.is_stunned and _p._knockback_velocity.length() > 0.0, "süre dolunca yine savrulur")
	_done()


func test_immunity_waits_for_the_stun_to_end() -> void:
	_make()
	_p._creature_stun(2.0, true)
	assert(_p.is_stunned and _p._petrify_left > 0.0, "taşlaştı")
	_run(1.5)
	assert(is_equal_approx(_p._creature_hard_immune, _p.CREATURE_CC_IMMUNE_TIME), "bağışıklık etki bitince işlemeye başlar")
	_run(1.0)
	assert(not _p.is_stunned and _p._creature_hard_immune > 3.0, "çözüldükten sonra süre akar")
	_done()


func test_direct_and_blocked_effects_do_not_use_the_creature_immunity() -> void:
	_make()
	_hit("kardes_frost")
	_run(3.0)
	_p.apply_move_slow(0.4, 2.0)
	_p.apply_stun(0.5)
	assert(_p._move_slow_left > 0.0 and _p.is_stunned, "doğrudan uygulanan etkiler bağışıklığa bakmaz")
	_done()
	_make()
	_p._ghost_cover_timer = 1.0
	_p._creature_stun(1.0)
	_p._creature_slow(0.3, 1.0)
	assert(_p.creature_cc_ready("hard") and _p.creature_cc_ready("slow"), "işlemeyen etki bağışıklık başlatmaz")
	_done()
