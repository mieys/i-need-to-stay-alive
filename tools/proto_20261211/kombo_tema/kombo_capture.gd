extends SceneTree

## Kombo butonu / bağ çizgisi / panel prototipleri (2026-12-11, oyuna bağlı DEĞİL): gerçek main.tscn, DockLegend yerine kombo_proto.gd.
## Kareler: dugme_<V>.png (V = SU_AN, A, B, C; kapalı + açık), panel_<P>.png (P = SU_AN, P1, P2). Kullanım: kombo_run.ps1

var _dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _crop(name: String, r: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.get_region(r).save_png(_dir.path_join(name))
	print("SHOT %s" % name)


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("HUDY_DIR")
	if _dir == "":
		_dir = ProjectSettings.globalize_path("res://tools/proto_20261211/kombo_tema/out")
	DirAccess.make_dir_recursive_absolute(_dir)
	AudioServer.set_bus_mute(0, true)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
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
	var items: Script = load("res://scripts/items.gd")
	var legend_keys: Array = []
	for k in (items.get("DEFS") as Dictionary).keys():
		if int(items.call("kademe", str(k))) == 3:
			legend_keys.append(str(k))
	var owned: Array = gm.get("owned_items")
	owned.clear()
	for i in 3:
		owned.append({"key": legend_keys[i]})
	gm.set("shield_enchant", "shield_kale")
	var weapons: Array = gm.get("owned_weapons")
	weapons.clear()
	var ed: GDScript = load("res://scripts/enchant_defs.gd")
	var lv: Array = [3, 1, 5]
	var keys: Array = ["buz_asasi", "fire_staff", "yay"]
	for i in 3:
		var e: Dictionary = ed.call("new_weapon_entry", keys[i], 1, 0)
		e["level"] = lv[i]
		weapons.append(e)
	var bl: GDScript = load("res://scripts/balance_log.gd")
	bl.call("on_hit", "w:buz_asasi", 6420.0, false)
	bl.call("on_hit", "w:fire_staff", 9150.0, false)
	bl.call("on_hit", "w:yay", 4380.0, false)
	bl.call("on_util", "c:2", "hasar", 1240.0)
	bl.call("on_util", "cw:fire_staff", "dmg", 1240.0)
	bl.call("on_util", "c:45", "dot_hasar", 610.0)
	var legend: Control = null
	for c in root.find_children("DockLegend", "", true, false):
		legend = c
	var hud: Node = legend.get_parent()
	var pn := Control.new()
	pn.name = "DockLegendProto"
	pn.set_script(load("res://tools/proto_20261211/kombo_tema/kombo_proto.gd"))
	hud.add_child(pn)
	hud.move_child(pn, legend.get_index())
	hud.set("dock_legend", pn)
	legend.queue_free()
	await _wait(0.3)
	hud.call("_layout_player_dock")
	if hud.has_method("_apply_tray_slots"):
		hud.call("_apply_tray_slots")
	pn.set("tray_frame", true)
	await _wait(1.0)
	for v: String in ["SU_AN", "A", "B", "C"]:
		pn.set("variant", v)
		pn.call("set_combo_open", false)
		pn.call("_place_weapon_areas")
		pn.queue_redraw()
		await _wait(0.5)
		await _crop("dugme_%s.png" % v, Rect2i(1080, 880, 300, 190))
		pn.set("panel_variant", "SU_AN" if v == "SU_AN" else "P1")
		pn.call("set_combo_open", true)
		pn.queue_redraw()
		await _wait(0.6)
		await _crop("dugme_%s_acik.png" % v, Rect2i(1080, 880, 300, 190))
	pn.set("variant", "C")
	for pv: String in ["SU_AN", "P1", "P2"]:
		pn.set("panel_variant", pv)
		pn.call("set_combo_open", false)
		pn.call("set_combo_open", true)
		await _wait(0.8)
		var cp: Control = pn.get("_combo_panel")
		print("RECT panel %s %s %s" % [pv, cp.position, cp.size])
		await _crop("panel_%s.png" % pv, Rect2i(1060, 300, 860, 780))
	quit(0)
