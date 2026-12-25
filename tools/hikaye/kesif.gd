extends SceneTree
## Hikaye sahnesi keşfi: gerçek Main'i 1. haritada açar, düğüm ağacını döker ve verilen kadrajlardan temiz (arayüzsüz) görüntü alır.
## CAP_OUT klasör, CAP_KARELER="ad:x,y,zoom,saat[,ic];..."

func _initialize() -> void:
	_run.call_deferred()

func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame

func _run() -> void:
	var out: String = OS.get_environment("CAP_OUT")
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", "dort_kose")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	gm.set("selected_start_weapon", "sword")
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	Engine.max_fps = 0
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(3.0)
	for c: Node in main.get_children():
		print("TREE ", c.name, " | ", c.get_class(), " | ", c.get_groups(), " z=", c.get("z_index"), " layer=", c.get("layer"), " vis=", c.get("visible"))
	for c: Node in main.get_node("Harita").get_children():
		print("HARITA ", c.name, " z=", c.get("z_index"))
		for d: Node in c.get_children():
			print("   ", d.name, " ", d.get_class(), " z=", d.get("z_index"), " rel=", d.get("z_as_relative"))
	var house: Node = main.get_node("HouseInterior")
	print("KAPI ", house.call("exterior_door_pos"), " rect ", house.get("exterior_house_rect"), " vis ", house.get("exterior_visual_rect"))
	var da: Node = house.call("_door_anim")
	if da != null:
		da.call("open_now", 60.0, true)
		print("KAPI_ANIM ", da.get("_top_left"), " ", (da.get("_sprite") as Sprite2D).texture.get_size(), " z ", da.get("z_index"))
	print("ISO ", house.call("interior_node").global_position)
	print("IC ", house.get("_lay_spawn"), " ", house.get("_lay_exit"))
	var bab: Node = house.call("get_babaanne")
	print("KOLTUK ", bab.get("seats"))
	print("KAPI_LOKAL ", bab.call("door_local"))
	for i in 8:
		print("SPOT ", i, " ", house.call("intro_spot", i))
	load("res://scripts/ui_hide.gd").get("GROUP_SCREEN")
	for n: Node in get_nodes_in_group(&"hideable_ui"):
		n.set("visible", false)
	var p: Node2D = main.get_node("Player")
	p.visible = false
	var cam := Camera2D.new()
	main.add_child(cam)
	cam.make_current()
	var atmo: Node = main.get_node("Atmosphere")
	for item: String in OS.get_environment("CAP_KARELER").split(";", false):
		var kv: PackedStringArray = item.split(":")
		var a: PackedStringArray = kv[1].split(",")
		var ic: bool = a.size() > 4
		p.set("is_indoors", ic)
		house.call("set_cinematic_view", ic)
		house.set("_spectate_view", false)
		cam.global_position = Vector2(float(a[0]), float(a[1])) + (Vector2(20000, 0) if ic else Vector2.ZERO)
		cam.zoom = Vector2.ONE * float(a[2])
		var t0: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 1300:
			paused = false
			atmo.set("cycle_time", float(a[3]))
			atmo.set("weather", 0)
			cam.make_current()
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		img.save_png(out.path_join(kv[0] + ".png"))
	quit(0)
