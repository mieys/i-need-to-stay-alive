extends SceneTree

## Madde 852 oyun içi doğrulama (oyuna bağlı DEĞİL): gerçek main.tscn, efsanevi paneldeki kalkan yuvası + TAB kulağı + karakter üstü uyarı.
## Kareler: mana.png (Mana, TAB'a basılmış -> "MANA KALKANIN YOK"), kale_kapali.png, kale_acik_*.png (K4 enerjisi), savas_acik.png.
## Kullanım: tools/proto_20261130/mana_kalkan_gosterge/oyun_run.ps1

var _dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(name: String, region: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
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
	var hud_r := Rect2i(1100, 880, 320, 200)
	var char_r := Rect2i(760, 380, 400, 260)
	## 1) Mana: boş yuva + koyu TAB; basınca karakter üstü uyarı
	gm.set("shield_enchant", "")
	await _wait(0.6)
	p.call("toggle_mana_shield")
	await _wait(0.15)
	print("MANA on=", p.get("mana_shield_on"))
	await _shot("mana_hud.png", hud_r)
	await _shot("mana_karakter.png", char_r)
	await _wait(1.2)
	## 2) Kale kapalı / açık
	gm.set("shield_enchant", "shield_kale")
	await _wait(0.6)
	await _shot("kale_kapali.png", hud_r)
	p.call("toggle_mana_shield")
	print("KALE on=", p.get("mana_shield_on"))
	await _wait(0.2)
	await _shot("kale_acilis.png", hud_r)
	await _wait(1.0)
	for i in 4:
		await _shot("kale_acik_%d.png" % i, hud_r)
		await _wait(0.22)
	## 3) Savaş açık
	gm.set("shield_enchant", "shield_savas")
	await _wait(1.3)
	await _shot("savas_acik.png", hud_r)
	quit(0)
