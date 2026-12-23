extends "res://tools/proto_20261223/sandik_oyun/cek.gd"


func _tikla(c: Control) -> void:
	var p: Vector2 = c.get_global_transform_with_canvas() * (c.size * 0.5)
	for b in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = p
		ev.global_position = p
		ev.pressed = b
		root.push_input(ev, true)
		await _wait(0.1)


func _tus(k: Key) -> void:
	for b in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = b
		root.push_input(ev, true)
		await _wait(0.1)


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
	await _wait(2.0)
	gm.set("gold", 1240)
	var defs: Dictionary = (root.get_node("Items").get("DEFS") if root.has_node("Items") else (load("res://scripts/items.gd") as GDScript).get_script_constant_map()["DEFS"])
	var items: Array = []
	var say := {}
	for k in defs:
		var kd: int = int((defs[k] as Dictionary).get("kademe", 1))
		if int(say.get(kd, 0)) < 3:
			say[kd] = int(say.get(kd, 0)) + 1
			items.append({"key": k})
	gm.set("owned_items", items)
	var ed: GDScript = load("res://scripts/enchant_defs.gd")
	var w: Array = gm.get("owned_weapons")
	w.append(ed.call("new_weapon_entry", "yay", 1, 0, 10))
	main.call("_try_open_level_market")
	await _wait(1.2)
	var view: Control = (main.get("_active_market_screen") as Node).get("view")
	await _tus(KEY_I)
	await _wait(0.5)
	print("KONTROL I tusu sekme=", view.get("_tab"))
	var bag: Control = view.get("_bag")
	print("KONTROL sayfa boyu=", bag.size, " ic min=", bag.get_node("HeroChest").get_child(0).get_combined_minimum_size())
	await _shot("e1_envanter")
	var g0: int = gm.get("gold")
	var n0: int = (gm.get("owned_items") as Array).size()
	await _tikla(bag.get("_ch_sell_btn"))
	await _wait(0.3)
	print("KONTROL satis esya ", n0, "->", (gm.get("owned_items") as Array).size(), " altin ", g0, "->", gm.get("gold"))
	bag.call("_ch_select", "weapon", 1)
	await _wait(0.2)
	await _shot("e2_silah")
	await _tikla(bag.get("_ch_sell_btn"))
	await _wait(0.3)
	print("KONTROL silah sayisi=", (gm.get("owned_weapons") as Array).size(), " parcacik=", gm.get("weapon_shards"))
	await _tus(KEY_I)
	print("KONTROL I tekrar sekme=", view.get("_tab"), " HUD envanteri acik=", main.get_node("HUD").get("inventory_panel_instance").visible)
	gm.set("gold", 2600)
	view.call("refresh")
	view.call("_set_tab", "upgrades")
	await _wait(0.3)
	await _tikla(view.find_child("BuyShard", true, false))
	print("KONTROL parcacik alimi=", gm.get("weapon_shards"), " altin=", gm.get("gold"))
	await _shot("e3_gelistirme")
	print("BITTI")
	quit()
