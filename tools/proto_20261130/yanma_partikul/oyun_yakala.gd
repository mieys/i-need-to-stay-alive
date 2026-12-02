extends SceneTree

## Madde 839 doğrulaması: GERÇEK Main (gündüz, açık hava), oyuncunun yanında 4 hareketsiz yaratık yakılır, birkaç anda ekran çekilir ->
## out/oyun_<k>.png. Çalıştırma: oyun_yakala_run.ps1 (gizli masaüstü, yalıtılmış APPDATA; tools/fx_parilti/oncesi_sonrasi.gd düzeni).

const ROSTER: Array[String] = ["goblin1", "iskelet1", "golem1", "gnoll1"]
const SHOT_TIMES: Array[float] = [0.4, 1.3, 2.2, 3.1]


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _run() -> void:
	await process_frame
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(1).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(3.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(2.0)
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
		spawner.set_process(false)
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
		atmo.call("debug_set_time_scale", 0.0)
	for n: Node in main.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and (sc.resource_path.ends_with("world_event_manager.gd") or sc.resource_path.ends_with("traveling_merchant.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	var player := main.get_node_or_null("Player") as Node2D
	await _wait(1.0)
	var pp := player.global_position
	print("SHOT oyuncu ", pp)
	for i in ROSTER.size():
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ROSTER[i]) as PackedScene).instantiate()
		e.set("speed", 0.0)
		e.set("max_health", 1.0e9)
		main.add_child(e)
		e.global_position = pp + Vector2(-75.0 + 50.0 * float(i), 40.0)
		e.set("health", 1.0e9)
		e.call("apply_burn", 0.001, 60.0)
	var out := ProjectSettings.globalize_path("res://tools/proto_20261130/yanma_partikul/out")
	var ts := Time.get_ticks_msec()
	for k in SHOT_TIMES.size():
		while Time.get_ticks_msec() - ts < int(SHOT_TIMES[k] * 1000.0):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("oyun_%d.png" % k))
	var cam := root.get_viewport().get_camera_2d()
	print("SHOT bitti zoom=", cam.zoom if cam else Vector2.ZERO, " fire_nodes=", get_nodes_in_group(&"burn_status_fx").size())
	quit()
