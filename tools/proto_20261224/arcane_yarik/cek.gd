extends SceneTree


var _dir: String = OS.get_environment("BE_DIR")
var _p: Node2D = null
var _foes: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _snap(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(nm + ".png"))


func _spawn(count: int, r0: float, r1: float, hp: float) -> void:
	var kinds := ["goblin1", "goblin1", "gnoll1", "iskelet1", "slime1"]
	for i in count:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % kinds[i % 5]) as PackedScene).instantiate()
		current_scene.add_child(e)
		var a: float = randf() * 1.6 - 0.8 if i % 4 != 0 else randf() * TAU
		e.global_position = _p.global_position + Vector2.from_angle(a) * randf_range(r0, r1) * Vector2(1.0, 0.75)
		e.set("max_health", hp)
		e.set("health", hp)
		e.set("damage", 0.0)
		_foes.append(e)


func _run() -> void:
	await process_frame
	seed(11)
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(2).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(1.5)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
		atmo.call("debug_set_time_scale", 0.0)
	for n: Node in main.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and (sc.resource_path.ends_with("world_event_manager.gd") or sc.resource_path.ends_with("traveling_merchant.gd") or sc.resource_path.ends_with("enemy_spawner.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	_p = main.get_node("Player")
	_p.global_position += Vector2(30, 60)
	await _wait(2.0)
	(main.get_node("HUD") as CanvasLayer).visible = false
	var home: Vector2 = _p.global_position
	var cache: Dictionary = (load("res://scripts/fx_enchant_sprite.gd") as GDScript).get("_frames_cache")
	for v: String in (["simdi", "A", "B", "C"] if OS.get_environment("YALNIZ") != "yay" else []):
		if v != "simdi":
			cache["void_rift_open"] = _frames(v + "_open", 16, 20.0)
			cache["void_rift_pop_45"] = _frames(v + "_pop", 10, 25.0)
		await _film(gm, home, "arcane", v, {"echo_pity": 0}, 150)
	await _film(gm, home, "yay", "yay_temel", {}, 110)
	await _film(gm, home, "yay", "yay_tam", {"fan_extra": 6, "fan_dmg": 0.7, "fan_echo": 0.35, "storm_arrows": 12, "pierce": 1}, 140)
	print("BITTI")
	quit()


func _frames(nm: String, count: int, fps: float) -> SpriteFrames:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://tools/proto_20261224/arcane_yarik/sayfa/%s.png" % nm))
	var tex := ImageTexture.create_from_image(img)
	var sf := SpriteFrames.new()
	sf.add_animation(&"play")
	sf.set_animation_loop(&"play", false)
	sf.set_animation_speed(&"play", fps)
	var w: float = float(img.get_width()) / float(count)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(w * i, 0.0, w, img.get_height())
		sf.add_frame(&"play", at)
	return sf


func _film(gm: Node, home: Vector2, key: String, nm: String, stats: Dictionary, count: int) -> void:
	seed(11)
	for e in _foes:
		if is_instance_valid(e):
			e.queue_free()
	_foes.clear()
	for w in (_p.get("owned_weapon_nodes") as Array).duplicate():
		if is_instance_valid(w):
			w.queue_free()
	(_p.get("owned_weapon_nodes") as Array).clear()
	_p.global_position = home
	await process_frame
	gm.set("owned_weapons", [(load("res://scripts/enchant_defs.gd") as GDScript).new_weapon_entry(key, 1, 0)])
	_p.call("buy_weapon_copy", key, 1)
	var beh: Node = (_p.get("owned_weapon_nodes") as Array)[0].get("enchant_behavior")
	(beh.get("stats") as Dictionary).merge(stats, true)
	if key == "yay":
		_spawn(30, 150.0, 235.0, 1.0)
	else:
		_spawn(34, 70.0, 210.0, 1.0)
	for i in _foes.size():
		if i % 3 != 0 or key == "arcane":
			_foes[i].set("max_health", 9000.0)
			_foes[i].set("health", 9000.0)
	var shots: Array = []
	var lead: int = 6 if key == "yay" else 30
	for f in lead + count:
		paused = false
		await process_frame
		if f >= lead and f % 3 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var c: Vector2 = _p.get_viewport().get_canvas_transform() * _p.global_position * float(img.get_width()) / 1920.0
			var sz := Vector2i(900, 560)
			shots.append(img.get_region(Rect2i(Vector2i(c) - Vector2i(330, 280), sz).intersection(Rect2i(Vector2i.ZERO, img.get_size()))))
	for i in shots.size():
		(shots[i] as Image).save_png(_dir.path_join("%s_%03d.png" % [nm, i]))
	print("KY %s kare=%d" % [nm, shots.size()])
