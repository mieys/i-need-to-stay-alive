extends SceneTree

## Biyom derinlik (Y-sırası) yakalayıcı (2026-12-10): tek oyunculu Main'i YD_MAP haritasında açar, YD_LAYER katmanındaki (varsayılan
## saklanma çalılığı) nesne kümelerinden YD_COUNT tanesinin çevresine oyuncuyu koyar (arka / iç / ön / yan) ve ekranın ortasını kırpıp PNG yazar.
## Ortam: YD_MAP=col_ada, YD_LAYER="Orman parçaları/Saklanma Çalılığı", YD_COUNT=3, YD_CHAR=4, YD_DIR=<çıktı klasörü>, YD_ZOOM=3
## Çıktı: <YD_DIR>/<map>_<küme>_<konum>.png  +  "YD ..." satırları (küme sınırı, ayak y'si)

const KEEP_LAYER_SCRIPTS: Array = ["atmosphere_overlay.gd", "vision_fog.gd", "sun_clouds.gd"]

var _dir: String = OS.get_environment("YD_DIR")


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(1920, 1080)
	_run.call_deferred()


func _env(k: String, d: String) -> String:
	var v: String = OS.get_environment(k)
	return v if v != "" else d


func _hide_ui() -> void:
	for n in root.find_children("*", "CanvasLayer", true, false):
		var cl: CanvasLayer = n as CanvasLayer
		if cl.follow_viewport_enabled:
			continue
		var keep: bool = false
		var sc: Variant = cl.get_script()
		if sc != null:
			var p: String = str((sc as Script).resource_path)
			for k in KEEP_LAYER_SCRIPTS:
				if p.ends_with(k):
					keep = true
		if not keep and cl.visible:
			cl.visible = false


func _clusters(layer: TileMapLayer) -> Array:
	var cells: Dictionary = {}
	for c: Vector2i in layer.get_used_cells():
		cells[c] = true
	var seen: Dictionary = {}
	var out: Array = []
	for c: Vector2i in cells:
		if seen.has(c):
			continue
		var stack: Array[Vector2i] = [c]
		seen[c] = true
		var mn := c
		var mx := c
		var n: int = 0
		while not stack.is_empty():
			var p: Vector2i = stack.pop_back()
			n += 1
			mn = Vector2i(mini(mn.x, p.x), mini(mn.y, p.y))
			mx = Vector2i(maxi(mx.x, p.x), maxi(mx.y, p.y))
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = p + d
				if cells.has(q) and not seen.has(q):
					seen[q] = true
					stack.append(q)
		var tl: Vector2 = layer.to_global(layer.map_to_local(mn)) - Vector2(layer.tile_set.tile_size) * 0.5
		var br: Vector2 = layer.to_global(layer.map_to_local(mx)) + Vector2(layer.tile_set.tile_size) * 0.5
		out.append({"rect": Rect2(tl, br - tl), "n": n})
	return out


