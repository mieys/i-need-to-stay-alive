extends SceneTree

## Madde 875 oyun içi doğrulama (oyuna bağlı DEĞİL): gerçek main.tscn, efsanevi panelin ÜSTÜNDEKİ büyük kalkan yuvası + TAB kulağı,
## 6 efsanevi yuva. Kareler: mana_bos.png, kale_kapali.png, kale_acik_*.png, savas_acik.png, tam_ekran.png (yarım boy).
## Kullanım: tools/proto_20261202/kalkan_yuvasi/oyun_run.ps1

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


func _shot(name: String, region: Rect2i) -> void:
	var img: Image = await _grab()
	img.get_region(region).save_png(_dir.path_join(name))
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
	p.set("item_shield_max", 150.0)
	p.set("item_shield_hp", 150.0)
	var items: Script = load("res://scripts/items.gd")
	var legend_keys: Array = []
	for k in (items.get("DEFS") as Dictionary).keys():
		if int(items.call("kademe", str(k))) == 3:
			legend_keys.append(str(k))
	print("LIMIT ", items.get("LEGENDARY_SLOT_LIMIT"), " legend_count=", legend_keys.size())
	var hud_r := Rect2i(1060, 760, 400, 320)
	## 1) Mana (boş yuva) + 3 efsanevi
	var owned: Array = gm.get("owned_items")
	owned.clear()
	for i in 3:
		owned.append({"key": legend_keys[i]})
	gm.set("shield_enchant", "")
	await _wait(0.7)
	await _shot("mana_bos.png", hud_r)
	var full: Image = await _grab()
	full.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	full.save_png(_dir.path_join("tam_ekran.png"))
	print("SHOT tam_ekran.png")
	## İpucu alanı yuvanın üstünde mi?
	var legend: Node = null
	for n in main.find_children("DockLegend", "", true, false):
		legend = n
	if legend:
		var area: Control = legend.get_node("ShieldSlot") as Control
		print("CROWN ", legend.call("_crown_px"), " AREA ", area.get_global_rect(), " EAR ", legend.call("_ear_px"))
	## 2) Kale kapalı / açık, 6 efsanevi
	for i in range(3, 6):
		owned.append({"key": legend_keys[i]})
	gm.set("shield_enchant", "shield_kale")
	await _wait(0.7)
	await _shot("kale_kapali.png", hud_r)
	p.call("toggle_mana_shield")
	print("KALE on=", p.get("mana_shield_on"))
	await _wait(1.0)
	for i in 3:
		await _shot("kale_acik_%d.png" % i, hud_r)
		await _wait(0.3)
	## 3) Savaş açık
	gm.set("shield_enchant", "shield_savas")
	await _wait(1.3)
	await _shot("savas_acik.png", hud_r)
	quit(0)
