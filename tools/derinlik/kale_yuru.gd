extends SceneTree
## Kale Kuşatması üssünde GERÇEK yürüyüş denetimi (2026-12-18): tuşa basılı gibi (Input.action_press) duraktan durağa yürütür, takılırsa "KL TAKILDI"
## yazar; her durakta PNG. Sonunda yaratık doğurup üs içindeki hareketlerini ölçer. Gizli masaüstü: dort_kose_tur.ps1 -Betik res://tools/derinlik/kale_yuru.gd
const DURAK: Array = [["ev_onu", 66, 80], ["bati", 54, 76], ["stand_2", 54, 70], ["stand_1", 55, 45], ["ust_yol", 80, 38], ["ust_yol2", 104, 46], ["ust_orta", 133, 60],
	["in_bati", 119, 43], ["in", 126, 38], ["in_dogu", 148, 43], ["ust_yol3", 162, 46], ["ust_kapi", 192, 38], ["kule_ust", 203, 44], ["avlu_ust", 212, 52], ["avlu", 213, 66], ["kale_onu", 198, 70],
	["avlu_alt", 203, 84], ["kule_alt", 203, 100], ["alt_kapi", 192, 105], ["alt_yol", 160, 106], ["alt_orta", 133, 104], ["orta", 133, 84], ["orta2", 133, 81], ["alt_orta2", 133, 100], ["alt_yol2", 86, 108], ["alt_ev", 66, 103], ["ev_don", 63, 86]]

## KL_KOPRU=1: ahşap köprü turu (2026-12-18): üç ada ucu, kenar şeritleri, iki köprünün birleşimi, korkuluğun kara tarafı; yaratık ölçümü yok
const KOPRU: Array = [["bati_uc", 78, 73], ["bati_alt", 81, 74], ["bati_gecis", 85, 74], ["bati_ust", 81, 71], ["orta", 96, 73], ["orta_alt", 100, 74],
	["birlesim", 99, 71], ["dikey", 99, 64], ["kuzey_uc", 99, 56], ["orman", 101, 51], ["kuzey_sag", 103, 56], ["dikey_sag", 103, 66], ["birlesim_sag", 103, 72],
	["dogu", 117, 71], ["dogu_ust", 122, 71], ["dogu_alt", 122, 74], ["dogu_gecis", 118, 74], ["dogu_uc", 125, 73], ["dogu_don", 122, 73], ["bati_don", 84, 73],
	["bati_yol", 77, 73], ["bati_guney", 77, 77], ["korkuluk_onu", 80, 77], ["bati_yol2", 77, 74], ["bati_kuzey", 77, 67], ["korkuluk_arkasi", 80, 67]]

var _out: String = OS.get_environment("CAP_OUT")


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.get_region(Rect2i(img.get_width() / 2 - 480, img.get_height() / 2 - 320, 960, 640)).save_png(_out.path_join("kale_%s.png" % name))


func _clear_enemies() -> void:
	for e in get_nodes_in_group("enemies"):
		if not (e as Node).is_in_group("mission_copies"):
			(e as Node).queue_free()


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
	await _wait(5.0)
	var p: Node2D = main.get_node("Player")
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	var kopru: bool = OS.get_environment("KL_KOPRU") == "1"
	p.global_position = Vector2((76 if kopru else 66) * 16 + 8, (73 if kopru else 79) * 16)
	p.reset_physics_interpolation()
	await _wait(1.0)
	Engine.time_scale = 2.0
	var acts := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "move_up": Vector2.UP, "move_down": Vector2.DOWN}
	for d: Array in (KOPRU if kopru else DURAK):
		var goal := Vector2(float(d[1]) * 16.0 + 8.0, float(d[2]) * 16.0 + 8.0)
		var start: int = Time.get_ticks_msec()
		var ok := false
		_clear_enemies()
		while Time.get_ticks_msec() - start < 6000:
			paused = false
			var off: Vector2 = goal - p.global_position
			if off.length() < 12.0:
				ok = true
				break
			for a: String in acts:
				if off.dot(acts[a]) > 5.0:
					Input.action_press(a)
				else:
					Input.action_release(a)
			await physics_frame
		for a: String in acts:
			Input.action_release(a)
		print("KL %s %s hedef=%s konum=%s" % ["VARDI" if ok else "TAKILDI", d[0], goal, p.global_position])
		await _wait(0.25)
		await _shot(str(d[0]))
	p.global_position = Vector2(101 * 16 + 8, 66 * 16) if kopru else Vector2(200 * 16 + 8, 80 * 16)
	var cam: Camera2D = p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.zoom = Vector2(1.5, 1.5)
	await _wait(6.0)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("kale_genis.png"))
	if kopru:
		quit(0)
		return
	p.global_position = Vector2(1064, 1256)
	var seen: Dictionary = {}
	var born: Dictionary = {}
	for i in range(10):
		await _wait(1.5)
		for e in get_nodes_in_group("enemies"):
			if e is Node2D and not (e as Node).is_in_group("mission_copies"):
				var id: int = e.get_instance_id()
				if not seen.has(id):
					seen[id] = (e as Node2D).global_position
					born[id] = i
	var total := 0
	var west := 0
	var stuck := 0
	for id: int in seen:
		var e: Object = instance_from_id(id)
		if e == null or not is_instance_valid(e):
			continue
		total += 1
		var q: Vector2 = (e as Node2D).global_position
		if q.x < 193.0 * 16.0:
			west += 1
		elif int(born[id]) < 8 and q.distance_to(seen[id]) < 8.0:
			stuck += 1
			print("KL YERINDE %s konum=%s" % [(e as Node).get("creature_id"), q])
	print("KL YARATIK toplam=%d surdan_cikan=%d yerinde=%d spawner=%s" % [total, west, stuck, spawner != null])
	quit(0)
