extends SceneTree

const FxPath := "res://tools/proto_20261214/guclenme_fx/guclenme_fx.gd"
const FRAMES := 36
const VIEW := Vector2(112.0, 100.0)

var _dir: String = OS.get_environment("GUC_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	for i in int(sec * 60.0):
		paused = false
		await process_frame


func _snap(n: String, at: Vector2) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var xf: Transform2D = root.get_final_transform() * root.get_canvas_transform()
	var c: Vector2 = xf * at
	var crop := Vector2i(VIEW * xf.get_scale().x)
	img.get_region(Rect2i(Vector2i(c) - crop / 2, crop)).save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	var cid: int = int(OS.get_environment("GUC_CHAR"))
	gm.set("selected_char_id", cid)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(cid).get("skill", 1))
	gm.set("selected_map", OS.get_environment("GUC_MAP"))
	gm.set("debug_mode_unlocked", true)
	gm.set("run_record_suppressed", true)
	change_scene_to_file("res://scenes/main.tscn")
	while current_scene == null or current_scene.name != "Main":
		await process_frame
	current_scene.set("_run_end_recorded", true)
	await _wait(3.0)
	var house: Node = current_scene.get_node_or_null("HouseInterior")
	var intro: Node = house.get_node_or_null("HouseIntro")
	house.call("_do_exit_house")
	if intro and intro.has_method("_set_phase"):
		intro.call("_set_phase", 3, 0.0)
	gm.set("invasion_pending", false)
	await _wait(1.5)
	house.call("get_siege").set_process(false)
	var p: Node2D = current_scene.get_node("Player")
	var sp: Node = current_scene.get_node("EnemySpawner")
	sp.set_process(false)
	sp.set_physics_process(false)
	gm.set("team_xp_needed", 1.0e12)
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var ward: Node2D = house.call("get_ward")
	var wc: Vector2 = ward.get("center")
	var wr: float = float(ward.get("radius"))
	var spot: Vector2 = wc + Vector2(0.0, wr + 60.0)
	for cand in [Vector2(0, wr + 90), Vector2(wr + 110, 30), Vector2(-wr - 110, 30), Vector2(0, -wr - 110), Vector2(0, wr + 60)]:
		var ok := true
		for dx in [-40, 0, 40]:
			for dy in [-30, 0, 30]:
				if gm.call("is_position_blocked_by_walls", wc + cand + Vector2(dx, dy)):
					ok = false
		if ok:
			spot = wc + cand
			break
	p.global_position = spot
	p.set("facing", "down")
	p.call("reset_physics_interpolation")
	await _wait(2.0)
	print("SHOT spot=%s scale=%s" % [spot, p.global_scale])
	for c in current_scene.get_children():
		if c is CanvasLayer and c.name != "Background":
			(c as CanvasLayer).visible = false
	if OS.get_environment("GUC_GAME") == "1":
		await _game(p)
		quit()
		return
	var FxScript: GDScript = load(FxPath)
	var runs: Array = []
	for s in FxScript.STYLES:
		runs.append([s, Color(1.0, 0.74, 0.26), true])
	if OS.get_environment("GUC_TIERS") == "1":
		var tiers: Array = load("res://scripts/hud_theme.gd").LEVEL_TIER_EDGE
		for i in tiers.size():
			runs.append(["halka_t%d" % i, Color.from_hsv((tiers[i] as Color).h, minf(1.0, (tiers[i] as Color).s * 2.2), 1.0), false])
	for r in runs:
		var fx: Node2D = FxScript.new()
		fx.style = str(r[0]).split("_")[0]
		fx.tint = r[1]
		p.add_child(fx)
		for i in FRAMES:
			var tt: float = float(i) / 20.0
			fx.visible = tt < 1.15
			fx.step(tt)
			for k in 3:
				paused = false
				await process_frame
			if r[2] or i == 9:
				await _snap("%s_%02d" % [r[0], i], p.global_position + Vector2(0.0, -7.0))
		print("SHOT ", r[0])
		fx.queue_free()
	if OS.get_environment("GUC_TIERS") == "1":
		var au: Node2D = (load("res://scenes/fx_item_aura.tscn") as PackedScene).instantiate()
		au.set("hold", 5.0)
		p.add_child(au)
		await _wait(0.6)
		await _snap("kor_aura", p.global_position + Vector2(0.0, -7.0))
		au.z_index = 0
		au.show_behind_parent = true
		await _wait(0.3)
		await _snap("kor_aura_duzgun", p.global_position + Vector2(0.0, -7.0))
		print("SHOT aura z=%d player_z=%d" % [au.z_index, p.z_index])
	quit()


func _game(p: Node2D) -> void:
	for tier in 5:
		var us: int = 0
		if tier == 0:
			p.call("_play_and_broadcast_skill_fx", load("res://scenes/fx_upgrade_gain.tscn"), {"tier": 0})
		else:
			current_scene.call("_on_upgrade_chosen", "speed", tier)
		var fx: Node = p.get_meta("_upgrade_gain_fx")
		for i in FRAMES:
			if is_instance_valid(fx) and not fx.is_queued_for_deletion():
				var t0: int = Time.get_ticks_usec()
				fx.call("_step")
				us = maxi(us, Time.get_ticks_usec() - t0)
			await _snap("k%d_%02d" % [tier, i], p.global_position + Vector2(0.0, -7.0))
			for k in 3:
				paused = false
				await process_frame
		print("SHOT kademe %d en_agir_adim_us=%d serbest=%s" % [tier, us, not is_instance_valid(fx)])
