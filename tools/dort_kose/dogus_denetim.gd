extends SceneTree
## DÖRT KÖŞE doğuş denetimi (madde 813): oyunu HARITA=dort_kose ile kurar, oyuncuyu CAP_NOKTA hücresine koyar, CAP_SURE sn (Engine.time_scale
## CAP_HIZ) bekler; her yeni yaratığın İLK görüldüğü konumu + o an suda / engelde / oyun alanı dışında mı yazar, her 5 sn suda olan yaratık sayısı.
## dort_kose_tur.ps1 -Betik res://tools/dort_kose/dogus_denetim.gd ile gizli masaüstünde koşulur. Çıktı "DG " satırları.

var _gm: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	img.save_png(OS.get_environment("CAP_OUT").path_join("dogus_" + name + ".png"))


func _run() -> void:
	var nm: Node = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_char_id", 1)
	var chars: GDScript = load("res://scripts/characters.gd")
	_gm.set("selected_character", chars.get_def(1).get("skill", 1))
	_gm.set("selected_start_weapon", "sword")
	_gm.set("debug_immortal", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	var p: Node2D = main.get_node("Player")
	var nokta: PackedStringArray = OS.get_environment("CAP_NOKTA").split(",")
	if nokta.size() == 2:
		p.global_position = Vector2(float(nokta[0]) * 16.0 + 8.0, float(nokta[1]) * 16.0 + 8.0)
		p.reset_physics_interpolation()
	## CAP_DISARI=1: açılış geri sayımı bitince oyuncu evden çıkar (kapının önünde durur) - normal doğuş akışı
	if OS.get_environment("CAP_RESIM") == "1":
		await _shot("baslangic")
		print("DG baslangic oyuncu hucre %s evde=%s" % [p.global_position / 16.0, p.get("is_indoors")])
	if OS.get_environment("CAP_DISARI") == "1":
		var t1: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 45000 and bool(_gm.get("invasion_pending")):
			paused = false
			await process_frame
		main.get_node("HouseInterior").call("_do_exit_house")
		await process_frame
		print("DG evden cikti %s" % [p.global_position / 16.0])
		if OS.get_environment("CAP_RESIM") == "1":
			for i in 60:
				await process_frame
			await _shot("disarida")
	var hiz: float = maxf(1.0, float(OS.get_environment("CAP_HIZ")))
	Engine.time_scale = hiz
	var sure: float = maxf(10.0, float(OS.get_environment("CAP_SURE")))
	var harita_id: String = OS.get_environment("HARITA") if OS.get_environment("HARITA") != "" else "dort_kose" ## col_ada_tur.ps1 da koşar
	var play: Rect2i = preload("res://scripts/map_profiles.gd").get_profile(harita_id)["oyun_alani"]
	var su: TileMapLayer = main.get_node("Harita/Su/Su") as TileMapLayer
	var orman: TileMapLayer = main.get_node("Harita/Orman parçaları/Orman parçaları") as TileMapLayer
	var spawner: Node = main.get_node("EnemySpawner")
	var n_sea := 0
	var n_land := 0
	var seen: Dictionary = {}
	var bad := 0
	var total := 0
	var t_start: int = Time.get_ticks_msec()
	var next_report: float = 5.0
	var next_shot: float = 6.0
	while float(Time.get_ticks_msec() - t_start) / 1000.0 < sure:
		paused = false
		await process_frame
		if is_instance_valid(p):
			p.global_position = Vector2(float(nokta[0]) * 16.0 + 8.0, float(nokta[1]) * 16.0 + 8.0) if nokta.size() == 2 else p.global_position
		for e: Node in get_nodes_in_group("enemies"):
			if not (e is Node2D) or seen.has(e.get_instance_id()):
				continue
			seen[e.get_instance_id()] = true
			total += 1
			var pos: Vector2 = (e as Node2D).global_position
			var cell: Vector2i = su.local_to_map(su.to_local(pos))
			var in_water: bool = su.get_cell_source_id(cell) != -1
			var blocked: bool = bool(_gm.call("is_position_blocked_by_terrain", pos))
			var outside: bool = not play.has_point(cell) or orman.get_cell_source_id(cell) != -1
			if bool(spawner.call("sea_spawn_ok", pos)):
				n_sea += 1
			elif not in_water and not outside:
				n_land += 1
				print("DG KARADA DOGDU %s hucre %s px %s meta %s grup %s ebeveyn %s" % [e.name, cell, pos, e.get_meta_list(), e.get_groups(), e.get_parent().name])
			if outside:
				bad += 1
				print("DG KOTU %s hucre %s su=%s engel=%s alan_disi=%s grup=%s sahne=%s" % [e.name, cell, in_water, blocked, outside,
						e.get_groups(), e.scene_file_path.get_file()])
		var el: float = float(Time.get_ticks_msec() - t_start) / 1000.0
		if OS.get_environment("CAP_RESIM") == "1" and el >= next_shot and next_shot <= 30.0:
			await _shot("su_%02d" % int(next_shot))
			next_shot += 6.0
		if el >= next_report:
			next_report += 5.0
			var slow := 0
			for e: Node in get_nodes_in_group("enemies"):
				if e.get("_sea_wading") == true:
					slow += 1
			print("DG suda yavaslayan %d" % slow)
			var wet := 0
			var alive := 0
			var on_land := 0
			var stuck := 0
			for e: Node in get_nodes_in_group("enemies"):
				if e is Node2D and e.get("is_dead") != true:
					alive += 1
					var c: Vector2i = su.local_to_map(su.to_local((e as Node2D).global_position))
					if not play.has_point(c) or orman.get_cell_source_id(c) != -1:
						stuck += 1
						print("DG ENGELDE %s hucre %s" % [e.name, c])
					elif su.get_cell_source_id(c) != -1:
						wet += 1
					else:
						on_land += 1
			print("DG t=%.0f canli %d denizde %d karada %d engelde %d | ilk konum: deniz %d kara %d kotu %d" % [el, alive, wet, on_land, stuck, n_sea,
					n_land, bad])
	print("DG SON toplam %d deniz %d kara %d kotu %d" % [total, n_sea, n_land, bad])
	quit(0)
