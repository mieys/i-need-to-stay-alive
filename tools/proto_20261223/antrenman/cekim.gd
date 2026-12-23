extends SceneTree

var _dir: String = ProjectSettings.globalize_path("res://").path_join("tools/proto_20261223/antrenman/out")


func _initialize() -> void:
	create_timer(200.0).timeout.connect(func() -> void: quit(1))
	_run.call_deferred()


func _tex(path: String) -> ImageTexture:
	return ImageTexture.create_from_image(Image.load_from_file(path))


func _patched(base: PackedScene, n: String) -> PackedScene:
	var h: Node = base.instantiate()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join(n + ".json")))
	var order: Array = ["Ground_grass.tsx", "exterior.tsx", "spots_lianas.tsx", "Objects.tsx", "Flowers.tsx", "sade ağaç ve taş.tsx"]
	var w: int = int(d["w"])
	for path: String in d["cells"]:
		var l := h.get_node_or_null(path) as TileMapLayer
		if l == null:
			print("PROTO katman yok ", path)
			continue
		l.clear()
		var arr: Array = d["cells"][path]
		for i in range(arr.size()):
			var raw: int = int(arr[i])
			if raw == 0:
				continue
			var g: int = raw & 0x0FFFFFFF
			var fg: int = 0
			var src_name: String = ""
			for t: Array in d["tilesets"]:
				if int(t[0]) <= g and int(t[0]) > fg:
					fg = int(t[0])
					src_name = t[1]
			var sid: int = order.find(src_name)
			var src := l.tile_set.get_source(sid) as TileSetAtlasSource
			var cols: int = src.texture.get_width() / 16
			var at := Vector2i((g - fg) % cols, (g - fg) / cols)
			if not src.has_tile(at):
				src.create_tile(at)
			l.set_cell(Vector2i(i % w, i / w), sid, at, 4096 if raw & 0x80000000 else 0)
	for part: Array in [["arka", 0], ["on", 30]]:
		var s := Sprite2D.new()
		s.name = "Proto_" + str(part[0])
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.texture = _tex(_dir.path_join("%s_%s.png" % [n, part[0]]))
		s.z_index = part[1]
		h.add_child(s)
		s.owner = h
	var ps := PackedScene.new()
	ps.pack(h)
	h.free()
	return ps


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.set("selected_char_id", 7)
	gm.set("selected_character", 7)
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for _i in range(3):
		await process_frame
	var sc: Control = scene.get("_desk").get("_showcase")
	while not bool(sc.call("is_ready_world")) or sc.call("demo_player") == null:
		await process_frame
	var base: PackedScene = load("res://scenes/antrenman_baked.tscn")
	var keep: Array = [base]
	for n: String in ["d", "e", "f"]:
		if n != "simdi":
			var ps: PackedScene = _patched(base, n)
			ps.take_over_path("res://scenes/antrenman_baked.tscn")
			keep.append(ps)
		var old: Variant = sc.call("demo_main")
		sc.call("show_demo", 1, "char", n)
		while sc.call("demo_main") == null or sc.call("demo_main") == old:
			await process_frame
		for t: float in [0.45, 2.6]:
			await create_timer(t).timeout
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			if n == "d" and t < 1.0:
				img.save_png(_dir.path_join("tam_ekran.png"))
			var k: float = img.get_width() / 1920.0
			var r: Rect2 = sc.get_global_rect()
			img.get_region(Rect2i(Rect2(r.position * k, r.size * k))).save_png(_dir.path_join("oyun_%s_%d.png" % [n, 0 if t < 1.0 else 1]))
	scene.queue_free()
	await process_frame
	await process_frame
	for n: String in ["d", "e", "f"]:
		var bg := Control.new()
		root.add_child(bg)
		current_scene = bg
		var ps2: PackedScene = _patched(base, n)
		ps2.take_over_path("res://scenes/antrenman_baked.tscn")
		keep.append(ps2)
		var shop: Node = (load("res://scripts/soul_shop_screen.gd") as GDScript).new()
		bg.add_child(shop)
		await process_frame
		shop.set("_page", "char")
		shop.call("_rebuild_list", true)
		var t0: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 12000:
			await process_frame
			var ss: Variant = shop.get("_showcase")
			if ss != null and ss.call("is_ready_world") and ss.call("demo_player") != null:
				break
		await create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_dir.path_join("dukkan_%s.png" % n))
		var ss2: Variant = shop.get("_showcase")
		print("PROTO dukkan ", n, " ", (ss2 as Control).get_global_rect() if ss2 != null else "onizleme yok")
		bg.queue_free()
		await process_frame
		await process_frame
	print("PROTO bitti")
	quit(0)
