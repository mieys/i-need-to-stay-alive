extends SceneTree

const DIRV := {"down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP}
var _out: String = OS.get_environment("RF_DIR").replace("\\", "/")
var player: Node2D
var rp: Node2D
var fx: Node2D
var anim: AnimatedSprite2D
var main: Node
var clip := ""
var clip_t := 0.0
var clip_fps := 10.0
var clip_loop := false
var face := "down"
var n := 0
var tag := ""
var foes: Array = []
var hp: Dictionary = {}
var glow := false
var fly := false
var aura := ""
var tick := 0
var beat := 0
var layers: Array = []
var fx2: Node
var crop := Vector2(210, 160)
var look := Vector2(30, -10)
var ally := ""
var part: String = OS.get_environment("PX_PART")


class Late extends Node:
	var cb: Callable
	func _process(d: float) -> void:
		cb.call(d)


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	if beat > 0 and Time.get_ticks_msec() - beat > 8000:
		print("PIXIE takildi, kapaniyor")
		quit(1)
	return false


func _wait(frames: int) -> void:
	for i in frames:
		beat = Time.get_ticks_msec()
		paused = false
		await process_frame


func weapons() -> Array:
	var out: Array = []
	for w: Node in player.get("owned_weapon_nodes"):
		var ic: Node = w.get("icon_sprite")
		if ic != null:
			out.append(ic)
	for ic: Node2D in rp.get("_weapon_icons"):
		var s: Node = ic
		if not (s is Sprite2D or s is AnimatedSprite2D):
			for c: Node in ic.get_children():
				if c is Sprite2D or c is AnimatedSprite2D:
					s = c
					break
		if s is Sprite2D or s is AnimatedSprite2D:
			out.append(s)
	return out


func late(d: float) -> void:
	if Engine.get_process_frames() % 10 == 0:
		layers.clear()
		layers = root.find_children("*", "CanvasLayer", true, false)
	for l: Variant in layers:
		if is_instance_valid(l):
			l.visible = false
	for h: Node in [player, rp]:
		for c: Node in h.get_children():
			var sc: Script = c.get_script()
			if sc != null and sc.resource_path.contains("emote"):
				(c as CanvasItem).visible = false
	clip_t += d
	if clip != "":
		var nm: String = clip + "_" + face
		var c: int = anim.sprite_frames.get_frame_count(nm)
		var f: int = int(clip_t * clip_fps)
		anim.animation = nm
		anim.frame = f % c if clip_loop else mini(f, c - 1)
	tick += 1
	if fx2 != null and fx2.mode == "eski_e":
		if tick % 3 == 0:
			fx.puff(player.global_position + Vector2(randf_range(-13, 13), randf_range(-18, -6)), Vector2(randf_range(-4, 4), 14), randf_range(0.5, 0.8), [fx.PINK, fx.GOLD, fx.WHITE][randi() % 3], 2, 16.0)
		if tick % 6 == 0:
			fx.puff(rp.global_position + Vector2(randf_range(-6, 6), randf_range(4, 9)), Vector2(0, -6), 0.4, fx.PINK, 2)
	if fx2 != null and fx2.mode == "eski_rq" and tick % 4 == 0:
		for h: Node2D in [player, rp]:
			fx.puff(h.global_position + Vector2(randf_range(-11, 11), randf_range(-8, 10)), Vector2(0, -34), randf_range(0.35, 0.55), fx.RED if randi() % 2 else fx.GOLD, 2)
	if ally != "":
		var aa: AnimatedSprite2D = rp.get_node("AnimatedSprite2D")
		aa.animation = ally
		aa.frame = int(clip_t * 12.0) % aa.sprite_frames.get_frame_count(ally)
	for e: Variant in foes:
		if not is_instance_valid(e):
			continue
		var v: float = float(e.get("health"))
		if glow and v < float(hp.get(e, v)) and tick - int(e.get_meta("px_t", -99)) > 18:
			e.set_meta("px_t", tick)
			fx2.hit((e as Node2D).global_position + Vector2(randf_range(-4, 4), randf_range(-8, 2)))
		hp[e] = v


func play(c: String, dir: String, fps: float, loop: bool = false) -> void:
	clip = c
	face = dir
	clip_fps = fps
	clip_loop = loop
	clip_t = 0.0


func rec(frames: int) -> void:
	for i in frames:
		beat = Time.get_ticks_msec()
		paused = false
		await process_frame
		if i % 2 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var ratio: float = float(img.get_width()) / root.get_visible_rect().size.x
			var size := crop
			var c: Vector2 = cam_at() * ratio
			img.get_region(Rect2i(Vector2i(c - size * 0.5 * ratio), Vector2i(size * ratio))).save_png("%s/%s_%03d.png" % [_out, tag, n])
			n += 1


func cam_at() -> Vector2:
	return player.get_viewport().get_canvas_transform() * (player.global_position + look)


func begin(t: String) -> void:
	tag = t
	n = 0
	print("SHOT ", t)


func foe(p: Vector2) -> void:
	var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % ["goblin1", "slime1"][foes.size() % 2]) as PackedScene).instantiate()
	e.set("max_health", 70.0)
	e.set("health", 70.0)
	e.position = p
	main.add_child(e)
	foes.append(e)


