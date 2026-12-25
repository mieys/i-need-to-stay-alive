extends SceneTree
## Saldırı sahnesini oynatır, bitince evden çıkar ve açılış fırtınasının dinmesini kare kare yazar (kosu.ps1 -Betik res://tools/hikaye/acilis.gd). CAP_OUT klasör.

func _initialize() -> void:
	OS.set_environment("HIKAYE", "1")
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_environment("CAP_OUT")
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", "dort_kose")
	gm.set("selected_char_id", 1)
	gm.set("selected_start_weapon", "sword")
	gm.set("run_record_suppressed", true)
	root.get_node("UISound").set("story_every_run", true)
	load("res://scripts/story/story_dort_kose.gd").set("only", PackedStringArray(["dawn"]))
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	var house: Node = main.get_node("HouseInterior")
	var intro: Node = house.get_node("HouseIntro")
	var atmo: Node = main.get_node("Atmosphere")
	while not bool(gm.get("story_active")):
		paused = false
		await process_frame
	Engine.time_scale = 1.6
	var end: float = -1.0
	var t: float = 0.0
	var next: float = 24.0
	var outside: bool = false
	var last: int = Time.get_ticks_msec()
	while end < 0.0 or t - end < 100.0:
		paused = false
		await process_frame
		var now: int = Time.get_ticks_msec()
		t += float(now - last) / 1000.0 * Engine.time_scale
		last = now
		if end < 0.0 and int(intro.get("phase")) != 4:
			end = t
			next = t + 0.6
			print("HIKAYE bitti")
		if end >= 0.0 and not outside and t - end > 5.0:
			outside = true
			house.call("_do_exit_house")
			next = t + 0.5
		if t < next:
			continue
		next = t + (3.0 if end < 0.0 else (4.0 if t - end < 20.0 else 10.0))
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		var ad: String = "%s_%03d" % ["h" if end < 0.0 else "o", int(t if end < 0.0 else t - end)]
		img.save_jpg(out.path_join(ad + ".jpg"), 0.9)
		var ses: AudioStreamPlayer = atmo.get("_rain_player")
		print("KARE %s hava=%d yagmur=%.2f firtina=%.2f saat=%.0f evde=%s ses=%.1f" % [ad, atmo.get("weather"), atmo.get("rain_intensity"), atmo.get("storm_intensity"), atmo.get("cycle_time"), main.get_node("Player").get("is_indoors"), ses.volume_db if ses.playing else -99.0])
	quit(0)
