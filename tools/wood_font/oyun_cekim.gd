extends SceneTree

const OUT := "res://tools/wood_font/out/"

var _gm: Node = null
var _main: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(t: float) -> void:
	await create_timer(t, true).timeout


func _save(file: String) -> void:
	await process_frame
	var img := root.get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path(OUT + file))
	print("WF kaydedildi ", file)


func _new_children(before: Array) -> Array:
	var out: Array = []
	for c in _main.get_children():
		if not before.has(c) and is_instance_valid(c) and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _close(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	_main.set("_active_level_up_screen", null)
	_main.set("_active_enchant_screen", null)
	if _main.has_method("_exit_local_limbo"):
		_main.call("_exit_local_limbo")
	paused = false
	await _wait(0.3)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await process_frame
	load("res://scripts/localization.gd").call("apply", "tr")
	_gm = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_char_id", 2)
	_gm.set("selected_character", load("res://scripts/characters.gd").get_def(2).get("skill", 1))
	_gm.set("selected_start_weapon", "uzunkilic")
	_gm.set("debug_immortal", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	_main = current_scene
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	await _wait(2.5)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(1.5)
	var sp: Node = _main.get_node_or_null("EnemySpawner")
	if sp:
		sp.set("_spawn_timer", 1.0e9)
	await _save("o_hud.png")
	var b: Array = _main.get_children()
	_main.call("_show_level_up_screen", 2)
	await _wait(1.4)
	await _save("o_level.png")
	await _close(_new_children(b))
	_gm.set("gold", 5000)
	b = _main.get_children()
	if bool(_main.call("_try_open_level_market")):
		await _wait(1.4)
		await _save("o_pazar.png")
	await _close(_new_children(b))
	b = _main.get_children()
	_main.call("debug_open_chest", false)
	await _wait(4.0)
	await _save("o_sandik.png")
	await _close(_new_children(b))
	_main.call("_toggle_pause")
	await _wait(1.0)
	await _save("o_duraklat.png")
	_main.call("_toggle_pause")
	await _wait(0.4)
	paused = false
	var hud: Node = _main.get("hud")
	if is_instance_valid(hud) and hud.has_method("_on_envanter_toggle"):
		hud.call("_on_envanter_toggle")
		await _wait(1.0)
		await _save("o_envanter.png")
		hud.call("_on_envanter_toggle")
		await _wait(0.5)
	_main.call("_toggle_pause")
	await _wait(1.0)
	var pm: Node = _main.get("pause_menu_instance")
	if is_instance_valid(pm) and pm.get("_settings_btn") != null:
		(pm.get("_settings_btn") as Button).pressed.emit()
		await _wait(1.2)
		await _save("o_ayarlar.png")
	quit(0)
