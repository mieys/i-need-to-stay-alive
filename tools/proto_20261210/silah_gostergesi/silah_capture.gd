extends SceneTree

## Silah göstergesi yerleşim prototipleri (oyuna bağlı DEĞİL): gerçek main.tscn + 3 silah + 3 efsanevi eşya + Kale kalkanı,
## üstüne silah_proto.gd B2 (kalkan boyu yuvalar) / B3 (ince raf). Kareler (1920x1080): simdi.png, B2.png, B2_stat.png, B2_iki.png, B3*.png.
## Kullanım: tools/proto_20261210/silah_gostergesi/silah_run.ps1

var Proto: GDScript = null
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


func _shot(name: String) -> void:
	var img: Image = await _grab()
	img.save_png(_dir.path_join(name))
	print("SHOT %s" % name)


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("HUDY_DIR")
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
	for k in ["uzunkilic", "yay", "fire_staff", "tabanca"]:
		if weapons.size() >= 3:
			break
		if not bool(gm.call("owns_weapon", k)):
			weapons.append((load("res://scripts/enchant_defs.gd") as GDScript).call("new_weapon_entry", k, 1, 0))
			p.call("buy_weapon_copy", k, 1)
	var lv: Array = [3, 1, 5]
	for i in weapons.size():
		(weapons[i] as Dictionary)["level"] = lv[i % 3]
	print("WEAPONS ", weapons.map(func(w): return w.get("key")))
	await _wait(1.0)
	await _shot("simdi.png")
	var layer := CanvasLayer.new()
	layer.layer = 120
	root.add_child(layer)
	Proto = load("res://tools/proto_20261210/silah_gostergesi/silah_proto.gd")
	var proto: Control = Proto.new()
	layer.add_child(proto)
	for n in ["DockFrame", "DockLegend"]:
		for c in root.find_children(n, "", true, false):
			var xf: Transform2D = (c as Control).get_global_transform_with_canvas()
			print("RECT ", n, " ", xf.origin, " size ", (c as Control).size, " scale ", xf.get_scale())
	var tog: Node = null
	for c in root.find_children("DockStatsToggle", "", true, false):
		tog = c
	for v in ["B2", "B3"]:
		proto.set("variant", v)
		await _wait(0.5)
		await _shot("%s.png" % v)
		if tog:
			tog.call("set_open", true)
			await _wait(0.6)
			await _shot("%s_stat.png" % v)
			tog.call("set_open", false)
		var last: Dictionary = weapons.pop_back()
		await _wait(0.4)
		await _shot("%s_iki.png" % v)
		weapons.append(last)
	quit(0)
