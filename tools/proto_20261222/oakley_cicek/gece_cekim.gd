extends SceneTree

const CROP := Vector2i(560, 400)
const TIMES: Array[float] = [0.2, 0.35, 0.55, 0.75, 0.95, 1.2]


func _initialize() -> void:
	_run.call_deferred()


func _shot(_c: Vector2) -> Image:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img.get_region(Rect2i(img.get_size() / 2 - CROP / 2, CROP))


func _sheet(shots: Array, nm: String) -> void:
	var out := Image.create(CROP.x * 3, CROP.y * ceili(shots.size() / 3.0), false, Image.FORMAT_RGBA8)
	for i in shots.size():
		out.blit_rect(shots[i], Rect2i(Vector2i.ZERO, CROP), Vector2i(CROP.x * (i % 3), CROP.y * (i / 3)))
	out.save_png(OS.get_environment("SAR_OUT") + "/" + nm + ".png")


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 2
	gm.selected_character = 2
	gm.invasion_pending = false
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	scene.add_child((load("res://scenes/dort_kose_baked.tscn") as PackedScene).instantiate())
	var c: Vector2 = (load("res://scripts/map_profiles.gd") as GDScript).call("spawn_position")
	var cam := Camera2D.new()
	cam.zoom = Vector2(4, 4)
	scene.add_child(cam)
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	player.z_index = 1
	scene.add_child(player)
	player.global_position = c
	for pcam in player.find_children("*", "Camera2D", true, false):
		(pcam as Camera2D).enabled = false
	cam.global_position = c + Vector2(28, 8)
	cam.make_current()
	for i in 40:
		await process_frame
	player.set("_oakley_flower_auto_timer", 999.0)
	var atm: Node2D = (load("res://scripts/atmosphere.gd") as GDScript).new()
	scene.add_child(atm)
	scene.add_child(atm.call("create_overlay_layer"))
	var best: float = 0.0
	var best_t: float = 0.0
	for k in 60:
		var tt: float = float(k) / 60.0 * float((load("res://scripts/atmosphere_math.gd") as GDScript).get_script_constant_map().get("CYCLE_LENGTH", 1.0))
		atm.call("debug_set_time", tt)
		await process_frame
		if float(atm.call("get_darkness")) > best:
			best = float(atm.call("get_darkness"))
			best_t = tt
	atm.call("debug_set_time", best_t)
	print("OLCUM karanlik=", best, " t=", best_t, " ", atm.call("debug_describe"))
	cam.zoom = Vector2(3, 3)
	var shots: Array = [await _shot(c)]
	player.call("_spawn_oakley_flower_at", c + Vector2(58, 2), player.global_position)
	var fl: Array = get_nodes_in_group("oakley_flowers")
	await create_timer(0.7).timeout
	shots.append(await _shot(c))
	for s in 3:
		fl[0].set("_pickup_delay_remaining", 999.0)
		if s > 0:
			fl[0].set("_growth_timer", 0.01)
		await create_timer(1.3).timeout
		shots.append(await _shot(c))
	print("OLCUM isik=", get_nodes_in_group("night_glows").size(), " cocuk=", fl[0].get_node_or_null("NightGlow") != null, " enerji=", fl[0].get_node("NightGlow").call("current_energy") if fl[0].get_node_or_null("NightGlow") != null else -1.0)
	cam.zoom = Vector2(2, 2)
	await create_timer(0.2).timeout
	shots.append(await _shot(c))
	_sheet(shots, "gece")
	print("BITTI")
	quit()
