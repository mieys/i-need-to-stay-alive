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
	var twin: Node2D = (load("res://scenes/remote_player.tscn") as PackedScene).instantiate()
	main.add_child(twin)
	twin.call("setup", 90, 10, "Kukla")
	twin.remove_from_group("player_ally")
	var shift := Vector2(0, 46)
	p.global_position = home
	twin.global_position = home + shift
	var spots := [home + Vector2(span.x + 40, 0), home + Vector2(span.x, span.y + 44), home + Vector2(-40, span.y)]
	for i in 3:
		(allies[i] as Node2D).global_position = spots[i]
		allies[i].set("_target_position", spots[i])
		allies[i].set("max_health", 100.0)
		_hp(allies[i], 90.0)
	await _wait(40)
	var goals := [home + Vector2(span.x, 0), home + span, home + Vector2(0, span.y), home]
	var acts := ["move_right", "move_down", "move_left", "move_up"]
	var dirs := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	var n := 0
	for leg in 4:
		var hurt: Node2D = allies[leg] if leg < 3 else null
		var rest := 0
		Input.action_press(acts[leg])
		for f in 240:
			if hurt != null and f == 18:
				_hp(hurt, 22.0)
			var dead_x: float = (goals[leg] - p.global_position).dot(dirs[leg])
			if dead_x <= 0.0 and rest == 0:
				_release()
				rest = 1
				if hurt != null:
					_hp(hurt, 75.0)
			if rest > 0:
				rest += 1
			if f % 3 == 0:
				twin.call("update_position_and_anim_from_net", p.global_position + shift, String(anim.animation))
			if f % 2 == 0:
				await _shot("G_%03d" % n)
				if f % 10 == 0:
					print("SHOT %03d %s hiz=%.0f ofs=%.1f | kukla %s ofs=%.1f" % [n, anim.animation, p.call("get_effective_move_speed"), anim.offset.y, twin.get("anim").animation, twin.get("anim").offset.y])
				n += 1
			await process_frame
			if rest > 24:
				break
		_release()
	print("BITTI")
	quit()
