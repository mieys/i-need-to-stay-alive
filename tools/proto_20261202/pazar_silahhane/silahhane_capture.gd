extends SceneTree

## PAZAR SİLAH & KALKAN BÖLMESİ prototip çekimi (2026-12-02, oyuna bağlı DEĞİL): ŞU AN + A-C (silahhane_proto.gd).
## Gerçek SP main.tscn + gerçek pazar ekranı (level_market_screen.gd). Teklifler sabit: 2 silah + 2 kalkan + 6 eşya (ŞU AN'da bugünkü gibi
## 2 silah + 1 kalkan + 3 eşya tek EŞYALAR listesinde karışık). Seçili = ilk silah (önizleme SİLAH göstersin).
## Kullanım: powershell -ExecutionPolicy Bypass -File tools/proto_20261202/pazar_silahhane/silahhane_run.ps1 ; python -I ozet.py

const CHAR_ID := 2
const LEVEL := 13
const VARIANTS := ["SU_AN", "A", "B", "C"]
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
		d = ProjectSettings.globalize_path("res://tools/proto_20261202/pazar_silahhane/out")
	DirAccess.make_dir_recursive_absolute(d)
	return d


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() != 1920:
		img.resize(1920, 1080, Image.INTERPOLATE_BILINEAR)
	img.save_png(_out().path_join(name))
	print("SHOT %s" % name)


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
	p.global_position += Vector2(40, 170)
	var Logic: GDScript = load("res://scripts/weapon_shop_logic.gd")
	(load("res://scripts/meta_progress.gd") as GDScript).call("set_unlock_all", true)
	GM.gold = 99999
	GM.call("add_weapon_shards", 999 - int(GM.weapon_shards))
	Logic.call("buy_weapon", p, "fire_staff")
	p.set("max_item_slots", 9)
	for key: String in ["kanli_yakut", "ceviklik_yuzugu"]:
		p.call("buy_item", key)
	GM.set("game_time", 1350.0)
	GM.gold = 1480
	GM.call("add_weapon_shards", 24 - int(GM.weapon_shards))
	p.set("level", LEVEL)
	await _wait(1.0)

	var M: GDScript = load("res://scripts/level_market.gd")
	var Proto: GDScript = load("res://tools/proto_20261202/pazar_silahhane/silahhane_proto.gd")
	var MarketScreenScript: GDScript = load("res://scripts/level_market_screen.gd")
	seed(4242)
	var base: Dictionary = M.call("open_offers", p)
	var cand: Dictionary = M.call("candidates", p)
	seed(77)
	var ws: Array = (cand["weapon"] as Array).duplicate()
	ws.shuffle()
	var ss: Array = (cand["shield"] as Array).duplicate()
	ss.shuffle()
	var goods: Array = (base["items"] as Array).filter(func(e: Dictionary) -> bool: return str(e["type"]) == "item")
	var pool: Array = (cand["part"] as Array) + (cand["epic"] as Array) + (cand["legendary"] as Array)
	pool.shuffle()
	var keys: Array = goods.map(func(e: Dictionary) -> String: return str(e["key"]))
	for e: Dictionary in pool:
		if goods.size() >= 6:
			break
		if not keys.has(str(e["key"])):
			goods.append(e)
			keys.append(str(e["key"]))
	var less: Callable = func(a: Dictionary, b: Dictionary) -> bool: return bool(M.call("_offer_less", a, b))
	goods.sort_custom(less)
	var arms: Array = [ws[0], ws[1], ss[0], ss[1]]
	var now_items: Array = [ws[0], ws[1], ss[0]] + goods.slice(0, 3)
	now_items.sort_custom(less)
	var proto_items: Array = arms + goods
	print("VERI silah=", ws.slice(0, 2).map(func(e: Dictionary) -> String: return str(e["key"])),
		" kalkan=", ss.slice(0, 2).map(func(e: Dictionary) -> String: return str(e["key"])),
		" esya=", keys.slice(0, 6), " gelistirme=", (base["upgrades"] as Array).size())
	paused = true

	## Madde 877 doğrulama: oyundaki gerçek sekmeli pazar (prototip yok), her sekme ayrı çekim.
	if OS.get_environment("PAZAR_SILAH_GERCEK") == "1":
		seed(4242)
		var real: CanvasLayer = MarketScreenScript.new()
		real.set("player_ref", p)
		real.set("level", LEVEL)
		real.set("offers", M.call("open_offers", p))
		main.add_child(real)
		await _wait(1.2)
		var rv: Control = real.get("view")
		for sec: String in ["arms", "items", "upgrades"]:
			rv.call("_set_tab", sec)
			await _wait(0.9)
			print("VERI sekme=%s odak=%s pazar=%s" % [sec, rv.get("_focus"), (rv.get_node("Market") as Control).size])
			await _shot("gercek_%s.png" % sec)
		quit()
		return

	var only: String = OS.get_environment("PAZAR_SILAH_ONLY")
	for v: String in VARIANTS:
		if only != "" and v != "SU_AN" and not only.split(",").has(v):
			continue
		var items: Array = now_items if v == "SU_AN" else proto_items
		var offers: Dictionary = {"upgrades": (base["upgrades"] as Array).duplicate(true), "items": items.duplicate(true)}
		var screen: CanvasLayer = MarketScreenScript.new()
		screen.set("player_ref", p)
		screen.set("level", LEVEL)
		screen.set("offers", offers)
		main.add_child(screen)
		await process_frame
		var view: Control = screen.get("view")
		var pick_i: int = 0
		for k in items.size():
			if str((items[k] as Dictionary)["type"]) == "weapon":
				pick_i = k
				break
		view.call("_select", "items", pick_i)
		await process_frame
		if v != "SU_AN":
			Proto.call("apply", v, view)
		await _wait(0.3)
		Proto.call("post", v, view)
		var mw: Control = view.get_node_or_null("Market")
		if mw:
			print("VERI %s pazar boyu=%s (hedef 1300x720)" % [v, mw.size])
		await _wait(0.8)
		await _shot("%s.png" % v)
		screen.queue_free()
		await _wait(0.3)
	quit()
