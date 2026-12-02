extends SceneTree

## Lyra set onizlemesi (karakter secimi, Q'ya tikla) gorsel kontrolu: gercek character_select.tscn, Set 1 + Set 2 (Q satirinin ustune gelinmis gibi)
## orta panelin yetenek listesi tek PNG'de alt alta.

func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(skills: Control) -> Image:
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var r: Rect2 = skills.get_global_rect()
	var sc: float = float(img.get_width()) / 1920.0 ## pencere tuval olcegi (1920x1080 taban)
	var crop: Image = img.get_region(Rect2i(int((r.position.x - 16.0) * sc), int((r.position.y - 12.0) * sc), int(760.0 * sc), int((r.size.y + 24.0) * sc)))
	crop.resize(760, int(r.size.y + 24.0), Image.INTERPOLATE_LANCZOS)
	return crop


func _run() -> void:
	await process_frame
	var dir: String = OS.get_environment("SS_OUT")
	DirAccess.make_dir_recursive_absolute(dir)
	AudioServer.set_bus_mute(0, true)
	load("res://scripts/meta_progress.gd").set_unlock_all(true)
	change_scene_to_file("res://scenes/character_select.tscn")
	await _wait(2.5)
	var desk: Node = current_scene.get("_desk")
	var skills: VBoxContainer = desk.get("_skills")
	desk.call("show_character", 4, false)
	var a: Image = await _shot(skills)
	skills.get_child(0).mouse_entered.emit() ## Q satirinin ustune gelme gorunumu
	desk.call("_toggle_set_view")
	await _wait(0.3)
	skills.get_child(0).mouse_entered.emit()
	var b: Image = await _shot(skills)
	var both := Image.create(a.get_width(), a.get_height() + b.get_height() + 8, false, Image.FORMAT_RGB8)
	both.fill(Color(0, 0, 0))
	both.blit_rect(a, Rect2i(0, 0, a.get_width(), a.get_height()), Vector2i(0, 0))
	both.blit_rect(b, Rect2i(0, 0, b.get_width(), b.get_height()), Vector2i(0, a.get_height() + 8))
	both.save_png(dir.path_join("lyra_set.png"))
	print("SS SHOT %s" % str(both.get_size()))
	load("res://scripts/meta_progress.gd").set_unlock_all(false)
	quit(0)
