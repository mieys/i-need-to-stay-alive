extends Node

const EnemyScene: PackedScene = preload("res://scenes/creatures/enemy_agac1.tscn")
const BurnSfx := preload("res://scripts/burn_sfx.gd")

var _spawned: Array[Node] = []


func _make_enemy() -> Node2D:
	var e: Node2D = EnemyScene.instantiate()
	add_child(e)
	e.max_health = 1000000.0
	e.health = 1000000.0
	_spawned.append(e)
	return e


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	NetworkManager.is_host = false
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func test_segment_is_short_and_fades_in_and_out() -> void:
	assert(BurnSfx.LENGTH >= 0.3 and BurnSfx.LENGTH <= 0.6)
	assert(BurnSfx.FADE_IN + BurnSfx.FADE_OUT < BurnSfx.LENGTH)
	assert(BurnSfx.envelope(0.0) == 0.0)
	assert(BurnSfx.envelope(BurnSfx.LENGTH) == 0.0)
	assert(BurnSfx.envelope(BurnSfx.FADE_IN * 0.5) > 0.4 and BurnSfx.envelope(BurnSfx.FADE_IN * 0.5) < 0.6)
	assert(BurnSfx.envelope(BurnSfx.FADE_IN + 0.01) == 1.0)
	assert(BurnSfx.envelope(BurnSfx.LENGTH - 0.01) < 0.1)


func test_start_is_random_and_inside_the_clip() -> void:
	var length: float = BurnSfx.STREAM.get_length()
	assert(length > 3.0)
	var a: float = BurnSfx.pick_start(length, 0.0)
	var b: float = BurnSfx.pick_start(length, 1.0)
	assert(a >= BurnSfx.SKIP_HEAD - 0.001)
	assert(b + BurnSfx.LENGTH <= length + 0.001)
	assert(b - a > 2.0)


func test_host_burn_tick_plays_the_sizzle_without_errors() -> void:
	var e: Node2D = _make_enemy()
	e.apply_burn(5.0, 3.0)
	var hp: float = float(e.health)
	for i in range(13):
		e.call("_process_burn", 0.1)
	assert(float(e.health) < hp)
	_cleanup()


func test_client_burn_fx_ticks_the_sizzle_every_burn_interval() -> void:
	var e: Node2D = _make_enemy()
	e.call("_spawn_burn_status_fx")
	var fx: Node = e.get("_burn_status_fx")
	assert(fx != null)
	var timer: Timer = null
	for c: Node in fx.get_children():
		if c is Timer and (c as Timer).timeout.is_connected(Callable(e, "_play_burn_sizzle")):
			timer = c
	assert(timer != null)
	assert(is_equal_approx(timer.wait_time, float(e.BURN_TICK_INTERVAL)))
	e.call("_remove_burn_status_fx")
	_cleanup()


func _body(src: String, fn: String) -> String:
	var a: int = src.find("func %s(" % fn)
	assert(a >= 0, fn)
	var b: int = src.find("\nfunc ", a + 5)
	return src.substr(a, (b - a) if b > a else -1)


func test_sizzle_starts_the_moment_the_creature_ignites() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/enemy.gd")
	for fn in ["apply_burn", "_spawn_burn_status_fx"]:
		var body: String = _body(src, fn)
		var at_fx: int = body.find("add_child(_burn_status_fx)")
		assert(at_fx >= 0 and body.find("_play_burn_sizzle()", at_fx) > at_fx, "%s: tutuşunca cızırtı ilk tiki beklemeden çalmalı" % fn)


func test_burn_loop_is_seamless_and_capped() -> void:
	var w := load(BurnSfx.LOOP_STREAM_PATH) as AudioStreamWAV
	assert(w != null and w.loop_mode != AudioStreamWAV.LOOP_DISABLED, "yanma sesi yanma boyunca döngüyle çalmalı")
	assert(BurnSfx.loop_slot_free(0) and not BurnSfx.loop_slot_free(BurnSfx.MAX_LOOPS), "aynı anda en çok MAX_LOOPS yanma döngüsü")
	var src: String = FileAccess.get_file_as_string("res://scripts/enemy.gd")
	assert(src.count("BurnSfx.release_loop(_burn_status_fx)") == 2, "yanma bitince/sökülünce döngü solarak susmalı")
