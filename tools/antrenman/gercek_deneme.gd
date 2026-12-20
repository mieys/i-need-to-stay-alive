extends SceneTree

## DENEME (madde 1314 fizibilite): seçim ekranı açıkken GERÇEK main.tscn bir SubViewport'ta (test haritası profili) kurulabilir mi?
## Ölçer: yükleme / örnekleme / _ready süresi, sonraki karelerin en uzunu, hata sayısı, GameManager'da değişen alanlar.
## Görüntü: tools/antrenman/out/gercek_deneme.png. Gizli masaüstünde: tools/antrenman/gercek_deneme.ps1

var _out: String = ProjectSettings.globalize_path("res://").path_join("tools/antrenman/out")


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		print("DENEME zaman_asimi")
		quit(1))
	_run.call_deferred()


func _snap_gm(gm: Node) -> Dictionary:
	var d: Dictionary = {}
	for prop: Dictionary in gm.get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = gm.get(prop["name"])
		if v is int or v is float or v is bool or v is String:
			d[prop["name"]] = v
	return d


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.set("selected_char_id", int(OS.get_environment("DENEME_CHAR")) if OS.get_environment("DENEME_CHAR") != "" else 2)
	var scene: Control = (load("res://scenes/character_select.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for _i in range(30):
		await process_frame
	var before: Dictionary = _snap_gm(gm)
	var old_map: String = str(gm.get("selected_map"))
	gm.set("selected_map", OS.get_environment("DENEME_HARITA") if OS.get_environment("DENEME_HARITA") != "" else "test")
	var t0: int = Time.get_ticks_usec()
	var ps: PackedScene = load("res://scenes/main.tscn")
	var t1: int = Time.get_ticks_usec()
	var main: Node = ps.instantiate()
	var t2: int = Time.get_ticks_usec()
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 560)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	current_scene = main
	vp.add_child(main)
	var t3: int = Time.get_ticks_usec()
	print("DENEME yukleme_ms=%.0f ornek_ms=%.0f ready_ms=%.0f" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0])
	var worst: float = 0.0
	var last: int = Time.get_ticks_usec()
	for i in range(180):
		await process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		if i < 5:
			print("DENEME kare %d ms=%.1f" % [i, (now - last) / 1000.0])
		last = now
	print("DENEME sonraki_180_kare_en_uzun_ms=%.1f" % worst)
	var img: Image = vp.get_texture().get_image()
	img.save_png(_out.path_join("gercek_deneme.png"))
	var after: Dictionary = _snap_gm(gm)
	var changed: Array = []
	for k: String in after:
		if before.get(k) != after[k]:
			changed.append("%s: %s -> %s" % [k, before.get(k), after[k]])
	print("DENEME gm_degisen=%d" % changed.size())
	for c: String in changed:
		print("DENEME   " + c)
	print("DENEME oyuncu=%s" % [main.get("player")])
	current_scene = scene
	vp.queue_free()
	gm.set("selected_map", old_map)
	await process_frame
	await process_frame
	print("DENEME bitti")
	quit(0)
