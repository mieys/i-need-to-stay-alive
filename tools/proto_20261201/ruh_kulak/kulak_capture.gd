extends SceneTree

## Ruh Kıymığı kulağı oyun içi doğrulama (oyuna bağlı DEĞİL): gerçek main.tscn, gerçek bankalama yolu (Main._note_run_progress).
## Kareler: tam.png (kapalı, tüm ekran 960x540), kapali.png, kademe_acilis.png (kademe kazancı, kendiliğinden açılırken), acik.png, kapandi.png.
## Kullanım: tools/proto_20261201/ruh_kulak/kulak_run.ps1 (APPDATA yalıtılmış kopya: gerçek meta.cfg'ye yazmaz)

var _dir: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(name: String, region: Rect2i, half: bool = false) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	var out: Image = img.get_region(region)
	if half:
		out.resize(region.size.x / 2, region.size.y / 2, Image.INTERPOLATE_BILINEAR)
	out.save_png(_dir.path_join(name))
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
	var tab: Node = main.find_child("SoulTab", true, false)
	print("KULAK var=", tab != null, " skip='", main.call("_record_skip_reason"), "'")
	var right := Rect2i(0, 300, 560, 420) ## kulak sol kenarda (2026-12-01)
	await _shot("tam.png", Rect2i(0, 0, 1920, 1080), true)
	await _shot("kapali.png", right)
	## Gerçek yol: 2,5 dk + kademe 3 -> Main._note_run_progress -> _bank_meta -> run_shards_gained
	gm.set("game_time", float(gm.get("run_clock_origin")) + 150.0)
	gm.set("run_max_tier", 3)
	main.call("_note_run_progress")
	print("KULAK kazanc=", gm.get("run_shards_earned"), " acik=", tab.call("is_open") if tab else null)
	await _wait(0.12)
	await _shot("kademe_acilis.png", right)
	await _wait(1.0)
	await _shot("acik.png", right)
	await _wait(4.2)
	await _shot("kapandi.png", right)
	quit(0)
