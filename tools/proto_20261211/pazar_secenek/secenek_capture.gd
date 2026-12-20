extends SceneTree

## Pazar silah geliştirmesi: 3 seçenek ayrıntı panelinde (madde 1165). secimsiz.png / secili.png / alindi.png + VERI taşma satırları.

const CHAR_ID := 2
const LEVEL := 13
var GM: Node = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _out() -> String:
	var d: String = OS.get_environment("PAZAR_SILAH_DIR")
	if d == "":
		d = ProjectSettings.globalize_path("res://tools/proto_20261211/pazar_secenek/out")
	DirAccess.make_dir_recursive_absolute(d)
	return d


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_BILINEAR)
	img.save_png(_out().path_join(name))
	print("SHOT %s" % name)


func _fit(view: Control, tag: String) -> void:
	var dbox: Control = view.get("_detail_box")
	var room: float = 720.0 - 32.0
	print("VERI %s ayrinti=%s oda=%s tasma=%s" % [tag, dbox.get_combined_minimum_size().y, room, dbox.get_combined_minimum_size().y - room])


func _run() -> void:
	await process_frame
	GM = root.get_node("GameManager")
	AudioServer.set_bus_mute(0, true)
	root.get_node("NetworkManager").call("disconnect_from_room")
	root.get_node("UISound").set("show_fps", false)
	GM.call("reset")
	GM.set("selected_char_id", CHAR_ID)
	GM.set("selected_character", (load("res://scripts/characters.gd") as GDScript).call("get_def", CHAR_ID).get("skill", 1))
	GM.set("selected_start_weapon", "uzunkilic")
	GM.set("selected_pet", "kirpi")
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await _wait(2.5)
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
	var p: Node2D = main.get_node_or_null("Player") as Node2D
	var Logic: GDScript = load("res://scripts/weapon_shop_logic.gd")
	(load("res://scripts/meta_progress.gd") as GDScript).call("set_unlock_all", true)
	GM.call("add_weapon_shards", 999 - int(GM.weapon_shards))
	Logic.call("buy_weapon", p, "makineli")
	GM.gold = 1480
	GM.call("add_weapon_shards", 60 - int(GM.weapon_shards))
	p.set("level", LEVEL)
	await _wait(1.0)
	var M: GDScript = load("res://scripts/level_market.gd")
	var MarketScreenScript: GDScript = load("res://scripts/level_market_screen.gd")
	seed(4242)
	var ups: Array = []
	for slot in (GM.get("owned_weapons") as Array).size():
		var wkey: String = str((GM.get("owned_weapons")[slot] as Dictionary).get("key", ""))
		ups.append({"type": "wupgrade", "slot": slot, "index": Logic.call("wupgrade_next_index", slot), "wkey": wkey})
	var offers: Dictionary = M.call("open_offers", p)
	offers["upgrades"] = ups
	paused = true
	var screen: CanvasLayer = MarketScreenScript.new()
	screen.set("player_ref", p)
	screen.set("level", LEVEL)
	screen.set("offers", offers)
	main.add_child(screen)
	await _wait(1.0)
	var view: Control = screen.get("view")
	view.call("_set_tab", "upgrades")
	for i in ups.size():
		view.call("_select", "upgrades", i)
		await _wait(0.6)
		_fit(view, "silah%d %s" % [i, ups[i]["wkey"]])
		print("VERI secenek ", M.call("stat_opts", ups[i]))
		await _shot("secimsiz_%d.png" % i)
	view.call("_select", "upgrades", ups.size() - 1)
	view.call("pick_opt", "upgrades", ups.size() - 1, 1)
	await _wait(0.6)
	_fit(view, "secili")
	await _shot("secili.png")
	var bb: Button = view.find_child("BuyButton", true, false)
	bb.pressed.emit()
	await _wait(0.8)
	await _shot("alindi.png")
	var ench: Dictionary = (GM.get("owned_weapons")[ups.size() - 1] as Dictionary).get("enchant", {})
	print("VERI alinan picks=", ench.get("picks", []), " ekran=", root.find_children("WeaponStatPicker", "", true, false).size())
	quit()
