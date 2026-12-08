extends SceneTree
## SİSLİ BATAKLIK doğuş denetimi (tools/dort_kose/dogus_denetim.gd'nin sisli orman sürümü, 2026-12-04): oyunu HARITA=bataklik_ada ile kurar,
## oyuncuyu CAP_NOKTA hücresine koyar ("bati" = doğuştan batıya, çitin 5 hücre içi) ve CAP_SURE sn (Engine.time_scale CAP_HIZ) bekler.
## Her yeni yaratığın İLK görüldüğü yer: sis bandı (spawner.forest_spawn_ok) / sisli orman / açıklık / KÖTÜ (orman duvarı ya da oyun alanı dışı).
## Her 5 sn: canlı, sisde, açıklıkta, duvarda, sisde 25 sn'den uzun kalan (yol bulamayan) + sisten doğup açıklığa varan sayısı.
## bataklik_ada_tur.ps1 -Betik res://tools/bataklik_ada/dogus_denetim.gd ile gizli masaüstünde koşulur; CAP_RESIM=1 -> 3 küçük görüntü. Çıktı "DG " satırları.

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
	var harita_id: String = OS.get_environment("HARITA") if OS.get_environment("HARITA") != "" else "bataklik_ada"
	var prof: Dictionary = preload("res://scripts/map_profiles.gd").get_profile(harita_id)
	var play: Rect2i = prof["oyun_alani"]
	var orman: TileMapLayer = main.get_node("Harita/Orman parçaları/Orman parçaları") as TileMapLayer
	var sis: TileMapLayer = main.get_node("Harita/Orman parçaları/Sis ormanı") as TileMapLayer
	var spawner: Node = main.get_node("EnemySpawner")
	var dogus: Vector2 = prof["dogus"]
	var hold := Vector2.INF
	var nokta: String = OS.get_environment("CAP_NOKTA")
	if nokta == "bati":
		var c: Vector2i = orman.local_to_map(orman.to_local(dogus))
		while c.x > play.position.x and sis.get_cell_source_id(c) == -1:
			c.x -= 1
		hold = orman.to_global(orman.map_to_local(c + Vector2i(5, 0)))
	elif nokta.split(",").size() == 2:
		hold = Vector2(float(nokta.split(",")[0]) * 16.0 + 8.0, float(nokta.split(",")[1]) * 16.0 + 8.0)
	if hold != Vector2.INF:
		p.global_position = hold
		p.reset_physics_interpolation()
	print("DG oyuncu hucre %s" % [p.global_position / 16.0])
	var hiz: float = maxf(1.0, float(OS.get_environment("CAP_HIZ")))
	Engine.time_scale = hiz
	var sure: float = maxf(10.0, float(OS.get_environment("CAP_SURE")))
	var resim: bool = OS.get_environment("CAP_RESIM") == "1"
	if resim:
		for i in 30:
			await process_frame
		await _shot("baslangic")
	var n_band := 0
	var n_sis := 0
	var n_open := 0
	var bad := 0
	var total := 0
	var born: Dictionary = {} ## instance id -> ilk görülme (oyun sn)
	var from_sis: Dictionary = {}
	var reached: Dictionary = {}
	var t_start: int = Time.get_ticks_msec()
	var next_report: float = 5.0
	var shots: Array[float] = [12.0, 24.0]
	var where := func(pos: Vector2) -> String:
		var cell: Vector2i = orman.local_to_map(orman.to_local(pos))
		if not play.has_point(cell) or orman.get_cell_source_id(cell) != -1:
			return "kotu"
		if sis.get_cell_source_id(cell) != -1:
			return "sis"
		return "acik"
	while float(Time.get_ticks_msec() - t_start) / 1000.0 < sure:
		paused = false
		await process_frame
		var game_t: float = float(Time.get_ticks_msec() - t_start) / 1000.0 * hiz
		if is_instance_valid(p) and hold != Vector2.INF:
			p.global_position = hold
		for e: Node in get_nodes_in_group("enemies"):
			if not (e is Node2D) or e.get("is_dead") == true:
				continue
			var id: int = e.get_instance_id()
			var pos: Vector2 = (e as Node2D).global_position
			var w: String = where.call(pos)
			if not born.has(id):
				born[id] = game_t
				total += 1
				if bool(spawner.call("forest_spawn_ok", pos)):
					n_band += 1
					from_sis[id] = true
				elif w == "sis":
					n_sis += 1
					from_sis[id] = true
					print("DG BANT DISI SISTE DOGDU %s hucre %s" % [e.name, pos / 16.0])
				elif w == "acik":
					n_open += 1
					print("DG ACIKLIKTA DOGDU %s hucre %s grup %s" % [e.name, pos / 16.0, e.get_groups()])
				else:
					bad += 1
					print("DG KOTU %s hucre %s sahne %s" % [e.name, pos / 16.0, e.scene_file_path.get_file()])
			elif w == "acik" and from_sis.has(id):
				reached[id] = true
		var el: float = float(Time.get_ticks_msec() - t_start) / 1000.0
		if resim and not shots.is_empty() and el >= shots[0]:
			await _shot("t%02d" % int(shots[0]))
			shots.pop_front()
		if el >= next_report:
			next_report += 5.0
			var alive := 0
			var in_sis := 0
			var in_open := 0
			var stuck := 0
			var lost := 0
			for e: Node in get_nodes_in_group("enemies"):
				if not (e is Node2D) or e.get("is_dead") == true:
					continue
				alive += 1
				var w: String = where.call((e as Node2D).global_position)
				if w == "kotu":
					stuck += 1
					print("DG DUVARDA %s hucre %s" % [e.name, (e as Node2D).global_position / 16.0])
				elif w == "sis":
					in_sis += 1
					if game_t - float(born.get(e.get_instance_id(), game_t)) > 25.0:
						lost += 1
				else:
					in_open += 1
			print("DG t=%.0f canli %d sisde %d acikta %d duvarda %d sis>25sn %d | dogus: bant %d sis %d acik %d kotu %d | sisten acikliga varan %d/%d" % [
					el, alive, in_sis, in_open, stuck, lost, n_band, n_sis, n_open, bad, reached.size(), from_sis.size()])
	print("DG SON toplam %d bant %d sis %d acik %d kotu %d | acikliga varan %d/%d" % [total, n_band, n_sis, n_open, bad, reached.size(), from_sis.size()])
	quit(0)
