extends SceneTree

## Biyom derinlik taraması (2026-12-10): tek oyunculu Main'i YD_MAP haritasında açar; süsleme katmanlarındaki her nesne kümesinin (bağlı hücreler)
## GÖRÜNEN tabanının hemen ÖNÜNE (ayak = taban + YD_PAY px) oyuncuyu koyar. Bu konumda hiçbir ön kopya karakterin üstüne çizilmemeli:
## ön kopya kökleri (DerinlikOnKatman / OtOnKatman) açıkken ve kapalıyken karakter dikdörtgeni karşılaştırılır; fark = yanlış Y-sırası.
## Sallanma kapalı (strength 0) ki iki kare aynı olsun. Ortam: YD_MAP, YD_CHAR=1, YD_PAY=2, YD_MAX=80 (katman başına), YD_DIR (hatalı kırpıntılar).
## Çıktı satırları: "YT katman=... küme=... taban=... fark=N" ve sonda katman özeti.

const KEEP_LAYER_SCRIPTS: Array = ["vision_fog.gd"]
const LAYERS: Array = [
	"Shader Eklenecek/Çalılar", "Shader Eklenecek/Çalılar1", "Shader Eklenecek/Animasyonsuz çalılar",
	"Shader Eklenecek/Kayalar 1", "Shader Eklenecek/Kayalar 2", "Shader Eklenecek/Kayalar 3",
	"Shader Eklenecek/Ağaç 0", "Shader Eklenecek/Ağaç 1", "Shader Eklenecek/Ağaç 2", "Shader Eklenecek/Ağaç 3",
	"Orman parçaları/Orman parçaları 3", "Orman parçaları/Saklanma Çalılığı",
]
const FRONT_NAMES: Array = ["DerinlikOnKatman", "OtOnKatman"]

var _dir: String = OS.get_environment("YD_DIR")
var _img_cache: Dictionary = {}


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _env(k: String, d: String) -> String:
	var v: String = OS.get_environment(k)
	return v if v != "" else d


func _hide_ui() -> void:
	for n in root.find_children("*", "CanvasLayer", true, false):
		var cl: CanvasLayer = n as CanvasLayer
		if cl.follow_viewport_enabled:
			continue
		if cl.visible:
			cl.visible = false


func _image_of(tex: Texture2D) -> Image:
	if not _img_cache.has(tex):
		var img: Image = tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_img_cache[tex] = img
	return _img_cache[tex]


## Hücrenin görünen en alt opak satırının dünya y'si (yoksa -INF).
func _cell_bottom(layer: TileMapLayer, c: Vector2i) -> float:
	var src := layer.tile_set.get_source(layer.get_cell_source_id(c)) as TileSetAtlasSource
	if src == null or src.texture == null:
		return -INF
	var img: Image = _image_of(src.texture)
	var reg: Rect2i = src.get_tile_texture_region(layer.get_cell_atlas_coords(c))
	var td: TileData = layer.get_cell_tile_data(c)
	var flip_v: bool = td != null and td.flip_v
	var top: float = layer.to_global(layer.map_to_local(c)).y - float(reg.size.y) * 0.5
	for i in range(reg.size.y):
		var y: int = i if flip_v else reg.size.y - 1 - i
		for x in reg.size.x:
			if img.get_pixel(reg.position.x + x, reg.position.y + y).a > 0.1:
				return top + float(reg.size.y - i if not flip_v else reg.size.y - i)
	return -INF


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
		var members: Array[Vector2i] = []
		while not stack.is_empty():
			var p: Vector2i = stack.pop_back()
			members.append(p)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = p + d
				if cells.has(q) and not seen.has(q):
					seen[q] = true
					stack.append(q)
		var bottom: float = -INF
		var bx: float = 0.0
		var minx: float = INF
		var maxx: float = -INF
		for m: Vector2i in members:
			var cp: Vector2 = layer.to_global(layer.map_to_local(m))
			minx = minf(minx, cp.x - 8.0)
			maxx = maxf(maxx, cp.x + 8.0)
			var b: float = _cell_bottom(layer, m)
			if b > bottom:
				bottom = b
				bx = cp.x
		if bottom > -INF:
			out.append({"bottom": bottom, "x": bx, "minx": minx, "maxx": maxx, "n": members.size(), "cell": members[0]})
	return out


func _set_fronts(visible: bool, only: String = "") -> void:
	for nm: String in FRONT_NAMES:
		if only != "" and nm != only:
			continue
		for n in root.find_children(nm, "", true, false):
			(n as CanvasItem).visible = visible


func _freeze_sway(n: Node) -> void:
	if n is CanvasItem:
		var m := (n as CanvasItem).material as ShaderMaterial
		if m != null and m.get_shader_parameter("strength") != null:
			m.set_shader_parameter("strength", 0.0)
	for c in n.get_children():
		_freeze_sway(c)


