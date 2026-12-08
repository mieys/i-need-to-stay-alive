extends SceneTree
## EV Y-SIRASI ÇEKİMİ (2026-12-08): seçili haritada (HARITA) evin arkasına / yanlarına / önüne kalabalık yaratık koyar, zamanı dondurur,
## aynı karede "once" (eski: ev Harita'da en altta, yalnız ön kopya maskesi) ve "sonra" (ev yaratık sırasında, BinaSirasi) görüntüsü alır.
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/col_ada/col_ada_tur.ps1 -Betik res://tools/ev_sira/ev_sira_cekim.gd -Out <klasör> -Tam
## CAP_EV="x0,y0,x1,y1" ev kutusu (hücre, varsayılan çöl 73,63,83,72), CAP_YARATIK="iskelet1".

var _out: String = OS.get_environment("CAP_OUT")
var _tag: String = OS.get_environment("HARITA")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if OS.get_environment("CAP_TAM") != "1":
		img.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	img.save_png(_out.path_join(_tag + "_" + name + ".png"))


func _run() -> void:
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	nm.call("disconnect_from_room")
	gm.call("reset")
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
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(5.0)
	if main.get_node_or_null("HouseInterior") != null:
		main.get_node("HouseInterior").call("_do_exit_house")
		await _wait(1.0)
	var box: PackedStringArray = (OS.get_environment("CAP_EV") if OS.get_environment("CAP_EV") != "" else "73,63,83,72").split(",")
	var x0: float = float(box[0]) * 16.0
	var y0: float = float(box[1]) * 16.0
	var x1: float = (float(box[2]) + 1.0) * 16.0
	var y1: float = (float(box[3]) + 1.0) * 16.0
	var p: Node2D = main.get_node("Player")
	p.global_position = Vector2((x0 + x1) * 0.5 + 40.0, y1 + 46.0)
	p.reset_physics_interpolation()
	await _wait(1.5)
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			(e as Node).queue_free()
	await _wait(0.3)
	var sp: Node = main.get_node("EnemySpawner")
	var id: String = OS.get_environment("CAP_YARATIK") if OS.get_environment("CAP_YARATIK") != "" else "iskelet1"
	var spots: Array[Vector2] = []
	var x: float = x0 - 10.0
	while x <= x1 + 10.0:
		spots.append(Vector2(x, y0 - 6.0))
		spots.append(Vector2(x + 11.0, y0 + 14.0))
		spots.append(Vector2(x, y0 + 40.0))
		x += 22.0
	var y: float = y0 + 30.0
	while y <= y1 - 6.0:
		spots.append(Vector2(x0 - 8.0, y))
		spots.append(Vector2(x1 + 8.0, y))
		y += 20.0
	x = x0 - 10.0
	while x <= x1 + 10.0:
		if absf(x - p.global_position.x) > 26.0:
			spots.append(Vector2(x, y1 + 12.0))
		spots.append(Vector2(x + 15.0, y1 + 70.0))
		x += 30.0
	if OS.get_environment("CAP_YOGUN") == "1":
		spots.clear()
		var gy: float = y0 - 60.0
		while gy <= y1 + 70.0:
			var gx: float = x0 - 60.0
			while gx <= x1 + 60.0:
				var spot := Vector2(gx, gy)
				if spot.distance_to(p.global_position) > 28.0 and not bool(gm.call("is_position_blocked_by_walls", spot)):
					spots.append(spot)
				gx += 14.0
			gy += 13.0
	var made: int = 0
	var placed: Array = []
	for s: Vector2 in spots:
		var e: Node = sp.call("_spawn_creature", id, s, 900000 + made)
		if e != null:
			made += 1
			placed.append([e, s])
	Engine.time_scale = 0.0
	await _wait(0.6)
	var moved: int = 0
	for pair: Array in placed:
		var e: Node2D = pair[0] as Node2D
		if is_instance_valid(e) and e.has_method("teleport_to"):
			if e.global_position.distance_to(pair[1]) > 2.0:
				moved += 1
			e.call("teleport_to", pair[1])
	print("CAP itilen=%d" % moved)
	await _wait(1.0)
	var off: int = 0
	for pair: Array in placed:
		if is_instance_valid(pair[0]) and (pair[0] as Node2D).global_position.distance_to(pair[1]) > 2.0:
			off += 1
	print("CAP isinlama_sonrasi_yerinde_degil=%d" % off)
	var house_r := Rect2(x0, y0 - 80.0, x1 - x0, y1 - y0 + 80.0)
	for pair: Array in placed:
		var e: Node2D = pair[0] as Node2D
		if is_instance_valid(e) and house_r.has_point(e.global_position) and absf(e.global_position.x - (x0 + x1) * 0.5) < 20.0:
			var spr: CanvasItem = e.get_node_or_null("AnimatedSprite2D") as CanvasItem
			if spr == null:
				spr = e.get_node_or_null("Sprite2D") as CanvasItem
			print("CAP orta y=%.0f vis=%s z=%d mod=%s spr_vis=%s spr_mod=%s blk=%s" % [e.global_position.y, e.is_visible_in_tree(), e.z_index, e.modulate,
				spr.visible if spr else "-", spr.modulate if spr else "-", root.get_node("GameManager").call("is_position_blocked_by_walls", e.global_position)])
	var sorts: Array = main.find_children("BinaSirasi", "Node2D", false, false)
	print("CAP yaratik=%d bina_sirasi=%d" % [made, sorts.size()])
	await _shot("sonra")
	var originals: Array = []
	for occ in get_nodes_in_group("depth_occluders"):
		for f: Dictionary in occ.get("fronts"):
			if f["mode"] == "building":
				originals.append(f["layer"])
	for n: Node in sorts:
		(n as CanvasItem).visible = false
	for l in originals:
		(l as TileMapLayer).enabled = true
	await _wait(0.5)
	await _shot("once")
	if OS.get_environment("CAP_EVSIZ") == "1":
		for l in originals:
			(l as TileMapLayer).enabled = false
		for occ in get_nodes_in_group("depth_occluders"):
			for f: Dictionary in occ.get("fronts"):
				if f["mode"] == "building":
					(f["front"] as TileMapLayer).enabled = false
		await _wait(0.5)
		await _shot("evsiz")
	Engine.time_scale = 1.0
	quit(0)
