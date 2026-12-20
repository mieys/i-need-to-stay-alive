extends SceneTree
## Kale şampiyonları + kule menzilleri görüntüleri.
## Gizli masaüstü: tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/sampiyon_cek.gd -Out <klasör>

var _out: String = OS.get_environment("CAP_OUT")


func _initialize() -> void:
	OS.set_environment("HARITA", "iki_ada")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("sam_%s.png" % ad))


func _run() -> void:
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_map", "iki_ada")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(1).get("skill", 1))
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
	await _wait(3.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro:
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	var p: Node2D = main.get_node("Player")
	var war: Node = get_first_node_in_group("koridor_savasi")
	for slot in war.get("slots"):
		slot["left"] = 0.05
	await _wait(1.0)
	var script: GDScript = load("res://scripts/kale_sampiyon.gd")
	var points: Array = script.lane_points(0)
	var mid: Vector2 = script.lane_point(points, script.lane_length(points) * 0.5)
	for i in 3:
		var c: Node2D = war.call("champion", i)
		c.global_position = mid + Vector2(-60 + 60 * i, 0)
		c.set("lane", 0)
	p.global_position = mid + Vector2(0, 90)
	await _wait(0.8)
	await _shot("1_sampiyon")
	var enemy_tower: Node2D = null
	for t in get_nodes_in_group("base_towers"):
		if enemy_tower == null or (t as Node2D).global_position.x > enemy_tower.global_position.x:
			enemy_tower = t
	for i in 3:
		(war.call("champion", i) as Node).call("vanish")
		war.get("slots")[i]["node"] = null
		war.get("slots")[i]["left"] = 999.0
	p.global_position = enemy_tower.global_position + Vector2(-190, 30)
	await _wait(2.0)
	await _shot("2_dusman_kulesi")
	var ally: Node2D = get_nodes_in_group("ally_towers")[0]
	p.global_position = ally.global_position + Vector2(90, 40)
	await _wait(2.0)
	await _shot("3_kule")
	ally.call("take_siege_damage", 1.0e9)
	await _wait(2.0)
	await _shot("4_yikik")
	print("CAP bitti")
	quit()
