extends SceneTree

const OUT := "res://tools/proto_20261224/credits/out/"


func _initialize() -> void:
	_run.call_deferred()


func _shot(n: String) -> void:
	await create_timer(0.7, true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + n + ".png"))
	print("AK ", n)


func _run() -> void:
	await process_frame
	var loc: GDScript = load("res://scripts/localization.gd")
	for code: String in ["tr", "de", "ru"]:
		loc.call("apply", code)
		change_scene_to_file("res://scenes/main_menu.tscn")
		await create_timer(1.2, true).timeout
		if code == "tr":
			await _shot("menu")
		current_scene.call("_on_credits_pressed")
		await _shot("ekran_" + code)
		if code == "tr":
			var sc: ScrollContainer = (current_scene.get("_credits_screen") as Control).get("_scroll")
			sc.scroll_vertical = 100000
			await _shot("ekran_son")
			sc.scroll_vertical = 2560
			await _shot("ekran_orta")
	loc.call("apply", "tr")
	(load("res://scripts/mobile_ui.gd") as GDScript).set(&"enabled", true)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	DisplayServer.window_set_size(Vector2i(1920, 864))
	await create_timer(0.4, true).timeout
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(1.2, true).timeout
	await _shot("telefon_menu")
	current_scene.call("_on_credits_pressed")
	await _shot("telefon_ekran")
	quit()
