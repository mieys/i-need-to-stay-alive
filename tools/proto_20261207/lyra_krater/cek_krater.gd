extends SceneTree

const DIR := "res://tools/proto_20261207/lyra_krater/out"
const PX := 0.903
const SPOTS: Array[Vector2] = [Vector2(12.0, -38.0), Vector2(78.0, -2.0), Vector2(2.0, 44.0), Vector2(104.0, 58.0)]
const LAND := 0.5
const LIFE := 5.0

var world: Node2D
var sheets: Dictionary = {}


class Walker extends AnimatedSprite2D:
	var v := Vector2.ZERO
	func _process(d: float) -> void:
		position += v * d


func _initialize() -> void:
	_run.call_deferred()


func _proto(name: String, pos: Vector2) -> void:
	var s: AnimatedSprite2D = AnimatedSprite2D.new()
	s.sprite_frames = sheets[name]["frames"]
	s.centered = false
	s.offset = -Vector2(76.0, 60.0)
	s.scale = Vector2.ONE * PX
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = pos
	s.z_index = -1
	world.add_child(s)
	s.play(&"in")
	await s.animation_finished
	s.play(&"loop")
	await create_timer(LIFE - 14.0 / 12.0).timeout
	s.play(&"out")
	await s.animation_finished
	s.queue_free()


func _strike(name: String, pos: Vector2) -> void:
	var m: Node2D = (load("res://scenes/fx_meteor_strike.tscn") as PackedScene).instantiate()
	world.add_child(m)
	m.set("leave_crater", false)
	m.call("setup", pos)
	await create_timer(LAND).timeout
	if name == "0":
		var area: Node2D = load("res://scripts/evo_area.gd").spawn(self, "buyucu_crater", pos, {"radius": 56.0, "duration": LIFE, "dps": 0.0, "burn_time": 0.0, "peer": 0}, false)
		area.z_index = -1
		return
	var t: Texture2D = load("res://assets/fx/buyucu/meteor_crater.png")
	for c: Node in m.get_children():
		if c is Sprite2D and (c as Sprite2D).texture == t:
			(c as Sprite2D).visible = false
	_proto(name, pos)


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	world = Node2D.new()
	world.y_sort_enabled = true
	root.add_child(world)
	current_scene = world
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/meta.json"))
	for n: String in meta:
		var md: Dictionary = meta[n]
		var tex := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "/" + n + ".png")))
		var sf := SpriteFrames.new()
		var k := 0
		for part: String in ["in", "loop", "out"]:
			sf.add_animation(part)
			sf.set_animation_speed(part, 12.0)
			sf.set_animation_loop(part, part == "loop")
			for i in int(md[part]):
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2((k % 8) * 152, (k / 8) * 104, 152, 104)
				sf.add_frame(part, at)
				k += 1
		sheets[n] = {"frames": sf}
	var bg := ColorRect.new()
	bg.color = Color(0.4784, 0.6784, 0.3333)
	bg.size = Vector2(6000, 6000)
	bg.position = Vector2(-3000, -3000)
	bg.z_index = -100
	world.add_child(bg)
	gm.set("selected_char_id", 4)
	gm.set("selected_character", 4)
	var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
	world.add_child(p)
	p.scale = Vector2(0.5, 0.5)
	p.z_index = 1
	p.global_position = Vector2(-112.0, 12.0)
	p.set("max_health", 1000.0)
	p.set("health", 1000.0)
	for i in 3:
		await process_frame
	for c: Node in root.find_children("*", "Camera2D", true, false):
		(c as Camera2D).enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(2.0, 2.0)
	world.add_child(cam)
	cam.make_current()
	for i in 40:
		await process_frame
	var walk: SpriteFrames = load("res://assets/pets/necro_iskelet/common_frames.tres")
	var out := ProjectSettings.globalize_path(DIR)
	var only: String = OS.get_environment("KRATER_V")
	for name: String in ["0", "A", "B", "C", "D"]:
		if only != "" and not only.contains(name):
			continue
		p.set("facing", "right")
		p.call("_play_cast_animation")
		p.call("_skill_buyucu_meteor")
		p.set("_buyucu_meteor_spawn_timer", 999.0)
		var ws: Array[Node] = []
		for i in 7:
			var w := Walker.new()
			w.sprite_frames = walk
			w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			w.scale = Vector2.ONE * PX
			w.position = Vector2(150.0 + i * 34.0, [-40.0, 8.0, 52.0, -14.0, 62.0, 30.0, -52.0][i])
			w.v = Vector2(-34.0, 0.0)
			w.z_index = 1
			world.add_child(w)
			w.flip_h = true
			w.play(&"walk_e")
			ws.append(w)
		for f in 432:
			if f in [18, 42, 66, 90]:
				_strike(name, SPOTS[[18, 42, 66, 90].find(f)])
			await process_frame
			if f % 3 == 0:
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				var c: Vector2i = img.get_size() / 2
				img.get_region(Rect2i(c.x - 640, c.y - 400, 1280, 800)).save_png(out.path_join("k%s_%03d.png" % [name, f / 3]))
		print("SHOT ", name, " bitti")
		for w in ws:
			w.queue_free()
		for i in 20:
			await process_frame
	quit()
