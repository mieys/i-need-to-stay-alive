extends SceneTree

var _dir: String = ""


class FakeAlly extends Node2D:
	var peer_id: int = 0
	var player_name: String = ""
	var char_id: int = 0
	var health: float = 100.0
	var max_health: float = 100.0
	var item_shield_max: float = 0.0
	var item_shield_hp: float = 0.0
	var is_dead: bool = false
	var is_downed: bool = false
	var match_damage_dealt: float = 0.0


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.save_png(_dir.path_join(n))
	print("SHOT ", n)


func _rects(node: Node, depth: int) -> void:
	for c in node.get_children():
		if c is Control and (c as Control).is_visible_in_tree():
			var xf: Transform2D = (c as Control).get_global_transform_with_canvas()
			print("GEO %s%s %s %s" % ["  ".repeat(depth), c.name, xf.origin.round(), ((c as Control).size * xf.get_scale()).round()])
		if depth < 1 or c is CanvasLayer:
			_rects(c, depth + 1)


func _run() -> void:
	await process_frame
	_dir = OS.get_environment("HUDA_DIR")
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	gm.call("reset")
	gm.set("selected_char_id", 2)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).call("get_def", 2).get("skill", 1))
	gm.set("selected_pet", "peri")
	gm.set("selected_spiritual", "can")
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	await _wait(3.0)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait(1.0)
	var main: Node = current_scene
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	for n in main.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.ends_with("house_intro.gd"):
			n.set_process(false)
	await _wait(2.0)
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	var player: Node2D = get_first_node_in_group("player") as Node2D
	player.global_position += Vector2(40, 170)
	gm.set("owned_items", [{"key": "ruzgar_eldiveni"}, {"key": "anka_kusunun_kalbi"}, {"key": "zaman_kiran"}])
	gm.set("shield_enchant", "shield_kale")
	var weapons: Array = gm.get("owned_weapons")
	for k in ["uzunkilic", "yay", "fire_staff"]:
		if weapons.size() < 3 and not bool(gm.call("owns_weapon", k)):
			weapons.append((load("res://scripts/enchant_defs.gd") as GDScript).call("new_weapon_entry", k, 1, 0))
			player.call("buy_weapon_copy", k, 1)
	for i in weapons.size():
		(weapons[i] as Dictionary)["level"] = [3, 1, 5][i % 3]
	print("SILAH ", weapons.map(func(w): return w.get("key")))
	var allies: Array = [["Mira", 10, 412.0, 520.0, 180.0, 240.0], ["Kerem", 5, 160.0, 610.0, 0.0, 0.0]]
	for i in allies.size():
		var a := FakeAlly.new()
		a.peer_id = 1000 + i
		a.player_name = allies[i][0]
		a.char_id = allies[i][1]
		a.health = allies[i][2]
		a.max_health = allies[i][3]
		a.item_shield_hp = allies[i][4]
		a.item_shield_max = allies[i][5]
		main.add_child(a)
		a.add_to_group("remote_players")
		a.global_position = player.global_position + Vector2(-260 + 520 * i, -120)
	player.set("level", 12)
	gm.set("gold", 1240)
	gm.call("add_weapon_shards", 3)
	var hud: Node = main.get_node("HUD")
	hud.call("update_level", 12)
	hud.call("update_xp", 62.0, 100.0)
	player.set("evo_points", 1)
	await _wait(1.5)
	player.call("set_mana_shield", true)
	player.set("_temp_speed_boost_timer", 7.0)
	player.set("_enemy_burn_timer", 3.0)
	await _wait(1.0)
	_rects(hud, 0)
	await _shot("1_dolu.png")
	player.set("health", player.get("max_health") * 0.22)
	hud.call("update_health", player.get("health"), player.get("max_health"))
	player.call("set_mana_shield", false)
	player.set("evo_points", 0)
	player.set("_temp_speed_boost_timer", 7.0)
	player.set("_enemy_burn_timer", 3.0)
	gm.set("max_revives", 3)
	hud.call("update_level", 128)
	for ic in ["skill_icon", "skill3_icon"]:
		hud.get(ic).set_process(false)
	await _wait(0.25)
	await _shot("2_dusuk.png")
	var rh: Node = hud.get("revive_hearts")
	rh.call("set_revives", 2)
	rh.set_process(false)
	rh.set("_dock_text", "4:12")
	rh.set("_regen_left", 60.0)
	rh.queue_redraw()
	hud.set_process(false)
	hud.get("skill_icon").update_state(0.4, false, 5.2, 0.0)
	hud.get("skill2_icon").set_charges(2, 3, 0.5)
	hud.get("skill3_icon").set_locked_level(6)
	hud.get("spirit_icon").update_state(0.7, false, 27.0, 0.0)
	hud.get("dock_shield_bar").call("set_split", 0.4)
	hud.get("dock_shield_bar").call("set_values", 0.7, "150/150 +40")
	await _wait(0.8)
	await _shot("3_bekleme.png")
	hud.set_process(true)
	print("BITTI")
	quit(0)
