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
	await _shot("simdi.png")
	var gizle: Array = ["CharacterCluster", "SkillBar", "GoldIndicator", "ReviveHearts", "XPBar", "EnvanterToggleButton", "DockFrame",
		"DockLegend", "DockDivider", "DockPet", "DockStats", "DockStatsToggle", "ShopConsole", "EvoUpgrade", "LeftConsole", "SoulTab", "ShardIndicator", "BottomBar"]
	for nn: String in gizle:
		var c: CanvasItem = hud.get_node_or_null(nn) as CanvasItem
		if c:
			c.modulate.a = 0.0
			c.self_modulate.a = 0.0
	for c in hud.get_children():
		if c is CanvasItem and c.name.begins_with("StatusBar"):
			(c as CanvasItem).modulate.a = 0.0
	for vl in hud.find_children("ValueLayer", "", true, false):
		if vl is CanvasLayer:
			(vl as CanvasLayer).visible = false
		elif vl is CanvasItem:
			(vl as CanvasItem).visible = false
	for bn in ["dock_hp_bar", "dock_shield_bar"]:
		var bar: CanvasItem = hud.get(bn) as CanvasItem
		if bar:
			bar.visible = false
	await _wait(1.5)
	await _shot("taban.png")
	main.call("_show_level_up_screen", 12)
	await _wait(1.0)
	await _shot("seviye.png")
	_doku()
	print("BITTI")
	quit(0)


func _kaydet(ad: String, t: Texture2D) -> void:
	if t == null:
		print("DOKU YOK ", ad)
		return
	var img: Image = t.get_image()
	if img.is_compressed():
		img.decompress()
	img.save_png(_dir.path_join("doku/%s.png" % ad))
	print("DOKU ", ad, " ", img.get_size())


func _doku() -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("doku"))
	var def: Dictionary = (load("res://scripts/characters.gd") as GDScript).call("get_def", 2)
	for k in ["passive_icon", "skill_icon", "skill2_icon", "skill3_icon"]:
		_kaydet(k, load(str(def[k])) as Texture2D)
	_kaydet("ruhani", load(str((load("res://scripts/spiritual_skills.gd") as GDScript).call("get_def", "can").get("icon"))) as Texture2D)
	var items: GDScript = load("res://scripts/items.gd")
	var n: int = 0
	for k in (items.get("DEFS") as Dictionary).keys():
		if int(items.call("kademe", str(k))) == 3 and n < 8:
			_kaydet("esya_%d" % n, items.call("icon", str(k)))
			n += 1
	var w: GDScript = load("res://scripts/weapon_catalog.gd")
	for k in ["dagger", "uzunkilic", "yay", "fire_staff"]:
		_kaydet("silah_" + k, w.call("icon", k))
	_kaydet("evcil", (load("res://scripts/pet_catalog.gd") as GDScript).call("icon", "peri"))
	_kaydet("kalkan_kale", load(str((load("res://scripts/shield_enchant_defs.gd") as GDScript).get("ICONS")["shield_kale"])) as Texture2D)
	var pf: GDScript = load("res://scripts/portrait_face.gd")
	_kaydet("yuz", pf.call("face", 2, 24))
	_kaydet("yuz_bg", pf.call("background", 2, 24))
	_kaydet("parca", load("res://assets/pickups/weapon_shard/shard_icon.png"))
	var ca: GDScript = load("res://scripts/chest_art.gd")
	for e in [false, true]:
		var at := AtlasTexture.new()
		at.atlas = ca.call("sheet", e)
		at.region = Rect2(int(ca.get("FRAME_CLOSED")) * int(ca.get("FRAME_PX")) + 3, 7, 27, 24)
		_kaydet("sandik_elit" if e else "sandik", at)
	for r in ["res://assets/ui/kit/hud_icon_bag.png", "res://assets/ui/kit/hud_icon_shop.png", "res://assets/ui/kit/hud_evo_arrow_temel.png", "res://assets/ui/kit/hud_evo_arrow_final.png"]:
		_kaydet(r.get_file().get_basename(), load(r))
