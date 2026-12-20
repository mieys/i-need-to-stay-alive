extends SceneTree

const HOME := Vector2(3000.0, 3000.0)

var _dir: String = OS.get_environment("BRAM_DIR")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", 17)
	gm.set("selected_character", int(chars.DEFS[17]["skill"]))
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var bg := ColorRect.new()
	bg.color = Color(0.20, 0.36, 0.22)
	bg.position = HOME - Vector2(3000, 3000)
	bg.size = Vector2(6000, 6000)
	bg.z_index = -100
	world.add_child(bg)
	var player: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	world.add_child(player)
	player.global_position = HOME
	for i in 20:
		await process_frame
	var cam: Camera2D = player.get_node("Camera2D")
	cam.position_smoothing_enabled = false
	cam.zoom = Vector2(4.0, 4.0)
	var anim: AnimatedSprite2D = player.get("anim")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var shots: Array = [["idle_down", 0], ["walk_right", 1], ["walk_left", 3], ["walk_up", 1], ["strike_down", 1], ["chop_right", 2], ["roar_down", 1], ["death_down", 2]]
	var strip: Image = null
	var n := 0
	for s: Array in shots:
		anim.play(s[0])
		anim.pause()
		anim.frame = s[1]
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var part: Image = img.get_region(Rect2i(img.get_width() / 2 - 120, img.get_height() / 2 - 160, 240, 280))
		if strip == null:
			strip = Image.create(240 * 4, 280 * 2, false, part.get_format())
		strip.blit_rect(part, Rect2i(0, 0, 240, 280), Vector2i((n % 4) * 240, (n / 4) * 280))
		n += 1
		print("KARE ", s[0])
	strip.save_png(_dir.path_join("oyunda.png"))
	print("BITTI")
	quit()
