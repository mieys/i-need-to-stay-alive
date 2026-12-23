extends SceneTree

const VIEW := "res://tools/proto_20261223/yumurta_acilis/yumurta_ac.gd"


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	var dir: String = OS.get_environment("YUMURTA_DIR")
	root.get_node("MusicManager").set("process_mode", Node.PROCESS_MODE_DISABLED) if root.has_node("MusicManager") else null
	var MP: GDScript = load("res://scripts/meta_progress.gd")
	MP.set_debug_open(false)
	MP.set_unlock_all(false)
	var tmp: String = dir.path_join("_meta.cfg")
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
	await _frames(60)
	var movie: bool = OS.get_environment("YUMURTA_FILM") == "1"
	var n: int = 0
	for q: Array in [["dovuscu", true, "BİR DAHA"], ["cin", true, "BİR DAHA"], ["ayi", false, "KIYMIK YETMİYOR"], ["peri", true, "BİR DAHA"], ["araknea", true, "BİR DAHA"], ["slime", true, "BİR DAHA"]]:
		if movie and n >= 3:
			break
		seed(41 + n)
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var v: Control = (load(VIEW) as GDScript).new()
		layer.add_child(v)
		print("BASLA ", q[0], " ", Engine.get_process_frames())
		v.call("setup", q[0], 4 + n, 13, q[1], q[2], 150)
		if movie:
			await _frames(290)
		else:
			v.set_process(false)
			var times: Array = [0.4, 0.98, 1.45, 1.7, 1.95, 2.5, 2.75, 2.9, 3.1, 4.2] if n == 0 else [4.2]
			var t: float = 0.0
			for at: float in times:
				while t < at - 0.001:
					v.call("_process", 1.0 / 60.0)
					t += 1.0 / 60.0
				await _frames(2)
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				img.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
				img.save_png(dir.path_join("%s_%03d.png" % [q[0], int(at * 100)]))
				print("SHOT ", q[0], " ", at)
		layer.queue_free()
		await _frames(20 if movie else 2)
		n += 1
	MP.set_path_override("")
	print("BITTI")
	quit()
