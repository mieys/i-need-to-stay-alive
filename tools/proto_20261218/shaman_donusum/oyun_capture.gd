extends SceneTree

## Shaman donusumu gercek cizicide: 4 yon (yerel oyuncu) + buyuk golem evrimi + uzak kukla, oyun olcegi (kok 0,5, kamera x2).
## Gizli masaustu: oyun_run.ps1. Cikti SD_DIR/k_<kare>.png (her 2. kare, 60 fps sabit).

const HOME := Vector2(3000.0, 3000.0)
const DIRS := ["down", "left", "right", "up"]

var _dir: String = OS.get_environment("SD_DIR")


func _initialize() -> void:
	_run.call_deferred()
	create_timer(40.0, true, false, true).timeout.connect(quit.bind(3))


func _run() -> void:
	await process_frame
	var gm: Node = root.get_node("GameManager")
	var chars: GDScript = load("res://scripts/characters.gd")
	gm.set("selected_char_id", 12)
	gm.set("selected_character", int(chars.DEFS[12]["skill"]))
	root.get_node("NetworkManager").set("is_multiplayer_active", false)
	var world := Node2D.new()
	root.add_child(world)
	current_scene = world
	var bg := ColorRect.new()
	bg.color = Color(0.36, 0.52, 0.27)
	bg.position = HOME - Vector2(2000, 2000)
	bg.size = Vector2(4000, 4000)
	bg.z_index = -100
	world.add_child(bg)
	var players: Array = []
	for i in 5:
		var p: Node2D = (load("res://scenes/player.tscn") as PackedScene).instantiate()
		p.scale = Vector2(0.5, 0.5)
		world.add_child(p)
		p.global_position = HOME + Vector2(-300 + i * 120, 0)
		p.set("facing", DIRS[i] if i < 4 else "down")
		players.append(p)
	var rp: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	world.add_child(rp)
	rp.call("snap_to_network_position", HOME + Vector2(300, 0))
	rp.call("setup", 97, 12, "Kukla")
	for i in 10:
		await process_frame
	for p: Node2D in players:
		var pc: Camera2D = p.get_node_or_null("Camera2D")
		if pc:
			pc.enabled = false
	var cam := Camera2D.new()
	cam.zoom = Vector2(2.0, 2.0)
	world.add_child(cam)
	cam.global_position = HOME + Vector2(0, -20)
	cam.make_current()
	for i in 5:
		players[i].set("facing", DIRS[i] if i < 4 else "down")
		players[i].set("skill3_state", "active")
		players[i].set("skill3_timer", 20.0)
	players[4].call("apply_skill_evolution", "shaman_rf", true)
	await process_frame
	print("EVO rf=", players[4].call("has_evo", "shaman_rf"))
	for p: Node2D in players:
		p.call("_skill_shaman_golem")
	var geri: bool = OS.get_environment("SD_GERI") == "1"
	for f in (225 if geri else 140):
		if geri and f == 115:
			for p: Node2D in players:
				p.call("_end_shaman_golem")
		var a: AnimatedSprite2D = players[0].get("anim")
		rp.call("update_position_and_anim_from_net", HOME + Vector2(300, 0), String(a.animation))
		await process_frame
		if f == 30:
			print("EVO kukla vis=", rp.visible, " poz=", rp.global_position, " anim=", rp.get("anim").animation, " a=", rp.modulate, rp.get("anim").modulate, " sc=", rp.get("anim").global_scale, " tree=", rp.is_visible_in_tree(), " fx=", rp.get_node_or_null("ShamanDonusum"))
		if f % 2 == 0 and (not geri or f >= 106):
			await RenderingServer.frame_post_draw
			var im: Image = root.get_texture().get_image()
			var h: int = im.get_height()
			im.get_region(Rect2i(0, int(h * 0.25), im.get_width(), int(h * 0.42))).save_png(_dir.path_join("k_%03d.png" % f))
	print("BITTI ", root.get_texture().get_size())
	quit()
