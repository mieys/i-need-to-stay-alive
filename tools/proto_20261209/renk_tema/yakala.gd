extends SceneTree

var _dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	return img


func _ui_layers() -> Array:
	var out: Array = []
	for n in root.find_children("*", "CanvasLayer", true, false):
		var cl: CanvasLayer = n as CanvasLayer
		if cl.visible and str(cl.name) in ["HUD", "LevelUpScreen", "LevelMarketScreen", "PartyPanelLayer", "ChatLayer", "HouseHpLayer", "MerchantArrowLayer", "WorldEventBannerLayer", "BossBarLayer", "GamepadFocusRing", "HouseInteriorPromptLayer"]:
			out.append(cl)
	return out


func _icon_shot(name: String, bases: Array) -> void:
	var hidden: Array = []
	for b in bases:
		for n in (b as Node).find_children("*", "", true, false):
			var ok: bool = false
			if n is TextureRect:
				var r: Rect2 = (n as Control).get_global_rect()
				ok = (n as CanvasItem).visible and r.size.x < 320.0 and r.size.y < 320.0
			elif n is Sprite2D or n is AnimatedSprite2D or n is SubViewportContainer:
				ok = (n as CanvasItem).visible
			if ok:
				var tex: Texture2D = null
				if n is TextureRect:
					tex = (n as TextureRect).texture
				elif n is Sprite2D:
					tex = (n as Sprite2D).texture
				var path: String = tex.resource_path if tex else "-"
				if tex is AtlasTexture and (tex as AtlasTexture).atlas:
					path = "atlas:" + (tex as AtlasTexture).atlas.resource_path
				if "panel_doku" in path or "hud_avatar_tray" in path or "hud_level_tray" in path:
					continue
				hidden.append([n, (n as CanvasItem).self_modulate])
				(n as CanvasItem).self_modulate = Color(1, 1, 1, 0)
	await process_frame
	await process_frame
	var img: Image = await _grab()
	img.save_png(_dir.path_join(name + "_ikonsuz.png"))
	for e in hidden:
		if is_instance_valid(e[0]):
			(e[0] as CanvasItem).self_modulate = e[1]
	await process_frame
	print("ICONS ", name, " ", hidden.size())


func _pair(name: String) -> void:
	var full: Image = await _grab()
	full.save_png(_dir.path_join(name + ".png"))
	var layers: Array = _ui_layers()
	await _icon_shot(name, layers)
	for cl in layers:
		print("  LAYER ", (cl as CanvasLayer).name, " ", (cl as CanvasLayer).layer)
		(cl as CanvasLayer).visible = false
	await process_frame
	var world: Image = await _grab()
	world.save_png(_dir.path_join(name + "_dunya.png"))
	for cl in layers:
		(cl as CanvasLayer).visible = true
	await process_frame
	print("SHOT ", name)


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

	if OS.get_environment("CAP_TAM") != "":
		change_scene_to_file("res://scenes/main_menu.tscn")
		await _wait(3.0)
		var mm: Image = await _grab()
		mm.save_png(_dir.path_join("ana_menu.png"))
		await _icon_shot("ana_menu", [current_scene])
		print("SHOT ana_menu")

	change_scene_to_file("res://scenes/character_select.tscn")
	await _wait(3.0)
	var cs: Image = await _grab()
	cs.save_png(_dir.path_join("secim.png"))
	await _icon_shot("secim", [current_scene])
	print("SHOT secim")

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
	await _wait(0.5)
	main.call("_show_level_up_screen", 3)
	await _wait(1.5)
	await _pair("seviye")
	var lu: Node = main.get("_active_level_up_screen")
	if lu and is_instance_valid(lu):
		lu.queue_free()
	main.set("_active_level_up_screen", null)
	await _wait(0.5)
	var ok: bool = bool(main.call("_try_open_level_market"))
	print("MARKET ", ok)
	if ok:
		await _wait(1.5)
		await _pair("pazar")
	if OS.get_environment("CAP_TAM") == "":
		quit(0)
		return
	var ms: Node = main.get("_active_market_screen")
	if ms and is_instance_valid(ms):
		main.call("_on_level_market_closed", ms)
	paused = false
	await _wait(0.8)
	main.call("debug_open_chest", false)
	await _wait(4.5)
	await _pair("sandik")
	for n in main.get_children():
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("chest_menu.gd"):
			n.queue_free()
	paused = false
	await _wait(0.8)
	var hud: Node = main.get("hud")
	if hud and hud.has_method("_on_envanter_toggle"):
		hud.call("_on_envanter_toggle")
		await _wait(1.0)
		await _pair("envanter")
		hud.call("_on_envanter_toggle")
		await _wait(0.5)
	main.call("_toggle_pause")
	await _wait(1.0)
	await _pair("duraklat")
	quit(0)
