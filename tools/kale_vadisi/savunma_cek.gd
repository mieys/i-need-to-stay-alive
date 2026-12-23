extends SceneTree

var _out: String = OS.get_environment("CAP_OUT")
var _gm: Node = null


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		var p: Node = current_scene.get_node_or_null("Player") if current_scene != null else null
		if p != null:
			p.set("max_health", 100000.0)
			p.set("health", 100000.0)
		await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _shot(name: String) -> void:
	var img: Image = await _grab()
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	img.save_png(_out.path_join("savunma_%s.png" % name))
	print("CAP %s" % name)


func _close_up(name: String, at: Node2D, size: Vector2i) -> void:
	var img: Image = await _grab()
	var view: Vector2 = root.get_visible_rect().size
	var centre: Vector2 = at.get_global_transform_with_canvas().origin * Vector2(img.get_size()) / view
	var rect := Rect2i(Vector2i(centre) - size / 2, size).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(rect).save_png(_out.path_join("savunma_%s.png" % name))
	print("CAP %s %s" % [name, str(rect)])


func _jump(spawner: Node, tier: int, into: float) -> void:
	_gm.set("game_time", float(_gm.get("game_time")) + float(tier - 1) * 180.0 + into - float(spawner.call("_tier_time")))


func _run() -> void:
	_gm = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_map", "iki_ada")
	_gm.set("selected_char_id", 1)
	_gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	_gm.set("selected_start_weapon", "sword")
	_gm.set("debug_immortal", true)
	_gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	await _wait(2.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	_gm.set("invasion_pending", false)
	var picker: Node = _find(main, "_auto_pick_random_card")
	if picker != null:
		picker.call("_auto_pick_random_card")
	var p: Node2D = main.get_node("Player")
	for w in (p.get("owned_weapon_nodes") as Array).duplicate():
		if is_instance_valid(w):
			w.queue_free()
	(p.get("owned_weapon_nodes") as Array).clear()
	var spawner: Node = main.get_node("EnemySpawner")
	var war: Node = get_first_node_in_group("koridor_savasi")
	var mgr: Node = war.get("_assault_mgr")

	p.global_position = Vector2(1500, 1240)
	await _wait(5.0)
	_jump(spawner, 2, 141.0)
	await _wait(1.5)
	war.call("_notice", "assault", 0, 0)
	await _wait(1.2)
	await _shot("a_saldiri_yazisi")

	await _wait(3.0)
	p.global_position = Vector2(1704, 730)
	await _wait(1.5)
	mgr.call("plan_column", int(mgr.get("_window")), 0)
	mgr.call("_warn_column", spawner)
	(mgr.get("plan") as Dictionary)["warned"] = true
	(mgr.get("plan") as Dictionary)["sent"] = true
	var spot := Node2D.new()
	main.add_child(spot)
	spot.global_position = Vector2(1704, 634)
	await _wait(1.3)
	await _shot("b_orman_uyarisi")
	await _close_up("b_orman_isareti", spot, Vector2i(420, 320))

	mgr.call("_queue_column", spawner, 2, 1)
	p.global_position = Vector2(1620, 1270)
	await _wait(5.0)
	var bearer: Node2D = spawner.call("_spawn_regular_at", "goblin1", Vector2(1640, 1165), 2, 2, true)
	spawner.call("_enlist_on_lane", bearer, 0)
	await _wait(0.9)
	await _shot("c_sancaktar")
	if is_instance_valid(bearer):
		await _close_up("c_sancaktar_yakin", bearer, Vector2i(420, 320))

	_jump(spawner, 2, 160.0)
	p.global_position = Vector2(1650, 1270)
	await _wait(14.0)
	await _shot("d_kulede_saldiri")
	var living: Array = get_nodes_in_group("kale_sancak").filter(func(e: Node) -> bool: return e.get("is_dead") != true)
	if not living.is_empty():
		await _close_up("d_sancak_yakin", living[0] as Node2D, Vector2i(420, 320))
	print("CAP kule=%s yaratik=%d" % [str(get_nodes_in_group("ally_towers").map(func(t: Node) -> float: return roundf(float(t.get("health"))))), get_nodes_in_group("enemies").size()])
	quit()


func _find(node: Node, method: String) -> Node:
	if node.has_method(method):
		return node
	for c: Node in node.get_children():
		var hit: Node = _find(c, method)
		if hit != null:
			return hit
	return null
