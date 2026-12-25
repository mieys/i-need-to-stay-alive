extends SceneTree

var _dir: String = OS.get_environment("YUMURTA_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(n: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.resize(int(img.get_width() * 1080.0 / img.get_height()), 1080, Image.INTERPOLATE_LANCZOS)
	img.save_png(_dir.path_join("oyun_" + n + ".png"))
	print("SHOT ", n, " ", img.get_size())


func _run() -> void:
	await process_frame
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	MP.set_debug_open(false)
	MP.set_unlock_all(false)
	for phone: bool in [false]:
		load("res://scripts/mobile_ui.gd").set("enabled", phone)
		var tmp: String = _dir.path_join("_meta.cfg")
		var cfg := ConfigFile.new()
		cfg.set_value("meta", "shards", 475)
		cfg.set_value("meta", "total_earned", 900)
		cfg.set_value("unlocked", "pet", ["paskalya", "damla"])
		cfg.save(tmp)
		MP.set_path_override(tmp)
		var shop: CanvasLayer = (load("res://scripts/soul_shop_screen.gd") as GDScript).new()
		shop.set("_page", "pet")
		shop.set("_sel", {"pet": MP.PET_EGG})
		root.add_child(shop)
		await _frames(50)
		shop.call("_on_buy_pressed", "pet", MP.PET_EGG)
		shop.call("_on_buy_pressed", "pet", MP.PET_EGG)
		var v: Node = shop.get("_egg_view")
		var tag: String = "telefon" if phone else "masa"
		v.set_process(false)
		while float(v.get("_t")) < 2.9:
			v.call("_process", 1.0 / 60.0)
		await _shot(tag + "_patlama")
		for key: String in (["araknea"] if phone else ["fok", "baykus", "kaplumbaga", "penguen", "slime", "ayi"]):
			shop.call("_drop_egg_view")
			var w: Node = (load("res://scripts/egg_open_view.gd") as GDScript).new()
			w.layer = 96
			shop.add_child(w)
			w.call("setup", key, 5, 17, 150, "KIYMIK YETMİYOR" if key == "ari" else "", phone)
			while float(w.get("_t")) < 3.8:
				w.call("_process", 1.0 / 60.0)
			await _shot(tag + "_" + key)
			w.free()
		shop.call("_on_egg_closed")
		await _frames(70)
		await _shot(tag + "_kapandi")
		shop.free()
		await _frames(2)
	print("BITTI")
	quit()
