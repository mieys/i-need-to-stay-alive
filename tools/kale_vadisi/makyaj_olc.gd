extends SceneTree
## Kale Vadisi karanlık makyaj kare maliyeti (madde 1377): kale_sus _process + çizim sırası.
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/makyaj_olc.gd -Out <klasör>

var _out: String = OS.get_environment("CAP_OUT")


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("mk_%s.png" % ad))


func _run() -> void:
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", "iki_ada")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(3.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var p: Node2D = main.get_node("Player")
	var m: Node = get_first_node_in_group("kale_sus_mgr")
	p.global_position = Vector2(3470, 1190)
	await _wait(2.0)
	var t: int = Time.get_ticks_usec()
	for i in 480:
		m.call("_process", 0.0)
	print("OLC kale_sus kare us: %.1f" % (float(Time.get_ticks_usec() - t) / 480.0))
	for tur in 2:
		var say := 0
		if tur == 1:
			m.set_process(false)
			for q: Dictionary in m.get("pieces"):
				(q["node"] as Sprite2D).remove_from_group("ysort_props")
				(q["node"] as Sprite2D).visible = false
		for q: Dictionary in m.get("pieces"):
			say += 1 if (q["node"] as Sprite2D).visible else 0
		t = Time.get_ticks_usec()
		for i in 300:
			main.call("_update_creature_draw_order_ew", load("res://scripts/enemy_world/enemy_world_bridge.gd").fog_world(self))
		print("OLC cizim sirasi us: %.1f gorunen sus %d" % [float(Time.get_ticks_usec() - t) / 300.0, say])
	var harita: Node = main.get_node("Harita")
	var Grade: GDScript = load("res://scripts/map_color_grade.gd")
	var alan := load("res://assets/map/kale_vadisi_lanet_alan.png") as Texture2D
	var rid: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	p.global_position = Vector2(2800, 1200)
	for tur in 6:
		Grade.call("set_curse", harita, alan if tur % 2 == 0 else null, alan.get_size() * 8.0)
		await _wait(0.6)
		var gpu: Array[float] = []
		for i in 150:
			await process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		gpu.sort()
		print("OLC lanet %s gpu ms ortanca %.3f" % ["acik" if tur % 2 == 0 else "kapali", gpu[75]])
	quit()
