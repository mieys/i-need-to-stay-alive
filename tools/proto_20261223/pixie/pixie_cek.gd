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
		layers = root.find_children("*", "CanvasLayer", true, false)
	for l: CanvasLayer in layers:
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
	if glow and tick % 4 == 0:
		var ws: Array = weapons()
		var w: Node2D = ws[randi() % ws.size()]
		fx.puff(w.global_position + Vector2(randf_range(-7, 7), randf_range(-7, 5)), Vector2(0, 7), randf_range(0.4, 0.6), fx.PINK if tick % 8 else fx.GOLD, 3, 10.0)
	if fly and tick % 3 == 0:
		fx.puff(player.global_position + Vector2(randf_range(-13, 13), randf_range(-18, -6)), Vector2(randf_range(-4, 4), 14), randf_range(0.5, 0.8), [fx.PINK, fx.GOLD, fx.WHITE][randi() % 3], 2, 16.0)
	if fly and tick % 6 == 0:
		fx.puff(rp.global_position + Vector2(randf_range(-6, 6), randf_range(4, 9)), Vector2(0, -6), 0.4, fx.PINK, 2)
	if aura == "guc" and tick % 4 == 0:
		for h: Node2D in [player, rp]:
			fx.puff(h.global_position + Vector2(randf_range(-11, 11), randf_range(-8, 10)), Vector2(0, -34), randf_range(0.35, 0.55), fx.RED if randi() % 2 else fx.GOLD, 2)
	if aura == "hayat" and tick % 60 == 1:
		for h: Node2D in [player, rp]:
			for i in 5:
				var gr: bool = i % 2 == 0
				fx.puff(h.global_position + Vector2(-12 + i * 6, randf_range(-8, 8)), Vector2(0, -26), randf_range(0.6, 0.85), fx.GREEN if gr else fx.BLUE, 3, 0.0, "plus" if gr else "star")
	for e: Variant in foes:
		if not is_instance_valid(e):
			continue
		var v: float = float(e.get("health"))
		if glow and v < float(hp.get(e, v)) and tick - int(e.get_meta("px_t", -99)) > 18:
			e.set_meta("px_t", tick)
			fx.pop((e as Node2D).global_position + Vector2(randf_range(-3, 3), -4), fx.ORCHID)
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
		if i % 3 == 0:
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var ratio: float = float(img.get_width()) / root.get_visible_rect().size.x
			var size := Vector2(300, 216)
			var c: Vector2 = cam_at() * ratio
			img.get_region(Rect2i(Vector2i(c - size * 0.5 * ratio), Vector2i(size * ratio))).save_png("%s/%s_%03d.png" % [_out, tag, n])
			n += 1


func cam_at() -> Vector2:
	return player.get_viewport().get_canvas_transform() * (player.global_position + Vector2(30, -26))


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

	if part == "q":
		ring(8, 150.0)
		await _wait(25)
		begin("q")
		await rec(24)
		play("power", "down", 12.0)
		await rec(18)
		var hand: Vector2 = player.global_position + Vector2(0, -20)
		for i in 6:
			fx.puff(hand + Vector2(randf_range(-6, 6), randf_range(-4, 4)), Vector2(0, -14), 0.4, fx.PINK, 3)
		var k := 0
		for w: Node2D in weapons():
			fx.send(hand, w, k * 0.05, fx.ORCHID, _light.bind(w))
			k += 1
		await rec(36)
		clip = ""
		glow = true
		await rec(24)
		ring(8, 120.0)
		await rec(75)
		ring(8, 125.0)
		await rec(90)
		glow = false
		for e: Node in foes:
			if is_instance_valid(e):
				e.queue_free()
		foes.clear()
		for e: Node in fx.edges:
			if is_instance_valid(e):
				e.queue_free()
		fx.edges.clear()
		await _wait(40)

	if part == "e":
		begin("e")
		await rec(18)
		play("fly", "down", 14.0, true)
		fly = true
		fx.edge(anim, fx.BLUE, 0.5, false, 0.5)
		fx.edge(rp.get_node("AnimatedSprite2D"), fx.BLUE, 0.5, false, 0.5)
		for h: Node2D in [player, rp]:
			for i in 9:
				fx.puff(h.global_position + Vector2(-13 + i * 3.2, randf_range(2, 11)), Vector2(0, randf_range(-60, -36)), randf_range(0.4, 0.6), fx.BLUE, 3)
		await rec(54)
		for step: Array in [["left", 66], ["up", 54], ["right", 84], ["down", 54]]:
			face = step[0]
			Input.action_press("move_" + step[0])
			for i in int(step[1]) / 3:
				rp.set("_target_position", player.global_position + Vector2(78, 6))
				await rec(3)
			Input.action_release("move_" + step[0])
		fly = false
		clip = ""
		await _wait(60)

	if part == "r":
		for w: Array in [["rq", 0, "guc", fx.RED], ["re", 1, "hayat", fx.GREEN]]:
			begin(w[0])
			await rec(15)
			play("shrug", "down", 10.0)
			fx.wish_open()
			await rec(66)
			fx.wish_pick(w[1])
			play("power", "down", 14.0)
			await rec(27)
			var top: Vector2 = player.global_position + Vector2(0, -66)
			for i in 10:
				fx.puff(top, Vector2.from_angle(TAU * i / 10.0) * randf_range(35, 60), 0.45, w[3] if i % 2 else fx.WHITE, 3, 30.0)
			for h: Node2D in [player, rp]:
				fx.send(top, h, 0.0, w[3], _bless.bind(h, w[3], w[2]), 6.0)
			await rec(39)
			clip = ""
			await rec(150)
			aura = ""
			for e: Node in fx.edges:
				if is_instance_valid(e):
					e.queue_free()
			fx.edges.clear()
			await _wait(60)
	print("SHOT bitti")
	quit(0)


func _light(w: Node2D) -> void:
	fx.edge(w, fx.ORCHID, 99.0, true, 0.0)
	fx.edge(w, fx.PINK, 0.3, false, 0.3)
	fx.pop(w.global_position, fx.PINK)


func _bless(h: Node2D, col: Color, a: String) -> void:
	var s: Node2D = h.get_node("AnimatedSprite2D")
	fx.edge(s, col, 0.45, false, 0.45)
	if a == "guc":
		fx.edge(s, col, 99.0, true, 0.0)
	aura = a
	tick = 0
