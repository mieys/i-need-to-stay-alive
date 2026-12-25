extends SceneTree


const HALF := Vector2(300, 215)
const CLIPS := {"A": 18.0, "B": 16.0}
const LIFT := {"A": 2.0, "B": 6.0}
const ROW := {"down": 0, "left": 1, "right": 2, "up": 3}
var _out: String = OS.get_environment("MU_OUT")
var _src: String = OS.get_environment("MU_SRC")


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		paused = false
		await process_frame


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = Vector2(img.get_size()) * 0.5
	img.get_region(Rect2i(Vector2i((c - HALF).round()), Vector2i(HALF * 2.0))).save_png("%s/%s.png" % [_out, tag])


func _frames(base: SpriteFrames, key: String) -> SpriteFrames:
	var sf: SpriteFrames = base.duplicate(true)
	var tex := ImageTexture.create_from_image(Image.load_from_file("%s/ucus_%s.png" % [_src, key]))
	for d: String in ROW:
		for pre: String in ["run_", "walk_"]:
			var clip: String = pre + d
			sf.clear(clip)
			sf.set_animation_speed(clip, CLIPS[key])
			sf.set_animation_loop(clip, true)
			for i in tex.get_width() / 96:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(i * 96, int(ROW[d]) * 96, 96, 96)
				sf.add_frame(clip, at)
	return sf


func _hp(a: Node2D, v: float) -> void:
	a.set("health", v)
	a.get("overhead_bar").call("set_health", v, 100.0)


func _find_home(gm: Node, p: Node2D, span: Vector2) -> Vector2:
	var water: TileMapLayer = gm.call("get_water_layer")
	var b: Rect2 = p.call("play_bounds")
	var best := Vector2.INF
	var bd := INF
	var y := b.position.y + 200.0
	while y < b.end.y - span.y - 200.0:
		var x := b.position.x + 200.0
		while x < b.end.x - span.x - 200.0:
			var o := Vector2(x, y)
			var ok := true
			var gy := -10.0
			while ok and gy <= span.y + 40.0:
				var gx := -36.0
				while ok and gx <= span.x + 36.0:
					var q := o + Vector2(gx, gy)
					if gm.call("is_position_blocked_by_walls", q):
						ok = false
					gx += 15.0
				gy += 15.0
			if ok and o.distance_to(Vector2(1620, 610)) < bd:
				bd = o.distance_to(Vector2(1620, 610))
				best = o
			x += 20.0
		y += 20.0
	if best == Vector2.INF:
		return best
	print("SHOT su=%s arazi=%s sinir=%s" % [water != null and water.get_cell_source_id(water.local_to_map(water.to_local(best))) >= 0, gm.call("is_position_blocked_by_terrain", best), b])
	print("SHOT yer %s uzaklik %.0f" % [best, bd])
	return best


func _release() -> void:
	for n: String in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(n)


