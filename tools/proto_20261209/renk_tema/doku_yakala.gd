extends SceneTree

var _dir: String = ""
var _box: GDScript = null
var _vars: Array = ["eski", "tam", "koyu", "yari"]


func _initialize() -> void:
	_box = load("res://scripts/pixel_box.gd")
	var src: String = _box.source_code
	var patched: String = src.replace("static var grain_tex: Texture2D = GRAIN_TEX", "static var grain_tex: Texture2D = GRAIN_TEX
static var inset_tex: Texture2D = null")
	patched = patched.replace("		rid = GRAIN_TEX_LIGHT.get_rid()", "		rid = GRAIN_TEX_LIGHT.get_rid()
	elif _is_inset_fill(bg_color) and inset_tex != null:
		rid = inset_tex.get_rid()")
	print("PATCH ", patched != src)
	_box.source_code = patched
	print("RELOAD ", _box.reload(true), " ", _box.get("inset_tex") == null)
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.save_png(_dir.path_join(name + ".png"))
	print("SHOT ", name)


func _tex(v: String) -> Texture2D:
	var p: String = ProjectSettings.globalize_path("res://tools/proto_20261209/renk_tema/doku/tahta_%s_3x.png" % v)
	return ImageTexture.create_from_image(Image.load_from_file(p))


func _set_tex(v: String) -> void:
	var tex: Texture2D = _box.get_script_constant_map()["GRAIN_TEX"]
	var ins: Texture2D = null
	if v != "eski":
		tex = _tex(v)
		ins = _tex("koyu2" if v == "koyu" else "koyu")
	_box.set("grain_tex", tex)
	_box.set("inset_tex", ins)
	for n in root.find_children("*", "Control", true, false):
		(n as Control).queue_redraw()


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("CAP_OUT")
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	for v: String in _vars:
		_set_tex(v)
		change_scene_to_file("res://scenes/character_select.tscn")
		await _wait(2.5)
		await _grab("secim_" + v)
	_set_tex("eski")
	gm.call("reset")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).call("get_def", 2).get("skill", 1))
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await _wait(2.5)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(1.0)
	var main: Node = current_scene
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	for n in main.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.ends_with("house_intro.gd"):
			n.set_process(false)
	await _wait(2.0)
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	var p: Node = get_first_node_in_group("player")
	p.set("health", 100000.0)
	gm.set("gold", 900)
	main.call("_show_level_up_screen", 3)
	await _wait(1.5)
	for v: String in _vars:
		_set_tex(v)
		await _wait(0.4)
		await _grab("seviye_" + v)
	var lu: Node = main.get("_active_level_up_screen")
	if lu and is_instance_valid(lu):
		lu.queue_free()
	main.set("_active_level_up_screen", null)
	await _wait(0.5)
	if bool(main.call("_try_open_level_market")):
		await _wait(1.5)
		for v: String in _vars:
			_set_tex(v)
			await _wait(0.4)
			await _grab("pazar_" + v)
	quit(0)