func ring(c: int, r: float) -> void:
	for i in c:
		var a: float = TAU * i / float(c) + randf() * 0.3
		foe(player.global_position + Vector2(30 + cos(a) * r, sin(a) * r * 0.75))


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 1)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(1).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	main = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(150)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(60)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		layers.append(l)
		(l as CanvasLayer).visible = false
	player = main.get_node("Player") as Node2D
	player.global_position = Vector2(1620, 610)
	anim = player.get_node("AnimatedSprite2D")
	var fr: SpriteFrames = load("res://assets/characters/pixie_frames.tres")
	if fr == null:
		print("PIXIE kareler yuklenemedi")
		quit(1)
		return
	anim.sprite_frames = fr
	for k: String in ["yay", "tabanca", "dagger", "crossbow"]:
		print("PIXIE silah ", k, " ", player.call("buy_weapon_copy", k, 1))
	rp = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate() as Node2D
	rp.set("peer_id", 5)
	rp.set("character_id", 7)
	main.add_child(rp)
	rp.global_position = player.global_position + Vector2(78, 6)
	rp.set("_target_position", rp.global_position)
	rp.call("update_weapon_visuals", ["yay", "dagger", "tabanca"])
	fx = (load("res://tools/proto_20261223/pixie/pixie_fx.gd") as GDScript).new()
	player.add_child(fx)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(960, 540)
	root.content_scale_factor = 1.0
	var lt := Late.new()
	lt.cb = late
	lt.process_priority = 1000
	main.add_child(lt)
	await _wait(60)
	print("PIXIE silah sayisi ", weapons().size(), " gorunen ", root.get_visible_rect().size, " doku ", root.get_texture().get_size())

	fx2 = (load("res://tools/proto_20261223/pixie/pixie_fx2.gd") as GDScript).new()
	fx2.hosts = [{"n": player, "i": 0, "dir": "down"}, {"n": rp, "i": 1, "dir": "down"}]
	main.add_child(fx2)
	fx2.setup()
	var ws: Array = weapons()
	for w: Node2D in ws:
		fx2.weapons.append({"n": w, "h": player if player.is_ancestor_of(w) else rp, "on": false})
	if part == "q":
		for md: String in ["q_isik", "q_kurdele", "q_peri"]:
			await q_part(md)
	if part == "e":
		for md: String in ["eski_e", "e_kanat", "e_topuk"]:
			await e_part(md)
	if part == "r":
		for md: Array in [["eski_rq", 0], ["rq_alev", 0], ["rq_kilic", 0]]:
			await r_part(md[0], md[1])
	print("SHOT bitti")
	quit(0)