func _run() -> void:
	await process_frame
	seed(11)
	AudioServer.set_bus_mute(0, true)
	var gm: Node = root.get_node("GameManager")
	root.get_node("NetworkManager").call("disconnect_from_room")
	gm.call("reset")
	gm.set("selected_char_id", 10)
	gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(10).get("skill", 1))
	gm.set("selected_map", "dort_kose")
	gm.set("debug_immortal", true)
	gm.set("debug_mode_unlocked", true)
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var main: Node = current_scene
	main.set("_run_end_recorded", true)
	gm.set("run_record_suppressed", true)
	await _wait(110)
	var house: Node = main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(70)
	var atmo: Node = get_first_node_in_group("atmosphere")
	atmo.call("debug_set_time", 150.0)
	atmo.call("debug_set_weather", 0)
	atmo.call("debug_set_time_scale", 0.0)
	main.get_node("EnemySpawner").set_process(false)
	for e: Node in get_nodes_in_group("enemies"):
		e.queue_free()
	for l: Node in root.find_children("*", "CanvasLayer", true, false):
		if not (atmo.is_ancestor_of(l) or l.is_ancestor_of(atmo)):
			(l as CanvasLayer).visible = false
	var p := main.get_node("Player") as Node2D
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var span := Vector2.ZERO
	var home := Vector2.INF
	for sp: Vector2 in [Vector2(290, 150), Vector2(260, 130), Vector2(230, 120), Vector2(200, 110), Vector2(170, 90)]:
		span = sp
		home = _find_home(gm, p, sp)
		if home != Vector2.INF:
			break
	p.global_position = home
	for w: Node in (p.get("owned_weapon_nodes") as Array).duplicate():
		w.queue_free()
	(p.get("owned_weapon_nodes") as Array).clear()
	var anim: AnimatedSprite2D = p.get("anim")
	var base: SpriteFrames = anim.sprite_frames
	var off: Vector2 = anim.offset
	print("SHOT offset=%s scale=%s hiz=%s" % [off, anim.scale, p.call("get_effective_move_speed")])
	var allies: Array = []
	var chars := [7, 1, 4]
	for i in 3:
		var a: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
		main.add_child(a)
		a.call("setup", 77 + i, chars[i], "Dost")
		allies.append(a)
	var take: SpriteFrames = _frames(base, "A")
	for key: String in [OS.get_environment("MU_KEY")]:
		var fly: SpriteFrames = _frames(base, key)
		p.global_position = home
		var spots := [home + Vector2(span.x + 26, 0), home + Vector2(span.x, span.y + 34), home + Vector2(-26, span.y)]
		for i in 3:
			(allies[i] as Node2D).global_position = spots[i]
			allies[i].set("_target_position", spots[i])
			allies[i].set("max_health", 100.0)
			_hp(allies[i], 90.0)
		await _wait(40)
		var n := 0
		var goals := [home + Vector2(span.x, 0), home + span, home + Vector2(0, span.y), home]
		var acts := ["move_right", "move_down", "move_left", "move_up"]
		for leg in 4:
			var lift := 0.0
			var t := 0.0
			var tag: int = mini(leg, 2)
			var hurt: Node2D = allies[tag] if leg < 3 else null
			Input.action_press(acts[leg])
			var landing := -1.0
			for f in 240:
				t += 1.0 / 60.0
				var left: float = p.global_position.distance_to(goals[leg])
				var on: bool = t > 0.45 and leg < 4 and landing < 0.0
				if hurt != null and t > 0.4 and landing < 0.0:
					_hp(hurt, 22.0)
				if on and (left < 26.0 or (goals[leg] - p.global_position).dot([Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][leg]) < 0.0):
					landing = 0.0
				if landing >= 0.0:
					landing += 1.0 / 60.0
				var want: float = LIFT[key] if on else 0.0
				lift = move_toward(lift, want, LIFT[key] / 0.24 / 60.0)
				var phase := t - 0.45
				var sf: SpriteFrames = base
				if on:
					sf = take if phase < 0.2 else fly
				elif landing >= 0.0 and landing < 0.2:
					sf = take
				if anim.sprite_frames != sf:
					var clip := anim.animation
					anim.sprite_frames = sf
					anim.play(clip)
				p.set("skill_speed_multiplier", 1.5 if on else 1.0)
				anim.offset = off + Vector2(0, -roundf(lift))
				if landing > 0.16:
					_release()
					if hurt != null:
						_hp(hurt, 75.0)
				for l: Node in root.find_children("*", "CanvasLayer", false, false):
					if not (atmo.is_ancestor_of(l) or l.is_ancestor_of(atmo)):
						(l as CanvasLayer).visible = false
				if f % 2 == 0:
					await _shot("%s_%03d" % [key, n])
					n += 1
				await process_frame
				if landing > 0.45:
					break
			_release()
		print("SHOT %s kare=%d klip=%s" % [key, n, anim.animation])
	print("BITTI")
	quit()