func _run() -> void:
	await process_frame
	var map_id: String = _env("YD_MAP", "col_ada")
	var layer_path: String = _env("YD_LAYER", "Orman parçaları/Saklanma Çalılığı")
	var count: int = int(_env("YD_COUNT", "3"))
	var char_id: int = int(_env("YD_CHAR", "4"))
	var zoom: float = float(_env("YD_ZOOM", "3"))
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	gm.call("reset")
	gm.set("selected_map", map_id)
	gm.set("selected_char_id", char_id)
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_character", chars.get_def(char_id).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0: int = Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	var mb: int = AudioServer.get_bus_index("Music")
	if mb >= 0:
		AudioServer.set_bus_mute(mb, true)
	t0 = Time.get_ticks_msec()
	while get_first_node_in_group("loading_overlay") != null and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	await _wait(1.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	var intro: Node = main.get_node_or_null("HouseInterior/HouseIntro")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _wait(1.5)
	var player: Node2D = main.get_node_or_null("Player") as Node2D
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	for e in get_nodes_in_group("enemies"):
		(e as Node).queue_free()
	## YD_BUYUT=1.35: sprite'ı evcil boyut bonusu gibi büyüt; YD_ESKI=1: görünen-ayak meta'sını sil (düzeltme öncesi sabit ayak davranışı).
	var buyut: float = float(_env("YD_BUYUT", "1"))
	if not is_equal_approx(buyut, 1.0):
		player.call("_set_pet_size_mult", buyut)
	if _env("YD_ESKI", "") != "" and player.has_meta(&"depth_base_anim_scale_y"):
		player.remove_meta(&"depth_base_anim_scale_y")
	var shield: Node = player.get_node_or_null("ShieldVisual")
	if shield is CanvasItem:
		(shield as CanvasItem).visible = false
	var harita: Node = main.get_node_or_null("Harita")
	var layer := harita.get_node_or_null(layer_path) as TileMapLayer if harita else null
	if layer == null:
		print("YD katman yok: ", layer_path)
		quit(1)
		return
	var cl: Array = _clusters(layer)
	var start: Vector2 = player.global_position
	cl.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["rect"] as Rect2).get_center().distance_to(start) < (b["rect"] as Rect2).get_center().distance_to(start))
	print("YD harita=%s katman=%s küme=%d" % [map_id, layer_path, cl.size()])
	var cam: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
	var feet_off: float = float((load("res://scripts/depth_occluders.gd") as GDScript).get_script_constant_map()["FEET_OFFSET"])
	var picked: int = 0
	for k in range(cl.size()):
		if picked >= count:
			break
		var r: Rect2 = cl[k]["rect"]
		if int(cl[k]["n"]) < int(_env("YD_MIN", "2")):
			continue
		var want_size: String = _env("YD_SIZE", "")
		if want_size != "" and "%dx%d" % [int(r.size.x), int(r.size.y)] != want_size:
			continue
		picked += 1
		var cx: float = r.get_center().x
		var root_y: float = _visual_root(layer, r)
		var spots: Dictionary = {
			"arka": Vector2(cx, r.position.y + 6.0),
			"ic": Vector2(cx, r.get_center().y),
			"alt_kenar": Vector2(cx, r.end.y - 4.0),
			"on_yakin": Vector2(cx, r.end.y + 3.0),
			"on": Vector2(cx, r.end.y + 10.0),
			"yan": Vector2(r.end.x + 2.0, r.end.y - 6.0),
		}
		if _env("YD_ROOT", "") != "":
			spots = {}
			for d: int in [-4, 0, 2, 4, 6, 9, 13]:
				spots["kok%+d" % d] = Vector2(cx, root_y + float(d))
		print("YD küme %d rect=%s hücre=%d kök_y=%.1f" % [picked, r, int(cl[k]["n"]), root_y])
		for key: String in spots:
			var feet: Vector2 = spots[key]
			player.global_position = feet - Vector2(0.0, feet_off)
			player.set("velocity", Vector2.ZERO)
			var atmo: Node = get_first_node_in_group("atmosphere")
			if atmo:
				atmo.call("debug_set_time", 150.0)
				atmo.call("debug_set_weather", 0)
			_hide_ui()
			if cam:
				cam.zoom = Vector2(zoom, zoom)
				cam.drag_horizontal_enabled = false
				cam.drag_vertical_enabled = false
				cam.reset_smoothing()
			await _wait(1.2)
			_hide_ui()
			await _wait(0.3)
			var img: Image = root.get_texture().get_image()
			var w: int = img.get_width()
			var h: int = img.get_height()
			var crop: Image = img.get_region(Rect2i(w / 2 - 300, h / 2 - 220, 600, 400))
			var path: String = _dir.path_join("%s_%d_%s.png" % [map_id, picked, key])
			crop.save_png(path)
			var vis_feet: float = NAN
			var an := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
			if an and an.sprite_frames:
				var ftex: Texture2D = an.sprite_frames.get_frame_texture(an.animation, an.frame)
				var fimg: Image = ftex.get_image() if ftex else null
				if fimg:
					if fimg.is_compressed():
						fimg.decompress()
					var u: Rect2i = fimg.get_used_rect()
					vis_feet = an.to_global(an.offset + Vector2(0.0, float(u.end.y) - float(fimg.get_height()) * 0.5)).y
			print("YD %s ayak=%s gerçek=%s görünen_ayak_y=%.1f anim=%s ölçek=%s" % [path, feet, player.global_position + Vector2(0.0, feet_off),
				vis_feet, an.animation if an else "-", an.global_scale if an else Vector2.ZERO])
	print("YD bitti")
	quit()


## Kümenin görünen en alt opak satırının dünya y'si (karonun dokusundan).
func _visual_root(layer: TileMapLayer, r: Rect2) -> float:
	var best: float = r.position.y
	var ts: TileSet = layer.tile_set
	for c: Vector2i in layer.get_used_cells():
		var center: Vector2 = layer.to_global(layer.map_to_local(c))
		if not r.has_point(center):
			continue
		var src := ts.get_source(layer.get_cell_source_id(c)) as TileSetAtlasSource
		if src == null or src.texture == null:
			continue
		var img: Image = src.texture.get_image()
		if img.is_compressed():
			img.decompress()
		var reg: Rect2i = src.get_tile_texture_region(layer.get_cell_atlas_coords(c))
		for y in range(reg.size.y - 1, -1, -1):
			var hit: bool = false
			for x in reg.size.x:
				if img.get_pixel(reg.position.x + x, reg.position.y + y).a > 0.1:
					hit = true
					break
			if hit:
				best = maxf(best, center.y - float(reg.size.y) * 0.5 + float(y) + 1.0)
				break
	return best


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame
