extends SceneTree

var _dir: String = OS.get_environment("BC_CAP_DIR")
var _gm: Node = null
var _main: Node = null
var _player: Node2D = null
var _spawner: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _log(s: String) -> void:
	print("[ucan_seytan_capture] " + s)


func _hold(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		if is_instance_valid(_player):
			_player.set("health", float(_player.get("max_health")))
		await process_frame


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(_dir.path_join(name + ".png"))
	_log("kare " + name)


func _sky(t: float) -> void:
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", t)
		atmo.call("debug_set_weather", 0)


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	_gm = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_char_id", 4)
	_gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(4).get("skill", 1))
	_gm.set("selected_map", OS.get_environment("BC_MAP") if OS.get_environment("BC_MAP") != "" else "col_ada")
	_gm.set("debug_immortal", true)
	_gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	if current_scene == null or current_scene.name != "Main":
		_log("HATA main yok")
		quit(2)
		return
	_main = current_scene
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	t0 = Time.get_ticks_msec()
	while get_first_node_in_group("loading_overlay") != null and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	_player = _main.get_node_or_null("Player") as Node2D
	_spawner = _main.get_node_or_null("EnemySpawner")
	var house: Node = _main.get_node_or_null("HouseInterior")
	Engine.time_scale = 4.0
	await _hold(1.0)
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = _main.find_child("HouseIntro", true, false)
	t0 = Time.get_ticks_msec()
	while intro and is_instance_valid(intro) and int(intro.get("phase")) < 3 and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	Engine.time_scale = 1.0
	_spawner.set("_spawn_timer", 1.0e9)
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	await _hold(0.5)
	var nid: int = 990777
	_spawner.set("_next_network_enemy_id", nid + 1)
	var boss: Node2D = _spawner.call("_spawn_creature", "ucansetan1", _player.global_position + Vector2(0, -170), nid)
	boss.add_to_group("boss")
	_spawner.call("_setup_boss_enemy", boss, "ucansetan1", 10, 1)
	boss.call("_init_abilities")
	await _hold(0.3)
	var kit: Object = (boss.get("_abilities") as Object).get("_boss_kit")
	kit.set("_fire_cd", 999.0)
	kit.set("_melee_cd", 999.0)
	kit.set("_beam_cd", 999.0)
	_sky(150.0)
	await _hold(1.5)
	await _snap("1_gunduz_boyut")
	kit.set("_beam_cd", 0.0)
	await _hold(1.0)
	await _snap("2_gunduz_uyari")
	await _hold(1.2)
	await _snap("3_gunduz_isin")
	await _hold(1.5)
	await _snap("4_gunduz_isin_donuyor")
	_sky(450.0)
	await _hold(1.0)
	await _snap("5_gece_isin")
	await _hold(1.5)
	await _snap("6_gece_isin_2")
	_log("bitti boss=%s olcek=%.2f" % [str(boss.global_position), float((boss.get("frame_sprite") as Node2D).scale.x)])
	quit(0)