func _run() -> void:
	await process_frame
	var map_id: String = _env("YD_MAP", "col_ada")
	var char_id: int = int(_env("YD_CHAR", "1"))
	var pay: float = float(_env("YD_PAY", "2"))
	var max_per: int = int(_env("YD_MAX", "80"))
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
	var harita: Node = main.get_node_or_null("Harita")
	var cam: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
	var feet_off: float = float((load("res://scripts/depth_occluders.gd") as GDScript).get_script_constant_map()["FEET_OFFSET"])
	var an := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
	var shield: Node = player.get_node_or_null("ShieldVisual")
	print("YT harita=%s karakter=%d pay=%.1f" % [map_id, char_id, pay])
	for lp: String in LAYERS:
		var layer := harita.get_node_or_null(lp) as TileMapLayer
		if layer == null or layer.get_used_cells().is_empty():
			continue
		var cl: Array = _clusters(layer)
		var bad: int = 0
		var tested: int = 0
		var step: int = maxi(1, cl.size() / max_per)
		for i in range(0, cl.size(), step):
			var k: Dictionary = cl[i]
			var feet := Vector2(float(k["x"]), float(k["bottom"]) + pay)
			player.global_position = feet - Vector2(0.0, feet_off)
			player.set("velocity", Vector2.ZERO)
			for e in get_nodes_in_group("enemies"):
				(e as Node).queue_free()
			if shield is CanvasItem:
				(shield as CanvasItem).visible = false
			_hide_ui()
			if cam:
				cam.zoom = Vector2(3, 3)
				cam.drag_horizontal_enabled = false
				cam.drag_vertical_enabled = false
				cam.position_smoothing_enabled = false
				cam.limit_left = -10000000
				cam.limit_top = -10000000
				cam.limit_right = 10000000
				cam.limit_bottom = 10000000
				cam.reset_smoothing()
			var cur_cam: Camera2D = main.get_viewport().get_camera_2d()
			if cur_cam and cur_cam != cam:
				cur_cam.zoom = Vector2(3, 3)
				cur_cam.position_smoothing_enabled = false
				cur_cam.global_position = player.global_position
				cur_cam.reset_smoothing()
			await _wait(0.35)
			if tested == 0:
				print("YT kamera=%s oyuncu_kamerası_mı=%s" % [cur_cam.get_path() if cur_cam else "yok", cur_cam == cam])
			if (player.global_position + Vector2(0.0, feet_off)).distance_to(feet) > 3.0:
				continue
			_freeze_sway(harita)
			if an:
				an.pause()
				an.frame = 0
			_set_fronts(true)
			await _frames(4)
			var a: Image = root.get_texture().get_image()
			_set_fronts(false, "OtOnKatman")
			await _frames(2)
			var c: Image = root.get_texture().get_image()
			_set_fronts(false)
			await _frames(2)
			var b: Image = root.get_texture().get_image()
			_set_fronts(true)
			var vp: Viewport = main.get_viewport()
			var ct: Transform2D = player.get_global_transform_with_canvas() * player.global_transform.affine_inverse()
			if tested == 0:
				print("YT görüntü=%s düz=%s kanvas=%s" % [a.get_size(), vp.canvas_transform * feet, ct * feet])
			var top_y: float = feet.y - 40.0
			if an and an.sprite_frames:
				var ftex: Texture2D = an.sprite_frames.get_frame_texture(an.animation, an.frame)
				var fimg: Image = _image_of(ftex) if ftex else null
				if fimg:
					var u: Rect2i = fimg.get_used_rect()
					top_y = an.to_global(an.offset + Vector2(0.0, float(u.position.y) - float(fimg.get_height()) * 0.5)).y
			var p0: Vector2 = ct * Vector2(feet.x - 10.0, top_y)
			var p1: Vector2 = ct * Vector2(feet.x + 10.0, feet.y)
			var r0 := Rect2i(Vector2i(p0), Vector2i(p1 - p0))
			var d_ot: int = _diff(a, c, r0)
			var d_derin: int = _diff(c, b, r0)
			var diff: int = d_ot + d_derin
			tested += 1
			if diff > 6:
				bad += 1
				print("YT HATA katman=%s hücre=%s ayak=%s taban=%.1f hücre_sayısı=%d ot=%d derinlik=%d" % [lp, k["cell"], feet, float(k["bottom"]), int(k["n"]), d_ot, d_derin])
				if _dir != "" and bad <= 12:
					var w: int = a.get_width()
					var h: int = a.get_height()
					var fs: Vector2 = ct * feet
					var r := Rect2i(clampi(int(fs.x) - 120, 0, w - 240), clampi(int(fs.y) - 140, 0, h - 180), 240, 180)
					var pair := Image.create(480, 180, false, a.get_format())
					pair.blit_rect(a.get_region(r), Rect2i(0, 0, 240, 180), Vector2i.ZERO)
					pair.blit_rect(b.get_region(r), Rect2i(0, 0, 240, 180), Vector2i(240, 0))
					pair.save_png(_dir.path_join("%s_%s_%d.png" % [map_id, lp.get_file().replace(" ", "_"), bad]))
		print("YT ÖZET katman=%s küme=%d denenen=%d hatalı=%d" % [lp, cl.size(), tested, bad])
	print("YT bitti")
	quit()


func _diff(a: Image, b: Image, r: Rect2i) -> int:
	var n: int = 0
	for y in range(maxi(0, r.position.y), mini(a.get_height(), r.end.y)):
		for x in range(maxi(0, r.position.x), mini(a.get_width(), r.end.x)):
			var ca: Color = a.get_pixel(x, y)
			var cb: Color = b.get_pixel(x, y)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.12:
				n += 1
	return n


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame
