extends SceneTree
## Kale Kuşatması köprüsünde gerçek yürüyüş denetimi (2026-12-18): oyuncuyu küçük adımlarla köprü boyunca yürütür (güverte durumu kendiliğinden
## akar), her KOPRU_ADIM px'te "KY" satırı yazar (ayak, güverte mi, altındaki karakter listesi) ve KY_SHOT noktalarında PNG kaydeder.
## Ortam: HARITA=iki_ada  CAP_OUT=<klasör>  KY_YOL="x,y;x,y;..." (hücre)  KY_SHOT="2" (her N. nokta) ; gizli masaüstünde koşar.

var _out: String = OS.get_environment("CAP_OUT")


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _run() -> void:
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", "iki_ada")
	gm.set("selected_char_id", 1)
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_character", chars.get_def(1).get("skill", 1))
	gm.set("selected_start_weapon", "sword")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(6.0)
	var occ: Node = null
	for n: Node in root.find_children("*", "Node", true, false):
		var s: Variant = n.get_script()
		if s != null and str((s as Script).resource_path).ends_with("depth_occluders.gd"):
			print("KY occ adayı ", n.get_path(), " rects=", n.get("bridge_rects"))
			if occ == null or (n.get("bridge_rects") as Array).size() > (occ.get("bridge_rects") as Array).size():
				occ = n
	var deck_layer := main.get_node("Harita/Köprü/Köprü alt") as TileMapLayer
	var uc: Array[Vector2i] = deck_layer.get_used_cells()
	print("KY sahne=", main.get_node("Harita").scene_file_path, " selected_map=", gm.get("selected_map"), " alt_rect=", deck_layer.get_used_rect(), " ust_rect=", (main.get_node("Harita/Köprü/Köprü üst") as TileMapLayer).get_used_rect())
	print("KY köprü alt hücre sayısı=", uc.size(), " ilk=", deck_layer.to_global(deck_layer.map_to_local(uc[0])), " harita pos=", (main.get_node("Harita") as Node2D).global_position)
	print("KY occ=", occ, " rects=", occ.get("bridge_rects") if occ else "-")
	var p: Node2D = main.get_node("Player")
	for e in get_nodes_in_group("enemies"):
		(e as Node).queue_free()
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	var cam: Camera2D = p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.zoom = Vector2(4, 4)
	var feet_off: float = float(occ.get_script().get_script_constant_map()["FEET_OFFSET"])
	var pts: Array[Vector2] = []
	for item: String in OS.get_environment("KY_YOL").split(";", false):
		var xy: PackedStringArray = item.split(",")
		pts.append(Vector2(float(xy[0]) * 16.0 + 8.0, float(xy[1]) * 16.0 + 8.0))
	var shot_every: int = maxi(1, int(OS.get_environment("KY_SHOT")))
	var pos: Vector2 = pts[0]
	p.global_position = pos - Vector2(0.0, feet_off)
	p.reset_physics_interpolation()
	await _wait(1.5)
	var step: int = 0
	var idx: int = 0
	for k in range(1, pts.size()):
		while pos.distance_to(pts[k]) > 0.5:
			pos = pos.move_toward(pts[k], 3.0)
			p.global_position = pos - Vector2(0.0, feet_off)
			p.set("velocity", Vector2.ZERO)
			await physics_frame
			await process_frame
			step += 1
			if step % 8 == 0:
				var st: Dictionary = (occ.get("_deck") as Dictionary).get(p.get_instance_id(), {})
				var ground: Array = occ.get("_last_bridge_chars")
				print("KY %d feet=%s deck=%s idx=%s ground=%d" % [step, pos, st.get("deck"), st.get("idx"), ground.size()])
			if step % (8 * shot_every) == 0:
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				var w: int = img.get_width()
				var h: int = img.get_height()
				img.get_region(Rect2i(w / 2 - 240, h / 2 - 200, 480, 300)).save_png(_out.path_join("ky_%04d.png" % step))
	quit(0)
