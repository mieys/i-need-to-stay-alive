extends SceneTree
## Hikayeyi gerçek Main'de oynatır, sahne sahne kare kaydeder.
## CAP_OUT klasör; HK_SAHNE="sea,harbour" (boş = hepsi); HK_KARAKTER="1,9,4" (ilki yerel oyuncu); HK_ARA=saniye (kare aralığı); HK_GENIS=px
## Hikayeyi atlar, oyuncuyu evden çıkarır (gerçek çıkışın kare kare denetimi).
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
	await _bekle(1.0)
	st.call("skip")
	while is_instance_valid(st) and not bool(st.call("is_done")):
		await _bekle(0.03)
	await _bekle(2.5)
	var hi: Node = main.get_node("HouseInterior")
	var p: Node2D = hi.get("_player")
	print("CIKIS once ", p.global_position, " donus=", hi.get("_exterior_return_pos"), " kapi=", hi.call("exterior_door_pos"))
	hi.call("_exit_house")
	for i in 60:
		await _bekle(0.034)
		var c: Camera2D = root.get_camera_2d()
		print("K ", i, " oyuncu=", p.global_position, " anim=", p.get_node("AnimatedSprite2D").animation if p.has_node("AnimatedSprite2D") else "?", " kam=", c.get_screen_center_position() if c != null else null, " karart=", hi.get("_fade_overlay").color.a, " ic=", hi.call("interior_node").visible)
	if OS.get_environment("HK_YURU") != "":
		Input.action_press("move_down")
		await _bekle(1.0)
		Input.action_release("move_down")
	await _bekle(0.5)
	quit(0)

func _bekle(s: float) -> void:
	var n: int = int(ceil(s * 30.0))
	for k in n:
		paused = false
		await process_frame
