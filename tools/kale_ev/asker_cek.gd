extends SceneTree

var _dir: String = OS.get_environment("KE_DIR")


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(1920, 1080)
	_run.call_deferred()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _hide_ui() -> void:
	for n in root.find_children("*", "CanvasLayer", true, false):
		var cl: CanvasLayer = n as CanvasLayer
		if not cl.follow_viewport_enabled and cl.visible:
			cl.visible = false


func _shot(look: Camera2D, at: Vector2, label: String) -> void:
	look.global_position = at
	await _wait(0.3)
	_hide_ui()
	await _wait(0.2)
	var img: Image = root.get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.get_region(Rect2i(340, 160, 600, 400)).save_png(_dir.path_join("asker_%s.png" % label))


func _run() -> void:
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	gm.call("reset")
	gm.set("selected_map", "iki_ada")
	gm.set("selected_char_id", 17)
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_character", chars.get_def(17).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	t0 = Time.get_ticks_msec()
	while get_first_node_in_group("loading_overlay") != null and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	await _wait(1.0)
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _wait(1.0)
	var camp: Node = get_first_node_in_group("kale_kampi_mgr")
	var army: Node = get_first_node_in_group("kale_ordu_mgr")
	print("KE ordu=", army != null)
	if camp == null or army == null:
		quit()
		return
	var look := Camera2D.new()
	main.add_child(look)
	look.zoom = Vector2(3, 3)
	look.make_current()
	camp.set("kaynak", 400)
	camp.call("host_request", 4)
	await _wait(1.2)
	var home: Vector2 = army.get("home")
	await _shot(look, home + Vector2(0, 10), "kisla")
	camp.call("host_request", 4)
	Engine.time_scale = 4.0
	var shots: int = 0
	var start_ms: int = Time.get_ticks_msec()
	var report: int = 0
	while Time.get_ticks_msec() - start_ms < 45000 and shots < 2:
		await _wait(1.0)
		var fighter: Node2D = null
		for u: Node in get_nodes_in_group("ally_soldiers"):
			if int(u.get("state")) == 3 and int(u.get("swing")) > 0:
				fighter = u as Node2D
				break
		report += 1
		if report % 8 == 0:
			var where: Array = []
			for u: Node in get_nodes_in_group("ally_soldiers"):
				where.append(Vector2i((u as Node2D).global_position))
			print("KE yasayan=", army.call("alive_count"), " konum=", where.slice(0, 2), " dusman=", get_nodes_in_group("enemies").size())
		if fighter != null:
			Engine.time_scale = 1.0
			shots += 1
			print("KE savas t=", report, " konum=", Vector2i(fighter.global_position), " yasayan=", army.call("alive_count"))
			await _shot(look, fighter.global_position, "savas%d" % shots)
			Engine.time_scale = 4.0
			await _wait(8.0)
	Engine.time_scale = 1.0
	print("KE BITTI yasayan=", army.call("alive_count"))
	quit()
