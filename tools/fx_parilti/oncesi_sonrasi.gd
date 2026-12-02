extends SceneTree

## TÜM EFEKTLERE PARILTI - önce/sonra yakalaması (2026-11-19): GERÇEK Main (gündüz, açık hava, düşman yok), her örnek efektin İKİ kopyası
## aynı karede yan yana doğar: sol bugünkü hali, sağ scripts/fx_glow_auto.gd apply() ile parıltılı. Birkaç anda çekilir ->
## out/<efekt>_<k>.png (oyuncunun üstündeki bölge). Çalıştırma: oncesi_sonrasi_run.ps1 (gizli masaüstü, yalıtılmış APPDATA).
## Argüman (-- sonrası): efekt sahne adları (fx_*.tscn). Ortam: FP_TIME (döngü sn, varsayılan 150 gündüz).

const SHOT_TIMES: Array[float] = [0.07, 0.18, 0.33, 0.55]
const GAP := 80.0 ## kopyalar arası yarım mesafe (dünya px; sayfa.py ekranda ~216 px)


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _run() -> void:
	await process_frame
	var names: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		if a.ends_with(".tscn"):
			names.append(a)
	var nm: Node = root.get_node("NetworkManager")
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(1).get("skill", 1))
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(3.0)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(2.0)
	var spawner: Node = main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	var ct := float(OS.get_environment("FP_TIME")) if OS.get_environment("FP_TIME") != "" else 150.0
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", ct)
		atmo.call("debug_set_weather", 0)
		atmo.call("debug_set_time_scale", 0.0)
	## Uzun çekimde görev olayları (kervan, görev alanı) ve dalga uyarısı arka planı kirletiyordu: görev yöneticisi durur.
	for n: Node in main.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and (sc.resource_path.ends_with("world_event_manager.gd") or sc.resource_path.ends_with("traveling_merchant.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var player := main.get_node_or_null("Player") as Node2D
	player.global_position = Vector2(2440, 1560)
	await _wait(2.0)
	var auto: GDScript = load("res://scripts/fx_glow_auto.gd")
	var out := ProjectSettings.globalize_path("res://tools/fx_parilti/out/kare")
	DirAccess.make_dir_recursive_absolute(out)
	var center := player.global_position + Vector2(0, -70)
	for f: String in names:
		if atmo:
			atmo.call("debug_set_weather", 0)
		for e: Node in get_nodes_in_group("enemies"):
			e.queue_free()
		var ps := load("res://scenes/" + f) as PackedScene
		if ps == null:
			print("YOK ", f)
			continue
		var pair: Array[Node2D] = []
		for side in 2:
			var inst := ps.instantiate() as Node2D
			if inst == null:
				break
			inst.global_position = center + Vector2(-GAP if side == 0 else GAP, 0)
			main.add_child(inst)
			pair.append(inst)
		if pair.size() == 2:
			var cnt: int = auto.call("apply", pair[1])
			print("FX ", f, " parilti_sprite=", cnt, " guc=", auto.call("strength_for", f))
		var t_start := Time.get_ticks_msec()
		for k in SHOT_TIMES.size():
			while Time.get_ticks_msec() - t_start < int(SHOT_TIMES[k] * 1000.0):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("%s_%d.png" % [f.get_basename(), k]))
		for p in pair:
			if is_instance_valid(p):
				p.queue_free()
		await _wait(0.6)
	print("SHOT bitti")
	quit()
