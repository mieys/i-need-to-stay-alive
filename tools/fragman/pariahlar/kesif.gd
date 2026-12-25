extends SceneTree

const Izgara := preload("res://tools/proto_20261114/karakter_klip/grid_overlay.gd")

var _out: String = OS.get_environment("PS_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		paused = false
		await process_frame


func _run() -> void:
	for m in OS.get_environment("PS_MAPS").split(",", false):
		await _map(m)
	print("BITTI")
	quit()


func _map(m: String) -> void:
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", m)
	gm.set("selected_char_id", 1)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(5)
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _frames(80)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _frames(60)
	var p: Node2D = main.get_node("Player")
	print("EV_ONU ", m, " ", p.global_position)
	p.set_process(false)
	p.set_physics_process(false)
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
		atmo.call("debug_set_time_scale", 0.0)
	var cells: Rect2i = load("res://scripts/map_profiles.gd").get_profile(m)["oyun_alani"]
	var rect := Rect2(Vector2(cells.position) * 16.0, Vector2(cells.size) * 16.0).grow(64.0)
	var z: float = minf(1920.0 / rect.size.x, 1080.0 / rect.size.y)
	for n in root.find_children("*", "CanvasLayer", true, false):
		print("CL ", m, " ", (n as CanvasLayer).layer, " ", n.name)
		if (n as CanvasLayer).layer >= 5 or n.name == "HUD":
			(n as CanvasLayer).offset = Vector2(100000, 100000)
	p.global_position = rect.get_center()
	var cam: Camera2D = p.get_node("Camera2D")
	cam.limit_left = -10000000
	cam.limit_top = -10000000
	cam.limit_right = 10000000
	cam.limit_bottom = 10000000
	cam.position_smoothing_enabled = false
	cam.zoom = Vector2(z, z)
	cam.offset = Vector2.ZERO
	var g := Node2D.new()
	g.set_script(Izgara)
	g.set("rect", rect)
	g.set("zoom", z)
	g.set("step", 128.0 if z > 0.7 else 256.0)
	g.z_index = 4000
	main.add_child(g)
	await _frames(40)
	cam.zoom = Vector2(z, z)
	await _frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("kesif_%s.png" % m))
	print("SHOT ", m, " zoom=", z)
