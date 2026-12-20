extends "res://tools/proto_20261115/kum_firtinasi/gorus_capture.gd"

const NOKTALAR := {"a": Vector2(1130, 1230), "b": Vector2(1200, 730)}


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("KUM_DIR")
	AudioServer.set_bus_mute(0, true)
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	gm.set("selected_map", "bataklik_ada")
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
	atm.call("debug_set_weather", 2)
	var mud := current_scene.find_child("Zemin Toprak", true, false) as TileMapLayer
	var m := ShaderMaterial.new()
	m.shader = load("res://tools/proto_20261219/islak_camur/zemin.gdshader")
	var eski := mud.material as ShaderMaterial
	for u: Dictionary in eski.shader.get_shader_uniform_list():
		var v: Variant = eski.get_shader_parameter(u["name"])
		if v != null:
			m.set_shader_parameter(u["name"], v)
	m.set_shader_parameter("islak_maske", ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://tools/proto_20261219/islak_camur/maske.png"))))
	mud.material = m
	await _wait(9.0)
	for ad: String in NOKTALAR:
		(pl as Node2D).global_position = NOKTALAR[ad]
		await _wait(1.5)
		for d: Array in [["kuru", 0, 0.0], ["A", 0, 1.0], ["B", 1, 1.0], ["C", 2, 1.0], ["C_yari", 2, 0.5]]:
			m.set_shader_parameter("islak_stil", d[1])
			m.set_shader_parameter("islak", d[2])
			await _wait(0.2)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(_dir.path_join("%s_%s.png" % [ad, d[0]]))
	print("SHOT tamam")
	quit(0)
