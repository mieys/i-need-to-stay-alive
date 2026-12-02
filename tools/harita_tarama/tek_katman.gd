extends SceneTree
## Bölgeyi yalnız verilen katman(lar) görünürken çizer -> out/tek_<i>.png. Argüman: x,y katman1;katman2 ...
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var a := OS.get_cmdline_user_args()
	var p := a[0].split(",")
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var harita: Node2D = (load("res://scenes/harita_baked.tscn") as PackedScene).instantiate()
	harita.position = Vector2(-2, 21)
	scene.add_child(harita)
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	cam.zoom = Vector2(4, 4)
	scene.add_child(cam)
	cam.make_current()
	cam.global_position = Vector2(float(p[0]), float(p[1]))
	for i in range(1, a.size()):
		var keep := a[i].split(";")
		for n: Node in harita.find_children("*", "TileMapLayer", true, false):
			(n as TileMapLayer).visible = keep.has(String(harita.get_path_to(n)))
		for _f in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/harita_tarama/out/tek_%d.png" % i))
	quit()
