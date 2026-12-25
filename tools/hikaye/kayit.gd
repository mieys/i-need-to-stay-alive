extends SceneTree
## Hikayeyi gerçek Main'de oynatır, sahne sahne kare kaydeder.
## CAP_OUT klasör; HK_SAHNE="sea,harbour" (boş = hepsi); HK_KARAKTER="1,9,4" (ilki yerel oyuncu); HK_ARA=saniye (kare aralığı); HK_GENIS=px
## Film için kosu.ps1 -Film: kare kaydetmez, hikaye bitince çıkar.

func _initialize() -> void:
	OS.set_environment("HIKAYE", "1")
	_run.call_deferred()

func _run() -> void:
	var out: String = OS.get_environment("CAP_OUT")
	var film: bool = OS.has_feature("movie")
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	gm.call("reset")
	var ids: Array = []
	for s: String in (OS.get_environment("HK_KARAKTER") if OS.get_environment("HK_KARAKTER") != "" else "1").split(","):
		ids.append(int(s))
	gm.set("selected_map", "dort_kose")
	gm.set("selected_char_id", ids[0])
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(ids[0]).get("skill", 1))
	gm.set("selected_start_weapon", "sword")
	gm.set("run_record_suppressed", true)
	root.get_node("UISound").set("story_every_run", true)
	load("res://scripts/story/story_dort_kose.gd").set("only", OS.get_environment("HK_SAHNE").split(",", false))
	var cast: Array[Dictionary] = []
	for i in ids.size():
		cast.append({"id": ids[i], "peer": i + 1})
	load("res://scripts/house_intro.gd").set("story_cast_override", cast)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	Engine.max_fps = 0
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var intro: Node = main.get_node("HouseInterior/HouseIntro")
	var st: Node = null
	var son: int = 0
	while st == null or not bool(st.get("running")):
		paused = false
		await process_frame
		st = intro.call("get_story")
		if Time.get_ticks_msec() - son > 3000:
			son = Time.get_ticks_msec()
			if int(intro.get("phase")) != 4:
				print("HATA hikaye acilmadi, faz=", intro.get("phase"))
				quit(1)
				return
	print("HIKAYE basladi t=", Time.get_ticks_msec())
	var ara: float = float(OS.get_environment("HK_ARA")) if OS.get_environment("HK_ARA") != "" else 1.5
	var w: int = int(OS.get_environment("HK_GENIS")) if OS.get_environment("HK_GENIS") != "" else 960
	var t0: int = Time.get_ticks_msec()
	var i: int = 0
	var sonra: float = float(OS.get_environment("HK_SONRA")) if OS.get_environment("HK_SONRA") != "" else 0.0
	var bitti: float = -1.0
	var fr: int = 0
	while true:
		paused = false
		fr += 1
		if bitti < 0.0 and (not is_instance_valid(st) or bool(st.call("is_done"))):
			bitti = float(fr) / 30.0 if film else (Time.get_ticks_msec() - t0) / 1000.0
			print("HIKAYE bitti sure=", bitti)
		var simdi: float = float(fr) / 30.0 if film else (Time.get_ticks_msec() - t0) / 1000.0
		if bitti >= 0.0 and simdi - bitti >= sonra:
			break
		if not film and simdi >= float(i) * ara:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			img.resize(w, w * 9 / 16, Image.INTERPOLATE_LANCZOS)
			if OS.get_environment("HK_DEBUG") != "":
				var ov: Node = main.get_node("AtmosphereOverlay")
				print("ISIK kazanc=", ov.get("_light_gain"), " n=", (ov.get("_drawer").get("lights") as Array).size(), " saglayan=", get_nodes_in_group(&"night_light_provider"))
			var kp: Node = main.get_node_or_null("HouseDoorAnim")
			if kp != null and bool(kp.get("visible")):
				print("KARE %03d t=%.2f kapi=%d kalan=%.2f hedef=%d" % [i, simdi, kp.get("frame"), kp.get("_stay_left"), kp.get("_target")])
			img.save_jpg(out.path_join("k_%03d.jpg" % i), 0.88)
			i += 1
		else:
			await process_frame
	quit(0)
