extends SceneTree

## HARİTA TARAMASI (2026-11-19, kullanıcı: "ana haritada kesik shader, su kenarında tuhaflık, eksik/alakasız parçalar"): ana haritayı
## GERÇEK çiziciyle (main.gd'nin harita görselleri dahil, yakin_capture.gd ile aynı kurulum) zoom 1'de parça parça çizer ->
## out/parca_<x>_<y>.png + out/parcalar.txt (parça dünya konumu). Birleştirme / anomali arama: tara.py. Gizli masaüstünde: tam_run.ps1
## Argüman (-- sonrası): "yalin" = harita görselleri (sallanma, renk ayarı, su, zemin geçişi) KAPALI (katman katman karşılaştırma için).

const SHOT := Vector2i(1920, 1080)

var _out: String = ProjectSettings.globalize_path("res://").path_join("tools/harita_tarama/out")


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _run() -> void:
	await process_frame
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	AudioServer.set_bus_mute(0, true)
	var args := OS.get_cmdline_user_args()
	var yalin := args.has("yalin")
	var sub := "yalin" if yalin else "tam"
	var scene_path := "res://scenes/harita_baked.tscn"
	for a0: String in args:
		if a0.begins_with("sahne="): ## başka harita (ör. res://scenes/col_baked.tscn): çıktı out/<sahne adı>_<yalin|tam>
			scene_path = a0.substr(6)
			sub = scene_path.get_file().get_basename() + "_" + sub
	var out := _out.path_join(sub)
	DirAccess.make_dir_recursive_absolute(out)
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var harita: Node2D = (load(scene_path) as PackedScene).instantiate()
	harita.name = "Harita"
	harita.position = Vector2(-2, 21)
	scene.add_child(harita)
	await process_frame
	if not yalin:
		load("res://scripts/grass_sway.gd").new().setup(harita)
		load("res://scripts/tree_sway.gd").new().setup(harita)
		load("res://scripts/depth_occluders.gd").new().setup(harita)
		load("res://scripts/forest_canopy.gd").new().setup(harita)
		load("res://scripts/map_shadows.gd").attach(harita)
		load("res://scripts/map_color_grade.gd").attach(harita)
		load("res://scripts/water_fx.gd").attach(harita)
		load("res://scripts/ground_texel_pass.gd").attach(harita)
	var ref: TileMapLayer = harita.get_node_or_null("Yer/Zemin Çimen")
	if ref == null: ## üretilen haritalar: en geniş katman
		for n: Node in harita.find_children("*", "TileMapLayer", true, false):
			if ref == null or (n as TileMapLayer).get_used_rect().get_area() > ref.get_used_rect().get_area():
				ref = n
	var ur: Rect2i = ref.get_used_rect()
	var a: Vector2 = ref.to_global(ref.map_to_local(ur.position)) - Vector2(8, 8)
	var b: Vector2 = ref.to_global(ref.map_to_local(ur.end)) - Vector2(8, 8)
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	scene.add_child(cam)
	cam.make_current()
	var lines := PackedStringArray()
	lines.append("rect %d %d %d %d used %d %d %d %d" % [int(a.x), int(a.y), int(b.x), int(b.y), ur.position.x, ur.position.y, ur.size.x, ur.size.y])
	await _frames(3)
	var shot := Vector2(root.get_texture().get_image().get_size())
	print("SHOT boyut ", shot)
	var y := a.y
	var iy := 0
	while y < b.y:
		var x := a.x
		var ix := 0
		while x < b.x:
			cam.global_position = Vector2(x, y)
			await _frames(6)
			await RenderingServer.frame_post_draw
			var name := "parca_%02d_%02d.png" % [ix, iy]
			root.get_texture().get_image().save_png(out.path_join(name))
			lines.append("%s %d %d" % [name, int(x), int(y)])
			x += shot.x
			ix += 1
		y += shot.y
		iy += 1
	var f := FileAccess.open(out.path_join("parcalar.txt"), FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("SHOT bitti ", lines.size() - 1)
	quit()
