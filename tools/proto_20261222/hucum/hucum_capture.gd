extends SceneTree


var _out: String = OS.get_environment("RF_DIR").replace("\\", "/")


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _shot(player: Node2D, tag: String, size: Vector2 = Vector2(520, 380)) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var ratio: float = float(img.get_width()) / root.get_visible_rect().size.x
	var c: Vector2 = player.get_viewport().get_canvas_transform() * (player.global_position + Vector2(25, 0)) * ratio
	img.get_region(Rect2i(Vector2i(c - size * 0.5 * ratio), Vector2i(size * ratio))).save_png("%s/%s.png" % [_out, tag])
	print("SHOT ", tag)


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(1).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	gm.set("selected_spiritual", "hucum")
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(150)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(60)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	var hud: CanvasLayer = null
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		if l.name == "HUD":
			hud = l
		(l as CanvasLayer).visible = false
	var player := main.get_node("Player") as Node2D
	player.global_position = Vector2(1620, 610)
	player.set("item_shield_hp", player.get("item_shield_max"))
	var rp := (load("res://scenes/remote_player.tscn") as PackedScene).instantiate() as Node2D
	rp.set("peer_id", 5)
	rp.set("character_id", 7)
	main.add_child(rp)
	rp.global_position = player.global_position + Vector2(60, 8)
	rp.set("_target_position", rp.global_position)
	await _wait(40)
	print("HUCUM once hiz=", player.call("get_effective_move_speed"), " aralik=", player.call("get_attack_interval_mult"))
	player.call("_try_spirit_skill")
	(load("res://scripts/fx_spirit_hucum.gd") as GDScript).call("apply_to", rp, false)
	print("HUCUM sonra hiz=", player.call("get_effective_move_speed"), " aralik=", player.call("get_attack_interval_mult"), " durum=", player.get("spirit_state"))
	var at := {3: "a1", 9: "a2", 18: "a3", 40: "a4", 46: "a5", 52: "a6", 58: "a7"}
	for f in 60:
		await process_frame
		if at.has(f):
			await _shot(player, at[f])
	Input.action_press("move_left")
	for f in 40:
		await process_frame
		if f == 22 or f == 36:
			await _shot(player, "k%d" % f)
	Input.action_release("move_left")
	hud.visible = true
	await _wait(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "/hud.png")
	await _wait(520)
	print("HUCUM bitince fx=", get_nodes_in_group(&"fx_spirit_hucum").size(), " hiz=", player.call("get_effective_move_speed"), " durum=", player.get("spirit_state"))
	print("SHOT bitti")
	quit(0)