func q_part(md: String) -> void:
	seed(21)
	crop = Vector2(210, 160)
	look = Vector2(8, -10)
	ring(8, 150.0)
	await _wait(25)
	begin(md)
	await rec(12)
	play("power", "down", 14.0)
	await rec(16)
	fx2.mode = md
	fx2.born = 0.0
	var i := 0
	for w: Dictionary in fx2.weapons:
		w.on = false
		fx2.comet(player.global_position + Vector2(0, -22), w.n, i * 0.04, fx2.PINKR, _on.bind(w, md, i))
		i += 1
	await rec(40)
	clip = ""
	glow = true
	ring(7, 120.0)
	await rec(60)
	ring(7, 120.0)
	await rec(72)
	glow = false
	fx2.clear()
	for e: Variant in foes:
		if is_instance_valid(e):
			e.queue_free()
	foes.clear()
	await _wait(20)


func _on(w: Dictionary, md: String, i: int) -> void:
	w.on = true
	fx2.sheath(w.n, 1.0 if md == "q_isik" else 0.6, i)


func e_part(md: String) -> void:
	seed(21)
	crop = Vector2(210, 160)
	look = Vector2(34, -8)
	player.global_position = Vector2(1620, 610)
	rp.global_position = player.global_position + Vector2(66, 4)
	rp.set("_target_position", rp.global_position)
	await _wait(20)
	begin(md)
	await rec(12)
	play("fly", "down", 30.0, true)
	fx2.mode = md
	fx2.born = 0.0
	ally = "idle_down"
	if md == "eski_e":
		for h: Node2D in [player, rp]:
			fx.edge(h.get_node("AnimatedSprite2D"), fx.BLUE, 0.5, false, 0.5)
			for i in 9:
				fx.puff(h.global_position + Vector2(-13 + i * 3.2, randf_range(2, 11)), Vector2(0, randf_range(-60, -36)), randf_range(0.4, 0.6), fx.BLUE, 3)
	await rec(50)
	for step: Array in [["left", 40], ["up", 30], ["right", 40], ["down", 30]]:
		face = step[0]
		ally = "run_" + step[0]
		fx2.hosts[1].dir = step[0]
		Input.action_press("move_" + step[0])
		for i in int(step[1]) / 2:
			rp.set("_target_position", player.global_position + Vector2(66, 4))
			rp.global_position = player.global_position + Vector2(66, 4)
			await rec(2)
		Input.action_release("move_" + step[0])
	ally = ""
	fx2.hosts[1].dir = "down"
	clip = ""
	fx2.clear()
	await _wait(20)


func r_part(md: String, pick: int) -> void:
	seed(21)
	crop = Vector2(210, 180)
	look = Vector2(33, -22)
	rp.global_position = player.global_position + Vector2(66, 4)
	rp.set("_target_position", rp.global_position)
	begin(md)
	await rec(6)
	play("shrug", "down", 10.0)
	fx.wish_open()
	await rec(40)
	fx.wish_pick(pick)
	play("power", "down", 14.0)
	await rec(28)
	var tp: Vector2 = player.global_position + Vector2(0, -66)
	var ramp: Array = fx2.REDR if pick == 0 else fx2.GREENR
	if md == "eski_rq":
		for i in 10:
			fx.puff(tp, Vector2.from_angle(TAU * i / 10.0) * randf_range(35, 60), 0.45, fx.RED if i % 2 else fx.WHITE, 3, 30.0)
	for h: Node2D in [player, rp]:
		if md == "eski_rq":
			fx.send(tp, h, 0.0, fx.RED, _bless_eski.bind(h), 6.0)
		else:
			fx2.comet(tp, h, 0.0, ramp, _bless.bind(h, ramp[1]), 4.6, 8.0)
	await rec(24)
	fx2.mode = md
	fx2.born = 0.0
	await rec(16)
	clip = ""
	await rec(120)
	fx2.clear()
	for e: Variant in fx.edges:
		if is_instance_valid(e):
			e.queue_free()
	fx.edges.clear()
	await _wait(20)


func _bless(h: Node2D, col: Color) -> void:
	fx.edge(h.get_node("AnimatedSprite2D"), col, 0.35, false, 0.35)


func _bless_eski(h: Node2D) -> void:
	var a: Node2D = h.get_node("AnimatedSprite2D")
	fx.edge(a, fx.RED, 0.45, false, 0.45)
	fx.edge(a, fx.RED, 99.0, true, 0.0)
