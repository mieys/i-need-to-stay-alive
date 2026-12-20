extends SceneTree

const CROP := Vector2i(620, 560)

var _dir: String = OS.get_environment("BE_DIR")
var _player: Node2D = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = _player.get_viewport().get_canvas_transform() * _player.global_position * (float(img.get_width()) / 1920.0)
	return img.get_region(Rect2i(Vector2i(c) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size())))


func _shot(nm: String) -> void:
	(await _grab()).save_png(_dir.path_join(nm + ".png"))
	print("BE %s oyuncu=%s" % [nm, str(_player.global_position)])


func _orange(img: Image) -> int:
	var n: int = 0
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.r > 0.7 and c.g > 0.35 and c.g < 0.65 and c.b < 0.3:
				n += 1
	return n


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", 17)
	gm.set("selected_character", int(chars.DEFS[17]["skill"]))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var main: Node2D = current_scene as Node2D
	main.set("_run_end_recorded", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(2.0)
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	main.get_node("EnemySpawner").set("_spawn_timer", 1.0e9)
	(main.get_node("HUD") as CanvasLayer).visible = false
	_player = main.get_node("Player")
	await _wait(0.5)
	print("BE bram_hiz speed=%s max=%s anim=%s kok=%s" % [_player.get("speed"), _player.get("max_speed"), (_player.get("anim") as Node2D).global_scale, _player.global_scale])
	for k: String in ["slime1", "goblin1", "iskelet1", "ork1", "agac1", "rat1", "golem1"]:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % k) as PackedScene).instantiate()
		main.add_child(e)
		e.global_position = _player.global_position + Vector2(200, 0)
		await process_frame
		await process_frame
		for c: Node in e.get_children():
			if c is Sprite2D and (c as Sprite2D).texture != null and (c as Sprite2D).hframes > 1:
				var sp := c as Sprite2D
				print("BE yaratik %s olcek=%s h=%d v=%d ofs=%s pos=%s hiz=%s doku=%s" % [k, sp.global_scale, sp.hframes, sp.vframes, sp.offset, sp.position * e.global_scale, e.get("speed"), sp.texture.resource_path])
		e.queue_free()
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var at: Vector2 = _player.global_position + Vector2(-60.0, 260.0)
	_player.visible = false
	_player.set_physics_process(false)
	_player.set_process(false)
	for w in _player.get("owned_weapon_nodes"):
		w.visible = false
	for c in main.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	var cam := Camera2D.new()
	main.add_child(cam)
	cam.global_position = at
	cam.make_current()
	await _wait(0.4)
	cam.zoom = Vector2.ONE * (float(root.get_texture().get_width()) / root.get_visible_rect().size.x) / (float(root.get_texture().get_width()) / 1920.0) * (root.get_visible_rect().size.x / 1920.0)
	await _wait(0.8)
	for e in get_nodes_in_group("enemies"):
		(e as Node2D).visible = false
	await RenderingServer.frame_post_draw
	var xf: Transform2D = cam.get_viewport().get_canvas_transform().affine_inverse()
	var vs: Vector2 = root.get_visible_rect().size
	var tl: Vector2 = xf * Vector2.ZERO
	var br: Vector2 = xf * vs
	var img: Image = root.get_texture().get_image()
	img.save_png(_dir.path_join("zemin.png"))
	print("BE zemin img=%s dunya=%s..%s" % [img.get_size(), tl, br])
	var rows: PackedStringArray = []
	var y: float = tl.y + 4.0
	while y < br.y:
		var row: String = ""
		var x: float = tl.x + 4.0
		while x < br.x:
			row += "1" if gm.call("is_position_blocked_by_walls", Vector2(x, y)) else "0"
			x += 8.0
		rows.append(row)
		y += 8.0
	var f := FileAccess.open(_dir.path_join("engel.txt"), FileAccess.WRITE)
	f.store_string("\n".join(rows))
	f.close()
	print("BITTI")
	quit()
