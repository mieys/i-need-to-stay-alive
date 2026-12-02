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
	var sub := "yakin"
	var out := _out.path_join(sub)
	DirAccess.make_dir_recursive_absolute(out)
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var harita: Node2D = (load("res://scenes/harita_baked.tscn") as PackedScene).instantiate()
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
	var cam := Camera2D.new()
	scene.add_child(cam)
	cam.zoom = Vector2(3, 3)
	cam.make_current()
	var args2 := OS.get_cmdline_user_args()
	var center := Vector2(534, 2625)
	for az: String in args2:
		if az.begins_with("zoom="):
			cam.zoom = Vector2.ONE * float(az.substr(5))
	for a2: String in args2:
		if a2.begins_with("merkez="):
			var p := a2.substr(7).split(",")
			center = Vector2(float(p[0]), float(p[1]))
	var player: Node2D = null
	for a3: String in args2:
		if a3.begins_with("oyuncu="):
			var gm: Node = root.get_node("GameManager")
			gm.selected_char_id = 1
			gm.selected_character = 1
			player = (load("res://scenes/player.tscn") as PackedScene).instantiate()
			player.scale = Vector2(0.5, 0.5)
			scene.add_child(player)
			player.set_physics_process(false)
			var oc: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
			if oc:
				oc.enabled = false
			cam.make_current()
			player.facing = "down"
	for i in 8:
		cam.global_position = center + Vector2(0.37 * i, 0.21 * i)
		if player:
			player.global_position = center + Vector2(-30 + 8 * i, -14 + 4 * i)
		await _frames(20)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("yakin_%d.png" % i))
	print("SHOT bitti")
	quit()
