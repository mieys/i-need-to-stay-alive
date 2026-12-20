extends "res://tools/proto_20261115/kum_firtinasi/gorus_capture.gd"

func _kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join("oyun_%s.png" % ad))


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("KUM_DIR")
	AudioServer.set_bus_mute(0, true)
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	gm.set("selected_map", "bataklik_ada")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).call("get_def", 2).get("skill", 1))
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await _wait(4.0)
	var pl: Node = get_first_node_in_group(&"player")
	for n: Node in current_scene.find_children("*", "", true, false):
		if n.has_method("_do_exit_house") and bool(pl.get("is_indoors")):
			n.call("_do_exit_house")
			break
	await _wait(2.0)
	var atm: Node = get_first_node_in_group(&"atmosphere")
	var wade: Node = current_scene.get_node("WadeFx")
	var p2 := pl as Node2D
	p2.global_position = Vector2(1064, 1290)
	await _wait(0.6)
	print("SONUC kuru: islak=", atm.get("mud_wet"), " su=", wade.call("water_at", p2.global_position), " yavas=", pl.get("wade_slow_active"))
	await _kare("kuru")
	atm.call("debug_set_weather", 2)
	await _wait(9.0)
	await _kare("yari")
	print("SONUC yari: islak=", atm.get("mud_wet"))
	await _wait(10.0)
	print("SONUC tam: islak=", atm.get("mud_wet"), " su=", wade.call("water_at", p2.global_position), " yavas=", pl.get("wade_slow_active"), " batma_px=", pl.get("wade_sink_px"))
	await _kare("tam")
	var en_cok: int = 0
	var carpan: Dictionary = {}
	var t1: int = Time.get_ticks_msec()
	var cekildi: bool = false
	while Time.get_ticks_msec() - t1 < 28000:
		await _wait(0.3)
		p2.global_position = Vector2(1064, 1290)
		pl.set("health", pl.get("max_health"))
		var n: int = 0
		for e: Node in get_nodes_in_group("enemies"):
			if e.get("_wade_slow") == true:
				n += 1
				carpan[snappedf(float(e.get("_ew_sent_speed_mult")), 0.01)] = true
		en_cok = maxi(en_cok, n)
		if n >= 3 and not cekildi:
			cekildi = true
			await _kare("yaratik")
	print("SONUC yavaslayan yaratik en cok=", en_cok, " carpanlar=", carpan.keys(), " toplam=", get_nodes_in_group("enemies").size())
	print("SHOT tamam")
	quit(0)
