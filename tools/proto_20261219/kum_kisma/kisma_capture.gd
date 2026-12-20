extends "res://tools/proto_20261115/kum_firtinasi/gorus_capture.gd"

const ESKI := {"grade_amt": 0.85, "veil_amt": 0.14, "streak_amt": 0.6, "streak_density": 0.26, "streak_speed": 1.0,
		"snake_amt": 0.8, "snake_spacing": 13.0, "snake_speed": 150.0}


func _kare(ad: String, atm: Node, eski: bool) -> void:
	var mat: ShaderMaterial = (atm.get("_sand_layer").get_node("Kum") as ColorRect).material
	for k: String in ESKI:
		mat.set_shader_parameter(k, ESKI[k] if eski else null)
	await _wait(1.0)
	for i in 24:
		await RenderingServer.frame_post_draw
		var im: Image = root.get_texture().get_image()
		if i == 0:
			im.save_png(_dir.path_join("%s.png" % ad))
		im.resize(960, 540, Image.INTERPOLATE_NEAREST)
		im.save_png(_dir.path_join("%s_%02d.png" % [ad, i]))
		await _wait(0.04)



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
	var pl: Node = get_first_node_in_group(&"player")
	for n: Node in current_scene.find_children("*", "", true, false):
		if n.has_method("_do_exit_house") and bool(pl.get("is_indoors")):
			n.call("_do_exit_house")
			break
	await _wait(2.0)
	var atm: Node = get_first_node_in_group(&"atmosphere")
	atm.call("debug_set_weather", 3)
	await _wait(11.0)
	print("SONUC sand=", atm.call("get_sandstorm"), " disarida=", not bool(pl.get("is_indoors")))
	await _kare("yeni", atm, false)
	await _kare("eski", atm, true)
	print("SHOT tamam")
	quit(0)
