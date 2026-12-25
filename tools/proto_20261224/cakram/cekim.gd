extends SceneTree

var _dir: String = OS.get_environment("BC_CAP_DIR")
var _wide: SpriteFrames = null


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _wide_frames() -> SpriteFrames:
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path("res://tools/proto_20261224/cakram/mill_genis.png"))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var sf := SpriteFrames.new()
	sf.add_animation(&"spin")
	for k in range(24):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(k * 128, 0, 128, 128)
		sf.add_frame(&"spin", at)
	return sf


func _slime(scene: Node2D, pos: Vector2) -> void:
	var e: Node2D = (load("res://scenes/creatures/enemy_slime1.tscn") as PackedScene).instantiate()
	scene.add_child(e)
	e.global_position = pos
	e.set("speed", 0.0)
	e.set("max_health", 600000.0)
	e.set("health", 600000.0)


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	Engine.max_fps = 60
	_wide = _wide_frames()
	var gm: Node = root.get_node("GameManager")
	gm.set("selected_char_id", 5)
	gm.set("selected_character", 16)
	var scene := Node2D.new()
	root.add_child(scene)
	current_scene = scene
	var bg := ColorRect.new()
	bg.color = Color8(108, 152, 88)
	bg.size = Vector2(8000, 8000)
	bg.position = Vector2(-1000, -1000)
	bg.z_index = -10
	scene.add_child(bg)
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.scale = Vector2(0.5, 0.5)
	player.z_index = 1
	scene.add_child(player)
	player.global_position = Vector2(3000, 3000)
	player.set_physics_process(false)
	var wide: bool = OS.get_environment("BC_WIDE") == "1"
	var owned: Array = gm.get("owned_weapons")
	owned.clear()
	var entry: Dictionary = load("res://scripts/enchant_defs.gd").call("new_weapon_entry", "boomerang", 1, 0)
	entry["enchant"] = {"id": "celik_testere", "ups": [0, 1, 2, 3] if wide else [], "final": wide}
	owned.append(entry)
	for w in (player.get("owned_weapon_nodes") as Array).duplicate():
		if is_instance_valid(w):
			w.queue_free()
	(player.get("owned_weapon_nodes") as Array).clear()
	player.call("buy_weapon_copy", "boomerang", 1)
	for d in [Vector2(96, 0), Vector2(120, -18), Vector2(118, 20), Vector2(140, 4), Vector2(150, 62), Vector2(172, 74), Vector2(140, 82)]:
		_slime(scene, player.global_position + d)
	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	scene.add_child(cam)
	cam.global_position = player.global_position + Vector2(85, 5)
	cam.make_current()
	await _wait(0.4)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6500:
		var ms: int = Time.get_ticks_msec() - t0
		if wide:
			for n in scene.get_children():
				var m: AnimatedSprite2D = n.get("_mill") as AnimatedSprite2D if n is Area2D else null
				if m != null and m.sprite_frames != _wide:
					m.sprite_frames = _wide
					m.animation = &"spin"
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var c := Vector2(img.get_width(), img.get_height()) * 0.5
		var rect := Rect2i(int(c.x) - 250, int(c.y) - 210, 500, 420).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
		img.get_region(rect).save_png(_dir.path_join("f_%05d.png" % ms))
		await process_frame
	print("BITTI")
	quit()
