extends SceneTree

## Kalkan aktarimi (Space basili, odak pozu) 4 efekt stili GERCEK Main'de. Kareler ODAK_CAP_DIR'e.

const FPS := 12.0
const SECONDS := 2.6

var _dir: String = OS.get_environment("ODAK_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		paused = false
		await process_frame


func _snap(n: String, at: Vector2, world_size: Vector2) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var xf: Transform2D = root.get_final_transform() * root.get_canvas_transform()
	var c: Vector2 = xf * at
	var z: float = xf.get_scale().x
	var crop := Vector2i(int(world_size.x * z), int(world_size.y * z))
	var r := Rect2i(Vector2i(int(c.x), int(c.y)) - crop / 2, crop).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	img.get_region(r).save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	gm.call("reset")
	var cid: int = int(OS.get_environment("ODAK_CHAR")) if OS.get_environment("ODAK_CHAR").is_valid_int() else 5
	gm.set("selected_char_id", cid)
	gm.set("selected_character", load("res://scripts/characters.gd").get_def(cid).get("skill", 1))
	var map_id: String = OS.get_environment("ODAK_MAP")
	gm.set("selected_map", map_id if map_id != "" else "dort_kose")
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
	var siege: Node = house.call("get_siege")
	siege.set_process(false)
	var ward: Node2D = house.call("get_ward")
	print("TRACE ward=%s center=%s r=%.1f rect=%s gorsel=%s" % [ward != null, ward.get("center"), float(ward.get("radius")), siege.get("house_rect"), siege.get("ward_rect")])
	var p: Node2D = current_scene.get_node("Player")
	p.set("max_health", 1.0e7)
	p.set("health", 1.0e7)
	var sp: Node = current_scene.get_node("EnemySpawner")
	sp.set("_spawn_timer", 1.0e9)
	gm.set("team_xp_needed", 1.0e12)
	p.set("item_shield_max", 100.0)
	p.set("item_shield_hp", 100.0)
	for key in ["dagger", "uzunkilic", "yay"]:
		if p.has_method("buy_weapon_copy"):
			p.call("buy_weapon_copy", key, 1, true)
	for w in (p.get("owned_weapon_nodes") as Array):
		w.set("damage", 0.0)
	sp.set_process(false)
	sp.set_physics_process(false)
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var wc: Vector2 = ward.get("center")
	var wr: float = float(ward.get("radius"))
	var foe: Node2D = (load("res://scenes/creatures/enemy_agac1.tscn") as PackedScene).instantiate()
	current_scene.add_child(foe)
	foe.set("max_health", 1.0e7)
	foe.set("health", 1.0e7)
	foe.set("speed", 0.0)
	var shots: Array = [["icerde", wc + Vector2(0.0, 40.0), "down"], ["icerde_sirt", wc + Vector2(0.0, 40.0), "up"], ["disarda", wc + Vector2(0.0, wr * 0.5 + 45.0), "down"]]
	for s in shots:
		p.global_position = s[1]
		p.set("facing", s[2])
		if p.has_method("reset_physics_interpolation"):
			p.call("reset_physics_interpolation")
		foe.global_position = p.global_position + Vector2(70.0, 25.0)
		await _wait(2.0)
		p.set("facing", s[2])
		await _wait(0.2)
		await _snap(s[0], p.global_position + Vector2(20.0, -8.0), Vector2(130.0, 80.0))
		print("TRACE %s sheltered=%s" % [s[0], load("res://scripts/house_siege.gd").sheltered(p)])
	quit()
