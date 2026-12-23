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
	var drop: Vector2 = c + Vector2(58, 2)
	player.call("_spawn_oakley_flower_at", drop, player.global_position)
	var bond: Node = null
	var flower: Node = null
	for n in scene.get_children():
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path.ends_with("fx_oakley_flower_bond.gd"):
			bond = n
		if sc != null and sc.resource_path.ends_with("scripts/oakley_flower.gd"):
			flower = n
	flower.set("_pickup_delay_remaining", 999.0)
	var shots: Array = []
	for t in TIMES:
		while is_instance_valid(bond) and float(bond.get("_elapsed")) < t:
			await process_frame
		shots.append(await _shot(cam.global_position))
	_sheet(shots, "birakma")
	shots = []
	for s in 3:
		if s > 0:
			flower.set("_growth_timer", 0.01)
		for i in 90:
			await process_frame
		shots.append(await _shot(cam.global_position))
	var night := CanvasModulate.new()
	night.color = Color(0.36, 0.4, 0.62)
	scene.add_child(night)
	for i in 10:
		await process_frame
	shots.append(await _shot(cam.global_position))
	cam.zoom = Vector2(2, 2)
	night.queue_free()
	for i in 10:
		await process_frame
	shots.append(await _shot(cam.global_position))
	for k in 12:
		player.call("_spawn_oakley_flower_at", c + Vector2(-110 + 20 * k, -30 + 30 * (k % 3)), player.global_position)
	await create_timer(1.9).timeout
	shots.append(await _shot(cam.global_position))
	_sheet(shots, "kademeler")
	print("BITTI")
	quit()
