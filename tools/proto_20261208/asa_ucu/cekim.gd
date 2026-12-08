extends SceneTree

var _dir: String = OS.get_environment("BC_CAP_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_dir.path_join(n + ".png"))


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	gm.selected_char_id = 5
	gm.selected_character = 16
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var bg := ColorRect.new()
	bg.color = Color8(104, 142, 66)
	bg.size = Vector2(8000, 8000)
	bg.z_index = -10
	scene.add_child(bg)
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	scene.add_child(player)
	player.global_position = Vector2(3000, 3000)
	player.set_physics_process(false)
	var puppet: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	puppet.scale = Vector2(0.5, 0.5)
	scene.add_child(puppet)
	puppet.call("setup", 78, 5, "Dost")
	puppet.call("snap_to_network_position", Vector2(3110, 3000))
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	scene.add_child(cam)
	cam.global_position = Vector2(3055, 2985)
	cam.make_current()
	await _wait(0.3)
	var bgt := Sprite2D.new()
	bgt.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://tools/dort_kose/out/tur/dogus_disarida.png")).get_region(Rect2i(250, 290, 320, 118)))
	bgt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bgt.z_index = -9
	bgt.global_position = Vector2(3055, 2985)
	scene.add_child(bgt)
	var keys: Array = ["fire_staff", "buz_asasi"]
	gm.owned_weapons.clear()
	for w: Variant in player.owned_weapon_nodes:
		if is_instance_valid(w):
			w.queue_free()
	player.owned_weapon_nodes.clear()
	for k: String in keys:
		var w: Node2D = (load("res://scenes/weapon_%s.tscn" % {"fire_staff": "fire", "buz_asasi": "buz_asasi"}[k]) as PackedScene).instantiate()
		w.set_meta("shop_key", k)
		player.add_child(w)
		player.owned_weapon_nodes.append(w)
		gm.owned_weapons.append({"key": k, "enchant": {}})
	for i in 2:
		player.owned_weapon_nodes[i].set("_target_local_offset", puppet.WEAPON_ICON_SLOTS[i + 1])
	puppet.call("update_weapon_visuals", keys)
	var e := Dummy.new()
	e.add_to_group("enemies")
	scene.add_child(e)
	e.global_position = Vector2(3055, 2830)
	await _wait(1.5)
	for c: Node in scene.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).contains("staff_gem"):
			print("GEM ", c.get("style"), " ", c.call("gem_global"), " guc=", c.call("power"), " zerre=", c.call("mote_count"), " alfa=", c.modulate.a)
	for n in 6:
		await _wait(0.2)
		await _snap("f_%02d" % n)
	quit(0)


class Dummy extends Node2D:
	var is_dead: bool = false
