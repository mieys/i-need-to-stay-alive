extends SceneTree

var _dir: String = OS.get_environment("BC_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 5
	gm.selected_character = 16
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var bg := ColorRect.new()
	bg.color = Color8(104, 142, 66)
	bg.size = Vector2(8000, 8000)
	bg.z_index = -10
	scene.add_child(bg)
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	scene.add_child(player)
	player.global_position = Vector2(3000, 3000)
	player.set_physics_process(false)
	var puppet: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	puppet.scale = Vector2(0.5, 0.5)
	scene.add_child(puppet)
	puppet.call("setup", 78, 5, "Dost")
	puppet.call("snap_to_network_position", Vector2(3110, 3000))
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	scene.add_child(cam)
	cam.global_position = Vector2(3055, 2985)
	cam.make_current()
	await _wait(0.3)
	var keys: Array = ["uzunkilic", "fire_staff", "crossbow"]
	gm.owned_weapons.clear()
	for w: Variant in player.owned_weapon_nodes:
		if is_instance_valid(w):
			w.queue_free()
	player.owned_weapon_nodes.clear()
	for k: String in keys:
		var w: Node2D = (load("res://scenes/weapon_%s.tscn" % {"uzunkilic": "uzunkilic", "fire_staff": "fire", "crossbow": "crossbow"}[k]) as PackedScene).instantiate()
		w.set_meta("shop_key", k)
		player.add_child(w)
		player.owned_weapon_nodes.append(w)
		gm.owned_weapons.append({"key": k, "enchant": {}})
		root.get_node("GameManager")
	if player.has_method("_update_weapon_positions"):
		player.call("_update_weapon_positions")
	var slots: Array = puppet.WEAPON_ICON_SLOTS
	for i in 3:
		var pw: Node2D = player.owned_weapon_nodes[i]
		pw.set("_target_local_offset", slots[i])
		player.call("_apply_enchant_to_weapon", i)
	puppet.call("update_weapon_visuals", keys)
	await _wait(0.3)
	var tiers: Array = [2, 3, 5]
	for i in 3:
		var e: Dictionary = gm.owned_weapons[i]["enchant"]
		e["ups"] = [[0], [0], [0, 1, 2, 3]][i]
		if i == 1:
			e["ups"] = [0]
		player.apply_enchant_choice([{"type": "step", "slot": 0, "up": 0}, {"type": "step", "slot": 1, "up": 1}, {"type": "final", "slot": 2}][i])
		print("kademe ", i, " ", player.owned_weapon_nodes[i].get("enchant_glow_tier"))
		puppet.call("play_weapon_ascend", i, tiers[i])
	puppet.call("_apply_enchant_glows", tiers)
	var t0: int = Time.get_ticks_msec()
	for n in 22:
		while Time.get_ticks_msec() - t0 < 300 + n * 70:
			await process_frame
		await _snap("f_%02d" % n)
	quit(0)
