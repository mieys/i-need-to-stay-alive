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
	load("res://scripts/localization.gd").apply("tr")
	var house: Node = main.get_node("HouseInterior")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _wait(1.0)
	var player: Node2D = main.get_node("Player") as Node2D
	if not bool(player.get("is_indoors")):
		house.call("_do_enter_house")
	var feet_off: float = float((load("res://scripts/depth_occluders.gd") as GDScript).get_script_constant_map()["FEET_OFFSET"])
	var cam: Camera2D = player.get_node("Camera2D") as Camera2D
	print("KE yerlesim=", house.get("layout_id"))
	var spots: Dictionary = {"on": Vector2(481, 170), "arka": Vector2(478, 122), "gecit": Vector2(443, 104)}
	for key: String in spots:
		player.global_position = Vector2(20000, 0) + spots[key] - Vector2(0, feet_off)
		player.set("velocity", Vector2.ZERO)
		cam.zoom = Vector2(4, 4)
		cam.drag_horizontal_enabled = false
		cam.drag_vertical_enabled = false
		cam.reset_smoothing()
		await _wait(0.8)
		_hide_ui()
		await _wait(0.3)
		var img: Image = root.get_texture().get_image()
		var scale: float = img.get_width() / 1920.0
		var mid: Vector2 = player.get_global_transform_with_canvas().origin
		var shot: Image = img.get_region(Rect2i(int(mid.x * scale - 400 * scale), int(mid.y * scale - 300 * scale), int(800 * scale), int(520 * scale)))
		shot.resize(800, 520, Image.INTERPOLATE_NEAREST)
		shot.save_png(_dir.path_join("masa_%s.png" % key))
		print("KE SHOT %s konum=%s" % [key, str(player.global_position - Vector2(20000, 0) + Vector2(0, feet_off))])
	player.global_position = Vector2(20000, 0) + spots["on"] - Vector2(0, feet_off)
	await _wait(0.4)
	print("KE tezgah=", house.call("near_command_desk"))
	await process_frame
	Input.action_press("interact")
	await _wait(0.2)
	Input.action_release("interact")
	await _wait(0.4)
	var panel: Node = get_first_node_in_group("komuta_paneli")
	print("KE panel=", panel != null)
	if panel == null:
		quit()
		return
	var camp: Node = get_first_node_in_group("kale_kampi_mgr")
	camp.set("kaynak", 367)
	camp.call("host_request", 1)
	var held: int = (gm.get("owned_weapons") as Array).size()
	panel.call("press_stand", 102, 0)
	var tower: Node = get_nodes_in_group("ally_towers")[1]
	tower.set("health", float(tower.get("max_health")) * 0.6)
	var towers: Array = get_nodes_in_group("ally_towers")
	towers.sort_custom(func(a: Node, b: Node) -> bool: return int(a.get("index")) < int(b.get("index")))
	panel.call("press_camp", 22)
	panel.call("press_camp", 4)
	towers[3].call("set_health_value", 0.0)
	await _wait(1.0)
	print("KE kule2 seviye=", towers[2].get("level"), " can=", towers[2].get("health"), " kule3 yikik=", towers[3].get("is_dead"))
	print("KE kaynak=", camp.get("kaynak"), " isci=", (camp.get("workers") as Array).size(), " silah=", held, "->", (gm.get("owned_weapons") as Array).size(), " stand=", get_first_node_in_group("weapon_stands_mgr").get("stands")[102]["w_key"])
	var full: Image = root.get_texture().get_image()
	full.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	full.save_png(_dir.path_join("masa_panel.png"))
	panel.call("show_page", 1)
	await _wait(0.4)
	var camp_img: Image = root.get_texture().get_image()
	camp_img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	camp_img.save_png(_dir.path_join("masa_kamp.png"))
	panel.call("show_page", 0)
	panel.call("show_page", 0)
	var map_box: Node = panel.get("harita")
	await _wait(0.3)
	main.get_node("Player").call("buy_weapon_copy", "tabanca", 1, true)
	(gm.get("owned_weapons") as Array).append({"key": "tabanca", "level": 1})
	await _wait(0.4)
	var chip: Node = map_box.find_child("Yuva0", true, false)
	if chip != null:
		chip.emit_signal("pressed")
	await _wait(0.4)
	var map_img: Image = root.get_texture().get_image()
	map_img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	map_img.save_png(_dir.path_join("masa_harita.png"))
	var from_chip: Control = map_box.find_child("Yuva0", true, false)
	var to_mark: Control = map_box.find_child("Kule0", true, false)
	if from_chip != null and to_mark != null:
		await _drag(from_chip.get_global_rect().get_center(), to_mark.get_global_rect().get_center())
		await _wait(0.4)
		print("KE surukle stand1=", panel.call("stands").get("stands")[101]["w_key"])
		await _drag(to_mark.get_global_rect().get_center(), (map_box.find_child("Canta", true, false) as Control).get_global_rect().get_center())
		await _wait(0.4)
		print("KE geri stand1=", panel.call("stands").get("stands")[101]["w_key"], " yuva=", (panel.call("weapon_slots") as Array))
		(map_box.find_child("Kule2", true, false) as Button).pressed.emit()
		await _wait(0.4)
		var focus_img: Image = root.get_texture().get_image()
		focus_img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		focus_img.save_png(_dir.path_join("masa_kule.png"))
		var purse: Node = get_first_node_in_group("kale_kampi_mgr")
		var had: int = int(purse.get("kaynak"))
		purse.set("kaynak", 10)
		(map_box.find_child("Kule3", true, false) as Button).pressed.emit()
		await _wait(0.4)
		var ruin_img: Image = root.get_texture().get_image()
		ruin_img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		ruin_img.save_png(_dir.path_join("masa_yikik.png"))
		purse.set("kaynak", had)
	await process_frame
	Input.action_press("ui_cancel")
	await _wait(0.3)
	Input.action_release("ui_cancel")
	await _wait(0.3)
	print("KE kapandi=", get_first_node_in_group("komuta_paneli") == null, " duraklat=", paused)
	var look := Camera2D.new()
	main.add_child(look)
	var ruin: Node2D = towers[3]
	look.global_position = ruin.global_position + Vector2(0, -50)
	look.zoom = Vector2(4, 4)
	look.make_current()
	for step: String in ["yikik", "kuruldu"]:
		if step == "kuruldu":
			camp.set("kaynak", 80)
			camp.call("host_request", 13)
		await _wait(1.5)
		_hide_ui()
		await _wait(0.2)
		var world: Image = root.get_texture().get_image()
		world.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		world.get_region(Rect2i(440, 110, 400, 420)).save_png(_dir.path_join("kule_%s.png" % step))
		print("KE kule ", step, " can=", ruin.get("health"), " yikik=", ruin.get("is_dead"))
	print("KE BITTI")
	quit()


func _drag(from: Vector2, to: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.position = from
	down.global_position = from
	root.push_input(down, true)
	var last: Vector2 = from
	for k in range(1, 9):
		await process_frame
		var move := InputEventMouseMotion.new()
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		move.position = from.lerp(to, k / 8.0)
		move.global_position = move.position
		move.relative = move.position - last
		last = move.position
		root.push_input(move, true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = to
	up.global_position = to
	root.push_input(up, true)
	await process_frame
