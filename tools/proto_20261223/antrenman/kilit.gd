extends SceneTree

var _dir: String = ProjectSettings.globalize_path("res://").path_join("tools/proto_20261223/antrenman/out")


func _initialize() -> void:
	create_timer(80.0).timeout.connect(func() -> void: quit(1))
	_run.call_deferred()


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for _i in range(3):
		await process_frame
	var sc: Control = scene.get("_desk").get("_showcase")
	while not bool(sc.call("is_ready_world")) or sc.call("demo_player") == null:
		await process_frame
	var cam: Camera2D = sc.get("_cam")
	var sheet := Image.create(1600, 4 * 187, false, Image.FORMAT_RGBA8)
	var row: int = 0
	for it: Array in [[9, "skill"], [1, "skill2"], [5, "skill2"]]:
		var old: Variant = sc.call("demo_main")
		sc.call("show_demo", it[0], "skill", it[1])
		while sc.call("demo_main") == null or sc.call("demo_main") == old:
			await process_frame
		var lo := Vector2.INF
		var hi := -Vector2.INF
		var dev: float = 0.0
		var bars: Dictionary = {}
		var col: int = 0
		var worst: float = 0.0
		var t0: int = Time.get_ticks_msec()
		var last_u: int = Time.get_ticks_usec()
		while Time.get_ticks_msec() - t0 < 7000:
			await RenderingServer.frame_post_draw
			var p: Node2D = sc.call("demo_player")
			var at: Vector2 = p.global_position
			lo = lo.min(at)
			hi = hi.max(at)
			dev = maxf(dev, (cam.global_position - at - Vector2(32, -18)).length())
			var im: Image = (sc.get("_vp") as SubViewport).get_texture().get_image()
			var bx: int = -1
			for y in range(0, im.get_height(), 2):
				for x in range(im.get_width()):
					var c0: Color = im.get_pixel(x, y)
					if absf(c0.r - 0.25) < 0.08 and absf(c0.g - 0.55) < 0.1 and c0.b > 0.85:
						bx = x
						break
				if bx >= 0:
					break
			if bx >= 0:
				bars[bx] = int(bars.get(bx, 0)) + 1
			var el: int = Time.get_ticks_msec() - t0
			if col < 4 and el > [1100, 1700, 2600, 4200][col]:
				var img: Image = root.get_texture().get_image()
				var k: float = img.get_width() / 1920.0
				var r: Rect2 = sc.get_global_rect()
				var c: Image = img.get_region(Rect2i(Rect2(r.position * k, r.size * k)))
				c.resize(400, 186, Image.INTERPOLATE_NEAREST)
				c.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(c, Rect2i(0, 0, 400, 186), Vector2i(col * 400, row * 187))
				col += 1
			await process_frame
		row += 1
		print("PROTO kilit ", it, " oyuncu ", lo, "..", hi, " en_buyuk_sapma=", dev, " cubuk_x=", bars, " genislik=", (sc.get("_vp") as SubViewport).size)
	sheet.save_png(_dir.path_join("kilit.png"))
	quit(0)
