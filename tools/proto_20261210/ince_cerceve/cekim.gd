extends SceneTree

const OUT := "res://tools/proto_20261210/ince_cerceve/out/"


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var sfx: String = OS.get_environment("IC_SFX")
	img.save_png(ProjectSettings.globalize_path(OUT + name.replace(".png", sfx + ".png")))
	print("IC shot ", name)


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	TranslationServer.set_locale("tr")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _wait(3.0)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(1.0)
	await _shot("menu.png")
	change_scene_to_file("res://scenes/character_select.tscn")
	await _wait(3.0)
	await _shot("secim.png")
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(2).get("skill", 1))
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await _wait(3.0)
	var house: Node = current_scene.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(4.0)
	await _shot("oyun.png")
	quit()
