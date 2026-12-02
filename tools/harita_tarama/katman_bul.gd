extends SceneTree

## Hangi katman çiziyor? Verilen dünya dikdörtgenlerinde (x,y,w,h) her TileMapLayer TEK TEK gizlenip çizilir; dikdörtgendeki piksel farkı
## yazdırılır (en büyük fark = o şeyi çizen katman). Harita görselleri kapalı (yalın). Gizli masaüstünde (pencere gerekir):
##   Invoke-GodotHidden ... -s tools/harita_tarama/katman_bul.gd -- [sahne=res://...] x,y,w,h ...

func _initialize() -> void:
	_run.call_deferred()


func _shot() -> Image:
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var scene_path := "res://scenes/harita_baked.tscn"
	var rects: Array[Rect2i] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("sahne="):
			scene_path = a.substr(6)
		elif a.contains(","):
			var p := a.split(",")
			rects.append(Rect2i(int(p[0]), int(p[1]), int(p[2]), int(p[3])))
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var harita: Node2D = (load(scene_path) as PackedScene).instantiate()
	if scene_path.ends_with("harita_baked.tscn"):
		harita.position = Vector2(-2, 21)
	scene.add_child(harita)
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	scene.add_child(cam)
	cam.make_current()
	var layers := harita.find_children("*", "TileMapLayer", true, false)
	for r: Rect2i in rects:
		cam.global_position = Vector2(r.position) - Vector2(200, 200)
		var base: Image = await _shot()
		var res: Array = []
		for n: Node in layers:
			var l := n as TileMapLayer
			if not l.visible:
				continue
			l.visible = false
			var img: Image = await _shot()
			l.visible = true
			var d := 0.0
			for y in r.size.y:
				for x in r.size.x:
					var a: Color = base.get_pixel(200 + x, 200 + y)
					var b: Color = img.get_pixel(200 + x, 200 + y)
					d += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
			if d > 0.5:
				res.append([d / float(r.size.x * r.size.y), String(harita.get_path_to(l))])
		res.sort_custom(func(p, q): return p[0] > q[0])
		print("KATMAN ", r, " -> ", res.slice(0, 6))
	quit()
