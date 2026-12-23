extends "res://tools/proto_20261223/sandik_oyun/cek.gd"


func _gpu(n: String) -> void:
	var vp: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await _wait(0.3)
	var v: Array = []
	for i in 90:
		await process_frame
		v.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	v.sort()
	print("KONTROL gpu ms ", n, " = ", snappedf(v[45], 0.01))


func _blur_of(n: Node) -> Control:
	return n.find_child("BgBlur", true, false) as Control


func _ab(n: Node, ad: String) -> void:
	var b: Control = _blur_of(n)
	if b == null:
		print("KONTROL bulanik yok: ", ad)
		return
	await _shot(ad)
	await _gpu(ad + " bulanik")
	b.visible = false
	await _gpu(ad + " duz")
	b.visible = true


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("SANDIK_DIR")
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 2)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	await _wait(3.0)
	var main: Node = current_scene
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(2.5)
	gm.set("gold", 1240)
	gm.set("pending_chest_gold", {"normal": [156], "elite": []})
	main.call("debug_open_chest", false)
	await _wait(4.0)
	var chest: Node = null
	for c in main.get_children():
		if c.scene_file_path.ends_with("chest_menu.tscn"):
			chest = c
	await _ab(chest, "b1_sandik")
	chest.call("_close")
	await _wait(0.5)
	main.call("_try_open_level_market")
	await _wait(1.5)
	var market: Node = main.get("_active_market_screen")
	await _ab(root, "b2_dukkan")
	market.call("close")
	await _wait(0.8)
	print("KONTROL kapaninca bulanik kaldi mi=", _blur_of(root) != null)
	var tm: Node = (load("res://scripts/traveling_merchant.gd") as GDScript).new()
	var scr: Node = (load("res://scripts/merchant_shop_screen.gd") as GDScript).new()
	main.add_child(scr)
	scr.call("setup", get_first_node_in_group("player"), tm.call("_generate_stock"), null)
	await _wait(0.8)
	await _ab(scr, "b3_tuccar")
	tm.free()
	print("BITTI")
	quit()
