extends SceneTree

var _dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _crop(name: String, r: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.get_region(r.intersection(Rect2i(0, 0, 1920, 1080))).save_png(_dir.path_join(name))
	print("SHOT %s" % name)


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("HUDY_DIR")
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	gm.call("reset")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).call("get_def", 2).get("skill", 1))
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await _wait(2.5)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(1.0)
	var main: Node = current_scene
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	for n in main.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.ends_with("house_intro.gd"):
			n.set_process(false)
	await _wait(2.0)
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	get_first_node_in_group("player").set("health", 100000.0)
	var weapons: Array = gm.get("owned_weapons")
	weapons.clear()
	var ed: GDScript = load("res://scripts/enchant_defs.gd")
	var n_w: int = int(OS.get_environment("KOMBO_W")) if OS.get_environment("KOMBO_W") != "" else 2
	var keys: Array = ["buz_asasi", "fire_staff", "yay", "dagger", "topuz", "uzunkilic"]
	for i in mini(n_w, keys.size()):
		weapons.append(ed.call("new_weapon_entry", keys[i], 1, 0))
	var bl: GDScript = load("res://scripts/balance_log.gd")
	bl.call("on_hit", "w:buz_asasi", 6420.0, false)
	bl.call("on_hit", "w:fire_staff", 9150.0, false)
	var legend: Control = null
	for c in root.find_children("DockLegend", "", true, false):
		legend = c
	await _wait(1.0)
	if n_w > 3:
		get_first_node_in_group("player").set("_talon_mirror_form_active", true)
		legend.call("_refresh")
		await _wait(0.3)
	legend.call("_place_weapon_areas")
	var g: Dictionary = legend.call("_combo_geom")
	var btn: Rect2 = g["btn"]
	print("RECT btn %s" % btn)
	legend.call("set_combo_open", true)
	await _wait(0.06)
	var cp: Control = legend.get("_combo_panel")
	var area := Rect2i(Rect2(cp.position, cp.size).merge(btn).grow(30.0))
	await _crop("ara.png", area)
	await _wait(0.5)
	area = Rect2i(Rect2(cp.position, cp.size).merge(btn).grow(30.0))
	print("RECT panel %s %s scale %s pivot %s" % [cp.position, cp.size, cp.scale, cp.pivot_offset])
	var pr := Rect2(cp.position - Vector2(0, 6), cp.size + Vector2(6, 12))
	for n in root.find_children("*", "Control", true, false):
		var ctl := n as Control
		if ctl == cp or cp.is_ancestor_of(ctl) or ctl == legend or legend.is_ancestor_of(ctl) or not ctl.is_visible_in_tree():
			continue
		if ctl.get_global_rect().size.x >= 1900.0 or ctl.get_global_rect().size.x * ctl.get_global_rect().size.y <= 0.0:
			continue
		if ctl.get_global_rect().intersects(pr):
			print("HIT %s %s" % [ctl.get_path(), ctl.get_global_rect()])
	print("BTNVIS right=%s panel_left=%s" % [btn.end.x + 2.0, cp.position.x])
	await _crop("acik.png", area)
	legend.call("set_combo_open", false)
	await _wait(0.4)
	print("CLOSED vis %s" % cp.visible)
	await _crop("kapali.png", area)
	quit(0)
