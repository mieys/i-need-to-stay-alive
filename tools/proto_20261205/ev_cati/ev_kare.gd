extends SceneTree

## Madde 977 doğrulaması: Dört Köşe pişmiş haritası + oyunun harita ayarları (derinlik kopyaları, renk ayarı, yeşil uyumu) + baca dumanı;
## evin çevresinden 3 kare (dumanın farklı kareleri). Kullanım (gizli masaüstü): -s res://tools/proto_20261205/ev_cati/ev_kare.gd -- <klasör>


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node_or_null("GameManager")
	if gm != null:
		gm.set("selected_map", "dort_kose")
	var mp: GDScript = load("res://scripts/map_profiles.gd")
	print("EVKARE harita: ", mp.current_id())
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var harita: Node2D = (load("res://scenes/dort_kose_baked.tscn") as PackedScene).instantiate()
	harita.name = "Harita"
	scene.add_child(harita)
	await process_frame
	load("res://scripts/depth_occluders.gd").new().setup(harita)
	load("res://scripts/map_color_grade.gd").attach(harita, true, mp.feature("harita_ayiklama"), mp.grass_style(), mp.dirt_style(),
		mp.green_harmony(), mp.water_tint())
	var smoke: Sprite2D = load("res://scripts/baca_dumani.gd").attach_to_map(harita)
	print("EVKARE duman: ", smoke, " ", smoke.global_position if smoke != null else Vector2.ZERO)
	if smoke == null:
		quit(1)
		return
	var cam := Camera2D.new()
	scene.add_child(cam)
	cam.make_current()
	cam.zoom = Vector2(4, 4)
	cam.global_position = smoke.global_position + Vector2(-10.0, 70.0)
	for i in range(3):
		for _k in range(int(8 + i * 5)):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("ev_%d.png" % i))
	print("EVKARE yazıldı: ", out)
	quit()
