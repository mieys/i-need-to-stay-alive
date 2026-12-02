extends SceneTree

## GERÇEK OYUN yakalaması (2026-11-19, harita taraması): Main gerçek akışla açılır (fps_micro _boot gibi), oyuncu evden çıkar, sonra verilen
## dünya noktalarına ışınlanıp ekran görüntüsü alınır -> out/oyun/<i>.png. Kayıt yazılmaz (debug bayrakları), APPDATA oyun_run.ps1'de yalıtılır.
## Argüman (-- sonrası): x,y x,y ...   Ortam: HT_TIME (döngü saniyesi, varsayılan 150 = gündüz).

func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _run() -> void:
	await process_frame
	var pts: Array[Vector2] = []
	for a: String in OS.get_cmdline_user_args():
		if a.contains(","):
			var p := a.split(",")
			pts.append(Vector2(float(p[0]), float(p[1])))
	var turlar := int(OS.get_environment("HT_TUR")) if OS.get_environment("HT_TUR") != "" else 1
	for tur in turlar:
		var nm: Node = root.get_node("NetworkManager")
		var gm: Node = root.get_node("GameManager")
		root.get_node("UISound").set("show_fps", false)
		nm.call("disconnect_from_room")
		gm.call("reset")
		gm.set("selected_char_id", 1)
		gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(1).get("skill", 1))
		gm.set("debug_immortal", true)
		gm.set("debug_mode_unlocked", true)
		var eski: Node = current_scene
		change_scene_to_file("res://scenes/loading_screen.tscn" if OS.get_environment("HT_YUKLEME") == "1" else "res://scenes/main.tscn")
		var t0 := Time.get_ticks_msec()
		while (current_scene == null or current_scene == eski or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
			await process_frame
		var main: Node = current_scene
		main.set("_run_end_recorded", true)
		gm.set("run_record_suppressed", true)
		await _wait(3.0)
		var house: Node = main.get_node_or_null("HouseInterior")
		if house and house.has_method("_do_exit_house"):
			house.call("_do_exit_house")
		await _wait(2.0)
		var spawner: Node = main.get_node_or_null("EnemySpawner")
		if spawner:
			spawner.set("_spawn_timer", 1.0e9)
		## Döngü zamanı (sn, fps_micro PG_HOUR gibi; 150 = gündüz ortası) + açık hava.
		var ct := float(OS.get_environment("HT_TIME")) if OS.get_environment("HT_TIME") != "" else 150.0
		var atmo: Node = get_first_node_in_group("atmosphere")
		if atmo:
			atmo.call("debug_set_time", ct)
			atmo.call("debug_set_weather", 0)
			atmo.call("debug_set_time_scale", 0.0)
		var player := main.get_node_or_null("Player") as Node2D
		var out := ProjectSettings.globalize_path("res://tools/harita_tarama/out/oyun").path_join("tur%d" % tur)
		DirAccess.make_dir_recursive_absolute(out)
		## HT_LOS="0,0.5,1": her noktada gündüz loşluğu (AtmosphereMath.DAY_DIM_STRENGTH) bu değerlerle ayrı ayrı çekilir -> <i>_los<k>.png.
		## HT_ISIK=1: oyuncunun iki yanına deneme efekt ışıkları (turuncu ateş + mavi şimşek, night_glow.gd) + ışıklı efekt görseli yerine düz top.
		var los_list: PackedStringArray = OS.get_environment("HT_LOS").split(",", false) if OS.get_environment("HT_LOS") != "" else PackedStringArray([""])
		var am: GDScript = load("res://scripts/atmosphere_math.gd")
		for i in pts.size():
			player.global_position = pts[i]
			var extra: Array[Node] = []
			if OS.get_environment("HT_ISIK") == "1":
				for side in 2:
					var holder := Node2D.new()
					holder.global_position = pts[i] + Vector2(-42 if side == 0 else 42, 4)
					main.add_child(holder)
					var dot := Polygon2D.new()
					var col := Color(1.0, 0.55, 0.2) if side == 0 else Color(0.45, 0.75, 1.0)
					dot.color = col
					var poly := PackedVector2Array()
					for k in 12:
						poly.append(Vector2.from_angle(TAU * k / 12.0) * 4.0)
					dot.polygon = poly
					holder.add_child(dot)
					var g: Node2D = (load("res://scripts/night_glow.gd") as GDScript).new()
					g.set("color", col)
					g.set("radius", 44.0)
					g.set("energy", 0.9)
					holder.add_child(g)
					extra.append(holder)
			for li in los_list.size():
				if los_list[li] != "":
					am.set("DAY_DIM_STRENGTH", float(los_list[li]))
				await _wait(2.5)
				await RenderingServer.frame_post_draw
				var nm2 := "%d.png" % i if los_list[li] == "" else "%d_los%d.png" % [i, li]
				root.get_texture().get_image().save_png(out.path_join(nm2))
				print("SHOT ", i, " ", pts[i], " los=", los_list[li])
			for e in extra:
				e.queue_free()

	quit()
