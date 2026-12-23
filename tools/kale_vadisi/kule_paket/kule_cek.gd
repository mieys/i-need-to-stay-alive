extends SceneTree
## Kuleleri oyunun içinde çeker: boş kule, 3 seviye + oyuncu silahı, arkasında oyuncu, yıkık, düşman yol / kale kulesi (madde 1388).
## tools/dort_kose/dort_kose_tur.ps1 -Betik res://tools/kale_vadisi/kule_paket/kule_cek.gd -Out <klasör>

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
	root.get_texture().get_image().save_png(_out.path_join(ad + ".png"))


func _yakin(dugum: Array, p: Vector2) -> Node2D:
	var best: Node2D = null
	for n: Node2D in dugum:
		if best == null or n.global_position.distance_to(p) < best.global_position.distance_to(p):
			best = n
	return best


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
	for n: Node in main.find_children("*", "CanvasLayer", true, false):
		if String(n.name).to_lower().contains("hud"):
			(n as CanvasLayer).visible = false
	var p: Node2D = main.get_node("Player")
	var b: Node2D = _yakin(get_nodes_in_group("ally_towers"), Vector2(1719, 728))
	var d: Node2D = _yakin(get_nodes_in_group("base_towers"), Vector2(2499, 742))
	var k: Node2D = _yakin(get_nodes_in_group("base_towers"), Vector2(3296, 768))
	for t: Node in get_nodes_in_group("base_towers"):
		t.set("_cd", 9999.0)
	p.global_position = b.global_position + Vector2(-62, 4)
	await _wait(1.5)
	await _shot("bos")
	for lv in [2, 3]:
		b.call("set_level", lv)
		await _wait(0.6)
		await _shot("sv%d" % lv)
	p.global_position = b.global_position + Vector2(0, -40)
	await _wait(0.6)
	await _shot("arka")
	b.call("take_siege_damage", 1.0e6)
	await _wait(1.2)
	p.global_position = b.global_position + Vector2(-62, 4)
	await _wait(0.8)
	await _shot("yikik")
	p.global_position = d.global_position + Vector2(-110, 4)
	d.set("_cd", 0.6)
	await _wait(0.85)
	await _shot("yol")
	p.global_position = k.global_position + Vector2(-110, 4)
	k.set("_cd", 0.6)
	await _wait(0.85)
	await _shot("kale")
	quit()
