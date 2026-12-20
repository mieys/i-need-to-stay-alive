extends SceneTree

## KUM FIRTINASI GÖRÜŞ SİSİ doğrulama (2026-12-16): fırtına öncesi / tam fırtına karesi + sis durumu.
## Kullanım: tools/proto_20261115/kum_firtinasi/run.ps1 -Script gorus_capture.gd

var _dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("KUM_DIR")
	AudioServer.set_bus_mute(0, true)
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	gm.set("selected_map", "col_ada")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).call("get_def", 2).get("skill", 1))
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await _wait(4.0)
	var hi: Node = get_first_node_in_group(&"house_interior")
	if hi == null:
		for n: Node in current_scene.find_children("*", "", true, false):
			if n.has_method("_do_exit_house"):
				hi = n
				break
	var pl: Node = get_first_node_in_group(&"player")
	if hi != null and bool(pl.get("is_indoors")):
		hi.call("_do_exit_house")
	await _wait(2.0)
	print("SONUC disarida=", not bool(pl.get("is_indoors")))
	var atm: Node = get_first_node_in_group(&"atmosphere")
	var fog: Node = get_first_node_in_group(&"vision_fog")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join("gorus_once.png"))
	print("SONUC once storm_mode=", fog.call("is_storm_mode"), " aktif=", fog.call("is_active"))
	atm.call("debug_set_weather", 3)
	await _wait(11.0)
	print("SONUC firtina sand=", atm.call("get_sandstorm"), " aktif=", fog.call("is_active"), " r=", fog.get("_vision_radius"),
			" yaratik=", get_nodes_in_group("enemies").size())
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join("gorus_firtina.png"))
	print("SHOT gorus")
	quit(0)
