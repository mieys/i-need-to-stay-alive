extends SceneTree

## Efekt parıltısı OYUNDA doğrulama (madde 800): gerçek Main, verilen karakterlerle Q/E/R (temel + evrimli), sonra fx_glow_auto.gd'nin parlattığı
## parçalar (applied) ve bu sırada doğup ONAY listesinde olup parlamayanlar yazılır + her kullanımdan bir kare out/dogrula/<id>.png.
## FPS: FG_AB=1 ise her karakterde aynı yetenek turu parıltı KAPALI (FxGlowAuto.enabled = false) ve AÇIK ölçülür (ortalama kare ms).
## Çalıştırma: dogrula_run.ps1 (gizli masaüstü, yalıtılmış APPDATA). Ortam: FG_CHARS=1,2,...

const CharsList: Array = [1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15]

var _seen := {} ## ONAY'daki anahtar -> doğan sprite sayısı
var _auto: GDScript = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _on_added(n: Node) -> void:
	if n is Sprite2D or n is AnimatedSprite2D:
		_note.call_deferred(n)


func _note(n: Node) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var k: String = _auto.call("key_of", n)
	if k != "" and (load("res://scripts/fx_glow_secim.gd") as GDScript).ONAY.has(k):
		_seen[k] = int(_seen.get(k, 0)) + 1


func _boot(cid: int) -> Node2D:
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", cid)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(cid).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	var eski: Node = current_scene
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene == eski or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(2.5)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(2.0)
	var sp: Node = main.get_node_or_null("EnemySpawner")
	if sp:
		sp.set("_spawn_timer", 1.0e9)
	var p := main.get_node_or_null("Player") as Node2D
	p.global_position = Vector2(2440, 1560)
	p.set("level", 20)
	for i in 8:
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["slime1", "zombie1", "zombie2", "iskelet2", "ork1"][i % 5]) as PackedScene).instantiate()
		e.set("speed", 0.0)
		e.set("max_health", 1.0e9)
		main.add_child(e)
		e.global_position = p.global_position + Vector2.from_angle(TAU * i / 8.0) * 110.0
		e.set("health", 1.0e9)
	await _wait(1.0)
	return p


func _skills(p: Node2D, cid: int, tag: String) -> float:
	var frames := 0
	var t0 := Time.get_ticks_usec()
	for slot in ["skill", "skill2", "skill3"]:
		p.set("skill_state" if slot == "skill" else slot + "_state", "ready")
		p.set("skill_timer" if slot == "skill" else slot + "_timer", 0.0)
		p.set("item_shield_max", 300.0)
		p.set("item_shield_hp", 300.0)
		p.set("necro_souls", 25)
		Input.action_press(slot)
		for f in 4:
			await process_frame
		Input.action_release(slot)
		var ts := Time.get_ticks_msec()
		while Time.get_ticks_msec() - ts < 1500:
			await process_frame
			frames += 1
			if Time.get_ticks_msec() - ts > 250 and Time.get_ticks_msec() - ts < 270 and tag != "":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/fx_parilti/out/dogrula/c%d_%s_%s.png" % [cid, slot, tag]))
		var st: String = str(p.get("skill_state" if slot == "skill" else slot + "_state"))
		if st == "active" or st == "on":
			Input.action_press(slot)
			await process_frame
			await process_frame
			Input.action_release(slot)
		await _wait(0.5)
	return float(Time.get_ticks_usec() - t0) / 1000.0 / float(maxi(1, frames))


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_auto = load("res://scripts/fx_glow_auto.gd")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/fx_parilti/out/dogrula"))
	node_added.connect(_on_added)
	var chars: Array = CharsList
	if OS.get_environment("FG_CHARS") != "":
		chars = Array(OS.get_environment("FG_CHARS").split(",")).map(func(s: String) -> int: return int(s))
	var ab := OS.get_environment("FG_AB") == "1"
	for cid: int in chars:
		var p := await _boot(cid)
		if p == null:
			print("BOOTFAIL ", cid)
			continue
		if ab:
			_auto.set("enabled", false)
			var off := await _skills(p, cid, "kapali")
			_auto.set("enabled", true)
			var on := await _skills(p, cid, "acik")
			print("FPS c%d kapali=%.2f ms acik=%.2f ms" % [cid, off, on])
		else:
			await _skills(p, cid, "acik")
	var applied: Dictionary = _auto.get("applied")
	var missing := []
	for k: String in _seen:
		if not applied.has(k):
			missing.append(k)
	print("PARLATILAN ", applied.size(), " parca: ", applied)
	print("ONAYLI AMA PARLAMAYAN ", missing)
	quit()
